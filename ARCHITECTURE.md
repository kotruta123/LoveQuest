# Application structure

[main.dart](lib/main.dart) opens the `hugshuffle` Hive box and provides a [Quest](lib/store.dart) change notifier through Riverpod. A storage startup error stops loading so a failed read cannot silently replace an existing profile. GoRouter handles Home, Play, Adventures, Memories, Us and `/connect`. Detail views use the current Navigator. [Language selection](lib/languages.dart) supports [eight locales](LOCALIZATION.md) with English fallback for untranslated content.

## Shared device

The `diary` JSON record holds shared profiles, progress and media. Hive uses IndexedDB on web and app storage on mobile. Concurrent tabs can overwrite changes. Activity keys in the XP ledger prevent repeat awards. Daily guest activities use device time. Encrypted journals, the optional PIN verifier and the push opt-in marker have separate keys. Encrypted backups cover the shared diary. See [security](SECURITY.md) before changing serialization or restore validation.

| Area | Main files under `lib/` |
| --- | --- |
| Play for two | [Room and local play screens](lib/duo.dart), [boards](lib/duo_board.dart), [game state](lib/duo_state.dart), [guest service outside lib](live/index.mjs) |
| Guest communication | [Messages, presence and sharing](lib/room.dart), [device encryption](lib/room_cipher.dart), [sound](lib/room_audio.dart) |
| Maps and personal space | [Map screens](lib/places.dart), [atlas and opt-in streets](lib/atlas.dart), [reflection and website profile](lib/spaces.dart) |
| Pocket dates | [Activity deck and PD1 format](lib/pocket_deck.dart), [local and paired views](lib/pocket_dates.dart), [remote controls](lib/distance.dart) |
| Design and translations | `ui.dart`, `languages.dart`, `translations.dart` |
| Daily reveal and games | `questions.dart`, `games.dart`, `game_decks.dart`, `game_widgets.dart` |
| Dates, challenges and progress | `adventures.dart`, `progress.dart`, `together.dart` |
| Scrapbook and sharing | `memories.dart`, `scrapbook_media.dart`, `scrapbook_export.dart`, `recap_card.dart` |
| Device privacy and reminders | `privacy.dart`, `alerts.dart`, `profile.dart` |

Append items to [catalog.dart](lib/catalog.dart) to preserve existing indices. Keep the first 200 question IDs aligned with the server's UTC rotation. When adding a game, update the rules, deck, stage handling, library, awards and completion tests together.

## Game nights and mail

[Game night](lib/game_night.dart) stores ordered IDs, favorites and a cursor into the existing 20-game catalog. It does not persist active guesses. A round advances the cursor only if its ID matches the next slot. Finishing the last game adds a daily bonus. The local [arcade](lib/arcade.dart) has separate award keys. Keep these IDs separate from the turn-based server schema.

[Love Notes](lib/love_notes.dart) stores folded cards and a single optional reply in the shared diary. Each entry snapshots display names. A confirmed scrapbook copy is a separate record. The fold is a handoff affordance, not encryption. See the [privacy review](PRIVACY_REVIEW.md).

## Guest chat

[play_by_chat.dart](lib/play_by_chat.dart) saves one active round under a separate Hive key. [letter_exchange.dart](lib/letter_exchange.dart) defines the three code formats. Preserve the first 210 question indices across versions. See the [exchange constraints](SECURITY.md).

## Optional online play

[connect.dart](lib/connect.dart) owns the Supabase session. [auth_links.dart](lib/auth_links.dart) routes OAuth returns and invitation previews. The client submits individual actions through [database functions](DATABASE.md). The guest diary stays on the device. The server manages pairing, reveal, shared XP and entitlements independently. Foreground screens poll for updates.

- [Distance](DISTANCE.md) uses `distance.dart`, `distance_game.dart` and `distance_mail.dart` for remote games, plans and postcards.
- `community.dart` exposes content, referrals, optional activity counts and support. The separate [staff dashboard](ADMIN.md) uses MFA and database role checks.
- [Billing](MONETIZATION.md), [cloud Cupid](AI.md) and [partner push](NOTIFICATIONS.md) have separate handlers under [supabase/functions](supabase/functions/). Privileged credentials stay on the server. The shared device's XP cannot grant purchases.
