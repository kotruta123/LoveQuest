# Verification

Use the pinned Flutter SDK in [SETUP.md](SETUP.md). Run from the repository root. The JavaScript worker suites use Node.js 22.13 or later with simulated network services.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --concurrency=1
flutter build web --release --no-web-resources-cdn
node --test test/*.test.mjs supabase/tests/*.test.mjs supabase/functions/*/*.test.mjs
```

Flutter tests cover guest storage, handoff and reveal, layouts, games, dates, progress, media, privacy and selected online flows. Mock responses cannot establish live provider behavior.

## Run on GitHub

Select **Actions › Guest release checks › Run workflow** to repeat the [guest verification workflow](.github/workflows/verify.yml). It checks formatting, static analysis, Flutter tests, release configuration, worker fixtures, database isolation, browser handoffs and game-night resume. It runs a temporary cluster using the PostgreSQL installation included with Ubuntu 24.04 and saves the guest web build and a review kit with synthetic browser screenshots for seven days. Use [Mobile builds](DEPLOYMENT.md) separately for native launch checks. These manual workflows do not require app credentials. Check runner quotas for your repository.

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

Run `python tool/check_messages_web.py` and `python tool/check_spaces_web.py` against the release build to check temporary messages, privacy and maps. The latter defaults to local data. Add `--accounts` on an account-enabled build to check the registration and recovery forms without submitting anything. Add `--street` to request real map tiles for the synthetic test city. Use `--screenshots NEW_FOLDER` to capture synthetic screens.

The [Play for two test](tool/check_duo_web.py) starts the real game Worker against a disposable local SQL database. It plays Berry basket in Russian and Romanian, checks reactions and ends the game for both profiles. The separate `node --test test/live_room.test.mjs` suite exercises session, move and expiry rules. See the [room guide](LIVE.md) for hosted behavior.

After building web with the default guest settings, use Python 3.11+ with Playwright and its Chromium browser in a test environment. The script uses the system clipboard for synthetic game codes. Save any clipboard contents you need beforehand. To use an installed Chromium executable, set `CHROME_EXECUTABLE` to its full path.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r tool/review-requirements.txt
.venv/bin/python -m playwright install chromium
.venv/bin/python tool/check_guest_web.py
.venv/bin/python tool/check_play_web.py
.venv/bin/python tool/check_pocket_web.py
.venv/bin/python tool/check_duo_web.py
.venv/bin/python tool/check_release_review.py
```

The [browser check](tool/check_guest_web.py) creates a temporary loopback server and two isolated profiles. It exchanges all three chat codes, reloads the first player offline, verifies both reveals and checks that clearing one round leaves the other player's result intact.

The [game check](tool/check_play_web.py) plays a complete game of Four in Bloom, creates a lineup, opens the Love Notes composer and checks the saved lineup after reload. To capture seven screenshots for each of three phone layouts, specify a new folder. For a Chromium installation at `/usr/bin/chromium` run

```sh
CHROME_EXECUTABLE=/usr/bin/chromium .venv/bin/python tool/check_play_web.py --screenshots ../review-screens
```

The [offline review test](tool/check_release_review.py) uses the release checker and temporary synthetic configurations. It checks the guest platform lists, all 22 review areas, invalid inputs and an exported file at a 320-pixel width. The command-line checker must reject a partial draft and accept the completed fixture. These fixtures do not represent real approvals.

The [Pocket dates browser test](tool/check_pocket_web.py) uses two independent profiles. It puts both offline after loading, checks that the handoff conceals picks, exchanges the public card code, and verifies that one person can advance or leave independently. Pass `--screenshots NEW_DIRECTORY` to save six review images.

## Rebuild the offline review kit

Use the virtual environment above from the repository root, after building web. All three output directories must be new. Only use synthetic test captures.

```sh
.venv/bin/python tool/check_play_web.py --screenshots ../screens-main
.venv/bin/python tool/check_pocket_web.py --screenshots ../screens-dates
.venv/bin/python tool/build_review.py ../screens-main ../screens-dates ../review-kit
```

Open `index.html` for the gallery, `communication.html` for chat and maps research, `games.html` for the earlier games research, `rooms.html` for online play, `research.html` for the earlier sources and pricing calculator, or `tool/release_review.html` to work with review files. Documentation is taken from the current commit. Optional `--android SCREEN.png` and `--ios SCREEN.png` include native guest screenshots. Keep personal test results and store signing inputs outside the kit. For the hosted version, download and extract the manual run's `HugShuffle-review` artifact. The separate `HugShuffle-web` artifact contains the deployable web root.

### Printable Pocket dates

