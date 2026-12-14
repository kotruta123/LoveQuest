import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hugshuffle/privacy.dart';
import 'package:hugshuffle/store.dart';

class _LockedBox extends Fake implements Box<String> {
  @override
  bool containsKey(dynamic key) => key == 'pin';

  @override
  String? get(dynamic key, {String? defaultValue}) =>
      key == 'biometric' ? 'yes' : defaultValue;
}

void main() {
  test('restore resets device permissions and rejects broken saved data', () {
    final diary = Quest.fresh()
      ..['notifications'] = {'daily': true}
      ..['widget'] = 4
      ..['memories'] = [
        {'date': today, 'title': 'Anniversary', 'body': 'Our walk'},
      ];
    final restored = readSharedData(jsonEncode(diary));
    expect(restored.containsKey('notifications'), isFalse);
    expect(restored.containsKey('widget'), isFalse);
    expect(restored['memories'], diary['memories']);
    for (final change in [
      {
        'earned': {'first': -5},
      },
      {'since': '2026-02-30'},
      {
        'fixedQuestion': {'day': today, 'id': -1},
      },
      {
        'active': [42],
      },
      {
        'adventurePlans': [
          {'when': 'bad timestamp'},
        ],
      },
      {
        'memories': [{}],
      },
      {'topics': false},
    ]) {
      expect(
        () => readSharedData(jsonEncode({...diary, ...change})),
        throwsFormatException,
      );
    }
  });

  testWidgets('a PIN requires six to sixteen digits and confirmation', (
    tester,
  ) async {
    String? pin;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              pin = await passphrase(
                context,
                'Set app PIN',
                create: true,
                pin: true,
              );
            },
            child: const Text('Set PIN'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Set PIN'));
    await tester.pumpAndSettle();
    for (final pair in [
      ('12345', '12345'),
      ('a23456', 'a23456'),
      ('12345678901234567', '12345678901234567'),
      ('123456', '123457'),
      ('123456', '123456'),
    ]) {
      await tester.enterText(find.byType(TextField).first, pair.$1);
      await tester.enterText(find.byType(TextField).last, pair.$2);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      if (pin == null) {
        expect(find.textContaining('both entries match'), findsOneWidget);
      }
    }
    expect(pin, '123456');
  });

  testWidgets(
    'a late biometric result cannot unlock a new foreground session',
    (tester) async {
      final result = Completer<bool>();
      const channel = MethodChannel('plugins.flutter.io/local_auth');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'authenticate');
        expect(call.arguments['biometricOnly'], isTrue);
        return result.future;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final q = Quest(_LockedBox());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [quest.overrideWith((_) => q)],
          child: const AppGate(
            child: MaterialApp(home: Text('Private content')),
          ),
        ),
      );
      void switchApp() {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
      }

      expect(find.text('Private content'), findsNothing);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Use biometrics'));
      await tester.pump();
      expect(find.text('Checking…'), findsOneWidget);
      switchApp();
      result.complete(true);
      await tester.pumpAndSettle();
      expect(find.text('Private content'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      await tester.tap(find.text('Use biometrics'));
      await tester.pumpAndSettle();
      expect(find.text('Private content'), findsOneWidget);
      switchApp();
      await tester.pumpAndSettle();
      expect(find.text('Private content'), findsNothing);
      expect(find.text('HugShuffle is locked'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  const phrase = 'a separate long private phrase 🤍';
  test(
    'encrypted backup round trip, randomized salt and tamper rejection',
    () async {
      final diary = Quest.fresh()..['a'] = 'Mía 🌙';
      final plain = jsonEncode(diary);
      final saved = await seal(plain, phrase, 'backup');
      final record = jsonDecode(saved);
      expect(saved, isNot(contains(diary['a'])));
      expect(saved, isNot(contains(phrase)));
      expect(jsonDecode(await unseal(saved, phrase, 'backup')), equals(diary));
      final second = jsonDecode(await seal(plain, phrase, 'backup'));
      expect(record['salt'], isNot(second['salt']));
      expect(record['payload'], isNot(second['payload']));
      final payload = base64Decode(record['payload']);
      payload[12] ^= 1;
      record['payload'] = base64Encode(payload);
      await expectLater(
        unseal(jsonEncode(record), phrase, 'backup'),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'journal rejects another partner and a wrong passphrase',
    () async {
      final encrypted = await seal('my private note', phrase, 'journal-a');
      await expectLater(
        unseal(encrypted, phrase, 'journal-b'),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
      await expectLater(
        unseal(encrypted, 'wrong password', 'journal-a'),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
