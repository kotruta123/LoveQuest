# HugShuffle release checks

Run these offline checks from the repository root with Node.js 22 or later. They use built-in modules, make no network requests and perform no signing or publishing. Use them alongside [the release checklist](TASKS.md), [verification](TESTING.md) and [build instructions](DEPLOYMENT.md).

## Check a development build

```sh
node tool/release_check.mjs
node tool/release_check.mjs --target ios --defines .env.example
node tool/release_check.mjs --target web --defines .env.example
node --test test/release_check.test.mjs
```

With no arguments the checker uses Android guest defaults. It reads a public settings file only when given `--defines`. It checks the shared application ID, Kotlin packages, Xcode bundle IDs, widget channels and App Group, OAuth callback, Firebase bundle ID and Flutter version across the source tree. Static checks can pass on a machine without signing material.

## Track reviews offline

Open the [interactive checklist](tool/release_review.html) in a browser from a trusted copy of the source or review kit. No web server or account is needed. Choose a guest platform for planning, or browse all 22 review areas. Use **Open review file** after generating a template in step 2 below. The editor displays only the required checks for that configuration.

Record a short report or ticket ID for each completed check. A partial file can be saved with **Save draft** and reopened later. Edits stay in memory until you download a copy. Store the JSON outside the repository. The editor rejects placeholders, links and unsupported fields. It cannot assess the reports, authenticate a reviewer or certify a release. Use the command in step 5 with the saved file and the original settings to check the release inputs.

## Prepare a release candidate

1. Copy [.env.example](.env.example) to an ignored file such as `.env.android`. Use one file per platform. Set a monitored `SUPPORT_EMAIL`, published `BILLING_TERMS_URL` and `BILLING_PRIVACY_URL`, including for a free guest release. Keep unused integrations disabled. Check each link and test the mailbox.
2. Run the configuration check and generate a **new** review file. Shell redirection overwrites an existing destination even if validation fails. Store records outside the checkout.

```sh
node tool/release_check.mjs --target android --defines .env.android
node tool/release_check.mjs --target android --defines .env.android --template > ../android-reviews.json
```

3. Build using the same public settings, for example `flutter build appbundle --release --dart-define-from-file=.env.android`. Avoid additional overrides. Test the actual candidate. Record its source revision, artifact digest, platform and device versions, reviewer, date, results and outstanding risks in restricted review records.
4. Replace every empty value under `reviews` in the generated JSON with a ticket or report reference of at least four characters. Use references to completed checks only. Keep personal data, private links with access tokens and all credentials out of the JSON. Leave the other fields unchanged.
5. Run the strict check on the signing machine. Repeat for `ios` and `web` with separate inputs and records.

```sh
node tool/release_check.mjs --target android --defines .env.android --release --evidence ../android-reviews.json
```

The template binds the Flutter version and build number, target and SHA-256 digest of the normalized public settings and application ID. Regenerate it when those change. Confirm the artifact digest manually after **any** rebuild. The script cannot authenticate a review, verify signatures or tie a report to a binary. Review each reference before distribution.

Exit code 0 means the selected checks passed. Code 1 lists missing or inconsistent inputs. Code 2 indicates invalid arguments, unreadable files or a parsing error. The checker suppresses input values, paths and raw parser errors. Running `--release` without evidence lists missing reviews.

## Public configuration

Flutter embeds every define. Use plain `KEY=value` lines from the example, lowercase `true` or `false`, and separate lines for comments. Avoid quotes, inline comments, fragments, duplicate names and surrounding whitespace. The checker rejects unknown settings and some recognizable secrets. It cannot detect every credential. Keep service keys, signing material, server settings and webhook secrets in separate secure locations. Rotate any exposed credentials.

- Use HTTPS URLs with real DNS names and no credentials. The optional `APP_PUBLIC_URL` must end in a slash with no query. Match the deployed web path. Development checks permit localhost and 127.0.0.1 for this setting. Web builds can use their current origin and path. Verify the HTTPS host, offline reload and update behavior.
- [Accounts](AUTH.md) require both the Supabase project origin and a publishable or legacy anonymous key. A JWT role check cannot establish validity. OAuth, referrals and cloud Cupid require accounts. Leave query parameters off `REFERRAL_URL`. Match the [Cupid](AI.md) provider label to the server.
- [Checkout](MONETIZATION.md) requires a native target, accounts, published policy links and the matching public RevenueCat SDK key. [Partner push](NOTIFICATIONS.md) requires a native target, accounts and public Firebase settings for that platform and sender. Custom iOS widget summaries require `IOS_WIDGET=true` on iOS.

## Signing checks

**Android** uses the upload configuration in [Gradle](android/app/build.gradle.kts). Configure the ignored `android/key.properties` as in [deployment](DEPLOYMENT.md), using plain properties and an absolute path to a nonempty keystore outside the repository. Verify the actual certificate, upload key registration and installation separately.

**iOS** requires the same Apple team for Runner and CoupleWidget even with generic widget summaries. Set `DEVELOPMENT_TEAM` in both Release target settings in Xcode or as a literal ten-character team ID in the ignored `ios/Flutter/WidgetSigning.local.xcconfig` included by both targets. Follow [widget setup](NOTIFICATIONS.md) for both entitlement files. With push enabled, activate `Runner/Runner.entitlements` with the APNs capability. Verify the signed archive, final App Group, push environment, provisioning and installation on hardware. The checker reads the project's standard file layout and literal build settings. Custom inheritance or different paths need corresponding checker changes.

## What to review

| Scope | Evidence to collect |
| --- | --- |
| Every candidate | Clean install, upgrade and offline recovery. Test low storage and interrupted writes. Verify screen readers, large text, translations and fallback. Obtain independent [storage and guest exchange review](SECURITY.md). Check launch markets, brand clearance, policies, contact and reporting. |
| Native | Verify identifier reservations, signing, physical installation, age rating, artwork, listing and store disclosures. Test denied permissions, media interruptions, background locking, biometrics, reminders and widget privacy. |
| Accounts | Test two devices plus an unrelated account against isolated [staging data](DATABASE.md). Verify confirmation, recovery, pairing, hidden answers, blocking, export, deletion and access revocation. Review [staff MFA and roles](ADMIN.md), retention, quotas, monitoring and incident response. |
| Optional services | Test each enabled OAuth callback and referral destination. Verify model consent, limits and failure handling, push opt-in, delivery and revocation, and widget updates and reset. |
| Checkout | Verify product IDs, prices and terms. Exercise both store sandboxes, restores, expiration, refunds, webhook replay, partner access and separation. Confirm production isolation and support procedures. |
