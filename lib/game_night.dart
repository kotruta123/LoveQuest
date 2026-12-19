import 'duo.dart';
import 'pocket_dates.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'arcade.dart';
import 'games.dart';
import 'languages.dart';
import 'share_result.dart';
import 'store.dart';
import 'ui.dart';

Widget gameGrid(
  BuildContext context,
  Quest q,
  List<int> ids, {
  bool stars = false,
}) => LayoutBuilder(
  builder: (context, box) {
    final n = box.maxWidth > 880
        ? 4
        : box.maxWidth > 640
        ? 3
        : box.maxWidth < 290
        ? 1
        : 2;
    final gap = n < 3 ? 12.0 : 18.0;
    final w = (box.maxWidth - gap * (n - 1)) / n;
    const symbols = [
      Icons.favorite_rounded,
      Icons.psychology_alt_rounded,
      Icons.camera_alt_rounded,
      Icons.quiz_rounded,
      Icons.edit_rounded,
      Icons.emoji_emotions_rounded,
      Icons.grid_view_rounded,
      Icons.casino_rounded,
      Icons.palette_rounded,
      Icons.key_rounded,
      Icons.lock_rounded,
      Icons.monetization_on_rounded,
      Icons.coffee_rounded,
      Icons.format_list_numbered_rounded,
      Icons.menu_book_rounded,
      Icons.emoji_events_rounded,
    ];
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final i in ids)
          SizedBox(
            width: w,
            child: Material(
              color: palette[i % 6],
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  InkWell(
                    onTap: () => launchGame(context, q, i),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(14, stars ? 26 : 14, 14, 14),
                      child: Column(
                        children: [
                          SizedBox(
                            height: n < 3 ? 82 : 102,
                            child: i < 4
                                ? art('$i', 120)
                                : Icon(symbols[i - 4], color: ink, size: 54),
                          ),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: n < 3 ? 60 : 46,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    context.tr(gameTitles[i]),
                                    style: font(w < 190 ? 15 : 18, ink),
                                  ),
                                ),
                                if (w > 190)
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: Colors.white70,
                                    child: Icon(
                                      q.earned.containsKey('game:$i:$today')
                                          ? Icons.check
                                          : Icons.play_arrow_rounded,
                                      color: ink,
                                      size: 22,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (stars)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton(
                        tooltip: context.tr(
                          favoriteGames(q).contains(i)
                              ? 'Remove favorite'
                              : 'Add favorite',
                        ),
                        icon: Icon(
                          favoriteGames(q).contains(i)
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: ink,
                        ),
                        onPressed: () => toggleFavorite(q, i),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  },
);

void launchGame(BuildContext context, Quest q, int i, {bool inNight = false}) {
  open(
    context,
    GameScreen(
      index: i,
      a: q.a,
      b: q.b,
      memoryHint: (q.data['memories'] as List)
          .where((e) => e['type'] == 'memory')
          .firstOrNull?['title'],
      saveStory: (title, body) {
        final id = DateTime.now().microsecondsSinceEpoch.toString();
        q.data['memories'].insert(0, <String, dynamic>{
          'id': id,
          'title': title,
          'body': body,
          'date': today,
          'type': 'memory',
        });
        q.save();
      },
      onWin: () {
        final List log = q.data['gameHistory'] ??= [];
        log.insert(0, {'game': i, 'date': DateTime.now().toIso8601String()});
        if (log.length > 300) log.removeLast();
        if (inNight) completeNightGame(q, i);
        q.award('game:$i:$today', 20);
      },
    ),
  );
}

// Store only game IDs and the completion index. Personal answers remain in
// the current round, even when a couple resumes a night after restarting.
List<int> _ids(dynamic value) => value is List
    ? value
          .whereType<int>()
          .where((i) => i >= 0 && i < gameTitles.length)
          .toSet()
          .toList()
    : [];

List<int> favoriteGames(Quest q) => _ids(q.data['favoriteGames']);

void toggleFavorite(Quest q, int id) {
  final ids = favoriteGames(q);
  if (!ids.remove(id)) ids.insert(0, id);
  q.data['favoriteGames'] = ids;
  q.save();
}

List<int> nightQueue(Quest q) => _ids(q.data['nightQueue']).take(5).toList();
int nightStep(Quest q) {
  final n = q.data['nightStep'];
  return n is int ? n.clamp(0, nightQueue(q).length) : 0;
}

void beginNight(Quest q, List<int> ids) {
  final list = _ids(ids);
  if (list.length < 2 || list.length > 5 || nightQueue(q).isNotEmpty) return;
  q.data['nightQueue'] = list;
  q.data['nightStep'] = 0;
  q.data['nightId'] = DateTime.now().microsecondsSinceEpoch.toString();
  q.save();
}

void completeNightGame(Quest q, int id) {
  final queue = nightQueue(q);
  final step = nightStep(q);
  if (step >= queue.length || queue[step] != id) return;
  q.data['nightStep'] = step + 1;
  if (step + 1 == queue.length) {
    q.data['nightFinished'] = today;
    q.award('night:$today', 30);
  } else {
    q.save();
  }
}

void _clearNight(Quest q) {
  for (final key in ['nightQueue', 'nightStep', 'nightId', 'nightFinished']) {
    q.data.remove(key);
  }
  q.save();
}

class GameLibrary extends ConsumerStatefulWidget {
  const GameLibrary({super.key});
  @override
  ConsumerState<GameLibrary> createState() => _GameLibraryState();
}

class _GameLibraryState extends ConsumerState<GameLibrary> {
  int filter = 0;

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final all = List.generate(gameTitles.length, (i) => i);
    final fresh = all
        .where((i) => !q.earned.containsKey('game:$i:$today'))
        .toList();
    final ids = switch (filter) {
      1 => favoriteGames(q),
      2 => fresh,
      _ => all,
    };
    final pool = filter == 0 && fresh.isNotEmpty ? fresh : ids;
    final width = MediaQuery.sizeOf(context).width;
    return page([
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 6,
        children: [
          Text(context.tr('Game night'), style: font(32)),
          FilledButton.icon(
            icon: const Icon(Icons.shuffle_rounded),
            label: Text(context.tr('Shuffle games')),
            onPressed: pool.isEmpty
                ? null
                : () => launchGame(
                    context,
                    q,
                    pool[Random().nextInt(pool.length)],
                  ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      const DuoBanner(),
      const SizedBox(height: 12),
      const PocketBanner(),
      const SizedBox(height: 12),
      if (width > 840)
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: ArcadeBanner()),
            SizedBox(width: 16),
            Expanded(child: NightBanner()),
          ],
        )
      else ...[
        const ArcadeBanner(),
        const SizedBox(height: 12),
        const NightBanner(),
      ],
      const SizedBox(height: 20),
      Text(context.tr('Quick play'), style: font(24)),
      const SizedBox(height: 6),
      Text(
        context.tr(
          'Two players, one device. Pick a game and pass it back and forth.',
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        children: [
          for (final entry in [
            'All games',
            'Favorites',
            'Unplayed today',
          ].asMap().entries)
            ChoiceChip(
              label: Text(context.tr(entry.value)),
              selected: filter == entry.key,
              onSelected: (_) => setState(() => filter = entry.key),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (ids.isEmpty)
        panel(context, [
          Text(
            context.tr(
              filter == 1
                  ? 'Tap a star to save a game here.'
                  : 'You played them all today!',
            ),
          ),
        ])
      else
        gameGrid(context, q, ids, stars: true),
    ]);
  }
}

class NightBanner extends ConsumerWidget {
  const NightBanner({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final ids = nightQueue(q);
    final n = nightStep(q);
    final ready = ids.isNotEmpty;
    final done = ready && n == ids.length;
    final title = done
        ? 'Your recap'
        : ready
        ? 'Resume game night'
        : 'Plan a game night';
    return Material(
      color: lilac,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: () => open(context, const GameNight()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const CircleAvatar(
                      radius: 26,
                      backgroundColor: Color(0xff654a99),
                      child: Icon(
                        Icons.nightlight_round,
                        color: butter,
                        size: 32,
                      ),
                    ),
                    Positioned(
                      right: 2,
                      top: 2,
                      child: Icon(
                        done
                            ? Icons.emoji_events_rounded
                            : Icons.auto_awesome_rounded,
                        color: const Color(0xffae5c19),
                        size: 23,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr(title), style: font(20, ink)),
                    const SizedBox(height: 3),
                    Text(
                      ready
                          ? '$n / ${ids.length}  ·  ${done ? context.tr('Complete') : context.tr(gameTitles[ids[n]])}'
                          : context.tr('Pick 2–5 games to play together.'),
                      style: font(14, ink, FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: ink),
            ],
          ),
        ),
      ),
    );
  }
}

class GameNight extends ConsumerStatefulWidget {
  const GameNight({super.key});
  @override
  ConsumerState<GameNight> createState() => _GameNightState();
}

class _GameNightState extends ConsumerState<GameNight> {
  List<int> chosen = [];
  static const presets = <String, List<int>>{
    'Get closer': [0, 6, 8],
    'Laugh together': [2, 9, 12],
    'Teamwork': [7, 13, 18],
  };
  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final ids = nightQueue(q);
    final n = nightStep(q);
    final done = ids.isNotEmpty && n == ids.length;
    final memoryId = "night-${q.data['nightId']}";
    final List memories = q.data['memories'];
    final alreadySaved = memories.any((m) => m['id'] == memoryId);
    final fav = favoriteGames(q);
    final list = ids.isEmpty ? chosen : ids;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Game night'))),
      body: SafeArea(
        child: page([
          if (ids.isEmpty) ...[
            Text(context.tr('Plan a game night'), style: font(25)),
            const SizedBox(height: 8),
            Text(context.tr('Pick 2–5 games to play together.')),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in presets.entries)
                  ActionChip(
                    label: Text(context.tr(entry.key)),
                    onPressed: () => setState(() => chosen = [...entry.value]),
                  ),
                if (fav.length >= 2)
                  ActionChip(
                    label: Text(context.tr('Favorites')),
                    onPressed: () =>
                        setState(() => chosen = fav.take(5).toList()),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          panel(
            context,
            [
              Text(
                done
                    ? context.tr('You finished game night!')
                    : ids.isEmpty
                    ? '${list.length} / 5'
                    : '$n / ${ids.length}',
                style: font(23, ink),
              ),
              if (ids.isNotEmpty) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: n / ids.length,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
              const SizedBox(height: 10),
              for (final (i, id) in list.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: i < n ? mint : Colors.white,
                        child: i < n
                            ? const Icon(Icons.check_rounded, color: ink)
                            : Text('${i + 1}', style: font(14, ink)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.tr(gameTitles[id]),
                          style: font(16, ink),
                        ),
                      ),
                      if (ids.isEmpty) ...[
                        IconButton(
                          tooltip: context.tr('Move up'),
                          icon: const Icon(
                            Icons.arrow_upward_rounded,
                            color: ink,
                          ),
                          onPressed: i == 0
                              ? null
                              : () => setState(
                                  () =>
                                      chosen.insert(i - 1, chosen.removeAt(i)),
                                ),
                        ),
                        IconButton(
                          tooltip: context.tr('Remove'),
                          icon: const Icon(Icons.close_rounded, color: ink),
                          onPressed: () => setState(() => chosen.remove(id)),
                        ),
                      ],
                    ],
                  ),
                ),
              if (!done)
                Text(
                  context.tr(
                    'Progress saves between games. Finish a lineup for 30 bonus XP once a day.',
                  ),
                  style: font(14, ink, FontWeight.w600),
                ),
              const SizedBox(height: 12),
              if (ids.isEmpty)
                FilledButton(
                  onPressed: chosen.length < 2
                      ? null
                      : () => beginNight(q, chosen),
                  child: Text(context.tr('Start game night')),
                )
              else if (!done)
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(context.tr('Play next')),
                  onPressed: () =>
                      launchGame(context, q, ids[n], inNight: true),
                )
              else ...[
                FilledButton.icon(
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: Text(
                    context.tr(
                      alreadySaved ? 'In your scrapbook' : 'Save as a memory',
                    ),
                  ),
                  onPressed: alreadySaved
                      ? null
                      : () {
                          memories.insert(0, {
                            'id': memoryId,
                            'date': q.data['nightFinished'] ?? today,
                            'type': 'memory',
                            'title': context.tr('Game night'),
                            'body': ids
                                .map((i) => context.tr(gameTitles[i]))
                                .join('\n'),
                          });
                          q.save();
                        },
                ),
                TextButton.icon(
                  onPressed: () => open(
                    context,
                    ResultCard(
                      title: context.tr('Game night'),
                      detail: '${ids.length} games together',
                    ),
                  ),
                  icon: const Icon(Icons.ios_share_rounded),
                  label: Text(context.tr('Preview recap')),
                ),
              ],
            ],
            color: lilac,
            pad: 16,
          ),
          if (ids.isNotEmpty)
            TextButton(
              onPressed: () async {
                if (!done &&
                    !await confirm(
                      context,
                      context.tr('End game night?'),
                      context.tr(
                        'Your lineup will be cleared. You keep the XP earned so far.',
                      ),
                      context.tr('End game night'),
                    )) {
                  return;
                }
                if (!mounted) return;
                chosen = [];
                _clearNight(q);
              },
              child: Text(
                context.tr(done ? 'New game night' : 'End game night'),
              ),
            )
          else ...[
            const SizedBox(height: 16),
            for (final (i, title) in gameTitles.indexed)
              CheckboxListTile(
                title: Text(context.tr(title)),
                value: chosen.contains(i),
                onChanged: chosen.length >= 5 && !chosen.contains(i)
                    ? null
                    : (add) => setState(() {
                        if (add == true) {
                          chosen.add(i);
                        } else {
                          chosen.remove(i);
                        }
                      }),
              ),
          ],
        ], width: 620),
      ),
    );
  }
}
