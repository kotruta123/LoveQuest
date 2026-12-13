# Build and release

## Installable web build

```sh
flutter pub get
flutter build web --release --no-web-resources-cdn
python3 -m http.server 3000 --directory build/web
```

Visit http://localhost:3000 in a browser. Use HTTPS for installation on another device. Serve the entire build/web folder with correct JS and WebAssembly types. For a subpath, pass --base-href with leading and trailing slashes. Flutter generates a cache worker for this SDK version. Recheck cache invalidation on updates. First use needs connectivity. Optional remote play needs network access. No public deployment is configured.

## Android and iOS

Check app.hugshuffle.couples availability and select the final application identifier first. On Android, use `flutter build apk --debug` for device checks. The template release configuration uses debug signing. Replace it with separate private release signing outside version control before `flutter build appbundle`. Never upload a debug-signed build.

On macOS configure Xcode, a team, the bundle ID and signing profiles. Use `flutter build ios --simulator` for a simulator or `flutter build ipa` with distribution credentials. Confirm photo permissions, minimum OS, signing, store requirements, support contact and privacy disclosures before submission. No stores, deployments or paid accounts are activated by building.
