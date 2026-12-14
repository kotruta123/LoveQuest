import 'package:intl/intl.dart';
import 'languages.dart';
import 'package:flutter/material.dart';

import 'catalog.dart';

/// Budget and duration are upper bounds for both people together.
List<int> filterDates({
  int? budget,
  int? minutes,
  String? setting,
  List? allowed,
}) => [
  for (int i = 0; i < dates.length; i++)
    if ((budget == null || dates[i].cost <= budget) &&
        (minutes == null || dates[i].minutes <= minutes) &&
        (setting == null || dates[i].setting == setting) &&
        (allowed == null || allowed.contains(i)))
      i,
];

String challengeKey(int id, DateTime today) =>
    'challenge:$id:${today.toIso8601String().split('T').first}';

class Adventures extends StatefulWidget {
  const Adventures({
    super.key,
    required this.data,
    required this.save,
    required this.award,
    this.start = 0,
    this.initialChallenge,
  });
  final Map<String, dynamic> data;
  final VoidCallback save;
  final void Function(String key, int xp) award;
  final int start;
  final int? initialChallenge;

  @override
  State<Adventures> createState() => _AdventuresState();
}

const _mint = Color(0xffcdf3df);
const _violet = Color(0xffe6deff);
const _peach = Color(0xffffe1c7);
const _rose = Color(0xffffdce5);
const _sky = Color(0xffd8edff);
const _bold = TextStyle(fontWeight: FontWeight.w900);

class _AdventuresState extends State<Adventures> {
  late int tab = widget.start;
  late int featured = widget.initialChallenge ?? 0;
  final scroll = ScrollController();
  int? budget, minutes, currentIdea;
  String? setting, list, category;
  bool showFinished = false;

  List _items(String key) => widget.data['adventure$key'] ??= <dynamic>[];
  List get favorites => _items('Favorites');
  List get matches => _items('Matches');
  List get plans => _items('Plans');
  List get goals => _items('Goals');

  ColorScheme get colors => Theme.of(context).colorScheme;
  TextTheme get fonts => Theme.of(context).textTheme;
  MaterialLocalizations get datesLocale => MaterialLocalizations.of(context);

  List<int> get suggestions => filterDates(
    setting: setting,
    budget: budget,
    minutes: minutes,
    allowed: list == 'Saved'
        ? favorites
        : list == 'Matches'
        ? matches
        : null,
  );

