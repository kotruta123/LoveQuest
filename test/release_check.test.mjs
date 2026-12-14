import test from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '..');
test('the license screen shows the published Flutter version', () => {
  const source = file => readFileSync(join(root, file), 'utf8');
  const version = /^version:\s*([\d.]+)\+/m.exec(source('pubspec.yaml'))?.[1];
  assert.ok(version);
  assert.equal(/applicationVersion:\s*'([^']+)'/.exec(source('lib/profile.dart'))?.[1], version);
});

const policies = [
  'SUPPORT_EMAIL=help@testingdomain.org',
  'BILLING_TERMS_URL=https://testingdomain.org/terms',
  'BILLING_PRIVACY_URL=https://testingdomain.org/privacy',
].join('\n');
const online = 'SUPABASE_URL=https://stage.supabase.co\nSUPABASE_ANON_KEY=sb_publishable_synthetic';
const push = [
  'FIREBASE_PUSH=true', 'FIREBASE_API_KEY=client', 'FIREBASE_PROJECT_ID=staging',
  'FIREBASE_APP_ID=1:123:ios:abc', 'FIREBASE_SENDER_ID=123',
].join('\n');

function run(args = [], project = root) {
  const result = spawnSync(process.execPath, [join(project, 'tool/release_check.mjs'), ...args], { encoding: 'utf8' });
  assert.ifError(result.error);
  return result;
}

