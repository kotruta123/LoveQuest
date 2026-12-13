import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hugshuffle/catalog.dart';
import 'package:hugshuffle/main.dart';
import 'package:hugshuffle/store.dart';

void main() {
  test('catalog coverage, day rotation and idempotent rewards', () {
    expect(
      questions.map((e) => e.text).toSet().length,
      greaterThanOrEqualTo(200),
    );
    expect(
      challenges.map((e) => e.text).toSet().length,
      greaterThanOrEqualTo(100),
    );
    expect(dates.map((e) => e.title).toSet().length, greaterThanOrEqualTo(100));
    final q = Quest();
    expect(q.question, 0);
    q.award('a', 100);
    q.award('a', 100);
    expect(q.level, 1);
    expect(q.xp, 100);
    expect(q.streak, 1);
  });
  test('real local box survives close and reopen', () async {
    final dir = await Directory.systemTemp.createTemp('lq');
    try {
      Hive.init(dir.path);
      final q = Quest(await Hive.openBox<String>('game'));
      q.data['a'] = 'Elena';
      q.data['memories'].add({'body': 'A walk'});
      q.award('question:$today', 10);
      await q.box!.close();
      final copy = Quest(await Hive.openBox<String>('game'));
      expect(copy.a, 'Elena');
      expect(copy.data['memories'].first['body'], 'A walk');
      expect(copy.xp, 10);
      await copy.box!.close();
    } finally {
      await dir.delete(recursive: true);
    }
  });
  testWidgets(
    'guest to reveal to saved memory across phone and desktop layouts',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final q = Quest();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [quest.overrideWith((ref) => q)],
          child: const HugShuffle(),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        final f = find.text(text);
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap('Answer');
      await tester.enterText(find.byType(TextField), 'Our trip');
      await tap('Hide & pass');
      expect(find.text('Our trip'), findsNothing);
      expect(q.data['history'], isEmpty);
      await tap('I’m Player 2');
      expect(find.text('Our trip'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Our picnic');
      await tap('Reveal both answers');
      expect(find.text('Our trip'), findsOneWidget);
      expect(find.text('Our picnic'), findsOneWidget);
      await tap('Save as a memory');
      expect(q.xp, 25);
      expect(q.data['memories'], hasLength(1));
      await tap('Done');
      await tap('See answers');
      expect(find.text('In your scrapbook'), findsOneWidget);
      await tap('Done');
      for (final width in [320.0, 390.0, 850.0, 940.0, 1360.0]) {
        tester.view.physicalSize = Size(width, 980);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      for (final name in ['Play', 'Adventures', 'Memories', 'Us', 'Home']) {
        await tap(name);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
