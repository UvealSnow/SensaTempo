#!/usr/bin/env node
// Installs an externally managed theme into src/themes/<name>, where the build looks for it
// (PUBLIC_THEME=<name>). A theme is a folder with theme.css and favicon.svg, plus any files
// theme.css references (fonts). `pnpm test` then checks its colors (src/themes/themes.test.ts).
//   node scripts/theme.mjs <folder> [name]    name defaults to the folder's name
import { cpSync, existsSync, rmSync } from 'node:fs';
import { basename, resolve } from 'node:path';

const [source, nameArg] = process.argv.slice(2);
if (!source) {
  console.error('Usage: node scripts/theme.mjs <folder> [name]');
  process.exit(1);
}

const from = resolve(source);
const name = nameArg || basename(from);
if (!/^[a-z][a-z0-9-]*$/.test(name)) {
  console.error(`Theme name must match [a-z][a-z0-9-]*, got "${name}"`);
  process.exit(1);
}
if (name === 'default') {
  console.error('"default" ships with the product; pick another name');
  process.exit(1);
}
for (const file of ['theme.css', 'favicon.svg']) {
  if (!existsSync(`${from}/${file}`)) {
    console.error(`${from} has no ${file}`);
    process.exit(1);
  }
}

const to = new URL(`../src/themes/${name}`, import.meta.url).pathname;
rmSync(to, { recursive: true, force: true });
cpSync(from, to, { recursive: true });
console.log(`Theme "${name}" installed in src/themes/${name}`);
