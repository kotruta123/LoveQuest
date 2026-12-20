# Language and accessibility checks

The app reads preferred device languages at first launch. A choice made with the translation icon or in Settings takes precedence. Choose **English**, **Español**, **Português**, **Français**, **Deutsch**, **Italiano**, **Русский** or **Română**. A language change updates the web page language. Nicknames and answers stay as written.

## Coverage in 0.6

- The [catalog](lib/translations.dart) has 957 English entries, each with seven translations. The picker falls back to English for unsupported languages. Missing copy uses the source text.
- All ten [Play for two](LIVE.md) games use the same moves and board positions in each language. Each player reads the rules, turn, invitation, reactions and date controls in their own language. The other device receives values such as a move or time, so the players can use different languages.
- The updated home, chat controls, quick replies, stickers, maps and reflection prompts include all eight languages. Quick replies use the reader’s language. Free text, custom place names and diary entries stay as entered. The world atlas contains place names from Natural Earth. Some names are in English. Portuguese copy favors Brazilian usage.
- All 48 Pocket dates prompts, six summaries and 24 steps have translations. Keep PD1 codes stable so two phones can open the same card. The printable PDF is in English.
- The daily selection favors translated prompts in the chosen topics. Use **In my language** in the question library. Currently 18 of 210 questions and 18 of 100 challenges have seven translations. Topics with no localized match can still show English. Some older games, date ideas, help and account screens also use English. Independent fluent review remains open.

Run `flutter test test/duo_test.dart test/release_ui_test.dart test/hugshuffle_test.dart test/arcade_test.dart test/love_notes_test.dart`. Check placeholders, the 320-pixel layouts, labels, tap targets, contrasting themes and enlarged text. **Settings › Reduce motion** also honors the operating system preference. See [testing](TESTING.md) for the mixed-language browser check.

## Native review route

1. On a physical Android phone enable TalkBack. On a physical iPhone use VoiceOver. Test normal and largest supported text with reduced motion and both themes. Check navigation order, labels, targets and focus return after dialogs.
2. Use two distinct synthetic answers. Pass the device, traverse accessibility focus and verify that the hidden answer is absent from the next player’s screen. Check the equivalent flows for notes, patterns and guest chat.
3. Try the matching board with spoken positions only. Confirm a player can choose a column and understand occupied cells. In Secret Signals, test the spoken handoff, reveal and skip controls at your own pace. Record any interaction that still depends exclusively on color, timing or precise movement.
4. Have a fluent reviewer check meaning, truncation, safety notices, date formats and currency in each selected market. Translate all remaining user-facing copy before claiming complete support. Save device, build, reviewer and defect references with the [release record](RELEASE.md).
