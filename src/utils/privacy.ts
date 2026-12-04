// Privacy notice settings per deploy. One text for every site (components/PrivacyNotice.astro);
// these fill in who is responsible and where the data lives. Pure, for `node --test`.

interface PrivacyEnv {
  PUBLIC_PRIVACY_CONTROLLER?: string;
  PUBLIC_PRIVACY_EMAIL?: string;
  PUBLIC_DATA_REGION?: string;
  PUBLIC_CF_ANALYTICS_TOKEN?: string;
}

export interface PrivacyProfile {
  controller: string;
  email: string;
  region: { es: string; en: string };
  analytics: boolean;
}

export const PRIVACY_SLUG = 'privacy';
/** Date of the current text; change it whenever the notice changes. */
export const PRIVACY_UPDATED = '2026-12-03';

const REGIONS: Record<string, { es: string; en: string }> = {
  'eu-central-1': {
    es: 'Fráncfort, Alemania (Unión Europea)',
    en: 'Frankfurt, Germany (European Union)',
  },
  'mx-central-1': {
    es: 'Querétaro, México',
    en: 'Querétaro, Mexico',
  },
  'us-east-1': {
    es: 'Virginia, Estados Unidos',
    en: 'Virginia, United States',
  },
};

/** The deploy's privacy settings, or null when it has none (no page, no footer link). */
export function privacyProfile(env: PrivacyEnv): PrivacyProfile | null {
  const controller = env.PUBLIC_PRIVACY_CONTROLLER?.trim();
  const email = env.PUBLIC_PRIVACY_EMAIL?.trim();
  if (!controller || !email) return null;
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new Error(
      `PUBLIC_PRIVACY_EMAIL must be an email address, got "${email}"`
    );
  }
  const code = env.PUBLIC_DATA_REGION?.trim() || 'us-east-1';
  const region = REGIONS[code];
  if (!region) {
    throw new Error(
      `PUBLIC_DATA_REGION "${code}" has no name in src/utils/privacy.ts`
    );
  }
  return {
    controller,
    email,
    region,
    analytics: !!env.PUBLIC_CF_ANALYTICS_TOKEN?.trim(),
  };
}

export const privacyPath = (lang: string) => `/${lang}/${PRIVACY_SLUG}/`;
