import 'languages.dart';
import 'share_result.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'game_decks.dart';
import 'store.dart';
import 'ui.dart';

/// Badges derive from the same permanent awards as XP. Deleting a memory or
/// missing a day doesn't take away a badge.
class Milestone {
  final IconData icon;
  final Color color;
  final String name, detail;
  final int count, goal;
  const Milestone(
    this.icon,
    this.color,
    this.name,
    this.detail,
    this.count,
    this.goal,
  );
  bool get unlocked => count >= goal;
}

List<Milestone> achievements(Quest q) {
  int count(String prefix) =>
      q.earned.keys.where((key) => key.startsWith('$prefix:')).length;
  const gameBadges = [
    'Mind reader',
    'Tough choices',
    'Two votes',
    'Quick picks',
    'Brave hearts',
    'Lie detective',
    'Remember when',
    'Quiz crew',
    'Last word',
    'Emoji expert',
    'Bingo buddies',
    'Good fortune',
    'Sketch artists',
    'Puzzle solvers',
    'Undercover',
    'Going twice',
    'Date designers',
    'In the know',
    'Coauthors',
    'Champions',
  ];
  final result = <Milestone>[
    Milestone(
      Icons.auto_awesome_rounded,
      butter,
      'First steps',
      'Earn your first XP',
      q.xp,
      1,
    ),
  ];
  void series(
    IconData icon,
    Color color,
    int value,
    String unit,
    List<String> names,
    List<int> goals,
  ) {
    for (int i = 0; i < goals.length; i++) {
      result.add(
        Milestone(
          icon,
          color,
          names[i],
          '${goals[i]} ${goals[i] == 1
              ? unit
              : unit.endsWith('entry')
              ? 'scrapbook entries'
              : '${unit}s'}',
          value,
          goals[i],
        ),
      );
    }
  }

  series(
    Icons.chat_bubble_rounded,
    lilac,
    count('question'),
    'daily question',
    ['First reveal', 'Talking points', 'Open book', 'A hundred stories'],
    [1, 7, 30, 100],
  );
  series(
    Icons.bolt_rounded,
    peach,
    count('challenge'),
    'challenge',
    ['Mission one', 'High five', 'Go-getters', 'Adventurers'],
    [1, 5, 15, 50],
  );
  series(
    Icons.favorite_rounded,
    blush,
    count('date'),
    'completed date',
    ['It’s a date', 'Three cheers', 'Date regulars', 'Out and about'],
    [1, 3, 10, 30],
  );
  series(
    Icons.collections_rounded,
    mint,
    count('memory'),
    'scrapbook entry',
    ['First page', 'Little moments', 'Timekeepers', 'Archivists'],
    [1, 5, 15, 50],
  );
  series(
    Icons.calendar_month_rounded,
    sky,
    (q.data['active'] as List).toSet().length,
    'active day',
    ['Back for more', 'Lucky seven', 'Month of fun', 'Century club'],
    [2, 7, 30, 100],
  );
  for (int i = 0; i < gameBadges.length; i++) {
    final played = q.earned.keys.any((key) => key.startsWith('game:$i:'));
    result.add(
      Milestone(
        Icons.sports_esports_rounded,
        palette[i % palette.length],
        gameBadges[i],
        'Play ${gameTitles[i]}',
        played ? 1 : 0,
        1,
      ),
    );
  }
  for (int i = 1; i < levels.length; i++) {
    result.add(
      Milestone(
        Icons.emoji_events_rounded,
        butter,
        levels[i],
        'Reach level ${i + 1}  ·  ${i * 100} XP',
        q.xp,
        i * 100,
      ),
    );
  }
  return result;
}

class Progress extends ConsumerStatefulWidget {
  const Progress({super.key});
  @override
  ConsumerState<Progress> createState() => _ProgressState();
}

