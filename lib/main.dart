import 'package:flutter_localizations/flutter_localizations.dart';
import 'connect.dart';
import 'languages.dart';
import 'privacy.dart';
import 'alerts.dart';
import 'together.dart';
import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'adventures.dart';
import 'catalog.dart';
import 'games.dart';
import 'memories.dart';
import 'profile.dart';
import 'progress.dart';
import 'cupid.dart';
import 'questions.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Hive.initFlutter();
    final local = Quest(await Hive.openBox<String>('hugshuffle'));
    if (nativeMobile) {
      void openReminder() {
        final path = Reminders.pending.value;
        if (path == null || !(paths.contains(path) || path == '/connect')) {
          return;
        }
        Reminders.pending.value = null;
        router.go(path);
      }

      Reminders.pending.addListener(openReminder);
      local.addListener(() => Reminders.refresh(local));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Reminders.refresh(local);
      });
    }
    runApp(
      ProviderScope(
        overrides: [quest.overrideWith((ref) => local)],
        child: const HugShuffle(),
      ),
    );
  } catch (_) {
    runApp(
      MaterialApp(
        theme: style(false),
        home: const Scaffold(
          body: Center(
            child: Text(
              'Cannot open HugShuffle. Check storage permissions and restart.',
            ),
          ),
        ),
      ),
    );
  }
}

const paths = ['/', '/play', '/adventures', '/memories', '/us'];
const labels = ['Home', 'Play', 'Adventures', 'Memories', 'Us'];
const icons = [
  Icons.home_rounded,
  Icons.sports_esports_rounded,
  Icons.explore_rounded,
  Icons.photo_library_rounded,
  Icons.favorite_rounded,
];
final router = GoRouter(
  routes: [
    GoRoute(
      path: '/connect',
      builder: (ctx, state) => Consumer(
        builder: (context, ref, _) => ConnectScreen(name: ref.watch(quest).a),
      ),
    ),
    for (var i = 0; i < paths.length; i++)
      GoRoute(
        path: paths[i],
        builder: (ctx, state) => Shell(
          i,
          challenge: state.uri.queryParameters.containsKey('challenge'),
        ),
      ),
  ],
);

