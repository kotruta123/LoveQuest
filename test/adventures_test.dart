import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/adventures.dart';
import 'package:hugshuffle/catalog.dart';

void main() {
  late Map<String, dynamic> data;
  late List<String> awards;

  setUp(() {
    data = {'a': 'Rae', 'b': 'Lee', 'earned': <String, dynamic>{}};
    awards = [];
  });

  Future<void> show(WidgetTester tester, {int tab = 0}) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Adventures(
            data: data,
            start: tab,
            initialChallenge: 1,
            save: () {},
            award: (key, xp) {
              awards.add(key);
              data['earned'][key] = xp;
            },
          ),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text).first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  test('filters apply to both partners, including free remote ideas', () {
    final hits = filterDates(budget: 0, setting: 'Remote', minutes: 120);
    expect(hits, isNotEmpty);
    for (final i in hits) {
      expect(dates[i].cost, 0);
      expect(dates[i].minutes, lessThanOrEqualTo(120));
      expect(dates[i].setting, 'Remote');
    }
    expect(filterDates(allowed: [hits.last]), [hits.last]);
    expect(filterDates(allowed: []), isEmpty);
    expect(challengeKey(1, DateTime(2026, 3, 8)), 'challenge:1:2026-03-08');
  });

  testWidgets('a featured challenge can be rewarded once per day', (
    tester,
  ) async {
    await show(tester, tab: 3);
    expect(find.text(challenges[1].text), findsOneWidget);
    await tap(tester, 'Complete  +30 XP');
    expect(awards, [challengeKey(1, DateTime.now())]);
    expect(data['earned'][awards.first], 30);
    expect(find.text('Completed today'), findsOneWidget);
    expect(find.text('Complete  +30 XP'), findsNothing);
  });

  testWidgets('only mutual likes are retained across the pass screen', (
    tester,
  ) async {
    await show(tester);
    await tap(tester, 'Date match');
    await tap(tester, 'I’m ready');
    for (var n = 0; n < 5; n++) {
      await tap(tester, n == 0 ? 'Like' : 'Pass');
    }
    expect(find.text('Lee, your turn'), findsOneWidget);
    expect(data['adventureMatches'] ?? [], isEmpty);
    await tap(tester, 'I’m ready');
    for (var n = 0; n < 5; n++) {
      await tap(tester, 'Like');
    }
    expect(find.text('It’s a date!'), findsOneWidget);
    expect(data['adventureMatches'], hasLength(1));
    await tap(tester, 'Done');
  });

  testWidgets('save an idea, filter to saved ideas, remove it', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Save date idea').first);
    await tester.pumpAndSettle();
    expect(data['adventureFavorites'], [0]);
    await tap(tester, 'Filters');
    await tap(tester, 'Saved');
    await tap(tester, 'Apply filters');
    expect(find.text('Surprise me'), findsNothing);
    await tester.tap(find.byTooltip('Remove from saved').first);
    await tester.pumpAndSettle();
    expect(find.text('No dates here yet'), findsOneWidget);
    expect(data['adventureFavorites'], isEmpty);
  });

  testWidgets('create, complete and review a bucket list goal', (tester) async {
    await show(tester, tab: 2);
    await tap(tester, 'Add goal');
    await tester.enterText(find.byType(TextFormField).first, 'See the sea');
    await tap(tester, 'Save');
    await tap(tester, 'See the sea');
    await tap(tester, 'Complete goal');
    expect(data['adventureGoals'].single['done'], isTrue);
    expect(find.text('See the sea'), findsOneWidget);
  });

  testWidgets('plan a date and view the highlighted day on the calendar', (
    tester,
  ) async {
    await show(tester);
    await tap(tester, 'Plan date');
    await tap(tester, 'Pick date and time');
    await tap(tester, 'OK');
    await tap(tester, 'OK');
    await tap(tester, 'Save');
    expect(data['adventurePlans'].single['title'], dates.first.title);
    expect(find.text('Date plans'), findsOneWidget);
    await tester.tap(find.byTooltip('Show calendar'));
    await tester.pumpAndSettle();
    await tap(tester, DateTime.now().day.toString());
    await tap(tester, 'Complete date  +50 XP');
    expect(awards.single, startsWith('date:'));
    expect(data['earned'][awards.first], 50);
    expect(data['adventurePlans'].single['done'], isTrue);
  });
}
