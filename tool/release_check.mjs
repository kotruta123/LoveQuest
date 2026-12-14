// Offline checks only. Never print caller-supplied values, paths, or parser errors.
import { createHash } from 'node:crypto';
import { existsSync, readdirSync, readFileSync, realpathSync, statSync } from 'node:fs';
import { isIP } from 'node:net';
import { isAbsolute, join, resolve, sep } from 'node:path';
import { parseArgs } from 'node:util';

const root = resolve(import.meta.dirname, '..');
const read = path => readFileSync(join(root, path), 'utf8');
const bools = ['GOOGLE_OAUTH', 'APPLE_OAUTH', 'ENABLE_STORE', 'FIREBASE_PUSH', 'IOS_WIDGET'];
const publicNames = [
  ...bools, 'SUPABASE_URL', 'SUPABASE_ANON_KEY', 'APP_PUBLIC_URL', 'REFERRAL_URL',
  'CUPID_PROVIDER_LABEL', 'BILLING_TERMS_URL', 'BILLING_PRIVACY_URL', 'SUPPORT_EMAIL',
  'REVENUECAT_ANDROID_KEY', 'REVENUECAT_IOS_KEY', 'FIREBASE_PROJECT_ID',
  'FIREBASE_API_KEY', 'FIREBASE_APP_ID', 'FIREBASE_SENDER_ID',
];
const usage = 'node tool/release_check.mjs [--target android|ios|web] [--defines FILE] [--template | --release --evidence FILE]';
const findings = new Set();
function requireCheck(ok, message) {
  if (!ok) findings.add(message);
}

