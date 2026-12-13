# Application structure

The entry point initializes Hive, then injects a Quest ChangeNotifier through Riverpod. GoRouter switches the five primary sections. Detail screens are pushed onto the current Navigator. An error opening the local box prevents silent replacement with an empty profile.

The local box holds one JSON document under diary. Browser storage uses IndexedDB. Mobile targets use an app directory. Each mutation calls save or award. The ledger maps activity keys to XP. The UI derives level, active days and badges. Local device time controls activities. Local XP is entertainment only and cannot establish a server entitlement. This storage model suits small diaries. Multiple concurrent tabs can overwrite each other. Move photos to separate records and add migrations before growing the quota.

- lib/ui.dart contains typography, theme and shared components.
- lib/catalog.dart stores immutable Dart records. Append new items so stored indices stay valid. Keep the first 200 question indices aligned with the database. Update the rotation step if the catalog length shares a factor with it.
- lib/games.dart runs the session, lib/game_decks.dart defines the rules, rounds and prompts. To add a game extend the title, rules, deck, stage handling, library icon, achievements and completion test together.
- lib/questions.dart keeps the first answer in memory until reveal. Both answers then enter local history.
- lib/adventures.dart manages voting, scheduling, challenges and goals. lib/memories.dart manages scrapbook entries and uses lib/recap_card.dart for exports.
- lib/connect.dart owns the optional Supabase connection. It reads limited RPC responses and polls while active. It never uploads the guest document. See DATABASE.md for privileges and concurrency.
