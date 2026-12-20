import 'package:hugshuffle/atlas.dart';
import 'dart:convert';
import 'package:hugshuffle/room_cipher.dart';
import 'package:hugshuffle/spaces.dart';
import 'package:hugshuffle/places.dart';
import 'package:hugshuffle/pocket_deck.dart';
import 'package:hugshuffle/store.dart';
import 'package:hugshuffle/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show FlutterMap;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hugshuffle/duo.dart';
import 'package:hugshuffle/duo_state.dart';
import 'package:hugshuffle/languages.dart';
import 'package:hugshuffle/translations.dart';
import 'package:hugshuffle/ui.dart';

Widget app(Widget child, Locale locale) => ProviderScope(
  child: MaterialApp(
    locale: locale,
    supportedLocales: appLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: style(false),
    home: child,
  ),
);
void main() {
  test('eight languages and consistent game actions', () {
    expect(appLocales.map((l) => l.languageCode), [
      'en',
      'es',
      'pt',
      'fr',
      'de',
      'it',
      'ru',
      'ro',
    ]);
    List<String> slots(String text) =>
        RegExp(r'\{[^{}]+\}').allMatches(text).map((m) => m.group(0)!).toList()
          ..sort();
    for (final entry in translations.entries) {
      final variants = entry.value;
      expect(variants, hasLength(appLocales.length - 1), reason: entry.key);
      for (var i = 0; i < variants.length; i++) {
        final field = '${appLocales[i + 1].languageCode} · ${entry.key}';
        expect(variants[i].trim(), isNotEmpty, reason: field);
        expect(slots(variants[i]), slots(entry.key), reason: field);
      }
    }
    expect(bestLanguage([const Locale('nl'), const Locale('ro', 'RO')]), 'ro');
    for (final key in [
      ...duoTitles,
      ...duoRules,
      ...pictures,
      ...inks,
      ...reactions,
      'Join a room',
      '10 games for two',
      ...stickerLabels,
      ...placeTypes,
      'Chat & maps',
      'Shame map',
      'Our map',
      'Show when I’m online',
      'Send read receipts',
      'Show when I’m typing',
      'Share for 15 minutes',
      'Stop sharing',
      'Play sounds',
      'Create account',
      'Forgot your password?',
      'Load map',
      'What would you say to a friend?',
      'Play for two',
      'Your turn',
      '{player} wins!',
      'Room code',
      'End for both',
    ]) {
      expect(translations[key], hasLength(7), reason: key);
    }
    expect(
      translate('ru', 'Turn · {player}', {'player': 'A{n}'}),
      'Сейчас ходит A{n}',
    );
    expect(parseInvite(roomSecret()), hasLength(32));
    expect(parseInvite('test'), isNull);
  });
  test('all games can finish, illegal moves and replay are blocked', () {
    for (int id = 0; id < 6; id++) {
      final game = DuoGame(id, 42);
      final turns = [
        [0, 1, 3, 5],
        [3, 3, 3, 3, 3],
        [9, 8, 4, 0, 1, 2, 3, 7, 11, 15, 14, 13, 12],
        List.generate(16, (i) => i),
        [0, 1, 2, 0, 0, 1],
        List.generate(16, (i) => i + 16 * (i % 4)),
      ];
      expect(game.can(-1), false);
      for (final move in turns[id]) {
        if (game.done) break;
        game.play(move);
        expect(game.turn, game.count % 2);
      }
      expect(game.done, true, reason: duoTitles[id]);
      expect(() => game.play(1), throwsArgumentError);
    }
    for (var seed = 0; seed < 512; seed += 17) {
      final g = DuoGame(0, seed);
      for (var i = 0; i < 9 && !g.done; i++) {
        g.play(g.hint);
      }
      expect(g.done, true);
      expect(DuoGame(3, seed).shells.toSet(), hasLength(3));
    }
  });
  test(
    'localized prompts, codes and daily rotation survive language changes',
    () {
      for (final k in PocketKind.values) {
        for (final t in [k.title, k.summary, ...k.cards, ...k.steps]) {
          expect(translations[t], hasLength(7), reason: t);
        }
      }
      final q = Quest(null, 'ro');
      for (int days = 0; days < 365; days++) {
        q.data['since'] = day(DateTime.now().subtract(Duration(days: days)));
        expect(translations.containsKey(questions[q.question].text), true);
        expect(translations.containsKey(challenges[q.challenge].text), true);
      }
      final original = q.question;
      q.award('question:$today', 10);
      q.data['language'] = 'en';
      expect(q.question, original);
    },
  );
  test('paired puzzle rules and no early completion', () {
    for (final seed in [1, 2, 4732, 65534]) {
      final line = DuoGame(6, seed);
      for (final pos in [0, 3, 1, 4, 2]) {
        line.play(pos);
      }
      expect(line.done, true);
      expect(line.draw, false);
      final draw = DuoGame(6, seed);
      for (final pos in [0, 1, 2, 4, 3, 5, 7, 6, 8]) {
        draw.play(pos);
      }
      expect(draw.draw, true);
      final slide = DuoGame(7, seed);
      expect(slide.can(0), false);
      for (final pos in seed.isOdd ? [3, 6, 7, 8] : [5, 8, 7, 4, 5, 8]) {
        slide.play(pos);
      }
      expect(slide.done, true);
      final code = DuoGame(8, seed);
      code.play((code.solution + 1) % 4);
      expect(code.hit, false);
      for (int i = 0; i < 4; i++) {
        code.play(code.solution);
      }
      expect(code.done, true);
      final petals = DuoGame(9, seed);
      final pairs = List.generate(16, (i) => i)
        ..sort((i, j) => petals.face(i).compareTo(petals.face(j)));
      for (final n in pairs) {
        petals.play(n);
      }
      expect(petals.done, true);
    }
  });
  test(
    'a second device can read a message only in the correct room, seat and context',
    () async {
      final code = roomSecret();
      final a = await RoomCipher.from(code),
          b = await RoomCipher.from(code),
          elsewhere = await RoomCipher.from(roomSecret());
      expect(a.locator, isNot(code));
      expect(a.locator, b.locator);
      for (final kind in ['message', 'location', 'pin']) {
        final data = {'text': 'Test ✨ Привет • Bună'};
        final cipher = await a.seal(kind, 0, data);
        expect(cipher, isNot(contains('Test')));
        expect(await b.read(kind, 0, cipher), data);
        await expectLater(b.read(kind, 1, cipher), throwsA(anything));
        await expectLater(b.read('other', 0, cipher), throwsA(anything));
        await expectLater(elsewhere.read(kind, 0, cipher), throwsA(anything));
      }
    },
  );
  for (final locale in appLocales) {
    testWidgets('compact games in ${locale.languageCode}', (t) async {
      final world = await t.runAsync(() => Atlas.data);
      expect(world!.cities.length, greaterThan(7000));
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 760);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(app(const DuoHub(), locale));
      await t.pumpAndSettle();
      expect(
        find.text(translate(locale.languageCode, 'Join a room')),
        findsOneWidget,
      );
      for (final extra in [
        const ChatLobby(),
        const Reflection(),
        DiaryMap(Quest()),
        const ConnectionTray(),
      ]) {
        await t.pumpWidget(
          app(
            Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(height: 730, child: extra),
              ),
            ),
            locale,
          ),
        );
        if (extra is DiaryMap) {
          // Check the rendered map without waiting for every animation to settle.
          await t.pump(const Duration(milliseconds: 300));
          await t.pump(const Duration(milliseconds: 300));
          expect(find.byType(FlutterMap), findsOneWidget);
          expect(find.byType(TextField), findsWidgets);
        } else {
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
      }
      for (int id = 0; id < duoTitles.length; id++) {
        await t.pumpWidget(
          app(DuoTable(key: ValueKey(id), id: id, local: true), locale),
        );
        await t.pumpAndSettle();
        expect(
          find.text(translate(locale.languageCode, duoRules[id])),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
      }
    });
  }
  testWidgets('room sends only credentials and bounded numeric actions', (
    t,
  ) async {
    final calls = <Map>[];
    final mock = MockClient((request) async {
      final body = jsonDecode(request.body) as Map;
      calls.add(body);
      final moved = body['op'] == 'move';
      final reply = {
        'id': 'b' * 32,
        'joined': true,
        'rev': moved ? 1 : 0,
        'me': 0,
        'round': 0,
        'reactions': [null, null],
        'game': {
          'game': 1,
          'seed': 42,
          'board': 511,
          'count': moved ? 1 : 0,
          'done': false,
          'last': -1,
          'turn': moved ? 1 : 0,
          'path': [10],
          'tiles': [],
          'berries': moved ? 14 : 15,
        },
      };
      return http.Response(
        jsonEncode(reply),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    await t.pumpWidget(app(DuoTable(id: 1, client: mock), const Locale('en')));
    await t.tap(find.text('Create room'));
    await t.pumpAndSettle();
    expect(find.text('Your turn'), findsOneWidget);
    await t.tap(find.text('−1'));
    await t.pumpAndSettle();
    expect(find.text('Partner’s turn'), findsOneWidget);
    expect(
      calls.last.keys,
      unorderedEquals(['op', 'id', 'token', 'count', 'value', 'round', 'rev']),
    );
    expect(calls.last['value'], 1);
    expect(calls.first['token'], calls.last['token']);
    await t.pumpWidget(const SizedBox());
    mock.close();
  });
}