// Accept only an unambiguous subset of Flutter's dotenv format. A commented
// key is absent. Other extra keys would still be embedded by Flutter.
function parseDefines(text) {
  const entries = new Map();
  for (const raw of text.split(/\r?\n/)) {
    if (!raw.trim() || raw.trimStart().startsWith('#')) continue;
    const parts = /^([A-Z0-9_]+)=([^"'`#\x00-\x1F]*)$/.exec(raw);
    if (!parts || !publicNames.includes(parts[1]) || parts[2].trim() !== parts[2]) {
      findings.add('Unexpected or malformed public setting. Use .env.example and plain KEY=value lines.');
      continue;
    }
    const [, name, value] = parts;
    requireCheck(!entries.has(name), 'Duplicate public setting. Keep one entry per name.');
    if (bools.includes(name)) requireCheck(['true', 'false'].includes(value), name + ' must be true or false.');
    const looksPrivate = /sb_secret_|service_role|-----BEGIN [^-]*PRIVATE KEY|\bsk[-_][\w-]{6,}|gh[pousr]_[\w-]{10,}|github_pat_|postgres(?:ql)?:\/\/|\bbearer\s|[?&](?:access_token|token|secret|api_key|password)=/i;
    const unexpectedJwt = name !== 'SUPABASE_ANON_KEY' && /eyJ[\w-]+\.[\w-]+\.[\w-]+/.test(value);
    requireCheck(!looksPrivate.test(value) && !unexpectedJwt, 'Possible privileged credential. Remove it from all client settings.');
    entries.set(name, value);
  }
  return Object.fromEntries(publicNames.map(name => [name, entries.get(name) ?? (bools.includes(name) ? 'false' : '')]));
}

function publicHost(host) {
  return !isIP(host) && host.length <= 253 &&
    /^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$/i.test(host) &&
    !/(^|\.)(example\.(com|org|net)|test|localhost|local|internal|invalid|example)$/i.test(host);
}

function publicUrl(value, { base = false, local = false } = {}) {
  try {
    const u = new URL(value);
    if (!/^https?:\/\/[a-z0-9.-]+(?::\d+)?(?:[/?]|$)/i.test(value) ||
      u.username || u.password || /[\\\s]/.test(value) || u.port === '0') return false;
    if (base && (!value.endsWith('/') || /[?#]/.test(value))) return false;
    if (['localhost', '127.0.0.1'].includes(u.hostname)) return local && ['http:', 'https:'].includes(u.protocol);
    return u.protocol === 'https:' && publicHost(u.hostname);
  } catch {
    return false;
  }
}

function anonymousKey(key, url) {
  if (/^sb_publishable_[a-zA-Z0-9_-]+$/.test(key)) return true;
  // This is a role sanity check, never a signature or validity check.
  try {
    const jwt = key.split('.');
    if (jwt.length !== 3 || !jwt.every(part => /^[a-zA-Z0-9_-]+$/.test(part))) return false;
    const claims = JSON.parse(Buffer.from(jwt[1], 'base64url'));
    const host = new URL(url).hostname;
    return claims.role === 'anon' &&
      !(claims.ref && host.endsWith('.supabase.co') && host !== claims.ref + '.supabase.co');
  } catch {
    return false;
  }
}

function checkFeatures(env, target, production) {
  const native = target !== 'web';
  const online = Boolean(env.SUPABASE_URL || env.SUPABASE_ANON_KEY);
  const controls = ['deviceAndUpgrade', 'accessibility', 'storageAndChatReview',
    'marketAndBrand', 'privacyTermsAndSupport', 'localization'];
  if (native) controls.push('storeListingAndRating', 'signingAndInstall', 'nativePermissionsAndWidgets');
  if (production || env.SUPPORT_EMAIL) {
    const address = /^([a-z0-9_+%-]+(?:\.[a-z0-9_+%-]+)*)@([^@]+)$/i.exec(env.SUPPORT_EMAIL);
    requireCheck(address && address[1].length <= 64 && env.SUPPORT_EMAIL.length <= 254 && publicHost(address[2]),
      'Set SUPPORT_EMAIL to a public support address.');
  }
  if (production || env.ENABLE_STORE === 'true') {
    requireCheck(env.BILLING_TERMS_URL && env.BILLING_PRIVACY_URL,
      'Supply published BILLING_TERMS_URL and BILLING_PRIVACY_URL for release or checkout.');
  }
  if (online) {
    controls.push('accountLifecycle', 'pairedDeviceIsolation', 'staffAccessAndRevocation', 'retentionAndIncidents');
    const url = env.SUPABASE_URL;
    requireCheck(publicUrl(url) && /^https:\/\/[^/?#]+\/?$/.test(url),
      'Set SUPABASE_URL to the HTTPS project origin. See AUTH.md.');
    requireCheck(anonymousKey(env.SUPABASE_ANON_KEY, url),
      'Use a publishable or legacy anonymous SUPABASE_ANON_KEY for this project.');
  }
  for (const name of ['APP_PUBLIC_URL', 'REFERRAL_URL', 'BILLING_TERMS_URL', 'BILLING_PRIVACY_URL']) {
    if (!env[name]) continue;
    const base = name === 'APP_PUBLIC_URL';
    requireCheck(publicUrl(env[name], { base, local: base && !production }),
      name + ' needs a public HTTPS URL without credentials.' + (base ? ' Use a trailing slash without query or fragment.' : ''));
  }
  for (const provider of ['APPLE', 'GOOGLE']) {
    if (env[provider + '_OAUTH'] === 'true') {
      controls.push(provider.toLowerCase() + 'OAuthCallbacks');
      requireCheck(online, provider + '_OAUTH requires Supabase.');
    }
  }
  if (env.REFERRAL_URL) {
    controls.push('referralLinks');
    requireCheck(online, 'Referrals require Supabase.');
    requireCheck(!env.REFERRAL_URL.includes('?'), 'REFERRAL_URL query parameters would be replaced by the referral code.');
  }
  if (env.CUPID_PROVIDER_LABEL) {
    controls.push('aiConsentBudgetAndIncidents');
    requireCheck(online, 'Cloud Cupid requires Supabase.');
  }
  for (const [name, prefix] of [['REVENUECAT_ANDROID_KEY', 'goog_'], ['REVENUECAT_IOS_KEY', 'appl_']]) {
    if (env[name]) requireCheck(env[name].startsWith(prefix) && /^[\w-]+$/.test(env[name].slice(prefix.length)),
      name + ' must be a public SDK key for that store.');
  }
  if (env.ENABLE_STORE === 'true') {
    controls.push('productIdsPricingAndPolicies', 'purchaseRestoreExpiryRefunds', 'webhookAndPartnerAccess');
    requireCheck(online && native, 'ENABLE_STORE requires native mobile and Supabase.');
    if (native) requireCheck(env[target === 'ios' ? 'REVENUECAT_IOS_KEY' : 'REVENUECAT_ANDROID_KEY'],
      'Supply the public RevenueCat key for the selected platform.');
  }
  if (env.FIREBASE_PUSH === 'true') {
    controls.push('pushConsentDeliveryRevocation');
    requireCheck(native && online, 'FIREBASE_PUSH requires native mobile and Supabase.');
    requireCheck(/^[\w-]+$/.test(env.FIREBASE_API_KEY) && /^[a-z][a-z0-9-]*[a-z0-9]$/.test(env.FIREBASE_PROJECT_ID) &&
      /^\d+$/.test(env.FIREBASE_SENDER_ID),
      'Supply the Firebase public API key, project ID and numeric sender ID.');
    const parts = env.FIREBASE_APP_ID.split(':');
    const [version, sender, platform, app] = parts;
    requireCheck(parts.length === 4 && version === '1' && sender === env.FIREBASE_SENDER_ID &&
      platform === target && /^[\w-]+$/.test(app),
      'FIREBASE_APP_ID must match the sender ID and target platform.');
  }
  if (env.IOS_WIDGET === 'true') {
    requireCheck(target === 'ios', 'IOS_WIDGET requires the iOS target.');
    controls.push('widgetGroupAndPrivacy');
  }
  return controls;
}

// Read only the settings used by this project's two shipping XCBuildConfigurations.
// Xcode on the signing machine remains authoritative for inherited settings.
function xcodeTargets() {
  const project = read('ios/Runner.xcodeproj/project.pbxproj');
  const targets = [];
  for (const [, settings, name] of project.matchAll(/buildSettings = \{([^{}]*)\};\s*name = (\w+);/g)) {
    const values = Object.fromEntries([...settings.matchAll(/^\s*(\w+)\s*=\s*"?([^";\n]+)"?;/gm)]
      .map(m => [m[1], m[2]]));
    const target = values.INFOPLIST_FILE?.split('/')[0];
    if (['Runner', 'CoupleWidget'].includes(target)) targets.push({ ...values, target, name });
  }
  return targets;
}

function checkIdentifiers(targets) {
  const gradle = read('android/app/build.gradle.kts');
  const id = /^\s*applicationId\s*=\s*"([^"]+)"/m.exec(gradle)?.[1];
  requireCheck(id && /^[a-z][a-z0-9]*(\.[a-z][a-z0-9]*)+$/.test(id) &&
    /^\s*namespace\s*=\s*"([^"]+)"/m.exec(gradle)?.[1] === id,
    'Check the Android namespace and shared lowercase application ID.');
  for (const name of ['Debug', 'Profile', 'Release']) {
    for (const target of ['Runner', 'CoupleWidget']) {
      const bundle = targets.find(entry => entry.name === name && entry.target === target);
      requireCheck(bundle?.PRODUCT_BUNDLE_IDENTIFIER === (target === 'Runner' ? id : id + '.CoupleWidget'),
        'Align Runner and CoupleWidget IDs with Android in all Xcode configurations.');
    }
  }
  const kotlin = 'android/app/src/main/kotlin';
  const sources = readdirSync(join(root, kotlin), { recursive: true });
  const channel = id + '/widget';
  for (const file of ['MainActivity.kt', 'CoupleWidget.kt']) {
    const path = sources.find(entry => entry.endsWith(sep + file));
    const source = path ? read(join(kotlin, path)) : '';
    requireCheck(/^package\s+([\w.]+)/m.exec(source)?.[1] === id &&
      (file !== 'MainActivity.kt' || source.includes('"' + channel + '"')),
      'Align Kotlin packages and the Android widget channel with the application ID.');
  }
  const manifest = read('android/app/src/main/AndroidManifest.xml');
  requireCheck(manifest.includes('android:scheme="' + id + '"') &&
    manifest.includes('android:host="auth"') && manifest.includes('android:path="/callback"') &&
    read('ios/Runner/Info.plist').includes('<string>' + id + '</string>') &&
    read('lib/auth_links.dart').includes(id + '://auth/callback') && read('lib/alerts.dart').includes("iosBundleId: '" + id + "'"),
    'Align native OAuth schemes, Dart redirect and Firebase bundle ID.');
  requireCheck(read('ios/Runner/AppDelegate.swift').includes('"' + channel + '"') &&
    read('lib/alerts.dart').includes("'" + channel + "'"), 'Align the Flutter and iOS widget channels.');
  for (const [target, source] of [['Runner', 'AppDelegate'], ['CoupleWidget', 'CoupleWidget']]) {
    const group = 'group.' + id;
    requireCheck(read(join('ios', target, target + '.entitlements')).includes('<string>' + group + '</string>') &&
      read(join('ios', target, source + '.swift')).includes('"' + group + '"'),
      'Align both iOS widget App Group identifiers and entitlements.');
  }
  return id;
}

function checkSigning(target, env, targets) {
  if (target === 'android') {
    requireCheck(/signingConfig\s*=\s*signingConfigs\.findByName\("upload"\)/.test(read('android/app/build.gradle.kts')),
      'Check that the Android release build uses the upload signing configuration.');
    const props = 'android/key.properties';
    if (!existsSync(join(root, props))) {
      findings.add('Configure android/key.properties on the signing machine. See DEPLOYMENT.md.');
      return;
    }
    const values = Object.fromEntries([...read(props).matchAll(/^[ \t]*([a-zA-Z]+)[ \t]*=(.*)$/gm)].map(m => [m[1], m[2].trim()]));
    requireCheck(values.storePassword && values.keyAlias && values.keyPassword, 'Complete the Android upload key properties.');
    const file = values.storeFile;
    requireCheck(file && isAbsolute(file) && existsSync(file) && statSync(file).isFile() && statSync(file).size > 0 &&
      !realpathSync(file).startsWith(realpathSync(root) + sep), 'Use an existing upload keystore outside the repository.');
  }
  if (target === 'ios') {
    const local = 'ios/Flutter/WidgetSigning.local.xcconfig';
    const config = existsSync(join(root, local)) ? read(local) : '';
    const team = /^\s*DEVELOPMENT_TEAM\s*=\s*(\w+)\s*$/m.exec(config)?.[1];
    const releases = targets.filter(entry => entry.name === 'Release');
    const teams = new Set(releases.map(entry => entry.DEVELOPMENT_TEAM || team));
    requireCheck(teams.size === 1 && /^[A-Z0-9]{10}$/.test([...teams][0]),
      'Set the same Apple DEVELOPMENT_TEAM for Runner and CoupleWidget release signing.');
    const shared = /^\s*CODE_SIGN_ENTITLEMENTS\s*=\s*(\S+)\s*$/m.exec(config)?.[1];
    for (const entry of releases) {
      const path = entry.target + '/' + entry.target + '.entitlements';
      const active = (entry.CODE_SIGN_ENTITLEMENTS || shared || '').replaceAll('$(TARGET_NAME)', entry.target);
      if (env.IOS_WIDGET === 'true') {
        requireCheck(active === path, 'Enable both App Group entitlement files. See NOTIFICATIONS.md.');
      }
      if (entry.target === 'Runner' && env.FIREBASE_PUSH === 'true') {
        requireCheck(active === path && read('ios/' + path).includes('<key>aps-environment</key>'),
          'Enable the Runner APNs entitlement for iOS push. See NOTIFICATIONS.md.');
      }
    }
  }
}

function checkEvidence(template, path) {
  if (!path) findings.add('Supply --evidence FILE with completed review references. Generate a blank file with --template.');
  const record = path ? JSON.parse(readFileSync(path, 'utf8')) : {};
  if (path) requireCheck(record.version === template.version && record.target === template.target &&
    record.configuration === template.configuration, 'Regenerate review evidence for this version, target and public configuration.');
  for (const control of Object.keys(template.reviews)) {
    const ref = record.reviews?.[control];
    requireCheck(typeof ref === 'string' && ref.trim().length >= 4 && /[a-z0-9]/i.test(ref) &&
      !/^(todo|pending|n\/a|none|false|true|skip|pass|done|tbd|placeholder|fail|missing)\b/i.test(ref.trim()),
      'Missing review reference for ' + control + '. See RELEASE.md.');
  }
}

function main() {
  const { values: args } = parseArgs({ options: {
    target: { type: 'string', default: 'android' }, defines: { type: 'string' },
    evidence: { type: 'string' }, release: { type: 'boolean' },
    template: { type: 'boolean' }, help: { type: 'boolean' },
  } });
  if (args.help && process.argv.length === 3) return console.log(usage);
  if (!['web', 'ios', 'android'].includes(args.target) || (args.template && args.release) ||
      args.help || (args.evidence && !args.release) || args.defines === '' || args.evidence === '') throw new Error();
  const env = parseDefines(args.defines ? readFileSync(args.defines, 'utf8') : '');
  const targets = xcodeTargets();
  const id = checkIdentifiers(targets);
  const version = /^version:\s*(\d+\.\d+\.\d+\+[1-9]\d*)\s*$/m.exec(read('pubspec.yaml'))?.[1];
  requireCheck(version, 'Check the Flutter release version and build number.');
  const controls = checkFeatures(env, args.target, args.release || args.template);
  const template = {
    version, target: args.target,
    configuration: createHash('sha256').update(JSON.stringify({ env, id })).digest('hex'),
    reviews: Object.fromEntries(controls.map(name => [name, ''])),
  };
  if (args.release) {
    checkSigning(args.target, env, targets);
    checkEvidence(template, args.evidence);
  }
  if (findings.size > 0) {
    for (const issue of findings) console.error('CHECK ' + issue);
    process.exitCode = 1;
  } else if (args.template) {
    console.log(JSON.stringify(template, null, 2));
  } else {
    console.log('PASS ' + args.target + ' ' + (args.release ? 'release inputs and review references' : 'static configuration') +
      ' (' + (env.SUPABASE_URL ? 'online' : 'guest') + ').');
    console.log('Offline only. Verify signing, live behavior and review records separately.');
  }
}

try {
  main();
} catch {
  console.error('Invalid arguments, project files or unreadable input. Check RELEASE.md.\n' + usage);
  process.exitCode = 2;
}
