# Build and release

Complete [setup](SETUP.md) and [verification](TESTING.md) before distribution. Commands below use guest defaults. To include a configured service, supply its public build settings as described in [AUTH.md](AUTH.md).

## Installable web app

```sh
flutter build web --release --no-web-resources-cdn
python3 -m http.server 3000 --bind 127.0.0.1 --directory build/web
```

Visit `http://127.0.0.1:3000/` for a local check. Deploy only the full `build/web` output to an HTTPS host with JavaScript and WebAssembly MIME types. For a subpath, add `--base-href=/hugshuffle/` using your own path and match the public URL and OAuth allowlist. Check the first online load, subsequent offline guest reload and service worker updates. Host the [staff dashboard](ADMIN.md) separately.

**Updating a web installation.** Use a content-based ETag or a fresh deployment timestamp when publishing changed files. Revalidate `index.html`, `flutter_bootstrap.js` and `flutter_service_worker.js` on each visit. Unzipping a build from another time zone can make its files look older than the previous release. A host using only modification times can then return HTTP 304 and keep serving the old app. For local testing, extract with `python3 -m zipfile -e HugShuffle-web.zip NEW_DIRECTORY` to assign local timestamps. Check an existing profile as well as a fresh one. Clearing site storage can remove the diary.

## Mobile builds

The manual [Mobile builds workflow](.github/workflows/mobile.yml) accepts `android`, `ios` or `both` (default) through **Actions → Mobile builds → Run workflow**. Choose the standard macOS 15 runner, macOS 26 for a newer toolchain or macOS 15 Intel if Arm runners are unavailable. The workflow builds the default guest configuration. Android uploads `HugShuffle-Android-debug` for seven days. The Android job launches the debug APK on an Android 35 emulator. The iOS job builds and launches Runner on an iPhone simulator. The smoke scripts check for a running process and save a guest screenshot. Review both PNGs before treating a build as tested. Neither job publishes to a store. Check runner quotas and [costs](COSTS.md) before dispatch.

- **Android** — Run `flutter build apk --debug` for device testing. The [release configuration](android/app/build.gradle.kts) leaves release builds unsigned unless the ignored file `android/key.properties` exists. For Google Play, configure `storeFile` (absolute path to a private upload keystore outside the repository), `storePassword`, `keyAlias` and `keyPassword` in that local file. Run `flutter build appbundle --release` and verify the signing certificate before distributing it. Keep the keystore and credentials out of Git and build logs.
- **iOS** — Run `flutter build ios --simulator --debug` on macOS. Configure provisioning for Runner and CoupleWidget in Xcode. For widget updates, enable the shared App Group `group.app.hugshuffle.couples` for both targets, verify their entitlements and build with `--dart-define=IOS_WIDGET=true`. Use `flutter build ipa --release` after setting up distribution signing.

Check name and identifier availability before release. If replacing `app.hugshuffle.couples`, update the app and widget IDs, App Group, native and Dart references, OAuth scheme, provider registrations and store configuration together.

## Optional services and release checks

Apply [database migrations](DATABASE.md) in staging before enabling online builds. Configure and test [notifications](NOTIFICATIONS.md), [AI](AI.md) and [billing](MONETIZATION.md) individually. Deploying the app alone leaves those server integrations unconfigured. Confirm physical device permissions, accessibility, privacy disclosures, support and deletion flows, store review requirements and signed artifacts before submission.
