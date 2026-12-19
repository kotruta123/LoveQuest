import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/game_night.dart';
import 'package:hugshuffle/games.dart';
import 'package:hugshuffle/store.dart';

void main() {
  test(
    'choice order, progress, duplicate rounds and daily reward survive serialization',
    () {
      final q = Quest();
      beginNight(q, [1, 1, 99, -1]);
      expect(nightQueue(q), isEmpty);
      beginNight(q, [1, 5, 3]);
      completeNightGame(q, 3);
      expect(nightStep(q), 0);
      completeNightGame(q, 1);
      completeNightGame(q, 1);
      final resumed = Quest()..data = jsonDecode(jsonEncode(q.data));
      expect(nightStep(resumed), 1);
      completeNightGame(resumed, 5);
      completeNightGame(resumed, 3);
      expect(resumed.xp, 30);
      completeNightGame(resumed, 3);
      expect(resumed.xp, 30);
      resumed.data.remove('nightQueue');
      beginNight(resumed, [1, 2]);
      completeNightGame(resumed, 1);
      completeNightGame(resumed, 2);
      expect(resumed.xp, 30);
    },
  );

  testWidgets(
    'favorites, a game night and one scrapbook recap on a compact screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 820);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final q = Quest();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [quest.overrideWith((ref) => q)],
          child: const MaterialApp(home: Scaffold(body: GameLibrary())),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await Scrollable.ensureVisible(tester.element(f), alignment: 0.42);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      // The library is lazy and rail heights depend on locale and text scale.
      for (
        var n = 0;
        n < 12 && find.byTooltip('Add favorite').evaluate().isEmpty;
        n++
      ) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      await tap(find.byTooltip('Add favorite').first);
      expect(favoriteGames(q), [0]);
      await tap(find.text('Favorites'));
      expect(find.text(gameTitles.first), findsOneWidget);
      expect(find.text(gameTitles[1]), findsNothing);
      await tap(find.text('Plan a game night'));
      await tap(find.text('Get closer'));
      await tap(find.byTooltip('Move up').last);
      await tap(find.text('Start game night'));
      expect(nightQueue(q), [0, 8, 6]);
      await tap(find.text('Play next'));
      expect(find.byType(GameScreen), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).last).pop();
      await tester.pumpAndSettle();
      expect(nightStep(q), 0);
      for (final id in nightQueue(q)) {
        completeNightGame(q, id);
      }
      await tester.pumpAndSettle();
      await tap(find.text('Save as a memory'));
      expect(q.data['memories'], hasLength(1));
      expect(find.text('In your scrapbook'), findsOneWidget);
      await tap(find.text('New game night'));
      expect(nightQueue(q), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
