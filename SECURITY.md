# Security and privacy

HugShuffle is for adults. Both players should be free to skip activities. Get permission before recording, uploading or sharing another person's content. The app does not provide relationship counseling. These engineering notes need operator and legal review before publication.

## Shared device

- **Shared records.** Hive stores guest profiles, answers, memories, check-ins and progress without additional encryption. The pass-the-device screen and clock-based capsule lock hide content in the interface. Anyone with access to the underlying storage or an export may read it. The optional 6–16 digit PIN and supported biometric unlock guard the interface only.
- **Journals and backups.** Each player's private journal and each encrypted shared backup use a separate encryption context with AES-256-GCM and PBKDF2-HMAC-SHA256, 600,000 iterations and a random 16-byte salt. Choose a unique passphrase of at least 12 characters. There is no passphrase recovery. Lock the journal before passing the device. Restoring a backup up to 32 MiB replaces shared local data and leaves journals and online accounts separate.
- **Media.** The photo album allows roughly 2 MB. Photos are re-encoded. Audio and video share 8 MB. Voice notes and videos are limited to 30 seconds and individual videos to 5 MB. Original video files may contain location or other metadata. Browser quotas and clearing app storage can cause data loss.
- **Sharing and erasure.** Plain JSON exports include both players' shared data, attachments and sealed capsules. Journals stay out of exports and shared backups. Review the destination for every export, clipboard copy, calendar file and share. Widgets and notifications can be visible to others. Erasing local data clears the Hive box, including journals and the app lock. It cannot erase external copies or guarantee removal of storage remnants. Online account deletion is separate.

## Play by chat

Use one trusted, private conversation. The invitation reveals the question and commits to a salted answer. The two devices use ephemeral X25519 key agreement, HKDF-SHA256 and AES-GCM to bind the reply and reveal to this exchange. The codes cannot verify anyone’s identity. Anyone who receives an invitation can reply, and the initiator can withhold the final code. This protocol has not had an independent security review.

The active round is a separate readable device record with answers and temporary keys. It survives app restart. Shared exports and diary backups omit it. **Clear this round** removes it from this app. Chat copies, clipboard history and the other device remain outside the app’s control.

## Online data

The [Play for two guest service](LIVE.md) uses a random invitation, two in-memory seat credentials on the devices and a D1 record. Game state, seat information, activity signals, times, reactions and other metadata are readable by the operator. The [client](lib/room_cipher.dart) uses separate values derived from the invitation for the room locator and the AES-GCM content key. It encrypts chat bodies, room pins and positions before transmission. The invitation, both devices, trusted distribution of the client and the other player remain security boundaries. There is no independent review or authenticated partner identity. The first person with the invitation can claim the open seat. Keep the code private. End the room before leaving the screen. Expiry blocks access immediately. Cleanup occurs in batches during subsequent room creation. Never use a room code as an account credential.

[Supabase](DATABASE.md) receives account details, display names, pairing and activity records, game moves and content submitted online. The server enforces access rules and the daily reveal. Database operators remain trusted and this Supabase content has no end-to-end encryption.

The separate website profile relies on the hosting gateway for identity. Never expose this endpoint through a server that passes an untrusted identity header. The service stores a site user ID, avatar and language. A deletion request removes the site profile only.

Online status, typing, read receipts and location default off. Location updates stop on leaving the foreground. An unavailable network can delay removal. See [room retention](LIVE.md) for data visibility and the distinction between expiry and physical deletion. Local diary pins are ordinary shared records. The private reflection lives in memory and clears on exit, hiding or pausing. Screenshots and third-party keyboards can still expose content.

| Area | Handling and limits |
| --- | --- |
| Pairing | A bearer invitation can expose the inviter's display name. The server stores a digest. See [AUTH.md](AUTH.md) for link handling and expiry. |
| Daily questions | One answer per member per UTC day, up to 1,500 characters. Unrevealed submissions persist until the pairing ends. |
| [Distance](DISTANCE.md) | Per sender, up to 40 retained postcards per couple, 1,200 characters each, ten sends per minute and six photos. The server checks PNG headers, dimensions up to 512 × 512 and size up to 128 KiB. |
| Community | Staff with inbox access can see submitted text. Requests allow 1,400 characters and five submissions per 24 hours. Avoid credentials and unnecessary personal details. [Staff access](ADMIN.md) requires an explicit grant and MFA. |
| Activity counts | With consent, the server records account, UTC day and activity kind. Counts below five distinct participants are suppressed. Rows older than the 30-day window are pruned on that account's next event. Withdrawing consent removes its activity. |
| [Partner alerts](NOTIFICATIONS.md) | Opt-in stores device tokens, time zone and quiet hours. Firebase receives routing data and generic text. Sign-out attempts revocation. Use the account-wide disable control for a lost device. |
| [Cloud Cupid](AI.md) | Each approved request sends a preset topic and tone through the backend. Account usage and budget reservations are recorded. Provider logs and retention require separate review. |
| [Purchases](MONETIZATION.md) | Store and RevenueCat processing uses an opaque billing ID. The server stores transaction and entitlement records. Cancel subscriptions through the store separately. |

Disconnecting deletes the shared online pairing, games, postcards, answers and XP for both partners. Blocking also prevents these accounts from pairing again. Account deletion removes the caller's Supabase account and linked records. Aggregate totals, staff audit events, provider records, backups and copies obtained by others may remain. The online export is scoped to the caller and shared awards. It does not replace a review of all records held by the operator or processors.

## Release checks

Keep private tables outside exposed schemas, enforce HTTPS and exact redirects, restrict staff roles and rate-limit public endpoints. Never ship privileged credentials. Exclude tokens, codes, SQL parameters, request bodies, private text and attachments from logs. Test access denial, exports, consent withdrawal, blocking, deletion and recovery on an isolated deployment. Set retention and purge schedules for inactive accounts, activity, support, audit records, backups and provider logs.

Before launch identify the operator, contact and reporting channels, legal basis, processors, retention periods and rights procedures. Review store privacy forms, age restrictions, disclosures, consent, abuse handling, incident response and credential rotation. Local automated tests cannot establish hosted controls or compliance.
