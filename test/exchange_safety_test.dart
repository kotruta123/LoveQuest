import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hugshuffle/letter_exchange.dart';
import 'package:hugshuffle/play_by_chat.dart';
import 'package:hugshuffle/privacy.dart';
import 'package:hugshuffle/store.dart';

class _Local extends Fake implements Box<String> {
  final records = <String, String>{};
  @override
  String? get(dynamic key, {String? defaultValue}) =>
      records[key] ?? defaultValue;
  @override
  Future<void> put(dynamic key, String value) async {
    records[key] = value;
  }

  @override
  Future<void> delete(dynamic key) async {
    records.remove(key);
  }
}

void main() {
  test('only shared fields travel in either direction', () {
    final shared = Quest.fresh()
      ..['earned'] = {'arcade:example': 15}
      ..['extra'] = {'keep': true};
    final diary = {
      ...shared,
      for (final key in [
        'pin',
        'biometric',
        'journal-a',
        'journal-b',
        'chatExchange',
        'partnerAlertOwner',
        'remote-draft:example',
        'notifications',
        'widget',
      ])
        key: 'device only',
    };
    expect(sharedBackupData(diary), shared);
    expect(readSharedData(jsonEncode(diary)), shared);
    expect(diary['notifications'], 'device only');
  });

  test(
    'input size is enforced while reading instead of trusting file metadata',
    () async {
      final encoded = utf8.encode('🌿');
      expect(
        await readBackupStream(
          Stream.fromIterable([encoded.take(2).toList(), encoded.sublist(2)]),
        ),
        '🌿',
      );
      final block = Uint8List(1024 * 1024);
      var chunksRead = 0;
      Stream<List<int>> chunks() async* {
        for (var i = 0; i < 40; i++) {
          chunksRead++;
          yield block;
        }
      }

      await expectLater(readBackupStream(chunks()), throwsFormatException);
      expect(chunksRead, 33);
    },
  );

  test('reject unreadable entries and fill missing text on old memories', () {
    final diary = Quest.fresh();
    final old = {'title': 'Example', 'date': today};
    Map<String, dynamic> read(Map<String, dynamic> extra) =>
        readSharedData(jsonEncode({...diary, ...extra}));
    expect(
      read({
        'memories': [old],
      })['memories'].single['body'],
      '',
    );
    for (final extra in [
      {'portraita': -1},
      {'portraitb': 'not a photo'},
      {'petRoom': 200},
      {
        'owned': ['invalid'],
      },
      {
        'custom': [{}],
      },
      {
        'adventureGoals': [
          {
            'title': 'Goal',
            'detail': '',
            'steps': [null],
          },
        ],
      },
      {
        'gameHistory': [
          {'game': -1, 'date': today},
        ],
      },
      {
        'history': [
          {'date': today},
        ],
      },
      {
        'memories': [
          {...old, 'photo': 'bad!'},
        ],
      },
      {
        'memories': [
          {...old, 'type': 'letter', 'paper': -1},
        ],
      },
      {
        'memories': [
          {...old, 'type': 'capsule', 'opens': 'broken'},
        ],
      },
    ]) {
      expect(() => read(extra), throwsFormatException);
    }
  });

  test('saved replies and reveals must still fit the UTF-8 answer', () async {
    final invite = await LetterExchange.start(4, '🌿🌿');
    final reply = await LetterExchange.join(invite.outgoing!, '字字');
    final reveal = await invite.receive(reply.outgoing!);
    for (final state in [reply, reveal]) {
      final code = state.outgoing!;
      final bytes = base64Url.decode(code.substring(5));
      final cut =
          code.substring(0, 5) +
          base64Url.encode(bytes.sublist(0, bytes.length - 1));
      expect(
        () => LetterExchange.fromJson({...state.toJson(), 'outgoing': cut}),
        throwsFormatException,
      );
      expect(LetterExchange.fromJson(state.toJson()).mine, state.mine);
    }
  });

  testWidgets('an older screen cannot overwrite or erase a newer guest round', (
    tester,
  ) async {
    final box = _Local();
    final newer = jsonEncode(
      (await LetterExchange.start(0, 'example')).toJson(),
    );
    Future<void> open() async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [quest.overrideWith((_) => Quest(box))],
          child: const MaterialApp(home: PlayByChat()),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(String label) async {
      final action = find.text(label);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
    }

    await open();
    await tester.enterText(find.byType(TextField), 'Draft');
    box.records['chatExchange'] = newer;
    await tap('Create invitation');
    expect(box.records['chatExchange'], newer);
    expect(find.textContaining('saved round changed'), findsOneWidget);
    box.records['chatExchange'] = 'damaged';
    await open();
    box.records['chatExchange'] = newer;
    await tap('Clear this round');
    await tap('Clear round');
    expect(box.records['chatExchange'], newer);
    expect(find.textContaining('saved round changed'), findsOneWidget);
  });
}