  @override
  void didUpdateWidget(Adventures oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.start != widget.start ||
        oldWidget.initialChallenge != widget.initialChallenge) {
      tab = widget.start;
      featured = widget.initialChallenge ?? 0;
      _top();
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void _top() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) scroll.jumpTo(0);
    });
  }

  void change(VoidCallback update) {
    setState(update);
    widget.save();
  }

  void switchTab(int index) {
    setState(() {
      tab = index;
      showFinished = false;
    });
    _top();
  }

  Color tint(Color color) => Color.alphaBlend(
    color.withValues(alpha: colors.brightness == Brightness.dark ? .14 : .88),
    colors.surface,
  );

  Widget badge(IconData icon, Color color, {double size = 46}) => Container(
    alignment: Alignment.center,
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Icon(icon, color: const Color(0xff573958), size: size * .51),
  );

  Widget heading(String title, {Widget? action}) => Row(
    children: [
      Expanded(
        child: Text(context.tr(title), style: fonts.titleLarge?.merge(_bold)),
      ),
      if (action != null) action,
    ],
  );

  Widget box(List<Widget> children, {Color? color}) => Container(
    decoration: BoxDecoration(
      color: color == null ? colors.surface : tint(color),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: colors.outlineVariant.withValues(alpha: .45)),
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget tile(
    Widget leading,
    String title,
    String caption,
    Widget? end,
    VoidCallback onTap,
  ) => Material(
    color: colors.surface,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: colors.outlineVariant.withValues(alpha: .45)),
      borderRadius: BorderRadius.circular(20),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: fonts.titleMedium?.merge(_bold)),
                  const SizedBox(height: 3),
                  Text(
                    caption,
                    style: fonts.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            end ?? const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    ),
  );

  Widget row(List<Widget> children) => Wrap(
    spacing: 8,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: children,
  );

  @override
  Widget build(BuildContext context) {
    const titles = ['Dates', 'Plans', 'Goals', 'Challenges'];
    final content = switch (tab) {
      1 => itinerary(false),
      2 => itinerary(true),
      3 => challengeList(),
      _ => dateList(),
    };
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1050),
        child: ListView.separated(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 54),
          itemCount: content.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (_, i) => i > 0
              ? content[i - 1]()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Adventures'),
                      style: fonts.headlineMedium?.merge(_bold),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      children: [
                        for (int n = 0; n < titles.length; n++)
                          ChoiceChip(
                            label: Text(context.tr(titles[n])),
                            labelPadding: const EdgeInsets.symmetric(
                              horizontal: 2,
                            ),
                            showCheckmark: false,
                            selected: n == tab,
                            selectedColor: colors.primary,
                            labelStyle: _bold.copyWith(
                              color: n == tab
                                  ? colors.onPrimary
                                  : colors.onSurface,
                            ),
                            shape: const StadiumBorder(),
                            onSelected: (_) => switchTab(n),
                          ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget settingIcon(int index) => switch (dates[index].setting) {
    'Home' => badge(Icons.cottage_rounded, _peach),
    'Outdoors' => badge(Icons.park_rounded, _mint),
    'Remote' => badge(Icons.video_call_rounded, _sky),
    _ => badge(Icons.local_activity_rounded, _violet),
  };

  String price(int dollars) {
    if (dollars == 0) return context.tr('Free');
    final lang = Localizations.localeOf(context).languageCode;
    return NumberFormat.currency(
      locale: lang,
      name: 'USD',
      symbol: lang == 'en' ? r'$' : 'USD',
      decimalDigits: 0,
    ).format(dollars);
  }

  String dateInfo(int i) {
    final d = dates[i];
    return '${context.tr(d.setting == 'Home' ? 'At home' : d.setting)}  ·  ${d.minutes} min  ·  ${price(d.cost)}';
  }

  Widget favorite(int id) {
    final saved = favorites.contains(id);
    return IconButton(
      tooltip: saved
          ? context.tr('Remove from saved')
          : context.tr('Save date idea'),
      color: colors.primary,
      icon: Icon(
        saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      ),
      onPressed: () => change(() {
        if (saved) {
          favorites.remove(id);
        } else {
          favorites.add(id);
        }
      }),
    );
  }

  List<Widget Function()> dateList() {
    final ideas = suggestions;
    // Prefer mutual picks that have not been planned yet. Then fall back to
    // the first fresh idea in the selected collection (entirely on-device).
    final previous = plans.map((p) => p['title']).toSet();
    final fresh = ideas.where(
      (i) => !previous.contains(context.tr(dates[i].title)),
    );
    final id = ideas.contains(currentIdea)
        ? currentIdea!
        : fresh.where(matches.contains).firstOrNull ??
              fresh.firstOrNull ??
              ideas.firstOrNull;
    final filters = [
      if (setting != null) context.tr(setting == 'Home' ? 'At home' : setting!),
      if (budget != null) budget == 0 ? 'Free' : 'Up to ${price(budget!)}',
      if (minutes != null) '≤ $minutes min',
      if (list != null) context.tr(list!),
    ];
    return [
      () => heading(
        'Date finder',
        action: OutlinedButton.icon(
          onPressed: editFilters,
          icon: const Icon(Icons.tune_rounded),
          label: Text(context.tr('Filters')),
        ),
      ),
      if (filters.isNotEmpty)
        () => row([
          Text(filters.join('  ·  '), style: _bold),
          TextButton(
            onPressed: clearFilters,
            child: Text(context.tr('Clear filters')),
          ),
        ]),
      if (id == null)
        () => box([
          Text(context.tr('No dates here yet'), style: _bold),
          const SizedBox(height: 6),
          Text(
            list == 'Matches'
                ? 'Clear filters and play Date match to find something you both love.'
                : list == 'Saved'
                ? 'Clear filters and tap a heart to save an idea.'
                : 'Try a different budget, duration or setting.',
          ),
        ], color: _violet)
      else ...[
        () => box([
          Row(
            children: [
              settingIcon(id),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  matches.contains(id)
                      ? context.tr('A mutual favorite')
                      : context.tr('Cupid’s pick'),
                  style: fonts.titleMedium?.merge(_bold),
                ),
              ),
              favorite(id),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            context.tr(dates[id].title),
            style: fonts.headlineSmall?.merge(_bold),
          ),
          const SizedBox(height: 5),
          Text(dateInfo(id), style: _bold),
          const SizedBox(height: 10),
          Text(context.tr(dates[id].detail), style: fonts.bodyLarge),
          const SizedBox(height: 18),
          row([
            FilledButton.icon(
              onPressed: () => schedule(index: id),
              label: Text(context.tr('Plan date')),
              icon: const Icon(Icons.event_available_rounded),
            ),
            if (ideas.length > 1)
              OutlinedButton.icon(
                onPressed: () => setState(
                  () => currentIdea =
                      (ideas.where((i) => i != id).toList()..shuffle()).first,
                ),
                icon: const Icon(Icons.shuffle_rounded),
                label: Text(context.tr('Surprise me')),
              ),
          ]),
        ], color: _peach),
        () => tile(
          badge(Icons.favorite_rounded, _rose),
          context.tr('Date match'),
          context.tr(
            'Vote in secret on one device. Reveal the ideas you both love.',
          ),
          null,
          () => vote(ideas),
        ),
        () => heading(
          context.tr('Browse {count} ideas', {'count': ideas.length}),
        ),
        for (final i in ideas)
          () => tile(
            settingIcon(i),
            context.tr(dates[i].title),
            dateInfo(i),
            favorite(i),
            () => openIdea(i),
          ),
      ],
    ];
  }

  void clearFilters() => setState(() {
    list = setting = null;
    minutes = budget = null;
  });

  Future<void> editFilters() async {
    String? place = setting, group = list;
    int? cost = budget, time = minutes;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          Widget choices<T>(
            String label,
            Map<T?, String> options,
            T? selected,
            ValueChanged<T?> pick,
          ) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr(label), style: _bold),
                row([
                  for (final option in options.entries)
                    ChoiceChip(
                      label: Text(
                        context.tr(
                          option.value == 'Home' ? 'At home' : option.value,
                        ),
                      ),
                      selected: selected == option.key,
                      showCheckmark: false,
                      onSelected: (_) => set(() => pick(option.key)),
                    ),
                ]),
              ],
            ),
          );
          return AlertDialog(
            scrollable: true,
            title: Text(context.tr('Find a date')),
            content: SizedBox(
              width: 440,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  choices<String>(
                    'Collection',
                    {null: 'All', 'Saved': 'Saved', 'Matches': 'Matches'},
                    group,
                    (v) => group = v,
                  ),
                  choices<String>(
                    'Where',
                    {
                      null: 'Anywhere',
                      for (final v in ['Home', 'Outdoors', 'Out', 'Remote'])
                        v: v,
                    },
                    place,
                    (v) => place = v,
                  ),
                  choices<int>(
                    'Max for two (USD, estimated)',
                    {
                      null: 'Any',
                      for (final n in [0, 10, 25, 50]) n: price(n),
                    },
                    cost,
                    (v) => cost = v,
                  ),
                  choices<int>(
                    'Time available',
                    {
                      null: 'Any',
                      for (final n in [30, 60, 120]) n: '$n min',
                    },
                    time,
                    (v) => time = v,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('Cancel')),
              ),
              FilledButton(
                onPressed: () {
                  setState(() {
                    list = group;
                    setting = place;
                    budget = cost;
                    minutes = time;
                    currentIdea = null;
                  });
                  Navigator.pop(ctx);
                },
                child: Text(context.tr('Apply filters')),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> openIdea(int i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(context.tr(dates[i].title)),
        content: Text('${dateInfo(i)}\n\n${context.tr(dates[i].detail)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('Close')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('Plan date')),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await schedule(index: i);
  }

  Future<void> vote(List<int> ideas) async {
    final cards = (ideas.toList()..shuffle()).take(5).toList();
    final likes = <int>{};
    final both = <int>[];
    var player = 0, position = -1;
    // Each person gets the same deck. Never persist one person's choices.
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final person = widget.data[player == 0 ? 'a' : 'b'];
          final id = position < 0 ? null : cards[position];
          final turn = (player, position);
          void choose(bool yes) {
            if (turn != (player, position) || id == null) return;
            if (yes) {
              if (player == 0) {
                likes.add(id);
              } else if (likes.contains(id)) {
                both.add(id);
              }
            }
            set(() {
              if (++position == cards.length) {
                position = -1;
                player++;
                if (player == 2 && both.isNotEmpty) {
                  change(
                    () =>
                        matches.addAll(both.where((v) => !matches.contains(v))),
                  );
                }
              }
            });
          }

          return AlertDialog(
            scrollable: true,
            title: Text(
              player == 2
                  ? (both.isEmpty
                        ? context.tr('No matches this round')
                        : context.tr('It’s a date!'))
                  : context.tr('{name}, your turn', {'name': person}),
            ),
            content: SizedBox(
              width: 380,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (player == 2) ...[
                    if (both.isEmpty)
                      Text(context.tr('Try a fresh set of ideas together.'))
                    else ...[
                      Text(
                        context.tr('Saved to Matches. Choose one to plan it.'),
                      ),
                      for (final i in both)
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            openIdea(i);
                          },
                          icon: const Icon(Icons.favorite_rounded),
                          label: Text(context.tr(dates[i].title)),
                        ),
                    ],
                  ] else if (id == null)
                    Text(
                      'Pass the device to $person. Choose privately from ${cards.length} ideas. Only mutual likes will be saved.',
                    )
                  else
                    _VoteCard(
                      key: ValueKey(turn),
                      choose: choose,
                      child: box([
                        Text(
                          '${position + 1} of ${cards.length}  ·  ${dateInfo(id)}',
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr(dates[id].title),
                          style: fonts.titleLarge?.merge(_bold),
                        ),
                        const SizedBox(height: 8),
                        Text(context.tr(dates[id].detail)),
                        const SizedBox(height: 14),
                        Text(
                          context.tr('Swipe left to pass, right to like.'),
                          style: _bold,
                        ),
                      ], color: _rose),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  player == 2 ? context.tr('Done') : context.tr('Exit'),
                ),
              ),
              if (player < 2)
                if (id == null)
                  FilledButton(
                    onPressed: () => set(() => position = 0),
                    child: Text(context.tr('I’m ready')),
                  )
                else ...[
                  OutlinedButton(
                    onPressed: () => choose(false),
                    child: Text(context.tr('Pass')),
                  ),
                  FilledButton(
                    onPressed: () => choose(true),
                    child: Text(context.tr('Like')),
                  ),
                ],
            ],
          );
        },
      ),
    );
  }

  String formatted(DateTime when) =>
      '${datesLocale.formatMediumDate(when)}, ${when.year}  ·  ${TimeOfDay.fromDateTime(when).format(context)}';

  String caption(Map item, bool goal) {
    final stamp = item['when'] as String?;
    final steps = item['steps'] as List?;
    final done = item['done'] == true;
    return [
      if (stamp != null) formatted(DateTime.parse(stamp)),
      if (goal) item['category'],
      if (item['cost'] != null) price(item['cost']),
      if (steps != null && steps.isNotEmpty)
        '${steps.where((s) => s['done'] == true).length}/${steps.length} steps',
      if (done && item['rating'] != null) '${item['rating']}/5',
    ].join('  ·  ');
  }

  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  bool calendarOpen = false;

  Widget calendar(List items) {
    final offset = DateUtils.firstDayOffset(
      month.year,
      month.month,
      datesLocale,
    );
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    final today = DateTime.now();
    final byDay = <int, List<Map>>{};
    for (final item in items) {
      final when = DateTime.parse(item['when']);
      if (when.year == month.year && when.month == month.month) {
        (byDay[when.day] ??= []).add(item);
      }
    }
    Widget cell(int n) {
      if (n < 1 || n > count) return const SizedBox.shrink();
      final day = DateTime(month.year, month.month, n);
      final events = byDay[n];
      final now = DateUtils.isSameDay(day, today);
      final bg = events == null ? null : colors.primaryContainer;
      final textColor = events != null
          ? colors.onPrimaryContainer
          : now
          ? colors.primary
          : colors.onSurfaceVariant;
      return Semantics(
        button: events != null,
        label:
            '${datesLocale.formatFullDate(day)}, ${events?.length ?? 0} dates',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: events == null
              ? null
              : () async {
                  if (events.length == 1) {
                    await detail(events.first, false);
                  } else {
                    final item = await showDialog<Map>(
                      context: context,
                      builder: (ctx) => SimpleDialog(
                        title: Text(datesLocale.formatMediumDate(day)),
                        children: [
                          for (final event in events)
                            SimpleDialogOption(
                              onPressed: () => Navigator.pop(ctx, event),
                              child: Text(
                                '${event['title']}  ·  ${TimeOfDay.fromDateTime(DateTime.parse(event['when'])).format(ctx)}',
                              ),
                            ),
                        ],
                      ),
                    );
                    if (mounted && item != null) await detail(item, false);
                  }
                },
          child: Container(
            margin: const EdgeInsets.all(1.5),
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: now ? Border.all(color: colors.primary) : null,
            ),
            child: Text(
              '$n',
              style: TextStyle(
                color: textColor,
                fontWeight: events == null ? FontWeight.w500 : FontWeight.w900,
              ),
            ),
          ),
        ),
      );
    }

    return box([
      Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () =>
                setState(() => month = DateTime(month.year, month.month - 1)),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              datesLocale.formatMonthYear(month),
              textAlign: TextAlign.center,
              style: _bold,
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: () =>
                setState(() => month = DateTime(month.year, month.month + 1)),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
      Table(
        children: [
          TableRow(
            children: [
              for (int n = 0; n < 7; n++)
                Center(
                  child: Text(
                    datesLocale.narrowWeekdays[(n +
                            datesLocale.firstDayOfWeekIndex) %
                        7],
                    style: _bold,
                  ),
                ),
            ],
          ),
          for (int r = 1 - offset; r <= count; r += 7)
            TableRow(children: [for (int n = 0; n < 7; n++) cell(r + n)]),
        ],
      ),
      if (byDay.isNotEmpty)
        const Text('Tap a highlighted day to view its plans.'),
    ]);
  }

  List<Widget Function()> itinerary(bool goal) {
    final source = goal ? goals : plans;
    final items = source.where((item) => item['done'] == showFinished).toList()
      ..sort((a, b) {
        if (a['pinned'] != b['pinned']) return a['pinned'] == true ? -1 : 1;
        return (a['when'] as String? ?? 'z').compareTo(
          b['when'] as String? ?? 'z',
        );
      });
    final tomorrow = DateUtils.dateOnly(
      DateTime.now(),
    ).add(const Duration(days: 1));
    final upcoming = items
        .where(
          (item) =>
              item['when'] != null &&
              !DateTime.parse(item['when']).isBefore(DateTime.now()) &&
              item['meet'] == true,
        )
        .firstOrNull;
    return [
      () => heading(
        goal ? 'Bucket list' : 'Date plans',
        action: FilledButton.icon(
          icon: const Icon(Icons.add_rounded),
          label: Text(goal ? context.tr('Add goal') : context.tr('Add date')),
          onPressed: () => schedule(goal: goal),
        ),
      ),
      () => row([
        for (final finished in [false, true])
          ChoiceChip(
            label: Text(
              finished
                  ? context.tr('Completed')
                  : goal
                  ? context.tr('In progress')
                  : context.tr('Planned'),
            ),
            selected: finished == showFinished,
            onSelected: (_) => setState(() => showFinished = finished),
          ),
        if (!goal)
          IconButton(
            tooltip: calendarOpen
                ? context.tr('Close calendar')
                : context.tr('Show calendar'),
            onPressed: () => setState(() => calendarOpen = !calendarOpen),
            icon: Icon(
              calendarOpen
                  ? Icons.expand_less_rounded
                  : Icons.calendar_month_rounded,
            ),
          ),
      ]),
      if (!goal && calendarOpen) () => calendar(items),
      if (!goal && !showFinished && upcoming != null)
        () {
          final time = DateTime.parse(upcoming['when']);
          final hours = time
              .difference(DateTime.now())
              .inHours
              .clamp(0, 9999999);
          final countdown = time.isBefore(tomorrow)
              ? 'Today'
              : hours < 24
              ? '$hours hours to go'
              : '${hours ~/ 24}d ${hours % 24}h to go';
          return box([
            Text('Next reunion  ·  $countdown', style: _bold),
            Text(upcoming['title'], style: fonts.headlineSmall?.merge(_bold)),
            Text(formatted(time)),
          ], color: _rose);
        },
      if (items.isEmpty)
        () => box([
          badge(
            goal ? Icons.flag_rounded : Icons.calendar_month_rounded,
            _violet,
          ),
          const SizedBox(height: 12),
          Text(
            showFinished
                ? context.tr('Nothing completed yet')
                : goal
                ? context.tr('What do you dream of doing?')
                : context.tr('Make time for each other'),
            style: fonts.titleLarge?.merge(_bold),
          ),
          const SizedBox(height: 6),
          Text(
            showFinished
                ? 'Your completed ${goal ? 'goals' : 'dates'} will appear here.'
                : goal
                ? context.tr(
                    'Add a shared dream and break it into little steps.',
                  )
                : context.tr(
                    'Add your own date, or choose one from the collection.',
                  ),
          ),
          if (!goal && !showFinished)
            TextButton(
              onPressed: () => switchTab(0),
              child: Text(context.tr('Explore ideas')),
            ),
        ], color: _sky),
      for (final item in items)
        () => tile(
          showFinished
              ? badge(Icons.check_rounded, _mint)
              : goal
              ? badge(
                  item['pinned'] == true
                      ? Icons.star_rounded
                      : Icons.flag_rounded,
                  _peach,
                )
              : badge(
                  item['meet'] == true
                      ? Icons.flight_land_rounded
                      : Icons.calendar_month_rounded,
                  _rose,
                ),
          item['title'],
          caption(item, goal),
          null,
          () => detail(item, goal),
        ),
    ];
  }

  Future<void> schedule({int? index, bool goal = false, Map? existing}) async {
    final d = index == null ? null : dates[index];
    DateTime? when = existing?['when'] == null
        ? null
        : DateTime.parse(existing!['when']);
    String title = existing?['title'] ?? (d == null ? '' : context.tr(d.title));
    String notes =
        existing?['detail'] ?? (d == null ? '' : context.tr(d.detail));
    String cost = (existing?['cost'] ?? d?.cost ?? '').toString();
    String group = existing?['category'] ?? 'Experiences';
    bool pinned = existing?['pinned'] ?? false;
    bool reunion = existing?['meet'] ?? false;
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          Future<void> chooseDay() async {
            final today = DateUtils.dateOnly(DateTime.now());
            final initial = when == null || when!.isBefore(today)
                ? today
                : when!;
            final date = await showDatePicker(
              context: ctx,
              initialDate: initial,
              firstDate: today,
              lastDate: DateTime(today.year + 100),
            );
            if (date == null || !ctx.mounted) return;
            final time = await showTimePicker(
              context: ctx,
              initialTime: when == null
                  ? const TimeOfDay(hour: 18, minute: 0)
                  : TimeOfDay.fromDateTime(when!),
            );
            if (time != null && ctx.mounted) {
              set(
                () => when = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time.hour,
                  time.minute,
                ),
              );
            }
          }

          return AlertDialog(
            title: Text(
              '${existing != null
                  ? 'Edit'
                  : goal
                  ? 'Add'
                  : 'Plan'} ${goal ? 'goal' : 'date'}',
            ),
            scrollable: true,
            content: SizedBox(
              width: 420,
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      initialValue: title,
                      maxLength: 90,
                      onChanged: (v) => title = v,
                      decoration: InputDecoration(
                        labelText: context.tr('Title'),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Add a title' : null,
                    ),
                    TextFormField(
                      initialValue: notes,
                      maxLines: 3,
                      maxLength: 900,
                      onChanged: (v) => notes = v,
                      decoration: InputDecoration(
                        labelText: context.tr('Notes or supplies'),
                      ),
                    ),
                    TextFormField(
                      initialValue: cost,
                      maxLength: 8,
                      onChanged: (v) => cost = v.trim(),
                      decoration: InputDecoration(
                        labelText: context.tr('Budget for two (USD)'),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (_) =>
                          cost.isNotEmpty && !RegExp(r'^\d+$').hasMatch(cost)
                          ? 'Enter whole dollars'
                          : null,
                    ),
                    if (goal) ...[
                      DropdownButtonFormField<String>(
                        initialValue: group,
                        isExpanded: true,
                        items: [
                          for (final name in [
                            'Experiences',
                            'Travel',
                            'Food',
                            'Learning',
                            'Home',
                            'Family',
                            'Money',
                            'Personal growth',
                          ])
                            DropdownMenuItem(value: name, child: Text(name)),
                        ],
                        onChanged: (v) => group = v!,
                        decoration: InputDecoration(
                          labelText: context.tr('Category'),
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr('Pin to top')),
                        value: pinned,
                        onChanged: (v) => set(() => pinned = v!),
                      ),
                    ] else
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr('Reunion countdown')),
                        value: reunion,
                        onChanged: (v) => set(() => reunion = v!),
                      ),
                    OutlinedButton.icon(
                      onPressed: chooseDay,
                      icon: const Icon(Icons.calendar_month_rounded),
                      label: Text(
                        when == null
                            ? goal
                                  ? 'Add target date'
                                  : 'Pick date and time'
                            : formatted(when!),
                      ),
                    ),
                    if (goal && when != null)
                      TextButton(
                        onPressed: () => set(() => when = null),
                        child: Text(context.tr('Remove target date')),
                      ),
                    if (when != null)
                      Text(context.tr('Local time on this device')),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('Cancel')),
              ),
              FilledButton(
                onPressed: !goal && when == null
                    ? null
                    : () {
                        if (form.currentState!.validate()) {
                          Navigator.pop(ctx, true);
                        }
                      },
                child: Text(context.tr('Save')),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || saved != true) return;
    change(() {
      final map =
          existing ??
          <String, dynamic>{
            'id': DateTime.now().microsecondsSinceEpoch.toString(),
            'done': false,
            'steps': <dynamic>[],
          };
      map.addAll(<String, dynamic>{
        'title': title.trim(),
        'detail': notes.trim(),
        'when': when?.toIso8601String(),
        'cost': int.tryParse(cost),
        'category': group,
        'pinned': pinned,
        'meet': reunion,
      });
      if (existing == null) (goal ? goals : plans).add(map);
    });
    if (!goal && when != null) month = DateTime(when!.year, when!.month);
    switchTab(goal ? 2 : 1);
  }

  Future<void> detail(Map item, bool goal) async {
    final steps = item['steps'] as List;
    final completed = item['done'] == true;
    final scheduledDay = goal
        ? null
        : DateUtils.dateOnly(DateTime.parse(item['when']));
    final future = scheduledDay?.isAfter(DateTime.now()) ?? false;
    final awardKey = goal
        ? null
        : 'date:${(item['when'] as String).split('T').first}';
    final eligible =
        !goal && !(widget.data['earned'] as Map).containsKey(awardKey);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          void edit(VoidCallback update) {
            change(update);
            set(() {});
          }

          return AlertDialog(
            title: Text(item['title']),
            scrollable: true,
            content: SizedBox(
              width: 400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(caption(item, goal), style: _bold),
                  if (item['detail'] != '') ...[
                    const SizedBox(height: 12),
                    Text(item['detail']),
                  ],
                  const SizedBox(height: 12),
                  if (!completed && goal) ...[
                    if (steps.isNotEmpty)
                      LinearProgressIndicator(
                        value:
                            steps.where((s) => s['done'] == true).length /
                            steps.length,
                      ),
                    for (final step in steps)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: step['done'],
                        title: Text(step['title']),
                        onChanged: (v) => edit(() => step['done'] = v),
                        secondary: IconButton(
                          tooltip: 'Delete step',
                          onPressed: () => edit(() => steps.remove(step)),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () async {
                        String text = '';
                        final result = await showDialog<String>(
                          context: ctx,
                          builder: (c) => AlertDialog(
                            scrollable: true,
                            title: Text(context.tr('New step')),
                            content: TextField(
                              autofocus: true,
                              maxLength: 120,
                              decoration: InputDecoration(
                                labelText: context.tr('Step'),
                              ),
                              onChanged: (v) => text = v.trim(),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c),
                                child: Text(context.tr('Cancel')),
                              ),
                              FilledButton(
                                onPressed: () {
                                  if (text.isNotEmpty) Navigator.pop(c, text);
                                },
                                child: Text(context.tr('Add')),
                              ),
                            ],
                          ),
                        );
                        if (ctx.mounted && result != null) {
                          edit(
                            () => steps.add({'title': result, 'done': false}),
                          );
                        }
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: Text(context.tr('Add step')),
                    ),
                  ],
                  if (!goal && completed) ...[
                    Text(context.tr('How was the date?')),
                    row([
                      for (int n = 1; n <= 5; n++)
                        IconButton(
                          tooltip: 'Rate $n out of 5',
                          onPressed: () => edit(() => item['rating'] = n),
                          icon: Icon(
                            n <= (item['rating'] ?? 0)
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                          ),
                          color: colors.primary,
                        ),
                    ]),
                  ],
                  if (!completed && future)
                    const Text(
                      'Complete this date on the planned day or later.',
                    )
                  else if (!completed)
                    FilledButton.icon(
                      onPressed: () => Navigator.pop(ctx, 'done'),
                      label: Text(
                        goal
                            ? context.tr('Complete goal')
                            : eligible
                            ? context.tr('Complete date  +50 XP')
                            : context.tr('Complete date'),
                      ),
                      icon: const Icon(Icons.check_rounded),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'delete'),
                child: Text(context.tr('Delete')),
              ),
              if (!completed)
                TextButton(
                  onPressed: () => Navigator.pop(ctx, 'edit'),
                  child: Text(context.tr('Edit')),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('Close')),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted) return;
    if (action == 'done') {
      setState(() {
        item['done'] = true;
        for (final step in steps) {
          step['done'] = true;
        }
        showFinished = true;
      });
      if (eligible) {
        widget.award(awardKey!, 50);
      } else {
        widget.save();
      }
      _top();
    } else if (action == 'edit') {
      await schedule(goal: goal, existing: item);
    } else if (action == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text('Delete this ${goal ? 'goal' : 'date'}?'),
          content: Text(item['title']),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.tr('Delete')),
            ),
          ],
        ),
      );
      if (mounted && ok == true) {
        change(() => (goal ? goals : plans).remove(item));
      }
    }
  }

  bool earned(int id) =>
      (widget.data['earned'] as Map?)?.containsKey(
        challengeKey(id, DateTime.now()),
      ) ??
      false;

  List<Widget Function()> challengeList() {
    final all = [
      for (int i = 0; i < challenges.length; i++)
        if (category == null || challenges[i].category == category) i,
    ];
    final id = all.contains(featured) ? featured : all.first;
    final challenge = challenges[id];
    final done = earned(id);
    final categories = challenges.map((c) => c.category).toSet().toList()
      ..sort();
    return [
      () => box([
        Row(
          children: [
            badge(done ? Icons.check_rounded : Icons.bolt_rounded, _peach),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${context.tr(challenge.category)}  ·  ${challenge.minutes} min',
                style: _bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(context.tr(challenge.text), style: fonts.titleLarge?.merge(_bold)),
        const SizedBox(height: 18),
        row([
          if (done)
            Text(context.tr('Completed today'), style: _bold)
          else
            FilledButton.icon(
              onPressed: () {
                if (earned(id)) return;
                widget.award(challengeKey(id, DateTime.now()), 30);
                setState(() {});
              },
              icon: const Icon(Icons.check_rounded),
              label: Text(context.tr('Complete  +30 XP')),
            ),
          if (all.length > 1)
            OutlinedButton.icon(
              onPressed: () {
                final next = all.where((i) => i != id && !earned(i)).toList()
                  ..shuffle();
                setState(
                  () => featured = next.isEmpty
                      ? all[(all.indexOf(id) + 1) % all.length]
                      : next.first,
                );
              },
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.tr('Try another')),
            ),
        ]),
      ], color: done ? _mint : _violet),
      () => DropdownButtonFormField<String>(
        initialValue: category ?? '',
        decoration: InputDecoration(labelText: context.tr('Category')),
        isExpanded: true,
        items: [
          DropdownMenuItem(
            value: '',
            child: Text(context.tr('All challenges')),
          ),
          for (final c in categories)
            DropdownMenuItem(value: c, child: Text(context.tr(c))),
        ],
        onChanged: (v) {
          setState(() => category = v == '' ? null : v);
          _top();
        },
      ),
      for (final i in all)
        if (i != id)
          () => tile(
            earned(i)
                ? badge(Icons.check_rounded, _mint)
                : badge(Icons.bolt_rounded, _peach),
            context.tr(challenges[i].text),
            '${context.tr(challenges[i].category)}  ·  ${challenges[i].minutes} min${earned(i) ? '  ·  Done' : ''}',
            null,
            () {
              setState(() => featured = i);
              _top();
            },
          ),
    ];
  }
}

class _VoteCard extends StatefulWidget {
  const _VoteCard({super.key, required this.choose, required this.child});
  final ValueChanged<bool> choose;
  final Widget child;

  @override
  State<_VoteCard> createState() => _VoteCardState();
}

class _VoteCardState extends State<_VoteCard> {
  double offset = 0;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      onHorizontalDragUpdate: (event) => setState(() {
        offset = (offset + event.delta.dx).clamp(-85.0, 85.0);
      }),
      onHorizontalDragEnd: (event) {
        final dx = offset;
        setState(() => offset = 0);
        if (dx.abs() >= 55) widget.choose(dx > 0);
      },
      onHorizontalDragCancel: () => setState(() => offset = 0),
      child: Transform.translate(
        offset: Offset(reduced ? 0 : offset * .5, 0),
        child: Transform.rotate(
          angle: reduced ? 0 : offset * .001,
          child: widget.child,
        ),
      ),
    );
  }
}
