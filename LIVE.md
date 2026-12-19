# Play for two

[Open the public test website](https://hugshuffle-play.honeyloach1024.chatgpt.site). Use fictional information and one tab per device. Browser storage is local to that device and site. Skip personal notes and pictures during testing.

## One screen

1. Open **Play for two** from Home or Play.
2. Choose **One screen** beneath a game. Alternate turns on the same board.
3. In Star lights, **Hint** marks a star to try. In Story dice, choose a picture and say a sentence. In Pixel duet, choose a shape before choosing a square. All six games work locally after the assets load.

## Two devices

1. Each person opens the app. The translation icon lets them pick their own language.
2. One person selects **Online** under a game and then **Create room**. Copy the 32-character room code and send it privately to the other person. Keep the room open. Anyone with the code can claim the open seat.
3. On the other device choose **Play for two → Join a room** and enter the code within 15 minutes. A third player cannot enter after the first join. If someone unexpected joins, end the room and start a new one.
4. The active player can move. The other person sees the board and can react or propose a date. Online changes normally appear on the next three-second refresh. A background tab may refresh later. A rematch starts after both players agree. The starting player alternates.
5. Select **Suggest a date** to send a time within the next 30 days. Each phone shows its own local time for the same instant. The other person can accept or clear it. After acceptance, export a one-hour calendar block on each device. The calendar does not receive the room code or players’ names.
6. Use **End for both** to delete the shared record. Save any agreed date first. Closing a tab or losing connectivity does not send a deletion request. The seat token only lives in the active screen. Reloading or leaving loses access to that seat.

## What the service keeps

<img src="research/duo-ro.png" alt="Romanian Berry basket screen with reactions, date suggestion and end controls" width="295">

The public test uses a Cloudflare Worker and D1 database, separate from the optional Supabase account service. The host can access the record. It contains random room and seat identifiers, timestamps, a game seed, board, move count, whose turn it is, last reaction per seat, rematch choice and at most one date proposal with acceptance. No user text, account ID, contact list, media, microphone audio, diary or location is needed. The hosting provider may process IP addresses and request metadata. Room contents are **not end-to-end encrypted**. Use the test with adults you trust.

The invitation expires after 15 minutes. After joining, a room expires after 60 minutes without changes or two hours from creation, whichever comes first. Reads never extend expiry. The API immediately refuses expired rooms. A new room creation removes up to 100 expired rows. Without new sessions, an expired record can remain in the database. Provider backup retention is separate. Schedule regular deletion, review retention and configure abuse protection before taking real data. The beta has a 1,000-row ceiling and a short reaction cooldown. These limits do not replace production rate limiting.

## Implementation and deployment

- [Flutter client](lib/duo.dart), [game rules](lib/duo_state.dart) and [boards](lib/duo_board.dart) are shared by web, Android and iOS. Web requests use the current origin. Mobile requests default to the public beta. Set `--dart-define=DUO_ORIGIN=https://your-host.example` at build time to point a native build at a different installation.
- [Worker](live/index.mjs) handles JSON POSTs to `/api/duo`. The client sends a random seat credential in the body. Web requests must come from the same origin. Mutations use a revision check and bounds on the round, player, turn and values. Storage credentials stay with the hosting platform. Polling responses exclude both seat credentials.
- Run the [migration](live/drizzle/0000_rooms.sql) against a new SQLite-compatible D1 database once. Bind it as `DB`. Deploy the Worker with the complete Flutter `build/web` directory as static assets and `ASSETS` as the optional asset binding. Use an HTTPS origin. Keep the API out of caches. A static-only web host still supports one-screen play but cannot create rooms.
- On Sites, the source manifest declares the existing project ID and `"d1": "DB"`. The deployable build includes the Worker at `dist/server/index.js`, the web tree in `dist/client/`, and ordered migrations under `drizzle/`. Preserve applied migrations. Build from the pinned Flutter sources in [setup](SETUP.md).
- [Room tests](test/live_room.test.mjs) and the [browser check](tool/check_duo_web.py) use a temporary, in-memory SQL adapter running on Node.js 22.13+ with no hosted database credentials.

The separate **Pocket dates** card code, such as `PD1-03`, is public and selects an activity without opening a room. **Play by chat** exchanges three codes manually. Paired accounts and their existing game rooms run on their own infrastructure. None of these modes synchronizes the entire guest diary.
