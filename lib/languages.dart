import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'store.dart';
import 'translations.dart';
import 'ui.dart';

const appLocales = [
  Locale('en'),
  Locale('es'),
  Locale('pt'),
  Locale('fr'),
  Locale('de'),
  Locale('it'),
  Locale('ru'),
  Locale('ro'),
];

const _languages = [
  'English',
  'Español',
  'Português',
  'Français',
  'Deutsch',
  'Italiano',
  'Русский',
  'Română',
];

String bestLanguage(List<Locale> choices) {
  for (final candidate in choices) {
    if (appLocales.any((l) => l.languageCode == candidate.languageCode)) {
      return candidate.languageCode;
    }
  }
  return 'en';
}

extension QuestLanguage on Quest {
  String get language =>
      appLocales.any((l) => l.languageCode == data['language'])
      ? data['language']
      : deviceLanguage;
}

/// Substitutions are applied in one pass so nicknames containing brackets
/// are preserved verbatim. A missing translation keeps its source copy.
String translate(
  String code,
  String key, [
  Map<String, Object?> values = const {},
]) {
  final column = appLocales.indexWhere((l) => l.languageCode == code) - 1;
  final row = translations[key];
  final text = row == null || column < 0 ? key : row[column];
  if (values.isEmpty) return text;
  return text.replaceAllMapped(
    RegExp(r'\{(\w+)\}'),
    (match) => values[match[1]]?.toString() ?? match[0]!,
  );
}

extension Translate on BuildContext {
  String tr(String key, [Map<String, Object?> values = const {}]) =>
      translate(Localizations.localeOf(this).languageCode, key, values);
}

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final active = q.language;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Language'))),
      body: SafeArea(
        child: page([
          Text(context.tr('Choose your language'), style: font(25)),
          const SizedBox(height: 12),
          Text(
            context.tr(
              'Some activities and screens are still in English. Your own words stay as written.',
            ),
          ),
          const SizedBox(height: 18),
          panel(context, [
            for (var i = 0; i < appLocales.length; i++)
              Builder(
                builder: (context) {
                  final value = appLocales[i].languageCode;
                  final selected = active == value;
                  return ListTile(
                    selected: selected,
                    leading: Text(value.toUpperCase(), style: font(14)),
                    title: Text(
                      _languages[i],
                      locale: appLocales[i],
                      style: font(18),
                    ),
                    trailing: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                    ),
                    onTap: () {
                      if (selected && q.data['language'] == value) return;
                      q.data['language'] = value;
                      q.save();
                    },
                  );
                },
              ),
          ], pad: 10),
        ], width: 570),
      ),
    );
  }
}

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.tr('Language'),
    onPressed: () => open(context, const LanguageScreen()),
    icon: const Icon(Icons.translate_rounded),
  );
}
