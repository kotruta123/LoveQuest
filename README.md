# HugShuffle

**[Play the public test](https://hugshuffle-play.honeyloach1024.chatgpt.site)** · [How to play together](LIVE.md) · [Research and game design](RESEARCH05.md) · [Languages](LOCALIZATION.md) · [Release checks](TASKS.md)

HugShuffle is a game for two adults. Solve a puzzle, invent a story or make a tiny picture together. Play on one phone or use two devices with different languages. The website, Android and iOS apps share the same Flutter code.

**Try it together.** Choose **Play for two → Berry basket → Online → Create room**. Send the code privately. Your partner has 15 minutes to open **Play for two → Join a room**. Take up to three berries per turn. Whoever takes the last berry wins. Keep the tab open and use **End for both** to delete the room. No account or payment is needed. Please use fictional information during this public test.

<img src="research/duo-ru.png" alt="Russian home screen with a daily question, challenge and Play for two banner" width="740">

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
| Play › Play for two | Play Star lights, Berry basket, Fox trail, Shell hunt, Story dice or Pixel duet on one screen or online. React, play a rematch or agree on your next date. |
| Play | Pick from 24 other local games. Star favorites, filter unplayed games and choose a two-to-five-game lineup that resumes between games. |
| Play › Pocket dates | Try six guided games with 48 cards. Pick by time and mood, let each person choose privately or open the same card on a call. |
| Play › Couples arcade | Match hidden cards in Pocket Pairs, remember a pattern, give clues in Secret Signals or connect four pieces in Four in Bloom. |
| Us › Love notes | Choose a paper and stamp, write a note, fold and pass the phone. React or send a folded reply. Save a copy by agreement. |
| Adventures | Filter 100 dates by budget and other preferences, match private picks, plan a date or choose from 100 challenges. |
| Memories | Save photos, audio, video, letters and time capsules. Export a PDF or preview a share card. |
| Us | Set an anniversary, choose avatars, explore 210 prompts, check in, collect 50 achievements, care for a pet or open Cupid. |
| Us → Play apart | Try **Play by chat** with two devices. Share an invitation, reply and final reveal through the same trusted conversation. [How it works](DISTANCE.md) |

## Online play

The public test provides [two-player guest rooms](LIVE.md) with turn updates, reactions, rematches, date invitations and calendar export. Open the translation icon to set a language on each device. Room access ends after an hour without changes or two hours from creation. Avoid sensitive data. The operator can read room state. A static web server alone supports local play. For online rooms follow the [deployment guide](DEPLOYMENT.md).

## Optional services

- [Supabase accounts](AUTH.md) and [database](DATABASE.md) enable pairing, daily answers, online XP, [paired Pocket dates, turn-based games and postcards](DISTANCE.md). Guest history stays separate.
- [Reminders](NOTIFICATIONS.md) cover local alerts, calendar files, home screen widgets and optional Firebase partner notifications.
- [Plus and packs](MONETIZATION.md) previews seven packs. Planned US pricing is $5.99 monthly or $39.99 yearly per connected couple. One-time pack purchases include downloadable text editions. Checkout requires native store configuration, RevenueCat and server validation.
- [Cupid](AI.md) includes offline suggestions. Optional model integrations and the [staff dashboard](ADMIN.md) have separate setup and privacy requirements.

## Development status

Version 0.5 is a public test build. See [test results](TESTING.md), [release checks](RELEASE.md), [store materials](store/LISTING.md) and the [local privacy review](PRIVACY_REVIEW.md). The public test leaves paired accounts, paid checkout, external AI and partner push disabled. Play for two and all 48 Pocket dates cards support English, Spanish, Portuguese, French, German, Italian, Russian and Romanian. Some older content still appears in English. Widgets, biometric unlock, notifications and sharing depend on platform support. HugShuffle is a working name pending brand and store checks.

Shared guest records are readable from device storage. Use one tab per device, obtain both players’ consent before sharing and back up important moments. See [privacy and security](SECURITY.md) before adding personal data.

[Release status](TASKS.md) · [Interactive checklist](tool/release_review.html) · [Roadmap](ROADMAP.md) · [Changes](CHANGELOG.md) · [Architecture](ARCHITECTURE.md) · [Design](DESIGN_SYSTEM.md) · [Costs](COSTS.md)

Bundled fonts use the [SIL Open Font License for Nunito](assets/OFL.txt), the [SIL Open Font License for the Noto Color Emoji subset](assets/Emoji_LICENSE.txt) and the [Apache license for Roboto](assets/Roboto_LICENSE.txt).
