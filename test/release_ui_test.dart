import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/game_night.dart';
import 'package:hugshuffle/help_center.dart';
import 'package:hugshuffle/languages.dart';
import 'package:hugshuffle/privacy.dart';
import 'package:hugshuffle/store.dart';
import 'package:hugshuffle/translations.dart';
import 'package:hugshuffle/ui.dart';

void main() {
  test(
    'all supported locales preserve interpolation keys and new navigation',
    () {
      Set<String> fields(String text) =>
          RegExp(r'\{\w+\}').allMatches(text).map((match) => match[0]!).toSet();
      for (final entry in translations.entries) {
        expect(
          entry.value,
          hasLength(appLocales.length - 1),
          reason: entry.key,
        );
        for (final target in entry.value) {
          expect(target.trim(), isNotEmpty, reason: entry.key);
          expect(fields(target), fields(entry.key), reason: entry.key);
        }
      }
      for (final title in [
        'Game night',
        'Quick play',
        'Privacy & help',
        'Love notes',
        'Couples arcade',
        'Reduce motion',
      ]) {
        expect(translations.containsKey(title), isTrue, reason: title);
      }
    },
  );

  test(
    'shared backup retains new features while excluding installation secrets',
    () {
      final q = Quest();
      toggleFavorite(q, 3);
      beginNight(q, [3, 4]);
      completeNightGame(q, 3);
      q.data['loveNotes'] = [
        {
          'from': 'Ada',
          'to': 'Max',
          'id': '1',
          'day': today,
          'body': 'A note',
          'stamp': 'Moon',
        },
      ];
      q.data['journal-a'] = 'secret';
      q.data['chatExchange'] = 'never export';
      q.data['notifications'] = {'enabled': true};
      final raw = jsonEncode(sharedBackupData(q.data));
      expect(raw, isNot(contains('secret')));
      final copy = Quest()..data = readSharedData(raw);
      expect(copy.data.keys, isNot(contains('notifications')));
      expect(copy.data.keys, isNot(contains('chatExchange')));
      expect(copy.data['loveNotes'][0]['body'], 'A note');
      expect(nightStep(copy), 1);
      expect(favoriteGames(copy), [3]);
    },
  );

  test('published policy links must be HTTPS without embedded credentials', () {
    expect(publicPolicy('https://example.org/legal')?.path, '/legal');
    for (final invalid in [
      'http://example.org',
      'https://user@example.org',
      '',
      'javascript:void(0)',
      'https:/relative',
    ]) {
      expect(publicPolicy(invalid), isNull);
    }
  });

  for (final locale in appLocales) {
    testWidgets(
      'large text, reduced motion, play and help in ${locale.languageCode}',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(320, 880);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        for (final child in [
          const GameLibrary(),
          const GameNight(),
          const HelpCenter(),
        ]) {
          final q = Quest();
          q.data["language"] = locale.languageCode;
          await t.pumpWidget(
            ProviderScope(
              overrides: [quest.overrideWith((ref) => q)],
              child: MaterialApp(
                theme: style(true),
                locale: locale,
                supportedLocales: appLocales,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    disableAnimations: true,
                    textScaler: const TextScaler.linear(1.65),
                  ),
                  child: child!,
                ),
                home: Scaffold(body: child),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          if (child is HelpCenter) {
            expect(
              find.text(translate(q.language, 'Privacy & help')),
              findsOneWidget,
            );
            expect(
              find.text(translate(q.language, 'Security & backup')),
              findsOneWidget,
            );
            await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          }
          await t.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  }
}