class HugShuffle extends ConsumerWidget {
  const HugShuffle({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(quest.select((q) => q.data['dark'] == true));
    final accent = ref.watch(
      quest.select((q) => q.data['accent'] as int? ?? 0),
    );
    final locale = Locale(ref.watch(quest.select((q) => q.language)));
    return AppGate(
      child: ConnectLinks(
        onConnect: () => router.go('/connect'),
        child: MaterialApp.router(
          locale: locale,
          supportedLocales: appLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          title: 'HugShuffle',
          theme: style(dark, accent: accent),
          scaffoldMessengerKey: messenger,
          routerConfig: router,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}

class Shell extends ConsumerStatefulWidget {
  final int tab;
  final bool challenge;
  const Shell(this.tab, {super.key, this.challenge = false});
  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  late final Timer timer;
  String stamp = today;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (stamp != today) setState(() => stamp = today);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final t = widget.tab;
    final wide =
        MediaQuery.sizeOf(context).width >= 975 &&
        MediaQuery.textScalerOf(context).scale(16) < 18;
    final scheme = Theme.of(context).colorScheme;
    final active = scheme.primary;
    final inactive = scheme.onSurfaceVariant;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(wide ? 82 : 68),
        child: Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            border: const Border(bottom: BorderSide(color: Color(0x13000000))),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      Expanded(
                        flex: wide ? 4 : 8,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: InkWell(
                              onTap: () => context.go('/'),
                              borderRadius: BorderRadius.circular(16),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.favorite_rounded,
                                    color: rose,
                                    size: 34,
                                  ),
                                  const SizedBox(width: 5),
                                  Text('Hug', style: font(wide ? 26 : 22)),
                                  Text(
                                    'Shuffle',
                                    style: font(wide ? 26 : 22, active),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (wide) ...[
                        Expanded(
                          flex: 14,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              children: [
                                for (var i = 0; i < labels.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    child: TextButton.icon(
                                      onPressed: () => context.go(paths[i]),
                                      style: TextButton.styleFrom(
                                        backgroundColor: t == i
                                            ? active.withValues(alpha: .1)
                                            : null,
                                        foregroundColor: t == i
                                            ? active
                                            : inactive,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 14,
                                        ),
                                      ),
                                      icon: Icon(icons[i], size: 21),
                                      label: Text(context.tr(labels[i])),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],
                      TextButton.icon(
                        onPressed: () => open(context, const Progress()),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xfffff0db),
                          foregroundColor: const Color(0xff934118),
                          minimumSize: const Size(52, 38),
                        ),
                        icon: const Icon(
                          Icons.local_fire_department_rounded,
                          color: Color(0xfff17c2a),
                          size: 21,
                        ),
                        label: Text('${q.streak}'),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        tooltip: context.tr('Settings'),
                        onPressed: () => open(context, const Settings()),
                        icon: const Icon(Icons.settings_outlined),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              height: 70,
              selectedIndex: t,
              indicatorColor: active.withValues(alpha: .12),
              onDestinationSelected: (i) => context.go(paths[i]),
              labelTextStyle: WidgetStatePropertyAll(
                font(11, scheme.onSurface, FontWeight.w800),
              ),
              destinations: [
                for (int i = 0; i < 5; i++)
                  NavigationDestination(
                    icon: Icon(icons[i], color: t == i ? active : inactive),
                    label: context.tr(labels[i]),
                  ),
              ],
            ),
      body: SafeArea(
        top: false,
        child: switch (t) {
          0 => home(context, q),
          1 => page([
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
                  onPressed: () {
                    final unplayed = [
                      for (var i = 0; i < gameTitles.length; i++)
                        if (!q.earned.containsKey('game:$i:$today')) i,
                    ];
                    final rng = Random();
                    launchGame(
                      context,
                      q,
                      unplayed.isEmpty
                          ? rng.nextInt(gameTitles.length)
                          : unplayed[rng.nextInt(unplayed.length)],
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'Two players, one device. Pick a game and pass it back and forth.',
              ),
            ),
            const SizedBox(height: 22),
            gameGrid(context, q, gameTitles.length),
          ]),
          2 => Adventures(
            key: ValueKey(widget.challenge),
            data: q.data,
            save: q.save,
            award: q.award,
            start: widget.challenge ? 3 : 0,
            initialChallenge: q.challenge,
          ),
          3 => Memories(data: q.data, save: q.save, award: q.award),
          _ => const Profile(),
        },
      ),
    );
  }
}

Widget home(BuildContext context, Quest q) {
  final wide =
      MediaQuery.sizeOf(context).width >= 850 &&
      MediaQuery.textScalerOf(context).scale(16) < 19;
  final setup = q.data['ready'] == true;
  final name = setup ? '${q.a} & ${q.b}' : context.tr('Hello, you two!');
  final info = Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: font(wide ? 34 : 27)),
            if (setup)
              Text(
                q.data['anniversary'] == null
                    ? context.tr('A little time for each other.')
                    : '${daysSince(q.data['anniversary'])} days together',
                style: font(15, null, FontWeight.w600),
              )
            else
              InkWell(
                onTap: () => open(context, const Settings(edit: true)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    context.tr('Playing as guests  ·  Set up profiles  ›'),
                    style: font(
                      14,
                      Theme.of(context).colorScheme.primary,
                      FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      if (wide)
        progressBar(context, q)
      else
        IconButton.filledTonal(
          onPressed: () => open(context, const Progress()),
          icon: const Icon(Icons.emoji_events_rounded),
          tooltip: context.tr('Level and XP'),
        ),
    ],
  );
  final available = (MediaQuery.sizeOf(context).width - 40).clamp(0.0, 1120.0);
  final cards = [
    daily(context, q, wide ? (available - 20) * 19 / 29 : available),
    mission(context, q),
  ];
  return page([
    info,
    SizedBox(height: wide ? 22 : 12),
    if (wide)
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 19, child: cards[0]),
            const SizedBox(width: 20),
            Expanded(flex: 10, child: cards[1]),
          ],
        ),
      )
    else ...[
      cards[0],
      const SizedBox(height: 16),
      cards[1],
    ],
    const SizedBox(height: 24),
    line(
      context.tr('Play together'),
      context.tr('All games'),
      () => context.go('/play'),
    ),
    const SizedBox(height: 12),
    gameGrid(context, q, 4),
    const SizedBox(height: 24),
    TogetherBanner(q: q),
    const SizedBox(height: 24),
    Text(context.tr('More for you'), style: font(23)),
    const SizedBox(height: 14),
    Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final item in <(IconData, String, VoidCallback)>[
          (
            Icons.devices_rounded,
            'Connect online',
            () => open(context, ConnectScreen(name: q.a)),
          ),
          (
            Icons.settings_suggest_rounded,
            'Our preferences',
            () => open(context, const Preferences()),
          ),
          (
            Icons.auto_awesome_rounded,
            'Ask Cupid',
            () => open(context, const CupidScreen()),
          ),
          (
            Icons.chat_bubble_outline_rounded,
            'Question library',
            () => open(context, const Library()),
          ),
          (
            Icons.restaurant_rounded,
            'Plan a date',
            () => context.go('/adventures'),
          ),
          (
            Icons.pets_rounded,
            'Visit ${q.data['pet']}',
            () => open(context, const Pet()),
          ),
          (
            Icons.collections_rounded,
            'Our scrapbook',
            () => context.go('/memories'),
          ),
        ])
          OutlinedButton.icon(
            onPressed: item.$3,
            icon: Icon(item.$1),
            label: Text(context.tr(item.$2)),
          ),
      ],
    ),
  ]);
}

