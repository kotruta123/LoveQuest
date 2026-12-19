import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/pocket_dates.dart';
import 'package:hugshuffle/pocket_deck.dart';
import 'package:hugshuffle/ui.dart';

Future<void> launch(
  WidgetTester tester,
  Widget body, {
  bool large = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 740);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      theme: style(large),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(large ? 1.4 : 1)),
        child: child!,
      ),
      home: body,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, String label) async {
  final target = find.text(label);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      235,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 15,
    );
  }
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.45);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  test(
    '48 stable public activity codes, no private state and valid time filters',
    () {
      final prompts = <String>{};
      for (int i = 0; i < 48; i++) {
        final card = PocketCard.fromId(i)!;
        expect(card.kind.steps, hasLength(4));
        expect(card.kind.cards, hasLength(8));
        expect(PocketCard.parse(card.code.toLowerCase())!.id, i);
        prompts.add(card.prompt);
      }
      expect(prompts, hasLength(48));
      for (final bad in [
        'PD1-00',
        'PD1-49',
        'PD1-212',
        'PD2-01',
        '01',
        'HS1A.invalid',
      ]) {
        expect(PocketCard.parse(bad), isNull);
      }
      expect(pocketOptions(2, 'Play'), isEmpty);
      expect(pocketOptions(5, 'Unwind'), [
        PocketKind.echo,
        PocketKind.postcard,
      ]);
      expect(pocketOptions(0, 'Any mood'), hasLength(6));
    },
  );
  testWidgets(
    'private picks disappear on handoff and only a shared pick opens',
    (t) async {
      await launch(t, const PocketDates());
      Future<void> tap(String label) => press(t, label);
      await tap('Match privately');
      await tap('Little things');
      await tap('Good news club');
      await tap('Hide & pass');
      expect(find.text('Good news club'), findsNothing);
      expect(find.text('Little things'), findsNothing);
      await tap('Choose my activities');
      await tap('Little things');
      await tap('Find our match');
      expect(find.text('Little things'), findsOneWidget);
      expect(find.text('Good news club'), findsNothing);
      final seen = <String>{};
      for (int i = 0; i < 8; i++) {
        final guide = t.widget<PocketGuide>(find.byType(PocketGuide));
        expect(seen.add(guide.card.code), isTrue);
        if (i < 7) await tap('Different card');
      }
      for (int i = 0; i < 3; i++) {
        await tap('Next step');
      }
      await tap('Finish together');
      await tap('Back to pocket dates');
      expect(find.text('Match privately'), findsOneWidget);
    },
  );
  testWidgets('a mismatch can be cleared with no indication of either choice', (
    t,
  ) async {
    await launch(t, const PocketDates());
    for (final text in [
      'Match privately',
      'Good news club',
      'Hide & pass',
      'Choose my activities',
      'Echo back',
      'Find our match',
    ]) {
      await press(t, text);
    }
    expect(find.text('Different moods today'), findsOneWidget);
    expect(find.text('Echo back'), findsNothing);
    await press(t, 'Clear picks and leave matching');
    await press(t, 'Match privately');
    await t.scrollUntilVisible(
      find.text('Hide & pass'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Hide & pass'),
          )
          .onPressed,
      isNull,
    );
  });
  testWidgets(
    'a partner can enter a valid card code on a narrow large-text phone',
    (t) async {
      await launch(t, const PocketDates(), large: true);
      await press(t, 'Enter card code');
      await t.enterText(find.byType(TextField), 'PD1-00');
      await press(t, 'Open card');
      expect(find.text('Use PD1-01 through PD1-48'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'pd1-48');
      await press(t, 'Open card');
      expect(find.text(PocketCard.fromId(47)!.prompt), findsOneWidget);
      expect(find.text('Different card'), findsNothing);
      await press(t, 'Next step');
      expect(find.textContaining('Your turn'), findsOneWidget);
      await press(t, 'Stop for now');
      expect(find.byType(PocketDates), findsOneWidget);
    },
  );
  testWidgets('paired controls send only explicit step-bound actions', (
    t,
  ) async {
    final log = <String>[];
    final state = <String, dynamic>{
      'id': 'room',
      'activity': 3,
      'step': -1,
      'host': false,
      'ready': false,
    };
    Future<void> show() async {
      await launch(
        t,
        Scaffold(
          body: ListView(
            children: [
              PocketRoom(
                room: state,
                partner: 'Lee',
                act: (op, args) async {
                  log.add(op);
                  expect(args, {
                    'room_id': 'room',
                    'expected_step': state['step'],
                  });
                },
              ),
            ],
          ),
        ),
        large: true,
      );
    }

    await show();
    await press(t, 'Join date');
    state['step'] = 0;
    await show();
    await press(t, 'Ready');
    state['ready'] = true;
    await show();
    await press(t, 'I need more time');
    await press(t, 'End for both');
    expect(log, ['join', 'ready', 'hold', 'leave']);
  });
}