class _ProgressState extends ConsumerState<Progress> {
  int filter = 0;

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final all = achievements(q);
    final done = all.where((b) => b.unlocked).length;
    final visible = all
        .where((b) => filter == 0 || b.unlocked == (filter == 1))
        .toList();
    final colors = Theme.of(context).colorScheme;
    final max = q.level == levels.length - 1;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Our progress'))),
      body: SafeArea(
        child: page([
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [Color(0xff372543), Color(0xff69407a)],
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 26,
                      backgroundColor: butter,
                      child: Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xff975005),
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LEVEL ${q.level + 1}   ·   ${q.xp} XP',
                            style: font(
                              13,
                              butter,
                            ).copyWith(letterSpacing: 1.1),
                          ),
                          Text(
                            context.tr(levels[q.level]),
                            style: font(26, Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                LinearProgressIndicator(
                  value: max ? 1 : (q.xp % 100) / 100,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(12),
                  backgroundColor: Colors.white24,
                  color: const Color(0xffff98b2),
                ),
                const SizedBox(height: 12),
                Text(
                  max
                      ? 'All ten levels reached!'
                      : '${100 - q.xp % 100} XP to ${levels[q.level + 1]}',
                  style: font(15, Colors.white, FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Material(
            color: colors.surface,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(22),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 18,
              ),
              leading: art('pet', 60),
              title: Text(
                context.tr('Visit {name}', {'name': q.data['pet']}),
                style: font(18),
              ),
              subtitle: Text(context.tr('Unlock new looks with XP')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => open(context, const Pet()),
            ),
          ),
          const SizedBox(height: 26),
          Text(
            "${context.tr('Badges')}  ·  $done / ${all.length}",
            style: font(24),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Earn badges on this device. Taking a break never costs you a badge.',
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final label in const [
                'All',
                'Unlocked',
                'In progress',
              ].indexed)
                ChoiceChip(
                  label: Text(context.tr(label.$2)),
                  selected: filter == label.$1,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => filter = label.$1),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            panel(context, [
              Text(
                filter == 1
                    ? 'Try a daily question to earn your first badges.'
                    : 'Every badge unlocked!',
                style: font(18),
              ),
            ]),
          LayoutBuilder(
            builder: (context, box) {
              final columns =
                  box.maxWidth >= 600 &&
                      MediaQuery.textScalerOf(context).scale(16) < 22
                  ? 2
                  : 1;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final b in visible)
                    SizedBox(
                      width: (box.maxWidth - 12 * (columns - 1)) / columns,
                      child: panel(context, [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: b.unlocked
                                  ? b.color
                                  : colors.surfaceContainerHighest,
                              child: Icon(
                                b.icon,
                                size: 24,
                                color: b.unlocked
                                    ? ink
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(context.tr(b.name), style: font(16)),
                                  const SizedBox(height: 4),
                                  Text(
                                    context.tr(b.detail),
                                    style: font(
                                      14,
                                      colors.onSurfaceVariant,
                                      FontWeight.w600,
                                    ),
                                  ),
                                  if (!b.unlocked && b.goal > 1) ...[
                                    const SizedBox(height: 8),
                                    LinearProgressIndicator(
                                      value: b.count / b.goal,
                                      semanticsLabel: '${b.count} of ${b.goal}',
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (b.unlocked)
                              IconButton(
                                tooltip: context.tr('Share badge'),
                                onPressed: () => open(
                                  context,
                                  ResultCard(
                                    title: context.tr(b.name),
                                    detail: context.tr('Badge unlocked!'),
                                  ),
                                ),
                                icon: Icon(
                                  Icons.ios_share_rounded,
                                  size: 20,
                                  color: colors.primary,
                                ),
                              )
                            else
                              Icon(
                                b.unlocked
                                    ? Icons.check_circle_rounded
                                    : Icons.lock_outline_rounded,
                                size: 19,
                                color: b.unlocked
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                semanticLabel: b.unlocked
                                    ? 'Unlocked'
                                    : 'In progress',
                              ),
                          ],
                        ),
                      ], pad: 16),
                    ),
                ],
              );
            },
          ),
        ], width: 820),
      ),
    );
  }
}

typedef _Look = ({String label, int xp, IconData icon});
const _rooms = <_Look>[
  (label: 'Sunrise', xp: 0, icon: Icons.wb_sunny_rounded),
  (label: 'Twilight', xp: 0, icon: Icons.nightlight_round),
  (label: 'Fern', xp: 50, icon: Icons.eco_rounded),
  (label: 'Honey', xp: 200, icon: Icons.hive_rounded),
  (label: 'Bluebell', xp: 400, icon: Icons.cloud_rounded),
];
const _hats = <_Look>[
  (label: 'Classic', xp: 0, icon: Icons.pets_rounded),
  (label: 'Bow', xp: 0, icon: Icons.card_giftcard_rounded),
  (label: 'Daisy', xp: 30, icon: Icons.local_florist_rounded),
  (label: 'Party', xp: 100, icon: Icons.celebration_rounded),
  (label: 'Crown', xp: 500, icon: Icons.diamond_rounded),
];
const _decor = <_Look>[
  (label: 'Flowers', xp: 0, icon: Icons.local_florist_rounded),
  (label: 'Cactus', xp: 0, icon: Icons.grass_rounded),
  (label: 'Books', xp: 70, icon: Icons.menu_book_rounded),
  (label: 'Lamp', xp: 300, icon: Icons.light_rounded),
  (label: 'Trophy', xp: 900, icon: Icons.emoji_events_rounded),
];

