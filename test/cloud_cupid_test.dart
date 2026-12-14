import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/cloud_cupid.dart';

void main() {
  test('all categories have multiple local alternatives', () {
    for (final option in CupidIntent.values) {
      expect(option.template(0), isNotEmpty);
      expect(option.template(1), isNot(equals(option.template(0))));
      expect(option.template(100), isNotEmpty);
    }
  });
  testWidgets('AI is opt-in and disabled without a model or account', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: CloudCupid()));
    await t.pumpAndSettle();
    expect(find.text('Offline template'), findsOneWidget);
    for (final option in ['Cloud AI', 'On this device']) {
      expect(
        t
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, option))
            .onSelected,
        isNull,
      );
    }
    expect(find.text('Generate an idea'), findsNothing);
  });
}
