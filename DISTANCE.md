# Play & stay close

## Pocket dates

For a shared device, choose **Play → Pocket dates**. Filter by time or mood, or use **Match privately**. The two lists exist in screen memory and are discarded on a match, a mismatch or leaving the picker. No spoken content is requested or saved. Participants can still infer a selection from a match or mismatch.

For a call, one player opens an activity and copies the public PD1 code. The partner chooses **Play → Pocket dates → Enter card code**. The sender begins. Move through the four steps at your own pace. There is no progress sync for codes. Anyone with the code can identify the prompt. A code never grants access to the couple, a chat, a diary or answers. The existing three-code game below uses a separate format.

For linked accounts, open **Us → Play apart → Play & stay close → Pocket dates**. After the [database migration](DATABASE.md), one person proposes a card. The partner can decline or accept. Each player taps **Ready** after a step. Before the other player is ready you can withdraw your own readiness with **I need more time**. Either player can end the session for both. A stale action will prompt a refresh. No one receives XP. Leaving the screen by itself leaves the shared room available to resume.

The paired screen polls roughly every eight seconds while active. Use refresh if a partner's update is slow. A second invitation cannot replace an active room. After 24 hours without a change, an old room stops appearing. Its row is cleared by a scheduled owner cleanup, a new invitation, explicit clearing or unpairing. No inactivity notification is sent.

## Play by chat without an account

1. On the first phone, choose **Us → Play apart → Play by chat**, write an answer and create an invitation. Send only the resulting code through a private chat.
2. On the other phone, open **Play by chat → Join a round**, paste the invitation, review the question and write an answer. Send the reply code back in the same conversation.
3. The first player pastes the reply, sees both answers and sends the final code. The second player pastes it to reveal both answers too. Keep the saved round until both players finish. Clear the round on each device before starting again.

Use the same device and browser profile throughout. The codes contain a public question ID and cannot confirm who replied. See [security notes](SECURITY.md) before sharing. The app contacts no pairing server for this mode.

## Paired accounts

This optional online area uses a confirmed Supabase email or OAuth session. Follow [AUTH.md](AUTH.md) to configure authentication. Apply all migrations in timestamp order to an isolated Supabase project. Open separate browser profiles or two devices, sign in as different adults, pair by invitation and open **Play & stay close**.

## Games

The original twenty game types are available through turn-based sessions. The four arcade games, game-night lineups and folded notes are local activities. One game may be active per couple. Start a game or rematch from the lobby. Return from another device after signing in to resume submitted turns. Unsubmitted game input remains in working memory and is lost when leaving a game.

- The app requests the current state every eight seconds while active, on resume, after changes and on manual refresh. This is asynchronous play. Drawings are submitted as a single turn.
- The database selects the deck and the active player, validates each turn and computes the score. Only public clues, the player's own assigned clue, completed turns and the submitted flag are returned. Stories share each sentence immediately. Ranking, sketch and memory guesses use case-insensitive exact matches. Compare answers together even when wording differs.
- Finishing the first remote game of each UTC day awards the pair 20 shared XP. The server retains twelve completed games. Ending an unfinished game removes that game for both players. Neither player is penalized.

## Postcards and plans

Tap a quick gesture to send it immediately. For longer notes, dates, letters, playlists, time capsules or memories, select **Write a postcard** or **Plan time together**. Confirm the content before sharing. Photos are re-encoded as small PNGs, kept on the server and fetched only on request. The server allows forty messages, six photos and ten sends per minute per author. Remove a sent item to free room. The recipient can react after delivery.

Enter times in the device's local time zone. The app sends UTC timestamps and renders each event in the viewing device's time zone. A shared availability update includes the sender's current UTC offset so their partner can see an approximate local clock. The offset stays fixed across travel or daylight-saving changes until the sender shares an update. No location permission or background presence tracking is used. Scheduled messages remain visible to their author and the trusted database until release.

## Recovery and privacy

- After loading a pairing, a user can explicitly save one encrypted draft for that account and pair, including a small photo, even during a connection interruption. Choose a unique passphrase. The local Hive record uses the journal encryption scheme and is excluded from shared exports.
- Reconnect and select **Open encrypted draft** to inspect, edit and confirm it. The app never automatically submits a draft. Successful delivery of an opened draft removes that saved copy. Discard it manually before disconnecting to remove it without sending. Local erasure also clears it.
- When a send times out, inspect the refreshed inbox before retrying. A server may have accepted the original submission. The app keeps unconfirmed input in memory until leaving the page or manually replacing it.
- Pair changes prevent access to older pairings. Disconnecting clears the shared server space. It cannot recall downloads or third-party backups. Content is accessible to trusted database operators. Use consenting adults and non-sensitive sample data until staging and security reviews are complete.

## Verification

Run `flutter test test/distance_test.dart` for the mocked HTTP path. Run [distance.sql](supabase/tests/distance.sql) on a disposable, migrated PostgreSQL database for all game modes, turn secrecy, scoped access, mailbox visibility, XP limits and cleanup. Before release use two staging accounts to check email/OAuth, reconnection, delivery timing across time zones, camera and gallery permissions, and interrupted uploads.
