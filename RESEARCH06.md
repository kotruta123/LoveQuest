# What people say about staying in touch

**HugShuffle research update · 19 December 2026**

A small design decision matters in a game for two. A person should be able to send a joke, answer a message or play quietly. Sharing a game does not imply consent to share a location, display activity or send alerts.

## Listening to app reviewers

I retrieved page one of the US App Store’s most recent customer reviews for each of nine products. Each feed returned 50 rated entries with a review body. Five products focus on couples. Four illustrate adjacent uses such as close-friend widgets, chat while playing and family location sharing. These nine feed IDs differ from the six in HugShuffle’s earlier review sample.

I searched each review title and body together using case-insensitive English keyword groups. Each entry counts once in each matching column. One title-and-body combination occurred twice across the 450 entries. Both entries remain in the sample. The links below open the changing feeds. Dates are the earliest and latest update dates Apple supplied for the entries retrieved.

| US feed | Dates | Chat | Expression | Alerts | Map or GPS | Games | Connection | Technical | Price or ads |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Between](https://itunes.apple.com/us/rss/customerreviews/page=1/id=458035189/sortby=mostrecent/json) | 2026-06-05 to 2026-12-17 | 10 | 8 | 0 | 0 | 0 | 1 | 1 | 4 |
| [Just Between Us](https://itunes.apple.com/us/rss/customerreviews/page=1/id=1498275568/sortby=mostrecent/json) | 2024-12-25 to 2026-12-16 | 25 | 2 | 3 | 0 | 0 | 5 | 9 | 7 |
| [Love8](https://itunes.apple.com/us/rss/customerreviews/page=1/id=6448163027/sortby=mostrecent/json) | 2026-07-22 to 2026-12-02 | 3 | 0 | 3 | 6 | 2 | 3 | 3 | 14 |
| [Couple Joy](https://itunes.apple.com/us/rss/customerreviews/page=1/id=1624758651/sortby=mostrecent/json) | 2026-10-30 to 2026-12-16 | 1 | 0 | 0 | 1 | 5 | 5 | 1 | 17 |
| [Lovewick](https://itunes.apple.com/us/rss/customerreviews/page=1/id=1516199115/sortby=mostrecent/json) | 2024-04-22 to 2026-12-14 | 0 | 0 | 2 | 0 | 4 | 12 | 1 | 36 |
| [Locket](https://itunes.apple.com/us/rss/customerreviews/page=1/id=1600525061/sortby=mostrecent/json) | 2026-12-17 to 2026-12-18 | 7 | 2 | 0 | 0 | 0 | 6 | 1 | 1 |
| [Widgetable](https://itunes.apple.com/us/rss/customerreviews/page=1/id=1641107226/sortby=mostrecent/json) | 2026-11-27 to 2026-12-17 | 2 | 1 | 1 | 0 | 4 | 3 | 0 | 6 |
| [Plato](https://itunes.apple.com/us/rss/customerreviews/page=1/id=1054747306/sortby=mostrecent/json) | 2026-10-15 to 2026-12-17 | 4 | 1 | 3 | 0 | 29 | 7 | 2 | 7 |
| [Life360](https://itunes.apple.com/us/rss/customerreviews/page=1/id=384830320/sortby=mostrecent/json) | 2026-12-17 to 2026-12-18 | 1 | 0 | 4 | 5 | 0 | 4 | 4 | 8 |
| **All nine** | **450 entries** | **53** | **14** | **16** | **12** | **44** | **46** | **22** | **100** |

Expression includes stickers, emoji, GIFs, doodles and reactions. Map or GPS includes explicit location terms. Technical includes bugs, loading and sync. Price or ads also includes mentions of free access. Exact search patterns and product links are in the [aggregate data](research/reviews06.json).

**Interpret carefully.** The 53 chat matches include 25 from one messaging app. Plato accounts for 29 of 44 game mentions. This reflects which products were selected. Entry counts do not tell us whether someone wanted a feature, enjoyed it or reported a failure. A connection could be technical. A reference to text could describe an interface. One map match concerned a geographic boundary. Terms in other languages, misspellings and indirect descriptions can be missed. The date windows differ substantially. Neither downloads nor the number of distinct players can be inferred. These are voluntary public reviews, with no interviews, verification of experiences or controlled product comparison.

## What to try with two people

I read matched excerpts and looked at contrasting cases. The examples below summarize individual experiences. The proposed tests are design judgments.

| What reviewers described | A test for HugShuffle |
| --- | --- |
| Several Between reviewers liked playful stickers. One preferred plain text and another wanted to react to a particular message. | Send two messages, then react to the first. Ask the recipient which message the reaction belongs to. Make it possible to write without opening the sticker picker. |
| Just Between Us reviewers described enjoying an unexpected partner alert and appreciating hidden previews. One reported seeing an alert without the corresponding message. Love8 and Widgetable reviewers described too many interruptions. | Receive an alert on a shared device. Check that its preview reveals no private text. Mute the conversation and confirm silence. Avoid repeating a sound on each refresh. |
| Some Love8 reviewers described inaccurate or late location updates. A Life360 reviewer valued control over visibility and another found map controls obscured the map. | Save a date venue without granting device location. Any live sharing needs a separate choice for each person, a visible age for the last update and a way to stop. An old position cannot establish safety or arrival. |
| A Plato reviewer liked stickers but felt pushed to chat. Another wanted games to start muted. A Couple Joy reviewer valued the ability to learn about a partner while apart. | Play a complete round without messaging. Then choose to discuss an answer, switch languages or send a prompt. Measure whether both people can skip without explanation. |
| Love8 and Locket reviews described frustration with broken streaks. Lovewick reviews discussed limits on free questions and using the app to remember small preferences. | Let two people return after a missed day. Offer a free prompt or remembered idea without implying their relationship has suffered. |

## How comparable products work

These are product descriptions supplied by developers, separate from the review sample. Their marketing claims and safety guarantees have not been independently tested.

- [Between](https://between.us/) puts stickers, chat, events and photos in the same space. [Just Between Us](https://apps.apple.com/us/app/just-between-us-couples-chat/id1498275568) adds invitations and suggested topics.
- [Couple Joy](https://apps.apple.com/us/app/couple-joy-relationship-app/id1624758651) links questions to further conversation. [Lovewick](https://apps.apple.com/us/app/lovewick-relationship-tracker/id1516199115) combines conversation cards, date ideas and a journal.
- [Love8](https://apps.apple.com/us/app/love8-app-for-couples/id6448163027) describes location sharing that either person can pause for themselves. [Life360](https://apps.apple.com/us/app/life360-family-safety-gps/id384830320) describes location history and place alerts for families. A saved memory and a live position require different permissions.
- [Locket](https://apps.apple.com/us/app/locket-widget/id1600525061) describes photo reactions without visible popularity counts. [Widgetable](https://apps.apple.com/us/app/widgetable-bff-on-your-screen/id1641107226) offers small shared activities and doodles. [Plato](https://platoapp.com/en) pairs multiplayer turns with conversation.

## Safety and consent

The [Safety Net Project’s guide to location tracking](https://www.techsafety.org/location-tracking) explains how monitoring can be misused and why a person needs control over when sharing changes. A partner could notice that an update stopped. Never promise an invisible exit. Avoid automatic location history and alerts pressuring someone to resume. [Android’s notification guidance](https://developer.android.com/develop/ui/compose/notifications/notification-permission) recommends asking in a context where the purpose is clear. A useful first test is offering alerts when someone chooses to be notified about a reply.

## What the psychology research supports

A useful design question is whether a person can ask for the kind of response they need. Sending 20 messages is a poor measure of how heard someone felt.

| Evidence | What we built and what remains uncertain |
| --- | --- |
| [Long-distance texting](https://pubmed.ncbi.nlm.nih.gov/34924671/) surveyed 647 emerging adults. More frequent and responsive texting was associated with greater satisfaction in the long-distance group. | Players can text during a game or choose a time to talk. The survey cannot show that sending more messages will strengthen a relationship. No reward depends on reply speed. |
| A [review of perceived partner responsiveness](https://pubmed.ncbi.nlm.nih.gov/37515977/) describes the importance of feeling understood, validated and cared for. | “Do you want advice or a listening ear?” lets the other person choose. “Can we talk later?” is equally accessible. A canned reply may feel awkward, so people can write their own words. |
| A [randomized writing study](https://pubmed.ncbi.nlm.nih.gov/42389964/) assigned 73 people to compassionate writing or a control condition after recalling a difficult moment. The first group reported less immediate shame. The groups did not differ significantly in willingness to communicate. | The private Shame map asks what happened, what the person noticed, what they need and what they might say to a friend. Each step is optional. There is no partner score, disclosure prompt or stored entry. This app exercise has no clinical validation. |
| [An online study of 320 adults](https://pubmed.ncbi.nlm.nih.gov/39642190/) found associations between emoji use and individual characteristics that varied by relationship and gender. | Stickers have written labels. Partners can choose plain text. We do not infer attachment style, mood or relationship health from reactions. |
| A [first-click experiment](https://pubmed.ncbi.nlm.nih.gov/35771855/) with over 1,000 people examined where users tap when shown a badge. | A badge draws attention. The experiment says little about well-being. Room alerts omit message content, have a mute switch and are separate from opt-in sound. |

## Games to try

These four ideas target different ways of playing. Read the [earlier games research](RESEARCH05.md) for the rationale behind short cooperative tasks. No study here evaluates a specific HugShuffle game.

| Game | Try this with a partner | What to watch for |
| --- | --- | --- |
| Hearts and moons | Play three in a row. Switch who goes first in the next round. | Does a quick competitive round feel fun to both people? If it feels tense, switch to a shared puzzle. |
| Sliding stars | Before touching a tile, describe where the gap should end up. | Can both people offer an idea without one player directing every turn? |
| Color code | Guess the next hidden symbol and talk through which guesses to try next. | Can both identify the symbols by shape and label even if colors are hard to distinguish? |
| Petal pairs | Each player remembers a different part of the board and offers clues. | Did the pair want hints or prefer the surprise? Ask before giving a clue. |

## Design decisions to validate

The pink and lilac palette responds to a request for a warmer look. There is no claim that these colors increase intimacy. We used dark text, named actions, symbols and a sound switch. Check [use of color](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html) and [audio control](https://www.w3.org/WAI/WCAG22/Understanding/audio-control.html) alongside enlarged text and screen-reader testing. A passing screenshot check cannot establish accessibility.

For a future moderated test, recruit consenting adults who can each stop independently. Give each person a different language. Use a fictional city, keep device location disabled, send a reply and try a cooperative game. Ask each participant separately who can see a saved place, whether online status is visible, how to silence alerts, and what happens on leaving a reflection. Collect task outcomes and confusion points without copying conversations, codes, locations or disclosures. Repeat with fluent reviewers in all eight languages.