class Pet extends ConsumerStatefulWidget {
  const Pet({super.key});
  @override
  ConsumerState<Pet> createState() => _PetState();
}

class _PetState extends ConsumerState<Pet> {
  int hugs = 0;
  Future<void> rename(Quest q) async {
    String name = q.data['pet'];
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(context.tr('Name your bear')),
          scrollable: true,
          content: TextFormField(
            initialValue: name,
            maxLength: 18,
            autofocus: true,
            onChanged: (value) => update(() => name = value.trim()),
            decoration: const InputDecoration(labelText: 'Pet name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('Cancel')),
            ),
            FilledButton(
              onPressed: name.isEmpty
                  ? null
                  : () => Navigator.pop(context, name),
              child: Text(context.tr('Save')),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      q.data['pet'] = result;
      q.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final name = q.data['pet'] as String;
    final stage = q.xp >= 500
        ? 3
        : q.xp >= 200
        ? 2
        : q.xp >= 50
        ? 1
        : 0;
    final nickname = [
      'Little cub',
      'Curious cub',
      'Explorer',
      'Star bear',
    ][stage];
    final response = [
      'Tap your bear for a hug.',
      'A little squeeze for you both!',
      'That’s the spot!',
      'Sending two hugs back.',
    ];
    final reduced = MediaQuery.disableAnimationsOf(context);
    int choice(String key) => q.data[key] ?? 0;
    Widget picks(String title, String key, List<_Look> looks) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr(title), style: font(18)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final (i, look) in looks.indexed)
              ChoiceChip(
                label: Text(
                  q.xp >= look.xp
                      ? look.label
                      : '${look.label} · ${look.xp} XP',
                ),
                avatar: Icon(
                  q.xp >= look.xp ? look.icon : Icons.lock_outline_rounded,
                  size: 17,
                ),
                selected: choice(key) == i,
                onSelected: (_) {
                  if (q.xp < look.xp) {
                    note(
                      '${look.xp - q.xp} XP until you unlock ${look.label}.',
                    );
                    return;
                  }
                  q.data[key] = i;
                  q.save();
                },
              ),
          ],
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Our bear'))),
      body: SafeArea(
        child: page([
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: font(28)),
                    Text(
                      '$nickname  ·  ${q.xp} XP',
                      style: font(15, Theme.of(context).colorScheme.primary),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => rename(q),
                icon: const Icon(Icons.edit_rounded),
                tooltip: 'Rename bear',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            label: 'Give $name a hug',
            button: true,
            child: Material(
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => setState(() => hugs++),
                child: AspectRatio(
                  aspectRatio: 1.8,
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: 450,
                      height: 250,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _Room(
                                choice('petRoom'),
                                choice('petDecor'),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 24,
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey(hugs),
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(
                                milliseconds: hugs == 0 || reduced ? 0 : 720,
                              ),
                              builder: (context, t, child) {
                                final hop = math.sin(t * math.pi);
                                return Transform.translate(
                                  offset: Offset(0, -hop * 25),
                                  child: Transform.rotate(
                                    angle: math.sin(t * 2 * math.pi) * .12,
                                    child: child,
                                  ),
                                );
                              },
                              child: Transform.scale(
                                scale: .92 + .064 * stage,
                                alignment: Alignment.bottomCenter,
                                child: CustomPaint(
                                  foregroundPainter: _Hat(choice('petHat')),
                                  child: art('pet', 160),
                                ),
                              ),
                            ),
                          ),
                          if (hugs > 0)
                            for (final p in [
                              (118.0, 80.0, 24.0),
                              (290.0, 39.0, 32.0),
                              (326.0, 23.0, 18.0),
                            ])
                              Positioned(
                                left: p.$1,
                                top: p.$2,
                                child: Icon(
                                  Icons.favorite_rounded,
                                  color: rose,
                                  size: p.$3,
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Semantics(
              liveRegion: true,
              child: Text(
                response[hugs == 0 ? 0 : 1 + (hugs - 1) % 3],
                style: font(15),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 20),
          panel(context, [
            Text(context.tr('Make it yours'), style: font(22)),
            const SizedBox(height: 6),
            Text(
              stage < 3
                  ? 'Your bear grows at ${[50, 200, 500][stage]} XP. Unlock decorations as you play together.'
                  : 'Your bear is fully grown. Decorations unlock as you play together.',
            ),
            const SizedBox(height: 20),
            picks('Room', 'petRoom', _rooms),
            const Divider(height: 28),
            picks('Outfit', 'petHat', _hats),
            const Divider(height: 28),
            picks('Side table', 'petDecor', _decor),
          ]),
        ], width: 580),
      ),
    );
  }
}

class _Room extends CustomPainter {
  final int room, decor;
  const _Room(this.room, this.decor);
  @override
  void paint(Canvas canvas, Size size) {
    final wall = [blush, const Color(0xff685991), mint, butter, sky][room];
    final floor = [
      const Color(0xfff8bd9c),
      const Color(0xff463c64),
      const Color(0xff97d8c9),
      const Color(0xfff4bf84),
      const Color(0xffa2c8ea),
    ][room];
    final night = room == 1;
    const wood = Color(0xff954c43);
    const orange = Color(0xffff995e);
    const green = Color(0xff228779);
    const violet = Color(0xffab83dd);
    const cream = Color(0xfffff9e7);
    Paint paint(Color c) => Paint()..color = c;
    void rect(num x, num y, num w, num h, Color c, [double r = 0]) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              x.toDouble(),
              y.toDouble(),
              w.toDouble(),
              h.toDouble(),
            ),
            Radius.circular(r),
          ),
          paint(c),
        );
    void oval(num x, num y, num rx, num ry, Color c) => canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x.toDouble(), y.toDouble()),
        width: 2.0 * rx,
        height: 2.0 * ry,
      ),
      paint(c),
    );
    void line(double x, double y, double u, double v, Color c, double w) =>
        canvas.drawLine(
          Offset(x, y),
          Offset(u, v),
          paint(c)
            ..strokeWidth = w
            ..strokeCap = StrokeCap.round,
        );
    void icon(IconData icon, Color c, double x, double y, double size) {
      final painter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontFamily: icon.fontFamily,
            fontSize: size,
            color: c,
          ),
        ),
      )..layout();
      painter.paint(canvas, Offset(x, y));
      painter.dispose();
    }

    rect(0, 0, 450, 250, wall);
    for (var i = 0; i < 460; i += 32) {
      rect(i, 0, 12, 185, Colors.white.withValues(alpha: .14));
    }
    rect(0, 179, 450, 71, floor);
    rect(0, 173, 450, 10, Colors.white70);
    for (var x = 10; x < 450; x += 86) {
      line(
        x.toDouble(),
        185,
        x + (x - 225) / 5,
        250,
        Colors.black.withValues(alpha: .04),
        2,
      );
    }
    // Arched window with sill
    final outside = night ? const Color(0xff322650) : const Color(0xffb8e5ff);
    rect(165, 24, 120, 129, cream, 54);
    rect(170, 29, 110, 118, outside, 50);
    rect(165, 83, 120, 72, cream);
    rect(170, 83, 110, 67, outside);
    oval(247, 60, 16, 16, night ? cream : const Color(0xffffcd53));
    if (night) oval(254, 53, 16, 16, outside);
    if (night) {
      for (final offset in const [
        Offset(202, 51),
        Offset(211, 73),
        Offset(191, 92),
        Offset(258, 91),
      ]) {
        icon(Icons.auto_awesome_rounded, cream, offset.dx, offset.dy, 11);
      }
    } else {
      oval(195, 78, 23, 7, cream);
      oval(190, 73, 11, 10, cream);
      oval(204, 75, 9, 7, cream);
      oval(252, 105, 25, 8, cream);
      oval(257, 100, 11, 10, cream);
    }
    rect(222, 27, 6, 105, cream);
    rect(166, 88, 116, 6, cream);
    rect(158, 146, 134, 10, cream, 4);
    // Woven rug
    oval(225, 217, 126, 21, cream);
    oval(
      225,
      217,
      115,
      17,
      room == 0
          ? blush
          : room == 1
          ? lilac
          : wall,
    );
    oval(225, 217, 106, 13, cream);
    // Framed heart
    rect(332, 34, 53, 53, wood, 5);
    rect(336, 38, 45, 45, cream, 3);
    icon(Icons.favorite_rounded, rose, 341, 44, 35);
    // Cushioned armchair
    oval(68, 200, 52, 6, Colors.black12);
    for (final x in [33, 95]) {
      rect(x, 183, 8, 17, wood, 3);
    }
    rect(27, 109, 82, 78, room == 0 ? violet : rose, 22);
    rect(33, 114, 70, 64, room == 0 ? lilac : blush, 16);
    rect(28, 162, 80, 27, room == 0 ? violet : rose, 12);
    rect(34, 157, 69, 18, cream, 7);
    for (final x in [16, 94]) {
      rect(x, 143, 27, 43, room == 0 ? violet : rose, 12);
    }
    canvas.save();
    canvas.translate(66, 142);
    canvas.rotate(-.25);
    rect(-16, -16, 32, 32, butter, 7);
    icon(Icons.star_rounded, orange, -13, -13, 26);
    canvas.restore();
    // Side table
    oval(373, 201, 51, 6, Colors.black12);
    for (final x in [342, 395]) {
      rect(x, 158, 8, 42, wood, 3);
    }
    rect(331, 150, 82, 13, wood, 6);
    rect(331, 146, 82, 12, orange, 6);
    if (decor == 0) {
      for (final d in const [
        Offset(350, 109),
        Offset(389, 115),
        Offset(372, 98),
      ]) {
        line(371, 137, d.dx, d.dy, green, 3);
        icon(
          Icons.local_florist_rounded,
          d.dy == 109
              ? orange
              : d.dy == 115
              ? violet
              : rose,
          d.dx - 13,
          d.dy - 13,
          27,
        );
      }
      rect(354, 124, 36, 22, cream, 9);
    } else if (decor == 1) {
      rect(364, 94, 16, 46, green, 9);
      rect(352, 112, 38, 9, green, 4);
      rect(352, 103, 9, 15, green, 5);
      rect(381, 106, 9, 15, green, 5);
      icon(Icons.local_florist_rounded, rose, 366, 85, 15);
      rect(356, 127, 32, 19, orange, 5);
      rect(353, 124, 38, 6, peach, 3);
    } else if (decor == 2) {
      for (int i = 0; i < 3; i++) {
        final x = 343 + 5 * (i % 2);
        rect(x, 133 - i * 14, 54, 13, [rose, violet, green][i], 4);
        rect(x + 6, 136 - i * 14, 48, 7, cream, 2);
      }
    } else if (decor == 3) {
      rect(368, 115, 7, 26, wood, 3);
      rect(352, 140, 39, 6, wood, 3);
      oval(372, 113, 25, 16, butter);
      rect(350, 91, 44, 29, orange, 13);
      rect(347, 109, 50, 10, butter, 5);
    } else {
      icon(Icons.emoji_events_rounded, orange, 345, 96, 54);
      icon(Icons.star_rounded, cream, 364, 106, 16);
    }
  }

  @override
  bool shouldRepaint(_Room oldDelegate) =>
      room != oldDelegate.room || decor != oldDelegate.decor;
}

