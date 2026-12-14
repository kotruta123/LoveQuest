# Verification

Use the pinned Flutter SDK in [SETUP.md](SETUP.md). Run from the repository root. The JavaScript worker suites use Node.js 22 or later with simulated network services.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --concurrency=1
flutter build web --release --no-web-resources-cdn
node --test test/revenuecat_webhook.test.mjs supabase/tests/cupid_edge.test.mjs supabase/functions/partner-push/worker.test.mjs
```

Flutter tests cover guest storage, handoff and reveal, layouts, games, dates, progress, media, privacy and selected online flows. Mock responses cannot establish live provider behavior.

## Disposable database

Use an unprivileged **non-root** account on Linux or macOS with Node.js, npm, writable `/tmp` and PostgreSQL 17 server binaries `initdb` and `pg_ctl` on `PATH`. From the repository root run the following in a subshell.

```sh
(
  set -e
  cd tool/db-check
  npm ci --ignore-scripts
  npm test
)
```

The [runner](tool/db-check/verify.mjs) initializes a temporary cluster on a private Unix socket, installs an Auth fixture, applies all migrations and runs the SQL suites. It races simultaneous joins, answers and disconnects, then stops and removes its cluster. No database URL or hosted credentials are needed. Avoid the midnight UTC question change. See [DATABASE.md](DATABASE.md) for individual SQL checks.

## Two-phone web regression

After building web with the default guest settings, use Python 3.11+ with Playwright and its Chromium browser in a test environment. The script uses the system clipboard for synthetic game codes. Save any clipboard contents you need beforehand. To use an installed Chromium executable, set `CHROME_EXECUTABLE` to its full path.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install playwright
.venv/bin/python -m playwright install chromium
.venv/bin/python tool/check_guest_web.py
```

The [browser check](tool/check_guest_web.py) creates a temporary loopback server and two isolated profiles. It exchanges all three chat codes, reloads the first player offline, verifies both reveals and checks that clearing one round leaves the other player's result intact.

## Hands-on checks

- Serve the [web release](DEPLOYMENT.md). Check a narrow phone and desktop, complete a daily reveal, save it and reload. Verify one award and one memory. Test offline guest reload after the worker activates. Use a fresh browser profile between builds.
- Test on Android and iOS devices. Check denied permissions, QR scanning, photos, microphone, playback, PIN and biometrics, backup restoration, reminders, widget updates, offline recovery, text scaling and screen readers. The manual mobile workflow checks compilation only.
- Use [two staging accounts](AUTH.md) to test pairing, hidden answers, [remote play](DISTANCE.md), account switching, export, blocking and deletion. Check [staff roles and MFA](ADMIN.md), provider callbacks, notification delivery, AI consent and budget limits, and store sandbox purchases, restores and refunds before enabling each service.

## 0.2 verification record

- [Android and iOS build run](https://github.com/kotruta123/LoveQuest/actions/runs/49241629541) passed on [4cea935](https://github.com/kotruta123/LoveQuest/commit/4cea935). The APK is for debugging and the iOS job compiles for a simulator. The workflow retains the Android archive for seven days. The later web cache changes, text separators and bundled emoji fallback are outside that build.
- The extracted Android test APK has SHA-256 `2eb75a767bd1c53b6132713d3dddb9aa79424ee61af6e9fa8aaf73a5304ebd3b`. New debug builds can have different signatures and hashes.
- The local run after the font changes passed static analysis, 69 Flutter tests and 11 Node.js worker tests. A fresh PostgreSQL 17 instance ran the eight migrations, seven SQL suites and three concurrency checks against a local Auth fixture.
- The release web check passed with separate Chromium profiles. A new round survived offline reload on the first device, both players revealed their answers, and clearing one device left the other result intact.
- To reproduce the upgrade check, serve the web build of [b967005](https://github.com/kotruta123/LoveQuest/commit/b967005) at a fresh local origin. Answer the first daily question, reveal and save it to the scrapbook. Replace the hosted files with the current build on that same origin. Reload online and allow the worker to update. Open **See answers** and **Us**. Both answers, the saved memory and 25 XP survived this test. Avoid clearing site data when updating.

Physical devices, hosted credentials, real providers and store signing require separate checks. See the [release checklist](TASKS.md).
