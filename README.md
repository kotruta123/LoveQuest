# HugShuffle

A daily question, a small challenge and a game night for two adults. Play on one phone, or exchange sealed answers through a private chat. Guest play runs without accounts, a server or paid APIs.

<img src="assets/pair.png" alt="HugShuffle bunny and bear" width="300">

**New in 0.4** · [Why we built Pocket dates](RESEARCH.md) · [How to play apart](DISTANCE.md) · [Review checklist](TASKS.md) · [Rebuild the offline research and review kit](TESTING.md#rebuild-the-offline-review-kit)

**Try a two-minute date.** In Play → Pocket dates → Enter card code, try `PD1-03` for “A tiny win nobody saw.” One person tells the story. The other invents a headline and asks a follow-up. Then swap. You can also [print the 48 cards](print/Pocket-dates.pdf) and play with the phones put away.

## Start playing

Use Flutter 3.35.7 and Dart 3.9.2. From the project directory run

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome
```

For mobile, run `flutter devices` and then `flutter run -d DEVICE_ID`. See [setup](SETUP.md), [testing](TESTING.md) and [mobile builds](DEPLOYMENT.md).

| Where | Try it |
| --- | --- |
| Home | Shuffle a daily prompt, write your answer, then hand the phone over. Reveal both answers and save the moment. |
| Play | Pick from 24 local games. Star favorites, filter unplayed games and choose a two-to-five-game lineup that resumes between games. |
| Play › Pocket dates | Try six guided games with 48 cards. Pick by time and mood, let each person choose privately or open the same card on a call. |
| Play › Couples arcade | Match hidden cards in Pocket Pairs, remember a pattern, give clues in Secret Signals or connect four pieces in Four in Bloom. |
| Us › Love notes | Choose a paper and stamp, write a note, fold and pass the phone. React or send a folded reply. Save a copy by agreement. |
| Adventures | Filter 100 dates by budget and other preferences, match private picks, plan a date or choose from 100 challenges. |
| Memories | Save photos, audio, video, letters and time capsules. Export a PDF or preview a share card. |
| Us | Set an anniversary, choose avatars, explore 210 prompts, check in, collect 50 achievements, care for a pet or open Cupid. |
| Us → Play apart | Try **Play by chat** with two devices. Share an invitation, reply and final reveal through the same trusted conversation. [How it works](DISTANCE.md) |

## Optional services

- [Supabase accounts](AUTH.md) and [database](DATABASE.md) enable pairing, daily answers, online XP, [paired Pocket dates, turn-based games and postcards](DISTANCE.md). Guest history stays separate.
- [Reminders](NOTIFICATIONS.md) cover local alerts, calendar files, home screen widgets and optional Firebase partner notifications.
- [Plus and packs](MONETIZATION.md) previews seven packs. Planned US pricing is $5.99 monthly or $39.99 yearly per connected couple. One-time pack purchases include downloadable text editions. Checkout requires native store configuration, RevenueCat and server validation.
- [Cupid](AI.md) includes offline suggestions. Optional model integrations and the [staff dashboard](ADMIN.md) have separate setup and privacy requirements.

## Development status

Version 0.4 is a development build. See [test results](TESTING.md), [release checks](RELEASE.md), [store materials](store/LISTING.md) and the [local privacy review](PRIVACY_REVIEW.md). Live services and checkout are off by default. English is the base language. Spanish, Portuguese, French, German and Italian have partial coverage. HugShuffle is a working name pending brand and store checks.

Shared guest records are readable from device storage. Use one tab per device, obtain both players’ consent before sharing and back up important moments. See [privacy and security](SECURITY.md) before adding personal data.

[Release status](TASKS.md) · [Interactive checklist](tool/release_review.html) · [Roadmap](ROADMAP.md) · [Changes](CHANGELOG.md) · [Architecture](ARCHITECTURE.md) · [Design](DESIGN_SYSTEM.md) · [Costs](COSTS.md)

Bundled fonts use the [SIL Open Font License for Nunito](assets/OFL.txt), the [SIL Open Font License for the Noto Color Emoji subset](assets/Emoji_LICENSE.txt) and the [Apache license for Roboto](assets/Roboto_LICENSE.txt).
