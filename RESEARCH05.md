# How to play together across languages

**HugShuffle 0.5 · 19 December 2026** · [Try the public test](https://hugshuffle-play.honeyloach1024.chatgpt.site) · [Previous review and 300-review sample](RESEARCH.md)

A pair can use two languages and still play the same game. In **Play for two**, choose a game, tap **Online**, create a room and share its code in a trusted chat. The other player can choose **Join a room** in their own language. For a night without a connection, select **One screen**. No purchase or account is required.

## What to play

| If the couple wants to… | Game | What happens on each turn |
| --- | --- | --- |
| Solve something together | Star lights | Tap a star to switch its state and its horizontal and vertical neighbors. A hint can point to a move on a path to all nine lights. |
| Have a short contest | Berry basket | Remove one to three berries. Taking the last berry wins. |
| Plan a few moves ahead | Fox trail | Move the fox to an adjacent empty square. Used squares close behind you. The last player to move wins. |
| Trade clues | Shell hunt | Pick a square. A number gives the distance along the grid to the nearest of three hidden shells. Find all three together. |
| Laugh on a call | Story dice | Choose one of three symbols for a sentence. The pictures remain visible. The two of you tell the story and make up an ending. The app receives no voice or text. |
| Make a picture without speaking | Pixel duet | Alternate placing four kinds of marks on a shared 4 × 4 board. Agree on a title when it is full. |

## Evidence and decisions

I searched Europe PMC for work on playfulness, shared laughter and joint leisure in couples. I also reviewed product listings, internationalization and accessibility guidance, calendar standards and service documentation. This is a targeted design review. The research did not evaluate the games above.

* [Shared laughter, 71 couples](https://pubmed.ncbi.nlm.nih.gov/26957946/). Researchers observed heterosexual couples discussing how they first met. More time laughing together was associated with greater closeness and perceived support. This gives a reason to try joint storytelling. It provides no basis for scoring laughter or promising that a game improves a relationship.
* [Playfulness in 471 couples](https://pubmed.ncbi.nlm.nih.gov/39215046/). A study of 332 mixed-gender and 139 same-gender couples examined several facets of playfulness, attachment and jealousy. A puzzle, a shared picture and a silly story offer different ways to take part. The study did not establish that any one of them is best or that more play treats attachment concerns.
* [Leisure and financial distress in 1,382 US newlywed couples](https://pubmed.ncbi.nlm.nih.gov/36802045/). Associations varied with resources. Results on husbands’ commitment differed at the extremes of income and leisure. The practical decision is to keep the new games free and playable with a single device. A recommendation to spend money on dates would go beyond the evidence.
* [Novel shared activities](https://pubmed.ncbi.nlm.nih.gov/10707334/) and [responsive communication at a distance](https://pubmed.ncbi.nlm.nih.gov/34924671/) informed the mix of joint tasks and optional reactions. The experiments and survey have different strengths. Neither justifies making instant replies a requirement for a healthy relationship. A room can end at either player’s request.

## Comparable products

These are publicly described features, reviewed without a paid comparative trial. The product decisions are independent judgments.

| Service | Public description | What changed |
| --- | --- | --- |
| [Paired](https://www.paired.com/) and its [US listing](https://apps.apple.com/us/app/paired-couples-app/id1469609343) | Daily conversations and long-distance games | Keep daily questions. Give two language settings a single board and turn sequence. |
| [Cozy Couples](https://apps.apple.com/us/app/cozy-couples-relationship-app/id6463766369) | Mood sharing, notes, a shared home and countdowns | Offer four optional reactions and let partners propose a real time to meet. Guest rooms require no photo, real name or open chat. |
| [Plato](https://platoapp.com/en) | Social games across platforms, including live chat | Put the game first. Keep voice and free-form conversations in a service the players already trust. Offer an explicit join action and a mutual rematch. |

## Language and interface review

1. [Flutter internationalization](https://docs.flutter.dev/ui/internationalization), [W3C language selection](https://www.w3.org/International/questions/qa-navigation-select) and [language of page](https://www.w3.org/WAI/WCAG22/Understanding/language-of-page.html) informed device-language selection, names written in their own languages, a visible language switch and the web document language. An explicit choice wins on the next launch.
2. [Text size in translation](https://www.w3.org/International/articles/article-text-size/) explains why a compact label can grow significantly. Game buttons and controls can wrap. Tests exercise all eight languages at 320 logical pixels. A layout test cannot verify fluency.
3. [Target size guidance](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html) informed the board and larger controls. Shapes accompany colors in the shared picture. [Nielsen Norman Group’s usability heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/) informed visible turns, invitation status, error messages, cancellation and confirmation before deleting a room. Full WCAG conformance has not been audited.

## Online services and tradeoffs

* [iCalendar](https://www.rfc-editor.org/rfc/rfc5545.html) and [W3C time-zone guidance](https://www.w3.org/TR/timezone/) informed a single agreed instant displayed in each device’s time zone. Exporting creates a one-hour private block. Calendar files are independent copies. Clearing the proposal cannot recall a file or remove an imported event. [Web Share](https://developer.mozilla.org/en-US/docs/Web/API/Navigator/share) depends on browser, device and available share targets.
* [OWASP session guidance](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html) informed separate random seat credentials, explicit termination and expiry. No account system or email is required for a room. The first person with the code can claim the second seat. Use a private channel. The server can read room state.
* [Supabase SMTP requirements](https://supabase.com/docs/guides/auth/auth-smtp) matter for the separate account service. Publishing a game site does not provision production email, purchases, AI providers or partner push. See the [hosting and room guide](LIVE.md).

## Before a wider rollout

Try one pair in each language combination you plan to advertise. Use fictional situations. Ask each person independently to explain who takes the next turn, who can read the room, what is saved in a calendar file and how to end the session. Try a call with two time zones, a week crossing a daylight-saving transition, reduced motion and a screen reader. Record confusing phrases and failed steps with permission. Keep codes, personal stories and screenshots of real conversations out of the feedback. A useful later measure is the proportion who voluntarily choose another round. No tracking was added.
