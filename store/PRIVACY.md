# HugShuffle privacy notice

**Draft for operator review.** Complete the operator identity, contact, region, legal basis, effective date, retention schedules, provider locations and rights process before publication. Remove sections for disabled services and verify behavior against the signed build.

## What stays on your device

HugShuffle is a game for two adults. You can play as guests without creating an account. This device saves the nicknames and optional profile details you enter, your preferences, questions and answers, activity history, check-ins, game lineups, rewards, plans, cards, letters and scrapbook. Your photos and recordings are optional. We use this information to show your shared history, personalize suggestions and remember progress.

Only use a device you trust. Both players can read the shared diary. A folded card, a hidden turn or a time capsule changes what the app displays. Anyone with access to the underlying device storage or a plain export can read that content. A PIN and supported biometric unlock protect the screen. The operating system checks your biometrics. The app does not receive your fingerprint or face template.

Each private journal uses its own passphrase. The optional encrypted backup contains the shared diary, including notes, photos and answers. It excludes journals, app lock settings and active chat exchanges. We cannot recover a lost passphrase. Plain exports and shared files may include personal information. Check the contents and destination first.

## Playing apart

**Play for two** can run on one screen or in a temporary online room. The online option sends random room and seat identifiers, a game seed, board state, turns, timestamps, reactions, rematch decisions and an optional proposed date and response to a Cloudflare Worker and D1 database. The operator can read game state and metadata including times, reactions, message lengths and enabled activity signals. Hosting may process IP addresses and request details. The app encrypts chat content, room pins and shared positions on your device with a key derived from your invitation. Up to 40 messages, 20 pins and one latest position per person are kept in the room. Another person can copy what they see. Keep invitations private. The first person with the code can join within 15 minutes.

**Room settings** lets each person choose whether to share online status, typing and read receipts. Each starts off. Sharing a location is separate and also starts off. It requires permission, updates while the room is in the foreground and lasts up to 15 minutes. Tap **Stop sharing** to end it early. A partner can tell that sharing ended. Coordinates are rounded to three decimal places and can still identify a building. After 45 seconds without an update the service stops returning the position. An encrypted copy can remain in storage until an update or deletion.

**Our map** saves places in the shared local diary, including backups. A room map shares pins in that room. Choosing to load street details sends requests for the viewed area and your network address to OpenFreeMap. The bundled world map and city search do not require location permission. **Shame map** is a separate personal exercise. Closing it clears what you entered. The app does not store the reflection or send it to another person.

**Website profile** uses the host’s authentication service. Saving a profile stores your site user identifier, selected sticker and language. Deleting this profile does not delete a separate paired account, the host account or your local diary.

**End for both** deletes the room from the active database. Closing the tab loses your seat without deleting the record. Access ends after one hour without changes or two hours after creation, whichever comes first. Expired rows are removed in batches as new rooms are created and can remain stored without new sessions. Provider backups can last longer. Calendar exports and messages containing the code are separate copies. See the [room guide](../LIVE.md).

**Pocket dates** on one phone do not record your conversation. The optional private selection lists are held temporarily on the screen in memory. A code copied to another app identifies a public activity. Other people with access to your clipboard or messages may see the topic. The code does not connect accounts.

In paired mode the service stores a room identifier, couple, host seat, public card, step, a readiness flag for one seat and expiration. Both people can see the shared activity and progress. Readiness is needed to advance, and each person can withdraw their own pending readiness. Ending the room clears it for both. Leaving the screen alone does not clear it. After 24 hours without a change the room becomes unavailable. Confirm the scheduled removal and backup retention periods before publishing this notice.

**Play by chat** uses codes you send through another app. The invitation discloses the question. Reply and reveal contents use keys generated by your devices. A code cannot confirm who sent it. Pending rounds store temporary keys. Answers remain readable locally until you clear the round. A copy may remain in your chat or clipboard. Your messaging service applies its own policies.

**Paired accounts**, when available, use Supabase for account access and shared play. You can sign in by email or through the providers shown in your app. The service processes your account ID, email, chosen name, pairing and online submissions. Your partner sees your shared answers after both people submit. Shared play also includes games, scores, notes, plans and images you choose to send. Server operators can access online records. The online account does not automatically upload the local diary.

## Optional features

- Camera access lets you scan invitations. Photo, microphone and media permissions support chosen attachments. Recording files can contain metadata. Get permission from the people involved before saving or sending anything.
- Local reminders use your device time zone. The system may display alerts and widget summaries even when the app is locked. If you enable partner push, the service records device tokens, preferences, time zone and quiet hours. Firebase delivers generic notifications.
- Cupid can use offline templates. A configured cloud request sends a preset topic and tone after confirmation. The service tracks account usage and reserves a request budget. Review the provider named in the app before enabling this feature.
- If you opt into activity counts, the service records the account, day and activity type. It removes records outside the 30-day window on the next event. Withdrawing consent removes your activity. Support staff see the content you send them. Referral codes link participating accounts for reward verification.
- If purchases are enabled, the app store and RevenueCat process purchase and subscription information. A billing identifier, product and transaction records determine access for the buyer and eligible partner. You enter payment information with the store.
- When you download the web app, the host may process the network address and request metadata needed to deliver it. Other recipients and providers may keep their own copies.

## Your choices

Use **Settings** to export or erase local records. Erasure clears both profiles, shared memories, journals and the active chat round on this device. Removing the app or clearing browser storage may also remove local data. Uninstalling cannot cancel a subscription.

For paired play, sign in again and open **Us › Play apart › Online account & privacy**. Export your data before deleting your account. Disconnecting or deleting a paired account removes the shared online games, answers, plans, photos and progress for both players. Blocking also prevents another pairing between those accounts. Aggregate counts, audit events, transaction history, provider backups and external copies may remain. Account deletion leaves the separate local diary intact.

Follow the [support and deletion guide](SUPPORT.md) to request assistance, access, correction or deletion. Your local privacy rights may include additional choices.