The kit includes the checked-in [PDF](print/Pocket-dates.pdf). To regenerate it from the app, install `reportlab==4.4.9` in the virtual environment and run `.venv/bin/python tool/print_dates.py`. The [generator](tool/print_dates.py) reads the ordered activities and prompts in [the PD1 deck](lib/pocket_deck.dart). Review the shorter printed directions whenever a game changes. Keep published codes stable. Print a single sheet at a time on A4, or use fit to page on US Letter.

## Upgrading an existing guest diary

Keep an extracted, trusted web release of [0.4.0](https://github.com/kotruta123/LoveQuest/commit/f91981a), [0.3.0](https://github.com/kotruta123/LoveQuest/commit/8bb2ddd) or [0.2.0](https://github.com/kotruta123/LoveQuest/commit/df699fb) in a separate directory, such as `../web-02`. The current checkout needs a built 0.5.0 guest web release. To run the [upgrade check](tool/check_upgrade_web.py) use

```sh
.venv/bin/python tool/check_upgrade_web.py ../web-02
```

The script starts a temporary loopback server, creates a diary using synthetic answers, checks that the first answer is hidden on handoff and saves the revealed pair. It switches the same origin to 0.5, waits until the new Flutter service worker controls the tab and checks both answers, scrapbook state, XP and new navigation. Run outside the local midnight rollover. A fresh browser profile keeps this test separate from real data.

## Hands-on checks

- Serve the [web release](DEPLOYMENT.md). Check a narrow phone and desktop, complete a daily reveal, save it and reload. Verify one award and one memory. Test offline guest reload after the worker activates. Use a fresh browser profile between builds.
- Test on Android and iOS devices. Check denied permissions, QR scanning, photos, microphone, playback, PIN and biometrics, backup restoration, reminders, widget updates, offline recovery, text scaling and screen readers. The mobile workflow builds the guest binaries, launches them on virtual devices and records the first screen. It cannot verify physical-device behavior.
- Use [two staging accounts](AUTH.md) to test pairing, hidden answers, [remote play](DISTANCE.md), account switching, export, blocking and deletion. Check [staff roles and MFA](ADMIN.md), provider callbacks, notification delivery, AI consent and budget limits, and store sandbox purchases, restores and refunds before enabling each service.

## 0.6 verification record

- The release build uses Flutter 3.35.7. Static analysis passed. All 114 Flutter tests and 28 Node tests passed. All nine database migrations, SQL checks and concurrency cases passed against disposable PostgreSQL. Static guest configuration passed for web, Android and iOS.
- The 320-pixel test rendered each game and the map in eight locales. A separate browser exercise joined a Russian player to a Romanian one and checked a turn, a reaction and revocation. Three mobile widths passed the arcade, game night and mailbox checks. Pocket dates passed private matching and offline checks. A Chromium service-worker upgrade from 0.5 kept the two test answers, saved memory and 25 XP.
- [Chat check](tool/check_messages_web.py) verified synthetic text including Cyrillic, a sticker, a localized reply, no activity or location events before opt-in, visible presence, a simulated position and stopping updates. [Map and reflection check](tool/check_spaces_web.py) exercised clearing a typed reflection when leaving, offline Bucharest search and saved pin, consent before tile requests and the optional registration and recovery screens. Street tiles returned HTTP 200 and the Bucharest layer rendered.
- [Public test](https://hugshuffle-play.honeyloach1024.chatgpt.site) deployment 3 served version 0.6.0+6. The downloaded JavaScript matched the local build byte for byte. Two synthetic seats finished all ten games including alternating starts, tested date acceptance, reactions, dummy message and pin payloads, position removal and room closure. These API checks used no personal information.
- The [mobile run](https://github.com/kotruta123/LoveQuest/actions/runs/50549265352) built and launched both platforms and produced the Android debug APK. The iPhone simulator displayed Home. The first Android screenshot showed the launcher’s Quickstep dialog over the running app. The [first focus check](https://github.com/kotruta123/LoveQuest/actions/runs/50602770127) expected a shorthand activity name and rejected Android’s fully qualified name. The [corrected check](https://github.com/kotruta123/LoveQuest/actions/runs/50603625182) installed the **original** APK on a clean Android 35 emulator, confirmed focus and captured an unobstructed Home screen. The APK SHA-256 matched the extracted [debug artifact](https://github.com/kotruta123/LoveQuest/actions/runs/50549265352/artifacts/17335070563) at `c698df5fb4c6c1fb347eb175dca0fee7ca672e270784d0e9cb870b3d965f7cbd`. GitHub retains this artifact for seven days.
- The catalog check verified seven nonempty translations per key across 957 entries and matched interpolation placeholders. This checks structure. A fluent reader still needs to review the wording. All four bundled WAV cues matched the source audio and contained distinct, non-silent samples.
- The Frankfurt test project reported healthy. Row-level security was enabled on 30 of 30 private tables. The anonymous and authenticated API roles had no direct schema access. Email confirmation was required and direct Google OAuth was disabled. See [account limitations](AUTH.md). Real email delivery, Google callbacks, physical GPS accuracy, device audio, background push and store purchases remain unverified.

<img src="research/android-06.png" alt="HugShuffle 0.6 focused on the Android 35 emulator" width="310"> <img src="research/ios-06.png" alt="HugShuffle 0.6 on the iPhone simulator" width="310">

## 0.5 verification record

- The [guest workflow](https://github.com/kotruta123/LoveQuest/actions/runs/50543522182) passed on [57c4884](https://github.com/kotruta123/LoveQuest/commit/57c4884). Checks included formatting, Flutter analysis, 112 Flutter tests, 24 Node.js tests, disposable PostgreSQL checks, release configuration, the web build, three mobile browser layouts and a two-profile session in Russian and Romanian.
- In a separate Chromium upgrade from 0.4 to 0.5, both answers, the saved memory and 25 XP survived the service worker update. This verifies the synthetic diary used in the check.
- The [public test](https://hugshuffle-play.honeyloach1024.chatgpt.site) served version 0.5.0+5. Its compiled JavaScript and berry illustration matched the local build. Two synthetic seats on the hosted API completed six games in sequence with mutual rematches and matching final boards. A second check covered a reaction, a date proposal and acceptance. Both rooms were closed. These were API checks. The two-language browser test used a local service fixture.
- The [Android job](https://github.com/kotruta123/LoveQuest/actions/runs/50543475639/job/155956340194) built and launched the guest app on an Android 35 Pixel 6 emulator. The [debug download](https://github.com/kotruta123/LoveQuest/actions/runs/50543475639/artifacts/17332311901) requires GitHub sign-in and expires after seven days. The archive matched the workflow digest. The extracted APK reports `app.hugshuffle.couples`, version 0.5.0 and SHA-256 `be5e12ad77448dc601bc74259371f5f4659176b39f05c14594346ee4d76117f6`. Debug signing can differ between builds. Back up your shared records before an upgrade. Uninstalling removes local data including journals and chat rounds excluded from backups.
- The [iOS job](https://github.com/kotruta123/LoveQuest/actions/runs/50543475639/job/155956339982) built and launched the app on an iPhone simulator on macOS 15. Both mobile jobs used [bae7868](https://github.com/kotruta123/LoveQuest/commit/bae7868). The app sources match the web test. Both screenshot downloads matched their workflow checksums. Both showed the language button, illustrated question, game banner and daily challenge. These checks cover first launch on virtual devices. Physical-device checks and signed distribution remain open.

<img src="research/android-05.png" alt="Android emulator home screen" width="310"> <img src="research/ios-05.png" alt="iPhone simulator home screen" width="310">

## 0.4 verification record

- [Android build and launch](https://github.com/kotruta123/LoveQuest/actions/runs/50488011948/job/155784253861) passed on the API 35 Pixel 6 emulator. The debug APK reports 0.4.0 with package `app.hugshuffle.couples`. Extracted APK SHA-256 is `a3dc34688f5f896a848675e503d03887901496aa25dab79f061b77964bf0ac50`. A new development signature may prevent updating a previous install. Back up shared records first. Removing an install also removes journals and chat rounds excluded from backups.
- The [iOS job](https://github.com/kotruta123/LoveQuest/actions/runs/50488847421/job/155786823777) built and launched [65dade0](https://github.com/kotruta123/LoveQuest/commit/65dade0) on an iPhone simulator on macOS 15. The mobile and Flutter app sources matched the Android build. Both captures showed the guest home screen. The iOS capture archive matched the workflow checksum. This test does not produce a signed iPhone installation.
- The [guest workflow](https://github.com/kotruta123/LoveQuest/actions/runs/50488014697) passed on [6d07681](https://github.com/kotruta123/LoveQuest/commit/6d07681), including 20 Node.js tests, guest configuration checks on Android, iOS and web, a fresh temporary database, Flutter analysis and tests, offline chat and the three browser layouts. The dedicated Pocket dates browser test and two upgrade checks ran separately in the development workspace.
- The expanded [GitHub checks](https://github.com/kotruta123/LoveQuest/actions/runs/50489738267) passed both jobs on [0bad1cb](https://github.com/kotruta123/LoveQuest/commit/0bad1cb). These included the two offline Pocket dates players, the checklist round trip, 27 review captures, the report and the web release. The browser check now confirms the chat text after leaving the editor before attempting the final reveal. The web and review ZIPs both matched their artifact digests. The printable cards were added to the kit afterwards and verified locally.
- Formatting and analysis passed. The Flutter suite includes 98 tests with all 48 card identifiers, duplicate-free draws from a fresh deck, private handoff and no-match behavior, compact and enlarged layouts, a mock paired invitation and role-specific controls.
- All nine migrations and eight SQL suites ran on PostgreSQL 17. Concurrency tests covered simultaneous joins, answer submission, competing Pocket date invitations, four mutual readiness advances and disconnects. Only one invitation succeeded and each pair of Ready actions advanced exactly once.
- Two Chromium profiles followed the same public card offline. The original sealed chat exchange, arcade, game night and mailbox checks also passed. Both 0.2.0 and 0.3.0 guest web upgrades retained answers, the saved memory and 25 XP on 0.4.0.
- Local PDF verification matched all 48 printed codes, activities, durations and prompts against the Dart deck, checked text bounds and rendered all eight pages for visual review.
- Paired play needs staging verification with real accounts, connectivity changes, scheduled purge and revocation tests. No production credentials or live payments were used.

## 0.3 verification record

- The [GitHub guest verification run](https://github.com/kotruta123/LoveQuest/actions/runs/49378885929) passed the services and play jobs on [4c92148](https://github.com/kotruta123/LoveQuest/commit/4c92148). The browser runner waits for Flutter to focus an editable field and confirms the entire code is present before submitting. A previous check tried to paste before the last field was ready. The rerun completed both reveals, checked the offline reload and captured 21 browser screenshots.
- The [Android job](https://github.com/kotruta123/LoveQuest/actions/runs/49301032282/job/151693085575) built the debug APK from [f85a070](https://github.com/kotruta123/LoveQuest/commit/f85a070), installed it on an API 35 Pixel 6 emulator and confirmed foreground launch. Its extracted APK has SHA-256 `1fcba8b86197811b95d41873907ea508b10ae99b4746b85d1ed684c081bbd580`. Debug signing keys can vary across builds. Back up shared data before replacing a test install. Uninstalling can remove journals and active guest rounds that backups exclude.
- The original macOS runner was unavailable. A separate [iOS job](https://github.com/kotruta123/LoveQuest/actions/runs/49301601685/job/151695077814) built and launched the same app code from [12b3664](https://github.com/kotruta123/LoveQuest/commit/12b3664) on an iPhone simulator using a macOS 15 Intel runner. The Android and iOS captures both show the guest home screen. The workflows retain the captures and Android package for seven days.
- The offline review form passed a draft and final file round trip using disposable settings. This check covers the editor and the release checker only.
- The local run passed formatting, static analysis, 93 Flutter tests, 20 Node.js tests and guest configuration checks for Android, iOS and web. On PostgreSQL 17 all eight migrations, seven SQL suites and three concurrency checks passed with test users.
- Chromium passed the two-profile chat test, including offline reload and independent clearing. The 0.2 to 0.3 upgrade retained both answers, the saved memory and 25 XP. Game, mailbox and resume checks covered 390 × 844, 360 × 800 and 440 × 956 viewports.
- Store products, hosted accounts, messaging and model providers used test substitutes. The results do not establish signed installation, provider acceptance or policy approval.

## 0.2 verification record

- [Android and iOS build run](https://github.com/kotruta123/LoveQuest/actions/runs/49241629541) passed on [4cea935](https://github.com/kotruta123/LoveQuest/commit/4cea935). The APK is for debugging and the iOS job compiles for a simulator. The workflow retains the Android archive for seven days. The later web cache changes, text separators and bundled emoji fallback are outside that build.
- The extracted Android test APK has SHA-256 `2eb75a767bd1c53b6132713d3dddb9aa79424ee61af6e9fa8aaf73a5304ebd3b`. New debug builds can have different signatures and hashes.
- The local run after the font changes passed static analysis, 69 Flutter tests and 11 Node.js worker tests. A fresh PostgreSQL 17 instance ran the eight migrations, seven SQL suites and three concurrency checks against a local Auth fixture.
- The release web check passed with separate Chromium profiles. A new round survived offline reload on the first device, both players revealed their answers, and clearing one device left the other result intact.
- To reproduce the upgrade check, serve the web build of [b967005](https://github.com/kotruta123/LoveQuest/commit/b967005) at a fresh local origin. Answer the first daily question, reveal and save it to the scrapbook. Replace the hosted files with the current build on that same origin. Reload online and allow the worker to update. Open **See answers** and **Us**. Both answers, the saved memory and 25 XP survived this test. Avoid clearing site data when updating.

Physical devices, hosted credentials, real providers and store signing require separate checks. See the [release checklist](TASKS.md).
