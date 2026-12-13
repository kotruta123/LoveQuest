import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/catalog.dart';
import 'package:hugshuffle/cupid.dart';
import 'package:hugshuffle/ui.dart';

void main() {
  const provider = OfflineCupid();

  test('Every Cupid prompt has several distinct suggestions', () {
    for (final request in CupidRequest.values) {
      final ideas = provider.suggestions(request);
      expect(ideas.length, greaterThanOrEqualTo(3), reason: request.name);
      expect(ideas.map((i) => i.text).toSet(), hasLength(ideas.length));
    }
  });

  test('Free, remote and five-minute filters respect the catalog', () {
    for (final idea in provider.suggestions(CupidRequest.free)) {
      expect(dates.singleWhere((d) => d.title == idea.title).cost, 0);
    }
    for (final idea in provider.suggestions(CupidRequest.remote)) {
      expect(dates.singleWhere((d) => d.title == idea.title).setting, 'Remote');
    }
    for (final idea in provider.suggestions(CupidRequest.quick)) {
      expect(
        challenges.singleWhere((c) => c.text == idea.text).minutes,
        lessThanOrEqualTo(5),
      );
    }
  });

  testWidgets('Cycling, editing and switching categories keep drafts local', (
    tester,
  ) async {
    Future<void> tap(String label) async {
      final target = find.text(label).first;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      MaterialApp(theme: style(true), home: const CupidScreen()),
    );
    await tester.pumpAndSettle();
    final first = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data;
    await tap('Another');
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      isNot(first),
    );
    await tap('Love note');
    await tap('Edit');
    await tester.enterText(
      find.byType(TextFormField),
      'Keep this in our draft.',
    );
    await tap('Use draft');
    expect(find.text('Keep this in our draft.'), findsOneWidget);
    await tap('Find words');
    await tap('Love note');
    expect(find.text('Keep this in our draft.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