class _Hat extends CustomPainter {
  final int look;
  const _Hat(this.look);
  @override
  void paint(Canvas canvas, Size size) {
    if (look == 0) return;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    void shape(Path p, Color color) {
      canvas.drawPath(p, Paint()..color = color);
      canvas.drawPath(p, border);
    }

    void circle(double x, double y, double r, Color c) => shape(
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
      c,
    );
    if (look == 1) {
      shape(
        Path()
          ..moveTo(79, 109)
          ..quadraticBezierTo(39, 82, 53, 123)
          ..quadraticBezierTo(55, 128, 79, 115)
          ..close(),
        rose,
      );
      shape(
        Path()
          ..moveTo(79, 109)
          ..quadraticBezierTo(119, 82, 105, 123)
          ..quadraticBezierTo(103, 128, 79, 115)
          ..close(),
        rose,
      );
      circle(79, 111, 7, blush);
    } else if (look == 2) {
      for (int i = 0; i < 6; i++) {
        circle(
          118 + 10 * math.cos(i * math.pi / 3),
          37 + 10 * math.sin(i * math.pi / 3),
          7,
          Colors.white,
        );
      }
      circle(118, 37, 7, butter);
    } else if (look == 3) {
      shape(
        Path()
          ..moveTo(85, 30)
          ..lineTo(118, -13)
          ..lineTo(129, 43)
          ..close(),
        rose,
      );
      circle(118, -13, 8, butter);
      circle(112, 18, 4, Colors.white);
    } else {
      shape(
        Path()
          ..moveTo(57, 26)
          ..lineTo(52, -4)
          ..lineTo(69, 9)
          ..lineTo(81, -12)
          ..lineTo(95, 9)
          ..lineTo(112, -4)
          ..lineTo(108, 26)
          ..close(),
        const Color(0xffffc845),
      );
      circle(81, 16, 6, rose);
    }
  }

  @override
  bool shouldRepaint(_Hat oldDelegate) => look != oldDelegate.look;
}
