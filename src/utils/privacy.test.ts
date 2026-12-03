import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { privacyPath, privacyProfile } from './privacy.ts';

const base = {
  PUBLIC_PRIVACY_CONTROLLER: 'Kevin Avila',
  PUBLIC_PRIVACY_EMAIL: 'hola@example.com',
};

test('privacyProfile is null without a controller or an email', () => {
  assert.equal(privacyProfile({}), null);
  assert.equal(privacyProfile({ PUBLIC_PRIVACY_CONTROLLER: 'Kevin' }), null);
  assert.equal(privacyProfile({ PUBLIC_PRIVACY_EMAIL: 'a@b.co' }), null);
});

test('privacyProfile defaults to us-east-1 and reads analytics from its token', () => {
  const profile = privacyProfile(base)!;
  assert.equal(profile.region.en, 'Virginia, United States');
  assert.equal(profile.analytics, false);
  assert.equal(
    privacyProfile({ ...base, PUBLIC_CF_ANALYTICS_TOKEN: 'x' })!.analytics,
    true
  );
});

test('privacyProfile names Frankfurt', () => {
  const profile = privacyProfile({
    ...base,
    PUBLIC_DATA_REGION: 'eu-central-1',
  })!;
  assert.match(profile.region.es, /Fráncfort/);
});

test('privacyProfile rejects a bad email or an unknown region', () => {
  assert.throws(() =>
    privacyProfile({ ...base, PUBLIC_PRIVACY_EMAIL: 'nope' })
  );
  assert.throws(() =>
    privacyProfile({ ...base, PUBLIC_DATA_REGION: 'mars-1' })
  );
});

test('privacyPath', () => assert.equal(privacyPath('es'), '/es/privacy/'));
