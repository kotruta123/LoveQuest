# HugShuffle

Daily games and adventures for two adults. Pick two nicknames or start as guests, pass a phone back and forth, reveal your answers together and save favorite moments. The core game runs locally without credentials, paid APIs or a subscription.

![HugShuffle mascots](assets/pair.png)

## Run

Use Flutter 3.35.7 with Dart 3.9.2 and Chrome, or an attached Android or iOS device.

```sh
flutter pub get
flutter run -d chrome
```

For other targets, use `flutter devices` and `flutter run -d DEVICE_ID`. See [setup](SETUP.md), [testing](TESTING.md) and [deployment](DEPLOYMENT.md).

## Explore

- **Home** rotates the daily question and challenge. The first reveal earns 10 XP. Save it in the scrapbook for 15 more.
- **Play** offers 20 pass-and-play games including a collaborative drawing game, secret voting, an escape puzzle and a shared story.
- **Adventures** offers 100 date ideas with filters, mutual voting, planning, calendar, goals and 100 challenges.
- **Memories** saves photos, letters and capsules locally. Preview aggregate recap cards before sharing.
- **Us** has profile settings, anniversaries, 210 conversation prompts, check-ins, 50 achievements, a customizable pet and Cupid's offline writing suggestions.

The optional **Connect online** area supports email accounts, partner codes and a separate daily question through Supabase. See [auth setup](AUTH.md) and [database](DATABASE.md). Other screens remain local. Cupid uses curated prompts and templates. The app has no checkout, tracking or cloud AI calls.

## Before using real data

Anyone with access to the same device or browser profile can read both players’ local data. Exports also include sealed capsules. Use a single tab. Clearing site or app storage can erase progress. Review [privacy and security](SECURITY.md).

This is a development build. Read [roadmap](ROADMAP.md), [tasks](TASKS.md), [architecture](ARCHITECTURE.md), [design](DESIGN_SYSTEM.md), [costs](COSTS.md), [monetization](MONETIZATION.md) and [changes](CHANGELOG.md) for implementation boundaries. The Nunito typeface is bundled under the [SIL Open Font License](assets/OFL.txt). Roboto is included for offline browser fallback under its [Apache license](assets/Roboto_LICENSE.txt).
