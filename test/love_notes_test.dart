import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/love_notes.dart';
import 'package:hugshuffle/store.dart';
import 'package:hugshuffle/ui.dart';

Future<void> _launch(
  WidgetTester tester,
  Quest state, {
  bool reduced = false,
}) async {
  tester.view.physicalSize = const Size(320, 710);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      key: ObjectKey(state),
      overrides: [quest.overrideWith((ref) => state)],
      child: MaterialApp(
        theme: style(reduced),
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(
            disableAnimations: reduced,
            textScaler: TextScaler.linear(reduced ? 1.3 : 1),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: Consumer(
            builder: (ctx, ref, _) => notesBanner(ctx, ref.watch(quest)),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder item) async {
  if (item.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      item,
      240,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 8,
    );
  }
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Fold, restore, react, reply and keep a shared copy at 320px', (
    tester,
  ) async {
    final state = Quest();
    state.data
      ..['a'] = 'Lena'
      ..['b'] = 'Kai';
    Future<void> tap(String label) => _tap(tester, find.text(label));
    await _launch(tester, state);
    await tap('Love notes');
    await tap('Write a note');
    await _tap(tester, find.byTooltip('Swap sender and recipient'));
    expect(find.text('For Lena'), findsOneWidget);
    await _tap(tester, find.byTooltip('Another starter'));
    await tap('I still smile about…');
    final input = find.byType(TextField);
    expect(
      tester.widget<TextField>(input).controller!.text,
      'I still smile about ',
    );
    const words = 'I still smile about our first dance.';
    await tester.enterText(input, words);
    await _tap(tester, find.byTooltip('Mint'));
    await _tap(tester, find.byTooltip('Sun'));
    await tap('Fold and pass');
    expect(find.text('Pass to Lena'), findsOneWidget);
    expect(find.text(words), findsNothing);
    expect(state.xp, 0);
    final original = state.data['loveNotes'].single;
    expect(original['paper'], 'Mint');
    expect(original['stamp'], 'Sun');
    await tap('Open later');
    expect(find.text(words), findsNothing);
    final restored = Quest()..data = jsonDecode(jsonEncode(state.data));
    await _launch(tester, restored);
    expect(find.text('1 envelope to open'), findsOneWidget);
    await tap('Love notes');
    await tap('For Lena');
    expect(find.text(words), findsNothing);
    await _tap(tester, find.bySemanticsLabel(RegExp('Break the seal')));
    expect(find.text(words), findsOneWidget);
    expect(restored.xp, 10);
    await tap('Hug');
    expect(restored.data['loveNotes'].single['reaction'], 'Hug');
    await tap('Write a reply');
    expect(find.text('For Kai'), findsOneWidget);
    const response = 'One more dance tonight?';
    await tester.enterText(input, response);
    await tap('Fold and pass');
    expect(find.text('Pass to Kai'), findsOneWidget);
    expect(find.text(response), findsNothing);
    expect(find.text(words), findsNothing);
    await tap('Open reply');
    expect(find.text(response), findsOneWidget);
    await tap('Save as a memory');
    await tap('Cancel');
    expect(restored.data['memories'], isEmpty);
    await tap('Save as a memory');
    await tap('We both agree');
    final copy = restored.data['memories'].single;
    expect(copy['body'], contains(words));
    expect(copy['body'], contains('Hug'));
    expect(copy['body'], contains(response));
    expect(find.text('In your scrapbook'), findsOneWidget);
    await tap('Back to mailbox');
    await tap('For Kai');
    await tester.scrollUntilVisible(find.text('In your scrapbook'), 240);
    expect(find.text('In your scrapbook'), findsOneWidget);
    await _tap(tester, find.byTooltip('Delete note'));
    await tap('Cancel');
    expect(restored.data['loveNotes'], hasLength(1));
    await _tap(tester, find.byTooltip('Delete note'));
    await tap('Delete');
    expect(restored.data['loveNotes'], isEmpty);
    expect(restored.data['memories'], [copy]);
    expect(restored.xp, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Dark, larger text and reduced motion with same names and multiple notes',
    (tester) async {
      final state = Quest();
      state.data
        ..['a'] = 'Alex'
        ..['b'] = 'Alex';
      Future<void> tap(String label) => _tap(tester, find.text(label));
      await _launch(tester, state, reduced: true);
      await tap('Love notes');
      for (final (index, words) in [
        'Save me a seat!',
        'I’ll bring dessert.',
      ].indexed) {
        await tap('Write a note');
        expect(find.text('For Alex (2)'), findsOneWidget);
        final input = find.byType(TextField);
        await tester.enterText(input, '  ');
        await tester.pumpAndSettle();
        await tap('Fold and pass');
        expect(state.data['loveNotes']?.length ?? 0, index);
        await tester.ensureVisible(input);
        await tester.enterText(input, words);
        await tap('Fold and pass');
        await tap('Open note');
        expect(find.text(words), findsOneWidget);
        expect(state.xp, 10);
        await tap('Back to mailbox');
      }
      expect(state.data['loveNotes'], hasLength(2));
      expect(state.earned, {'loveNotes:$today': 10});
      expect(tester.takeException(), isNull);
    },
  );
}
