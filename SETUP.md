# Set up locally

Use Flutter 3.35.7 with its bundled Dart SDK. Add Flutter's `bin` directory to `PATH` and run these commands from the repository root. Guest play needs no credentials.

```sh
flutter doctor -v
flutter pub get --enforce-lockfile
flutter devices
```

| Target | Requirements | Run |
| --- | --- | --- |
| Web | Chrome or Chromium. Set `CHROME_EXECUTABLE` if needed. | `flutter run -d chrome --web-port=3000` |
| Android | JDK 17, Android SDK, accepted SDK licenses and an emulator or device on API 24 or newer | `flutter run -d DEVICE_ID` |
| iOS | macOS, Xcode, CocoaPods and an iOS 15.5 or newer simulator or provisioned device | `flutter run -d DEVICE_ID` |

Replace `DEVICE_ID` with the identifier printed by Flutter. Open `ios/Runner.xcworkspace` to configure the signing team and widget target.

Use one tab per guest diary and keep the same web origin to revisit saved data. **Settings → Security & backup** saves and restores encrypted shared backups. The readable JSON export is separate. Erasing local data also removes journals. See [security](SECURITY.md).

For online play follow [AUTH.md](AUTH.md) and [DATABASE.md](DATABASE.md). Copy [.env.example](.env.example) to `.env` and add `--dart-define-from-file=.env` to the run or build command. Flutter embeds these public settings at compile time. Keep secrets out of this file. Node and PostgreSQL are needed only for the corresponding [backend tests](TESTING.md).