Widget progressBar(BuildContext context, Quest q) => InkWell(
  onTap: () => open(context, const Progress()),
  borderRadius: BorderRadius.circular(16),
  child: SizedBox(
    width: 250,
    child: Row(
      children: [
        const CircleAvatar(
          backgroundColor: butter,
          child: Icon(Icons.emoji_events_rounded, color: Color(0xffce7711)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Lv. ${q.level + 1}  ·  ${levels[q.level]}',
                      style: font(14),
                    ),
                  ),
                  Text(
                    '${q.xp} XP',
                    style: font(13, Theme.of(context).colorScheme.primary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: q.level == 9 ? 1 : q.xp % 100 / 100,
                minHeight: 8,
                borderRadius: BorderRadius.circular(10),
                backgroundColor: blush,
              ),
            ],
          ),
        ),
      ],
    ),
  ),
);

Widget daily(BuildContext context, Quest q, double width) {
  final id = q.question;
  final done = q.earned.containsKey('question:$today');
  final small = width < 510 || MediaQuery.textScalerOf(context).scale(16) > 20;
  final tight = width < 370;
  return Container(
    clipBehavior: Clip.antiAlias,
    constraints: BoxConstraints(minHeight: small ? 230 : 285),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xffffe1eb), Color(0xfff8dcf2), Color(0xffe3d9ff)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(28),
    ),
    child: Stack(
      alignment: Alignment.centerLeft,
      children: [
        for (final p in [
          (0.3, -.82, 20.0),
          if (done) (.9, -.7, 28.0),
          (-.04, .82, 18.0),
          (.85, .74, 16.0),
        ])
          Positioned.fill(
            child: Align(
              alignment: Alignment(p.$1, p.$2),
              child: Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: p.$3,
              ),
            ),
          ),
        Positioned(
          right: small ? 2 : 6,
          bottom: small ? 6 : 22,
          child: pair(
            small
                ? (width * (done || q.language != 'en' ? .38 : .47)).clamp(
                    0.0,
                    170.0,
                  )
                : width * .49,
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(small ? 20 : 32, 26, 12, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(right: done ? 0 : 48),
                child: tag(
                  Icons.chat_bubble_rounded,
                  context.tr('Daily question'),
                  const Color(0xffa32d61),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: width * (small ? 0.91 : .46),
                child: Text(
                  context.tr(questions[id].text),
                  style: font(
                    small
                        ? 22
                        : width < 610
                        ? 26
                        : 30,
                    ink,
                  ),
                ),
              ),
              SizedBox(height: small ? 50 : 24),
              FilledButton.icon(
                iconAlignment: IconAlignment.end,
                onPressed: () => ask(context, questions[id].text, daily: true),
                style: FilledButton.styleFrom(
                  backgroundColor: rose,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: small ? 14 : 22),
                ),
                label: Text(
                  done
                      ? context.tr('See answers')
                      : tight
                      ? context.tr('Answer')
                      : context.tr('Answer now'),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 19),
              ),
            ],
          ),
        ),
        if (!done)
          Positioned(
            right: 10,
            top: 10,
            child: IconButton(
              tooltip: context.tr('Try another question'),
              color: const Color(0xffa32d61),
              onPressed: q.shuffleQuestion,
              icon: const Icon(Icons.shuffle_rounded, size: 22),
            ),
          ),
      ],
    ),
  );
}

Widget tag(IconData icon, String text, Color color) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(icon, color: color, size: 18),
    const SizedBox(width: 7),
    Flexible(
      child: Text(
        text.toUpperCase(),
        style: font(13, color).copyWith(letterSpacing: 1.3),
      ),
    ),
  ],
);

Widget mission(BuildContext context, Quest q) {
  final ch = challenges[q.challenge];
  final done = q.earned.containsKey(challengeKey(q.challenge, DateTime.now()));
  return DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xffffeedb),
      borderRadius: BorderRadius.circular(28),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: tag(
                  Icons.bolt_rounded,
                  context.tr('Daily challenge'),
                  const Color(0xff994417),
                ),
              ),
              art('letter', 68),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(context.tr(ch.text), style: font(20, ink)),
          ),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 17, color: ink),
              Expanded(
                child: Text(
                  '  ${ch.minutes} min  ·  +30 XP',
                  style: font(14, ink, FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => context.go('/adventures?challenge'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: ink,
            ),
            iconAlignment: IconAlignment.end,
            icon: Icon(
              done ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
              size: 18,
            ),
            label: Text(
              done ? context.tr('Completed') : context.tr('View challenge'),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget gameGrid(BuildContext context, Quest q, int count) => LayoutBuilder(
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
        for (int i = 0; i < count; i++)
          SizedBox(
            width: w,
            child: Material(
              color: palette[i % 6],
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => launchGame(context, q, i),
                child: Padding(
                  padding: const EdgeInsets.all(14),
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
                        constraints: BoxConstraints(minHeight: n < 3 ? 60 : 46),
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
            ),
          ),
      ],
    );
  },
);

void launchGame(BuildContext context, Quest q, int i) {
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
        q.award('game:$i:$today', 20);
      },
    ),
  );
}
