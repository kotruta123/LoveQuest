import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/alerts.dart';
import 'package:hugshuffle/store.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('quiet time crosses midnight and respects the daylight saving jump', () {
    zones.initializeTimeZones();
    final zone = tz.getLocation('America/New_York');
    final late = tz.TZDateTime(zone, 2026, 3, 7, 23, 45);
    final target = tz.TZDateTime(zone, 2026, 3, 8, 8);
    expect(afterQuiet(late, 22, 8), target);
    expect(target.difference(late), const Duration(hours: 7, minutes: 15));
    expect(afterQuiet(tz.TZDateTime(zone, 2026, 3, 8, 7), 22, 8), target);
    expect(afterQuiet(target, 22, 8), target);
    expect(afterQuiet(late, 12, 12), late);
    expect(quiet(11, 11, 14), isTrue);
    expect(quiet(14, 11, 14), isFalse);
    expect(quiet(21, 22, 8), isFalse);
  });

  test('calendar exports private blocks with UTC times and unique IDs', () {
    final time = DateTime.utc(2030, 8, 13, 2, 30);
    final file = calendarFile([time, time]);
    expect(
      file,
      contains('DTSTART:20300813T023000Z\r\nDTEND:20300813T033000Z'),
    );
    expect(file, contains('CLASS:PRIVATE'));
    expect(file, endsWith('END:VCALENDAR\r\n'));
    expect(
      file.split('\r\n').where((l) => l.startsWith('UID:')).toSet().length,
      2,
    );
  });

  test(
    'plans and widgets omit private content, completed plans and stale dates',
    () {
      final q = Quest();
      q.data['adventurePlans'] = [
        {'when': '2120-02-20', 'title': 'secret'},
        {'when': '2020-02-20'},
        {'when': '2119-02-20', 'done': true},
        {'when': null},
        {'when': '2118-02-20T14:00:00'},
      ];
      expect(plans(q), [DateTime(2118, 2, 20, 14), DateTime(2120, 2, 20)]);
      expect(widgetText(q, 6), 'Next date • 2118-02-20');
      expect(widgetText(q, 0), 'Time for two');
      expect(widgetText(q, 1), 'Time for two');
      expect(
        nextBirthday('2010-01-03', DateTime(2025, 1, 4)),
        DateTime(2026, 1, 3),
      );
      expect(
        nextBirthday('2010-01-03', DateTime(2025, 1, 3, 14)),
        DateTime(2025, 1, 3),
      );
    },
  );

  testWidgets('guest mode starts without calling a notification provider', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AlertsScreen())),
    );
    expect(find.text('Reminders & widgets'), findsOneWidget);
    expect(find.textContaining('Schedule a date'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
