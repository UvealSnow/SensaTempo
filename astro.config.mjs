// @ts-check
import sitemap from '@astrojs/sitemap';
import tailwindcss from '@tailwindcss/vite';
import { defineConfig, sessionDrivers } from 'astro/config';
import node from '@astrojs/node';
import { storyblok } from '@storyblok/astro';
import { loadEnv } from 'vite';
import { existsSync } from 'node:fs';
import { siteUrl, themeName } from './src/utils/site.ts';
import { isPreviewMode, storyblokToken } from './src/utils/storyblok.ts';

const env = loadEnv('', process.cwd(), ['STORYBLOK', 'PUBLIC_']);

// https://astro.build/config
const isServerBuild = process.env.PUBLIC_BUILD_TYPE === 'server';
const output = isServerBuild ? 'server' : 'static';
// Preview (SSR) and `astro dev` read drafts with the preview token; prod builds use the public one
const isPreview = isPreviewMode(
  process.argv.includes('dev'),
  process.env.PUBLIC_BUILD_TYPE
);

// Same sources and defaults as DEFAULT_LANGUAGE / AVAILABLE_LANGUAGES in src/consts.ts
const defaultLocale =
  process.env.PUBLIC_DEFAULT_LANGUAGE || env.PUBLIC_DEFAULT_LANGUAGE || 'es';
const locales = (
  process.env.PUBLIC_AVAILABLE_LANGUAGES ||
  env.PUBLIC_AVAILABLE_LANGUAGES ||
  defaultLocale
).split(',');

const theme = themeName({
  PUBLIC_THEME: process.env.PUBLIC_THEME || env.PUBLIC_THEME,
});
const themeDir = new URL(`./src/themes/${theme}`, import.meta.url).pathname;
if (!existsSync(`${themeDir}/theme.css`)) {
  throw new Error(
    `PUBLIC_THEME "${theme}" has no src/themes/${theme}/theme.css (install it with pnpm theme:add <folder>)`
  );
}

export default defineConfig({
  // Per deploy (PUBLIC_SITE_URL), so canonical URLs and link previews match the domain being served
  site: siteUrl({
    PUBLIC_SITE_URL: process.env.PUBLIC_SITE_URL || env.PUBLIC_SITE_URL,
  }),

  // Only so components can read Astro.currentLocale; routing stays ours (src/pages/[lang]/ and
  // the CloudFront root redirect), hence "manual": no i18n middleware redirects or 404s
  i18n: { locales, defaultLocale, routing: 'manual' },
  // Controlled via PUBLIC_BUILD_TYPE env: "static" | "server"
  output,
  adapter: isServerBuild
    ? node({
        mode: 'standalone',
      })
    : undefined,

  // Default Node adapter sessions use the filesystem; Lambda only allows writes under /tmp.
  ...(isServerBuild
    ? {
        session: {
          driver: sessionDrivers.fsLite({
            base: '/tmp/astro-sessions',
          }),
        },
      }
    : {}),

  integrations: [
    sitemap(),
    storyblok({
      accessToken: storyblokToken(env, isPreview),
      components: {
        page: 'storyblok/Page',
        post: 'storyblok/Post',
        project: 'storyblok/Project',
        picture: 'storyblok/Picture',
        text: 'storyblok/Text',
        post_list: 'storyblok/PostList',
        teaser: 'storyblok/Teaser',
        contact_form: 'storyblok/ContactForm',
      },
      apiOptions: {},
      // Visual Editor support on the preview server only; the static site never loads the bridge.
      // livePreview re-renders on each keystroke by POSTing the edited story to the page.
      // The bridge resolves post_list.posts in live edits too, like the server fetch does
      bridge: isServerBuild ? { resolveRelations: ['post_list.posts'] } : false,
      livePreview: isServerBuild,
      // Blocks without an Astro component yet shouldn't break the editor; prod builds still fail
      enableFallbackComponent: isServerBuild,
    }),
  ],

  vite: {
    // @ts-ignore
    plugins: [tailwindcss()],
    // Bundle (and tree-shake) the Storyblok SDK; as an external it drags ~80 MB of rich-text deps into the Lambda zip
    ssr: {
      noExternal: ['@storyblok/js'],
    },
    resolve: {
      alias: {
        '~': new URL('./src', import.meta.url).pathname,
        '~theme': themeDir,
      },
    },
  },
});
