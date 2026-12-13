# Verification

From the project root run the following commands with the Flutter version in SETUP.md.

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --concurrency=1
flutter build web --release --no-web-resources-cdn
```

The tests cover catalog size, local close and reopen, hidden answer handoff and reveal, five viewport sizes, navigation, all game sessions, adventures, achievements, scrapbook and Cupid. The online widget test uses mock HTTP responses with the real Supabase client. Run DATABASE.md separately to check SQL privileges, reveal logic and cleanup against isolated PostgreSQL roles.

For browser checks, serve build/web on localhost. Check the desktop and mobile layouts, complete the first question, save it and reload. Verify it appears once. Check offline reload after the service worker is active. Use a fresh origin or clear the service worker between builds. On test devices, exercise picture permissions, export, interrupted sessions, font scaling, screen readers, background recovery, and database failures. Test the actual Supabase service using AUTH.md before relying on remote play.
