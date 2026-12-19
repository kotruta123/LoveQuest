import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'catalog.dart';
import 'translations.dart';

final quest = ChangeNotifierProvider<Quest>((ref) => Quest());
final messenger = GlobalKey<ScaffoldMessengerState>();

String day(DateTime t) => t.toIso8601String().split('T').first;
String get today => day(DateTime.now());
int daysSince(String date) => DateTime.parse(
  '${today}T00:00:00Z',
).difference(DateTime.parse('${date}T00:00:00Z')).inDays;

const levels = [
  'First Spark',
  'Sweethearts',
  'Dynamic Duo',
  'Adventure Partners',
  'Dream Team',
  'Heart Heroes',
  'Soul Explorers',
  'Legendary Lovers',
  'Cosmic Connection',
  'Infinite Love',
];

void note(String text) {
  final bar = messenger.currentState;
  bar?.clearSnackBars();
  bar?.showSnackBar(
    SnackBar(content: Text(text), duration: const Duration(seconds: 3)),
  );
}

class Quest extends ChangeNotifier {
  final Box<String>? box;
  final String deviceLanguage;
  bool get preferTranslation => (data['language'] ?? deviceLanguage) != 'en';
  Quest([this.box, this.deviceLanguage = 'en']) {
    final stored = box?.get('diary');
    if (stored != null) data = jsonDecode(stored);
  }
  Map<String, dynamic> data = fresh();
  static Map<String, dynamic> fresh() => {
    'a': 'Player 1',
    'b': 'Player 2',
    'since': today,
    'earned': <String, dynamic>{},
    'memories': [],
    'history': [],
    'active': [],
    'likes': [],
    'moods': [],
    'pet': 'Maple',
  };
  String get a => data['a'];
  String get b => data['b'];
  Map<String, dynamic> get earned => data['earned'];
  int get xp => earned.values.fold<int>(0, (n, v) => n + (v as int));
  int get level => (xp ~/ 100).clamp(0, levels.length - 1);
  int get index => daysSince(data['since']);
  int get question {
    final fixed = data['fixedQuestion'];
    if (fixed is Map && fixed['day'] == today) return fixed['id'];
    // Diaries created before topic selection stored the text, not its ID.
    if (earned.containsKey('question:$today')) {
      for (final result in data['history'] as List) {
        if (result['daily'] != today) continue;
        final text = result['source'] ?? result['text'];
        final id = questions.indexWhere((entry) => entry.text == text);
        if (id >= 0) return id;
      }
    }
    final blocked = data['excluded'] as List? ?? [];
    final preferred = data['topics'] as List? ?? [];
    final available = [
      for (var i = 0; i < questions.length; i++)
        if (!blocked.contains(questions[i].category)) i,
    ];
    final selected = available
        .where((i) => preferred.contains(questions[i].category))
        .toList();
    final pool = selected.isNotEmpty ? selected : available;
    if (pool.isEmpty) return 0;
    final shift = data['swapDay'] == today ? (data['swap'] as int? ?? 0) : 0;
    // Keep language choices and catalog IDs independent of user-authored text.
    // A narrow topic filter takes precedence if it has no translated cards.
    if (preferTranslation) {
      final localized = pool
          .where((i) => translations.containsKey(questions[i].text))
          .toList();
      if (localized.isNotEmpty) {
        return localized[(index + shift) % localized.length];
      }
    }
    return pool[(index * 37 + shift) % pool.length];
  }

  void shuffleQuestion() {
    if (earned.containsKey('question:$today')) return;
    final offset = data['swapDay'] == today ? (data['swap'] as int? ?? 0) : 0;
    data['swapDay'] = today;
    data['swap'] = offset + 1;
    save();
  }

  int get challenge {
    final normal = (index * 17) % challenges.length;
    if (!preferTranslation ||
        translations.containsKey(challenges[normal].text)) {
      return normal;
    }
    final local = [
      for (int i = 0; i < challenges.length; i++)
        if (translations.containsKey(challenges[i].text)) i,
    ];
    return local.isEmpty ? normal : local[index % local.length];
  }

  int get streak {
    final active = (data['active'] as List).toSet();
    final now = DateTime.parse('${today}T00:00:00Z');
    final offset = active.contains(today) ? 0 : 1;
    var n = 0;
    while (active.contains(day(now.subtract(Duration(days: offset + n))))) {
      n++;
    }
    return n;
  }

  void save() {
    box?.put('diary', jsonEncode(data)).catchError((Object e) {
      note('Couldn’t save. Check available storage and export a copy.');
    });
    notifyListeners();
  }

  void award(String key, int points) {
    if (!earned.containsKey(key)) {
      if (key == 'question:$today') {
        data['fixedQuestion'] = {'day': today, 'id': question};
      }
      final oldLevel = level;
      final first = earned.isEmpty;
      earned[key] = points;
      if (!data['active'].contains(today)) data['active'].add(today);
      note(
        '+$points XP   ·   ${first
            ? 'First steps badge unlocked!'
            : oldLevel != level
            ? 'Level up! ${levels[level]}'
            : '$xp XP together'}',
      );
    }
    save();
  }
}
