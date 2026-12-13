import 'package:hugshuffle/game_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/games.dart';
import 'package:hugshuffle/game_decks.dart';

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  test('decks have sufficient variety and choices', () {
    expect(gameTitles.toSet(), hasLength(20));
    expect(gameRules, hasLength(gameTitles.length));
    for (int g = 0; g < gameTitles.length; g++) {
      final cards = dealGame(g, 'A', 'B');
      expect(cards, isNotEmpty);
      for (final c in cards) {
        expect(c.question, isNotEmpty);
        expect(c.picks.toSet(), hasLength(c.picks.length));
      }
      if ([0, 1, 2, 3, 4, 7, 8, 9, 12, 13, 14, 15, 16, 17, 19].contains(g)) {
        expect(cards.length, greaterThanOrEqualTo(roundsFor(g)));
      }
      if (g == 17) expect(cards.every((c) => c.picks.length == 5), isTrue);
    }
  });

  for (int id = 0; id < gameTitles.length; id++) {
    testWidgets('${gameTitles[id]} can finish all rounds on a phone', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      int completed = 0;
      Future<void> choose(String s) => tap(t, find.text(s).last);
      Future<void> option() => tap(t, find.byType(OutlinedButton).first);
      Future<void> primary() => tap(t, find.byType(FilledButton).first);
      Future<void> enter(String s, [int index = 0]) async {
        await t.enterText(find.byType(TextField).at(index), s);
        await t.pumpAndSettle();
      }

      Future<void> handOff() async {
        expect(find.textContaining('Pass to '), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(find.textContaining('Secret answer 123'), findsNothing);
        await primary();
      }

      await t.pumpWidget(
        MaterialApp(
          home: GameScreen(
            index: id,
            a: 'Sky',
            b: 'Jo',
            onWin: () => completed++,
          ),
        ),
      );
      await choose('Start game');
      final count = roundsFor(id);
      for (int round = 0; round < count; round++) {
        final game = id == 19 ? championship[round] : id;
        switch (game) {
          case 0:
          case 1:
          case 2:
          case 3:
          case 16:
            await option();
            await handOff();
            await option();
          case 4:
            await choose('Truth');
            await choose('Done!');
          case 5:
            await enter('First');
            await enter('Second', 1);
            await enter('Secret answer 123', 2);
            await primary();
            await handOff();
            await option();
          case 6:
          case 9:
            await enter('Secret answer 123');
            await enter('Clue', 1);
            await primary();
            await handOff();
            expect(find.textContaining('Secret answer 123'), findsNothing);
            await enter('Match');
            await primary();
            await primary();
          case 7:
            await option();
          case 8:
            await enter('Secret answer 123');
            await primary();
            await handOff();
            expect(find.textContaining('Secret answer 123'), findsNothing);
            await enter('Second');
            await primary();
          case 10:
            for (int i = 0; i < 3; i++) {
              await tap(t, find.byType(TextButton).at(i));
            }
            await choose('Bingo!');
          case 11:
            await option();
            await choose('We did it!');
          case 12:
            await t.drag(find.byType(SketchPad), const Offset(50, 20));
            await t.pumpAndSettle();
            await primary();
            await handOff();
            await enter('Match');
            await primary();
            await primary();
          case 13:
            final clue = dealGame(
              13,
              'Sky',
              'Jo',
            ).singleWhere((c) => find.text(c.question).evaluate().isNotEmpty);
            await primary();
            await handOff();
            await primary();
            await enter('00');
            await primary();
            expect(find.textContaining('Still locked'), findsOneWidget);
            await enter(clue.picks[2]);
            await primary();
          case 14:
            await primary();
            await handOff();
            await primary();
            await primary();
          case 15:
            await primary();
            await handOff();
            await primary();
          case 17:
            for (int i = 0; i < 5; i++) {
              await option();
            }
            await primary();
            await handOff();
            for (int i = 0; i < 5; i++) {
              await option();
            }
            await primary();
          case 18:
            await enter('Line $round');
            await primary();
        }
        expect(completed, round == count - 1 ? 1 : 0);
        await choose(round == count - 1 ? 'See results' : 'Next round');
      }
      await choose('Play again');
      expect(completed, 1);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
