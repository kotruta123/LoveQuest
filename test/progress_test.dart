import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/progress.dart';
import 'package:hugshuffle/store.dart';
import 'package:hugshuffle/ui.dart';

void main() {
  test('Fifty distinct badges are reachable from permanent awards', () {
    final state = Quest();
    expect(achievements(state), hasLength(50));
    expect(achievements(state).map((b) => b.name).toSet(), hasLength(50));
    expect(achievements(state).where((b) => b.unlocked), isEmpty);
    state.award('game:1:2026-01-01', 20);
    state.award('game:1:2026-01-01', 20);
    expect(achievements(state).where((b) => b.unlocked).map((b) => b.name), [
      'First steps',
      'Tough choices',
    ]);
    for (int i = 0; i < 100; i++) {
      final date = day(DateTime(2026, 1, 1).add(Duration(days: i)));
      state.data['active'].add(date);
      state.award('question:$date', 10);
      state.award('game:${i % 20}:$date', 20);
      state.award('date:$date', 50);
      state.award('challenge:$i:$date', 30);
      state.award('memory:$i', 15);
    }
    expect(achievements(state).every((b) => b.unlocked), isTrue);
  });
  testWidgets('Progress and pet interactions on a narrow dark screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = Quest();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [quest.overrideWith((ref) => state)],
        child: MaterialApp(theme: style(true), home: const Progress()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Badges  ·  0 of 50'), findsOneWidget);
    await tester.tap(find.text('Unlocked'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Try a daily'), findsOneWidget);
    await tester.tap(find.text('Visit Maple'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Rename bear'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Biscuit');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(state.data['pet'], 'Biscuit');
    await tester.tap(find.byType(AspectRatio).last);
    await tester.pumpAndSettle();
    expect(find.textContaining('squeeze'), findsOneWidget);
    final locked = find.text('Daisy · 30 XP');
    await tester.ensureVisible(locked);
    await tester.pumpAndSettle();
    await tester.tap(locked);
    await tester.pumpAndSettle();
    expect(state.data['petHat'], isNull);
    state.award('challenge:0:$today', 30);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Daisy'));
    await tester.tap(find.text('Daisy'));
    await tester.pumpAndSettle();
    expect(state.data['petHat'], 2);
    expect(state.xp, 30);
  });
}