function fixture(t, target = 'web', copy = false) {
  const dir = mkdtempSync(join(tmpdir(), 'release-check-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const project = copy ? join(dir, 'app') : root;
  if (copy) {
    // Copy only public source files. Never use the developer's signing inputs.
    for (const file of [
      'tool/release_check.mjs', 'pubspec.yaml', 'lib/alerts.dart', 'lib/auth_links.dart',
      'android/app/build.gradle.kts', 'android/app/src/main/AndroidManifest.xml', 'android/app/src/main/kotlin',
      'ios/Runner.xcodeproj/project.pbxproj', 'ios/Runner/AppDelegate.swift', 'ios/Runner/Info.plist',
      'ios/Runner/Runner.entitlements', 'ios/CoupleWidget/CoupleWidget.entitlements',
      'ios/CoupleWidget/CoupleWidget.swift', 'ios/Flutter/Release.xcconfig',
    ]) cpSync(join(root, file), join(project, file), { recursive: true });
  }
  const env = join(dir, 'private-input.env');
  const evidence = join(dir, 'review.json');
  function check(settings, ...args) {
    writeFileSync(env, settings);
    return run(['--target', target, '--defines', env, ...args], project);
  }
  function template(settings) {
    const result = check(settings, '--template');
    assert.equal(result.status, 0, result.stderr);
    return JSON.parse(result.stdout);
  }
  function release(settings, record) {
    writeFileSync(evidence, JSON.stringify(record));
    return check(settings, '--release', '--evidence', evidence);
  }
  return { check, template, release, project, dir };
}

function reviewed(record) {
  for (const name of Object.keys(record.reviews)) record.reviews[name] = 'QA-1234';
  return record;
}

test('guest defaults and the checked-in public example pass offline', () => {
  for (const args of [[], ['--target', 'ios'], ['--target', 'web', '--defines', join(root, '.env.example')]]) {
    const result = run(args);
    assert.equal(result.status, 0, result.stderr);
    assert.match(result.stdout, /static configuration \(guest\)/);
  }
});

test('unexpected keys, duplicates, secrets, malformed lines and non-boolean flags fail privately', t => {
  const { check } = fixture(t);
  for (const settings of [
    'SUPABASE_SERVICE_ROLE_KEY=canary', 'GOOGLE_OAUTH=canary', 'SUPPORT_EMAIL="canary"',
    'FIREBASE_PUSH=false\nFIREBASE_PUSH=false', 'FIREBASE_API_KEY=sb_secret_canary',
    'FIREBASE_API_KEY=sk-canarysecret', 'APP_PUBLIC_URL=https://canary.org/#fragment',
    'CUPID_PROVIDER_LABEL=canary#truncated', 'REFERRAL_URL=https://canary.org/?token=hidden',
  ]) {
    const result = check(settings);
    assert.equal(result.status, 1);
    assert.equal(result.stdout, '');
    assert.doesNotMatch(result.stderr, /canary|hidden/);
  }
  const result = run(['--defines', join(root, 'canary-missing')]);
  assert.equal(result.status, 2);
  assert.doesNotMatch(result.stderr, /canary/);
});

test('release requires public contacts, policy pages and evidence even without checkout', t => {
  const { check } = fixture(t);
  const result = check('', '--release');
  assert.equal(result.status, 1);
  assert.match(result.stderr, /SUPPORT_EMAIL/);
  assert.match(result.stderr, /BILLING_PRIVACY_URL/);
  assert.match(result.stderr, /--evidence/);
  assert.equal(check('APP_PUBLIC_URL=http://localhost:3000/').status, 0);
  assert.equal(check(policies + '\nAPP_PUBLIC_URL=http://localhost:3000/', '--template').status, 1);
  for (const url of ['https://example.com/', 'https://10.2.0.1/', 'http://demo.org/',
    'https://user@demo.org/', 'https://demo.org/path', 'https://demo.org/?x=/']) {
    assert.equal(check('APP_PUBLIC_URL=' + url).status, 1);
  }
  assert.equal(check('SUPPORT_EMAIL=contact@example.org').status, 1);
});

test('online settings require a matching anonymous project key', t => {
  const { check } = fixture(t);
  const jwt = (role, ref) => 'eyJhbGciOiJIUzI1NiJ9.' +
    Buffer.from(JSON.stringify({ role, ref })).toString('base64url') + '.synthetic';
  const key = (role, ref) => online.replace('sb_publishable_synthetic', jwt(role, ref));
  assert.equal(check(key('anon', 'stage')).status, 0);
  for (const settings of [key('service_role', 'stage'), key('anon', 'other'), online.split('\n')[0],
    online.split('\n')[1], 'GOOGLE_OAUTH=true', 'CUPID_PROVIDER_LABEL=Cloud',
    'REFERRAL_URL=https://testingdomain.org/']) {
    assert.equal(check(settings).status, 1);
  }
  assert.equal(check(online + '\nFIREBASE_API_KEY=' + jwt('service_role', 'stage')).status, 1);
});

test('optional reviews follow the target and enabled integrations', t => {
  const { template, check } = fixture(t, 'ios');
  const settings = [policies, online, push, 'IOS_WIDGET=true', 'ENABLE_STORE=true',
    'REVENUECAT_IOS_KEY=appl_synthetic', 'APPLE_OAUTH=true', 'GOOGLE_OAUTH=true',
    'CUPID_PROVIDER_LABEL=Cloud', 'REFERRAL_URL=https://testingdomain.org/'].join('\n');
  const record = template(settings);
  for (const name of ['pairedDeviceIsolation', 'staffAccessAndRevocation', 'referralLinks',
    'googleOAuthCallbacks', 'appleOAuthCallbacks', 'widgetGroupAndPrivacy', 'webhookAndPartnerAccess',
    'pushConsentDeliveryRevocation', 'aiConsentBudgetAndIncidents']) assert.equal(record.reviews[name], '');
  assert.doesNotMatch(JSON.stringify(record), /synthetic|testingdomain/);
  assert.equal(check(settings.replace('appl_', 'goog_')).status, 1);
  assert.equal(check(settings.replace('1:123:ios', '1:456:ios')).status, 1);
  assert.equal(check(settings.replace('1:123:ios', '1:123:android')).status, 1);
  assert.equal(fixture(t, 'web').check(settings).status, 1);
});

test('evidence rejects blank references, placeholders and stale configurations', t => {
  const { template, release } = fixture(t);
  const record = template(policies);
  assert.equal(release(policies, record).status, 1);
  reviewed(record);
  assert.equal(release(policies, record).status, 0);
  assert.equal(release(policies.replace('help@', 'new@'), record).status, 1);
  assert.equal(release(policies, { ...record, target: 'ios' }).status, 1);
  assert.equal(release(policies, { ...record, version: '0.0.0+0' }).status, 1);
  record.reviews.accessibility = 'pending';
  assert.equal(release(policies, record).status, 1);
});

test('Android requires upload signing and rejects a keystore in the repository', t => {
  const { project, dir, template, release } = fixture(t, 'android', true);
  const record = reviewed(template(policies));
  assert.match(release(policies, record).stderr, /key.properties/);
  function configure(path, password) {
    writeFileSync(path, 'fixture only');
    writeFileSync(join(project, 'android/key.properties'),
      'storeFile=' + path + '\nkeyPassword=canary\nkeyAlias=test\nstorePassword=' + password);
  }
  configure(join(project, 'upload.jks'), 'canary');
  assert.match(release(policies, record).stderr, /outside/);
  configure(join(dir, 'upload.jks'), '');
  const result = release(policies, record);
  assert.equal(result.status, 1);
  assert.doesNotMatch(result.stderr, /canary|upload.jks/);
  configure(join(dir, 'upload.jks'), 'canary');
  assert.equal(release(policies, record).status, 0);
});

test('iOS requires both release targets to share a team and enabled capabilities', t => {
  const { project, template, release } = fixture(t, 'ios', true);
  const settings = [policies, online, push, 'IOS_WIDGET=true'].join('\n');
  const record = reviewed(template(settings));
  const missing = release(settings, record);
  assert.match(missing.stderr, /DEVELOPMENT_TEAM/);
  assert.match(missing.stderr, /App Group/);
  assert.match(missing.stderr, /APNs/);
  writeFileSync(join(project, 'ios/Flutter/WidgetSigning.local.xcconfig'),
    'DEVELOPMENT_TEAM = ABCDE12345\nCODE_SIGN_ENTITLEMENTS = $(TARGET_NAME)/$(TARGET_NAME).entitlements\n');
  const path = join(project, 'ios/Runner/Runner.entitlements');
  writeFileSync(path, readFileSync(path, 'utf8').replace('</dict>', '<key>aps-environment</key><string>development</string></dict>'));
  assert.equal(release(settings, record).status, 0);
  const file = join(project, 'ios/Runner.xcodeproj/project.pbxproj');
  writeFileSync(file, readFileSync(file, 'utf8').replace('.couples.CoupleWidget;', '.changed.CoupleWidget;'));
  assert.match(release(settings, record).stderr, /Align Runner/);
});
