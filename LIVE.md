# Play for two

[Open the public test website](https://hugshuffle-play.honeyloach1024.chatgpt.site). Use fictional information and one tab per device. Browser storage is local to that device and site. Skip personal notes and pictures during testing.

## One screen

1. Open **Play for two** from Home or Play.
2. Choose **One screen** beneath a game. Alternate turns on the same board.
3. In Star lights, **Hint** marks a star to try. In Story dice, choose a picture and say a sentence. In Pixel duet, choose a shape before choosing a square. All ten games work locally after the assets load.

## Two devices

1. Each person opens the app. The translation icon lets them pick their own language.
2. One person selects **Online** under a game and then **Create room**. Copy the 32-character room code and send it privately to the other person. Keep the room open. Anyone with the code can claim the open seat.
3. On the other device choose **Play for two → Join a room** and enter the code within 15 minutes. A third player cannot enter after the first join. If someone unexpected joins, end the room and start a new one.
4. The active player can move. The other person sees the board and can react or propose a date. Online changes normally appear on the next three-second refresh. A background tab may refresh later. A rematch starts after both players agree. The starting player alternates.
5. Select **Suggest a date** to send a time within the next 30 days. Each phone shows its own local time for the same instant. The other person can accept or clear it. After acceptance, export a one-hour calendar block on each device. The calendar does not receive the room code or players’ names.
6. Use **End for both** to delete the shared record. Save any agreed date first. Closing a tab or losing connectivity does not send a deletion request. The seat token only lives in the active screen. Reloading or leaving loses access to that seat.

## Chat with your partner

**Chat & maps → New room → Create room** starts with chat. Send the code over a private channel. Your partner opens **Chat & maps → Join a room**. Keep your screen open until the second person joins.

- Choose from 12 illustrated stickers, 24 emoji or eight short replies. Each person reads quick replies in their own app language. Free text stays as written.
- Tap a message to reply or react. You can edit or remove your own message. Search looks through the messages still in the room. The room holds up to 40 messages and 20 shared pins. New entries displace the oldest.
- Try offering a different game. Changing games requires the other person to accept. Chat and the room map stay with you.
- In **Room settings**, online status, typing and read receipts each start off. Switch on only what you want to share. Silence in-app alerts or try the optional sounds. An alert can say “New message” without displaying the text. Guests receive these alerts while the room is open.

<img src="research/chat-06.png" width="258" alt="Fictional two-person chat with an illustrated hug"> <img src="research/street-06.png" width="258" alt="Optional street view for a saved place in Bucharest"> <img src="research/reflection-06.png" width="258" alt="Private exercise asking about a difficult moment">

## Choose what to share

| Where you are | Who can see it | How to use it |
| --- | --- | --- |
| **Our map** on Home | Both players using the diary on this device | Search a city or tap a point. Choose Date idea, Memory or Explore and save. With two or more pins, try **Pick a place for us** to choose one at random. Pins are part of the shared diary and its backups. |
| **Map** in a room | Both seats in that room | Add a place without giving your own location. Remove your own pin when finished. A shared room pin stays separate from the diary. |
| **Share for 15 minutes** | The other person in this room | Confirm sharing separately and allow location access. **Stop sharing** ends updates early. The other person can notice when updates stop. |
| **Shame map** on Home | Whoever is looking at your screen | Choose a feeling or write privately. Try the last question as if talking to a friend. Leaving clears this exercise. There is no upload, score or saved record. |

The world map and city search use bundled [Natural Earth](https://www.naturalearthdata.com/) data. They need no location permission. To see streets, tap **Street map → Load map**. [OpenFreeMap](https://openfreemap.org/) then receives the network address and requests for the viewed area. The layer uses [OpenMapTiles](https://openmaptiles.org/) and [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). Avoid loading streets near sensitive places.

The app rounds a shared position to three decimal places. This can still identify a building. A foreground room attempts an update about every 15 seconds. The service omits a position after 45 seconds without a refresh or when the sharing time expires. A device may show a stale view offline. An offline stop may not reach the service immediately. The other person may have kept a copy. Do not rely on a location or presence indicator as proof of safety or availability.

## What the service keeps

The public test uses a Cloudflare Worker and D1 database, separate from the optional Supabase account service. The host can see room and seat identifiers, timestamps, board state, turns, offers, reactions, an optional date proposal, enabled activity signals and message metadata. Hosting providers may process IP addresses. No account or uploaded diary is needed.

The app derives a separate room identifier and content key on the device from the invitation. [RoomCipher](lib/room_cipher.dart) encrypts message bodies, room pins and positions with AES-GCM before sending them. The current position replaces the previous one. An expired position can remain encrypted in storage until a write or cleanup. The invitation is sensitive. There is no identity verification, independent security audit or protection from another player copying a screen. Use fictional data.

The invitation expires after 15 minutes. After joining, a room expires after 60 minutes without changes or two hours from creation, whichever comes first. Reading, activity signals and location updates do not keep a room alive. The API immediately refuses expired rooms. A new room creation removes up to 100 expired rows. Without new sessions, an expired record can remain in the database. Provider backup retention is separate. Schedule regular deletion, review retention and configure abuse protection before taking real data. The beta has a 1,000-row ceiling and a short reaction cooldown. These limits do not replace production rate limiting.

## Implementation and deployment

- [Flutter client](lib/duo.dart), [game rules](lib/duo_state.dart) and [boards](lib/duo_board.dart) are shared by web, Android and iOS. Web requests use the current origin. Mobile requests default to the public beta. Set `--dart-define=DUO_ORIGIN=https://your-host.example` at build time to point a native build at a different installation.
- [Worker](live/index.mjs) handles JSON POSTs to `/api/duo`. The client sends a random seat credential in the body. Web requests must come from the same origin. Mutations use a revision check and bounds on the round, player, turn and values. Storage credentials stay with the hosting platform. Polling responses exclude both seat credentials.
- Apply [rooms](live/drizzle/0000_rooms.sql) and [website profiles](live/drizzle/0001_profiles.sql) in order against a new SQLite-compatible D1 database once. Bind it as `DB`. Deploy the Worker with the complete Flutter `build/web` directory as static assets and `ASSETS` as the optional asset binding. Use an HTTPS origin. Keep the API out of caches. A static-only web host still supports one-screen play but cannot create rooms.
- For website profiles, only trust a hosting gateway that strips any client-supplied identity header and sets its own authenticated user ID. Disable the account endpoint on other hosts without that protection. On Sites, the source manifest declares the existing project ID and `"d1": "DB"`. The deployable build includes the Worker at `dist/server/index.js`, the web tree in `dist/client/`, and ordered migrations under `drizzle/`. Preserve applied migrations. Build from the pinned Flutter sources in [setup](SETUP.md).
- [Room tests](test/live_room.test.mjs) and the [browser check](tool/check_duo_web.py) use a temporary, in-memory SQL adapter running on Node.js 22.13+ with no hosted database credentials.

The separate **Pocket dates** card code, such as `PD1-03`, is public and selects an activity without opening a room. **Play by chat** exchanges three codes manually. Paired accounts and their existing game rooms run on their own infrastructure. None of these modes synchronizes the entire guest diary.
