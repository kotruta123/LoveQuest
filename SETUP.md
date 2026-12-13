# Set up locally

Install Flutter 3.35.7 from the Flutter archive, include its bin directory on PATH, and run `flutter doctor -v`. Use the committed lock file with `flutter pub get`. No accounts are required for guest play.

- **Web** needs Chrome. Set CHROME_EXECUTABLE to your Chromium executable if necessary. Run `flutter run -d chrome`.
- **Android** needs Android Studio, its SDK and a supported JDK. Review SDK licenses and create an emulator or connect a developer device. Use `flutter devices` and `flutter run -d DEVICE_ID`.
- **iOS** needs macOS, Xcode, platform dependencies, CocoaPods and a simulator or configured signing team. Open ios/Runner.xcworkspace for Xcode configuration.

For optional remote play follow [AUTH.md](AUTH.md). The .env.example lists compile-time settings. The client does not automatically load .env files. Never put secrets in the app bundle. Use two isolated browser profiles when testing online accounts.

Use Settings to export or erase the on-device guest profiles. There is no automatic restore or import. Online deletion is separate.
