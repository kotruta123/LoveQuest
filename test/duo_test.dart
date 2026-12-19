import 'dart:convert';
import 'package:hugshuffle/pocket_deck.dart';
import 'package:hugshuffle/store.dart';
import 'package:hugshuffle/catalog.dart';
import 'package:flutter/material.dart';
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
    expect(bestLanguage([const Locale('nl'), const Locale('ro', 'RO')]), 'ro');
    for (final key in [
      ...duoTitles,
      ...duoRules,
      ...pictures,
      ...inks,
      ...reactions,
      'Join a room',
      '6 new games',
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
  for (final locale in appLocales) {
    testWidgets('compact games in ${locale.languageCode}', (t) async {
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
      for (int id = 0; id < 6; id++) {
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
