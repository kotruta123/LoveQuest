# Language and accessibility checks

The language picker offers English, Spanish, Portuguese, French, German and Italian. Original user text stays as written. The base language is English and missing translations fall back to the English key.

The 0.4 update adds 17 navigation, filter and title rows for Pocket dates. Instructions, public card prompts, help sections and the new paired controls currently use English. Keep public card IDs stable if translating a prompt. Phones in the same round must still show equivalent content.

The 0.3 changes add 44 translation rows for game-night setup and recap, favorites, arcade progress, the mailbox, safety and settings. New game instructions, note prompts, longer help sections and some service screens still use English. User-selected market languages and professional review are pending.

Run `flutter test test/release_ui_test.dart test/hugshuffle_test.dart test/arcade_test.dart test/love_notes_test.dart`. The tests check placeholder consistency, home prompts and navigation, compact layouts, selected semantics and tap targets, identical nicknames, dark mode and enlarged text. **Settings › Reduce motion** also honors the operating system preference.

## Native review route

1. On a physical Android phone enable TalkBack. On a physical iPhone use VoiceOver. Test normal and largest supported text with reduced motion and both themes. Check navigation order, labels, targets and focus return after dialogs.
2. Use two distinct synthetic answers. Pass the device, traverse accessibility focus and verify that the hidden answer is absent from the next player’s screen. Check the equivalent flows for notes, patterns and guest chat.
3. Try the matching board with spoken positions only. Confirm a player can choose a column and understand occupied cells. In Secret Signals, test the spoken handoff, reveal and skip controls at your own pace. Record any interaction that still depends exclusively on color, timing or precise movement.
4. Have a fluent reviewer check meaning, truncation, safety notices, date formats and currency in each selected market. Translate all remaining user-facing copy before claiming complete support. Save device, build, reviewer and defect references with the [release record](RELEASE.md).
