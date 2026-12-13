import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/memories.dart';

void main() {
  late Map<String, dynamic> data;
  late int points;
  late int writes;

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Memories(
            data: data,
            save: () => writes++,
            award: (id, xp) {
              expect(id, startsWith('memory:'));
              points += xp;
              writes++;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.pumpAndSettle();
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  setUp(() {
    data = {'a': 'Anya', 'b': 'Finn', 'memories': <dynamic>[]};
    writes = points = 0;
  });

  testWidgets(
    'Add, edit, favorite, search and remove a memory without duplicate XP',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 1240);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await start(tester);
      await tap(tester, find.text('Add memory'));
      await tester.enterText(find.byType(TextFormField).first, 'Rainy day');
      await tester.enterText(
        find.byType(TextFormField).last,
        'We danced in puddles',
      );
      await tap(tester, find.text('Save memory'));
      expect(points, 15);
      expect(writes, 1);
      expect(
        jsonDecode(jsonEncode(data))['memories'].single['title'],
        'Rainy day',
      );

      await tap(tester, find.byTooltip('Add to favorites'));
      await tap(tester, find.byTooltip('Favorites only'));
      expect(data['memories'].single['favorite'], isTrue);

      await tap(tester, find.text('Rainy day'));
      await tap(tester, find.byTooltip('Edit'));
      await tester.enterText(
        find.byType(TextFormField).first,
        'Dancing in the rain',
      );
      await tap(tester, find.text('Save memory'));
      expect(points, 15);
      expect(data['memories'].length, 1);
      await tester.enterText(find.byType(TextField), 'snow');
      await tester.pumpAndSettle();
      expect(find.text('Dancing in the rain'), findsNothing);
      await tester.enterText(find.byType(TextField), 'PUDDLES');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Dancing in the rain'));
      await tap(tester, find.byTooltip('Delete'));
      await tap(tester, find.text('Delete'));
      expect(data['memories'], isEmpty);
      expect(points, 15);
    },
  );

  testWidgets('Sealed capsules stay out of search, reader and recap', (
    tester,
  ) async {
    data['memories'] = [
      {
        'id': '1',
        'date': '2023-04-21',
        'title': 'Open later',
        'body': 'About the kitten',
        'opens': '2100-01-02',
        'type': 'capsule',
      },
      {
        'id': '2',
        'date': '2023-04-22',
        'title': 'We opened this',
        'body': 'Our plans',
        'opens': '2023-06-05',
        'type': 'capsule',
      },
    ];
    await start(tester);
    await tap(tester, find.text('Capsules'));
    expect(find.text('About the kitten'), findsNothing);
    expect(find.text('Our plans'), findsOneWidget);
    await tap(tester, find.text('Open later'));
    expect(find.text('About the kitten'), findsNothing);
    expect(find.byTooltip('Edit'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kitten');
    await tester.pumpAndSettle();
    expect(find.text('Open later'), findsNothing);
    await tap(tester, find.text('Yearly recap'));
    expect(find.text('Open later'), findsNothing);
    expect(find.text('We opened this'), findsOneWidget);
  });

  testWidgets(
    'Letters save a prompt, author and stationery on a small screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await start(tester);
      await tap(tester, find.text('Letters'));
      await tap(tester, find.text('Write a letter'));
      await tap(tester, find.text('Finn'));
      await tap(tester, find.text('Sky'));
      await tester.enterText(find.byType(TextFormField).first, 'A letter');
      await tap(tester, find.text('Anniversary'));
      await tap(tester, find.text('Save letter'));
      final entry = data['memories'].single;
      expect(entry['author'], 'Finn');
      expect(entry['body'], contains('one moment'));
      expect(entry['paper'], 2);
      expect(entry['type'], 'letter');
      await tap(tester, find.text('A letter'));
      expect(find.textContaining('From Finn'), findsOneWidget);
    },
  );
}
