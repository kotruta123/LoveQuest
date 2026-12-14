import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/arcade.dart';
import 'package:hugshuffle/store.dart';
import 'package:hugshuffle/ui.dart';

Finder tile(String prefix) => find.byWidgetPredicate(
  (w) => w is Semantics && (w.properties.label?.startsWith(prefix) ?? false),
  description: prefix,
);

Future<void> tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<void> choose(WidgetTester t, String text) => tap(t, find.text(text));

Future<Quest> launch(WidgetTester t, String title, {bool dark = false}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(320, 640);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final q = Quest();
  await t.pumpWidget(
    ProviderScope(
      overrides: [quest.overrideWith((ref) => q)],
      child: MaterialApp(
        theme: style(dark),
        home: const Scaffold(body: ArcadeBanner()),
      ),
    ),
  );
  await choose(t, 'Couples arcade');
  await t.scrollUntilVisible(find.text(title), 150);
  await choose(t, title);
  await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(t, meetsGuideline(androidTapTargetGuideline));
  return q;
}

void main() {
  testWidgets('Pocket Pairs hides symbols and awards XP on the sixth pair', (
    t,
  ) async {
    final q = await launch(t, 'Pocket Pairs');
    final memory = <int, String>{};
    final unseen = List.generate(12, (i) => i + 1);
    Future<String> flip(int i) async {
      await tap(t, tile('Card $i, hidden'));
      final label = t.widget<Semantics>(tile('Card $i,')).properties.label!;
      return label.split(', ')[1];
    }

    // Learn each card through the same labels as a screen reader. Use a
    // known pair whenever possible, regardless of the shuffled deck.
    for (int turn = 0; turn < 12; turn++) {
      final knownPair = memory.keys.where(
        (i) => memory.keys.any((j) => i != j && memory[i] == memory[j]),
      );
      final i = knownPair.isEmpty ? unseen.removeAt(0) : knownPair.first;
      final a = await flip(i);
      memory.remove(i);
      final candidates = memory.keys.where((j) => memory[j] == a);
      final j = candidates.isEmpty ? unseen.removeAt(0) : candidates.first;
      final b = await flip(j);
      memory.remove(j);
      if (a != b) {
        memory[i] = a;
        memory[j] = b;
      }
      if (memory.isEmpty && unseen.isEmpty) break;
      expect(q.xp, 0);
      await tap(t, find.textContaining('Pass to'));
    }
    expect(q.earned['arcade:pairs:$today'], 20);
    expect(find.text('Play again'), findsOneWidget);
  });

  testWidgets('Pattern Relay conceals patterns and compares all four rounds', (
    t,
  ) async {
    final q = await launch(t, 'Pattern Relay', dark: true);
    for (int i = 0; i < 4; i++) {
      await tap(t, tile('Moon'));
      await choose(t, 'Undo');
      for (int j = 0; j < i + 3; j++) {
        await tap(t, tile('Star'));
      }
      await choose(t, 'Hide and pass');
      expect(find.text('Pass to Player ${i.isEven ? 2 : 1}'), findsOneWidget);
      expect(tile('Pattern,'), findsNothing);
      await choose(t, 'Show pattern');
      expect(tile('Pattern, Star'), findsOneWidget);
      await choose(t, 'Hide and repeat');
      expect(tile('Pattern,'), findsNothing);
      for (int j = 0; j < i + 3; j++) {
        await tap(t, tile(i == 1 ? 'Moon' : 'Star'));
      }
      await choose(t, 'Check pattern');
      expect(
        find.text(i == 1 ? 'Compare your patterns.' : 'Perfect match!'),
        findsOneWidget,
      );
      expect(q.xp, 0);
      await choose(t, i == 3 ? 'See results' : 'Next round');
    }
    expect(find.text('3 of 4 patterns matched'), findsOneWidget);
    expect(q.xp, 20);
  });

  testWidgets('Secret Signals hides clues on each pass and counts skips', (
    t,
  ) async {
    final q = await launch(t, 'Secret Signals');
    for (int i = 0; i < 6; i++) {
      expect(q.xp, 0);
      expect(find.text('Pass to Player ${i.isEven ? 1 : 2}'), findsOneWidget);
      expect(find.text('Secret word'), findsNothing);
      await choose(t, 'Reveal my card');
      expect(find.text('Avoid saying'), findsOneWidget);
      await choose(t, i == 0 ? 'Skip card' : 'Guessed it');
    }
    expect(find.text('5 of 6 words guessed'), findsOneWidget);
    expect(q.xp, 20);
  });

  testWidgets(
    'Four in Bloom finds vertical, horizontal and diagonal wins and caps XP',
    (t) async {
      final q = await launch(t, 'Four in Bloom', dark: true);
      Future<void> play(List<int> moves) async {
        for (final col in moves) {
          await tap(t, tile('Column $col,'));
        }
        expect(
          find.text('Flower wins in ${moves.length} moves'),
          findsOneWidget,
        );
        expect(q.xp, 20);
      }

      await play([1, 2, 1, 2, 1, 2, 1]);
      expect(find.text('Player 1 wins!'), findsOneWidget);
      await choose(t, 'Play again');
      await play([1, 1, 2, 2, 3, 3, 4]);
      expect(find.text('Player 2 wins!'), findsOneWidget);
      expect(find.text('Today’s XP already earned'), findsOneWidget);
      await choose(t, 'Play again');
      await play([1, 2, 2, 3, 4, 3, 3, 4, 4, 6, 4]);
      await choose(t, 'Back to arcade');
      expect(find.textContaining('Done today'), findsOneWidget);
    },
  );

  testWidgets('A full garden can end in a draw', (t) async {
    final q = await launch(t, 'Four in Bloom');
    const moves = [
      1,
      4,
      4,
      4,
      5,
      3,
      3,
      1,
      6,
      4,
      3,
      6,
      4,
      6,
      3,
      5,
      5,
      3,
      6,
      1,
      1,
      6,
      1,
      2,
      2,
      5,
      2,
      2,
      5,
      2,
    ];
    for (final col in moves) {
      await tap(t, tile('Column $col,'));
    }
    expect(find.text('A draw in 30 moves'), findsOneWidget);
    expect(q.xp, 20);
  });

  testWidgets('Large text and matching names still allow private handoffs', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.75;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final q = await launch(t, 'Secret Signals', dark: true);
    q.data['a'] = q.data['b'] = 'River';
    q.save();
    await t.pumpAndSettle();
    expect(find.text('Pass to River (1)'), findsOneWidget);
    await choose(t, 'Reveal my card');
    await choose(t, 'Skip card');
    expect(find.text('Pass to River (2)'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(q.xp, 0);
  });
}
