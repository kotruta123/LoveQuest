import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'languages.dart';
import 'pocket_deck.dart';
import 'ui.dart';

const _icons = [
  Icons.celebration_rounded,
  Icons.volunteer_activism_rounded,
  Icons.forum_rounded,
  Icons.graphic_eq_rounded,
  Icons.tips_and_updates_rounded,
  Icons.museum_rounded,
];
const _colors = [peach, blush, lilac, sky, butter, mint];
const _space = SizedBox(height: 14);
const _green = Color(0xff146254);

class PocketBanner extends StatelessWidget {
  const PocketBanner({super.key});
  @override
  Widget build(BuildContext context) => Material(
    color: mint,
    borderRadius: BorderRadius.circular(25),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => open(context, const PocketDates()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            const SizedBox(
              width: 62,
              height: 58,
              child: ExcludeSemantics(
                child: Stack(
                  children: [
                    Positioned(
                      left: 1,
                      top: 1,
                      child: Icon(
                        Icons.chat_bubble_rounded,
                        size: 45,
                        color: _green,
                      ),
                    ),
                    Positioned(
                      top: 9,
                      left: 14,
                      child: Icon(
                        Icons.favorite_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    Positioned(
                      right: 1,
                      bottom: 1,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xffbe5e1a),
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('Pocket dates'), style: font(19, ink)),
                  Text(
                    context.tr('2–10 min · Together or apart'),
                    style: font(14, _green, FontWeight.w700),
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

class PocketDates extends StatefulWidget {
  const PocketDates({super.key});
  @override
  State<PocketDates> createState() => _PocketDatesState();
}

enum _Pick { browse, first, pass, second, noMatch }

class _PocketDatesState extends State<PocketDates> {
  final random = Random();
  int minutes = 0;
  String mood = 'Any mood';
  _Pick mode = _Pick.browse;
  final first = <PocketKind>{};
  final second = <PocketKind>{};
  final scroll = ScrollController();

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void change(_Pick next) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      mode = next;
      if (next == _Pick.browse ||
          next == _Pick.first ||
          next == _Pick.noMatch) {
        first.clear();
        second.clear();
      }
    });
  }

  void play(PocketKind kind) {
    change(_Pick.browse);
    open(
      context,
      PocketSession(initial: PocketCard(kind, random.nextInt(cardsPerPocket))),
    );
  }

  Future<void> enterCode() async {
    final picked = await showDialog<PocketCard>(
      context: context,
      builder: (_) => const _CodeDialog(),
    );
    if (mounted && picked != null) {
      await open(context, PocketSession(initial: picked, guest: true));
    }
  }

  Widget option(PocketKind kind) {
    final selected = mode == _Pick.first ? first : second;
    final choosing = mode != _Pick.browse;
    final active = choosing && selected.contains(kind);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: _colors[kind.index],
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: active ? _green : Colors.transparent,
            width: 2,
          ),
        ),
        child: Semantics(
          selected: choosing ? active : null,
          button: true,
          child: InkWell(
            onTap: () {
              if (!choosing) {
                play(kind);
                return;
              }
              setState(() {
                if (!selected.remove(kind)) selected.add(kind);
              });
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 12, 14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(_icons[kind.index], color: ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${kind.minutes} min  ·  ${context.tr(kind.mood)}',
                          style: font(13, ink, FontWeight.w700),
                        ),
                        Text(context.tr(kind.title), style: font(18, ink)),
                        const SizedBox(height: 4),
                        Text(
                          kind.summary,
                          style: font(14, ink, FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    choosing
                        ? (active
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded)
                        : Icons.chevron_right_rounded,
                    color: ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = pocketOptions(minutes, mood);
    final browsing = mode == _Pick.browse;
    final picking = mode == _Pick.first || mode == _Pick.second;
    final playerOne = mode == _Pick.first;
    final current = playerOne ? first : second;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Pocket dates'))),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 610),
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 36),
              children: [
                if (browsing) ...[
                  Text(context.tr('What fits right now?'), style: font(27)),
                  const SizedBox(height: 8),
                  const Text(
                    'Six short games for two. Talk in person or on a call. Keep your words off the screen.',
                  ),
                  _space,
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final n in [0, 2, 5, 10])
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            n == 0 ? context.tr('Any time') : '≤ $n min',
                          ),
                          selected: n == minutes,
                          onSelected: (_) => setState(() => minutes = n),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in [
                        'Any mood',
                        'Unwind',
                        'Play',
                        'Celebrate',
                      ])
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(context.tr(value)),
                          selected: value == mood,
                          onSelected: (_) => setState(() => mood = value),
                        ),
                    ],
                  ),
                  _space,
                  if (options.isEmpty) ...[
                    const Text(
                      'No cards fit both filters. Give yourselves a few more minutes or try another mood.',
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        minutes = 0;
                        mood = 'Any mood';
                      }),
                      child: Text(context.tr('Reset filters')),
                    ),
                  ] else ...[
                    FilledButton.icon(
                      icon: const Icon(Icons.shuffle_rounded),
                      label: Text(context.tr('Surprise us')),
                      onPressed: () =>
                          play(options[random.nextInt(options.length)]),
                    ),
                  ],
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.favorite_border_rounded),
                        label: Text(context.tr('Match privately')),
                        onPressed: () => change(_Pick.first),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.tag_rounded),
                        label: Text(context.tr('Enter card code')),
                        onPressed: enterCode,
                      ),
                    ],
                  ),
                  _space,
                  for (final kind in options) option(kind),
                  const Text(
                    'Apart? Send a card code. Your partner can open the same card here. Each of you taps through at your own pace.',
                  ),
                  _space,
                  const _Background(),
                ] else if (picking) ...[
                  Text(
                    playerOne ? 'Player 1 picks' : 'Player 2 picks',
                    style: font(26),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose anything you feel like doing. We’ll suggest one shared pick. You can always skip.',
                  ),
                  if (minutes != 0 || mood != 'Any mood')
                    const Text('Private matching uses all six activities.'),
                  _space,
                  for (final kind in PocketKind.values) option(kind),
                  FilledButton(
                    onPressed: current.isEmpty
                        ? null
                        : () {
                            if (playerOne) {
                              change(_Pick.pass);
                              return;
                            }
                            final shared = first.intersection(second).toList();
                            if (shared.isEmpty) {
                              change(_Pick.noMatch);
                              return;
                            }
                            play(shared[random.nextInt(shared.length)]);
                          },
                    child: Text(playerOne ? 'Hide & pass' : 'Find our match'),
                  ),
                ] else if (mode == _Pick.pass) ...[
                  panel(context, [
                    const Icon(
                      Icons.swap_horiz_rounded,
                      size: 48,
                      color: _green,
                    ),
                    _space,
                    Text('Pass to Player 2', style: font(25, ink)),
                    _space,
                    Text(
                      'The first picks are hidden. Hand over the phone when you’re ready.',
                      style: font(16, ink, FontWeight.w600),
                    ),
                  ], color: mint),
                  _space,
                  FilledButton(
                    onPressed: () => change(_Pick.second),
                    child: const Text('Choose my activities'),
                  ),
                ] else ...[
                  Text('Different moods today', style: font(25)),
                  _space,
                  const Text(
                    'It’s fine to want different things. You can stop here or pick something together another time.',
                  ),
                ],
                if (!browsing)
                  TextButton(
                    onPressed: () => change(_Pick.browse),
                    child: const Text('Clear picks and leave matching'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Background extends StatelessWidget {
  const _Background();
  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: const Text('Why these activities?'),
    tilePadding: EdgeInsets.zero,
    children: const [
      Text(
        'Research on close relationships inspired four ideas here. Follow up on a small win, name what you appreciate, check what you heard and try something new.',
      ),
      _space,
      Text(
        'Gable and colleagues (2004) studied responses to good news. Algoe and colleagues (2016) studied thanks. Laurenceau and colleagues (1998) studied responsiveness. Aron and colleagues (2000) tested novel shared activities.',
      ),
      _space,
      Text(
        'These specific games have not been clinically tested. Play only if you both feel comfortable. You can stop for any reason. No one needs to share anything personal.',
      ),
    ],
  );
}

class _CodeDialog extends StatefulWidget {
  const _CodeDialog();
  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  String code = '';
  bool invalid = false;
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(context.tr('Enter card code')),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'A card code chooses a public prompt. It doesn’t connect devices or send messages.',
        ),
        _space,
        TextField(
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: 6,
          decoration: InputDecoration(
            labelText: 'Card code',
            hintText: 'PD1-01',
            errorText: invalid ? 'Use PD1-01 through PD1-48' : null,
          ),
          onChanged: (value) => setState(() {
            code = value;
            invalid = false;
          }),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          final card = PocketCard.parse(code);
          if (card == null) {
            setState(() => invalid = true);
            return;
          }
          Navigator.pop(context, card);
        },
        child: const Text('Open card'),
      ),
    ],
  );
}

/// The same guide renders for local play, a card code or a paired session.
/// A code only identifies a public activity. No answers go into storage.
class PocketGuide extends StatelessWidget {
  const PocketGuide({
    super.key,
    required this.card,
    required this.step,
    required this.first,
    required this.second,
  });
  final PocketCard card;
  final int step;
  final String first, second;
  @override
  Widget build(BuildContext context) {
    final k = card.kind;
    final role = [first, second, 'Switch roles', 'Together'][step];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        panel(context, [
          Row(
            children: [
              Icon(_icons[k.index], color: ink, size: 28),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr(k.title), style: font(17, ink))),
            ],
          ),
          const SizedBox(height: 22),
          Text(card.prompt, style: font(27, ink)),
          const SizedBox(height: 20),
          Semantics(
            label: 'Step ${step + 1} of $pocketSteps',
            child: Row(
              children: [
                for (int i = 0; i < pocketSteps; i++)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(right: 5),
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= step ? ink : Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ], color: _colors[k.index]),
        const SizedBox(height: 22),
        Semantics(
          liveRegion: true,
          child: Text('${step + 1} / $pocketSteps  ·  $role', style: font(20)),
        ),
        _space,
        Text(
          k.steps[step],
          style: const TextStyle(
            fontSize: 18,
            height: 1.45,
            fontWeight: FontWeight.w600,
          ),
        ),
        _space,
      ],
    );
  }
}

class PocketSession extends StatefulWidget {
  const PocketSession({super.key, required this.initial, this.guest = false});
  final PocketCard initial;
  final bool guest;
  @override
  State<PocketSession> createState() => _PocketSessionState();
}

class _PocketSessionState extends State<PocketSession> {
  late PocketCard card = widget.initial;
  int step = 0;
  late final deck = [
    for (int i = 0; i < cardsPerPocket; i++)
      if (i != card.index) i,
  ]..shuffle();
  void another() {
    if (deck.isEmpty) {
      deck.addAll(
        [
          for (int i = 0; i < cardsPerPocket; i++)
            if (i != card.index) i,
        ]..shuffle(),
      );
    }
    setState(() {
      card = PocketCard(card.kind, deck.removeLast());
      step = 0;
    });
  }

  Future<void> copy() async {
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: card.code));
      message =
          'Card code copied. Your partner can enter it in Play › Pocket dates.';
    } catch (_) {
      message = 'Read the code aloud or type it in a chat you trust.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final finished = step == pocketSteps;
    final code = card.code;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Pocket dates'))),
      body: SafeArea(
        child: KeyedSubtree(
          key: ValueKey((card.id, step)),
          child: page([
            if (!finished) ...[
              PocketGuide(
                card: card,
                step: step,
                first: widget.guest ? 'Your partner starts' : 'Player 1 starts',
                second: widget.guest ? 'Your turn' : 'Player 2 responds',
              ),
              FilledButton(
                onPressed: () => setState(() => step++),
                child: Text(
                  step == pocketSteps - 1 ? 'Finish together' : 'Next step',
                ),
              ),
              if (!widget.guest)
                OutlinedButton.icon(
                  onPressed: another,
                  icon: const Icon(Icons.shuffle),
                  label: const Text('Different card'),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Stop for now'),
              ),
              const Text('Skip anything. No timer, score or saved answers.'),
              const SizedBox(height: 18),
              panel(context, [
                Text('On a call?', style: font(17)),
                const Text(
                  'Send this code to open the same prompt. The sender starts. Tap through together. If you switch cards, send the new code.',
                ),
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(code, style: font(23)),
                    TextButton.icon(
                      onPressed: copy,
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Copy card code'),
                    ),
                  ],
                ),
              ], pad: 16),
            ] else ...[
              panel(context, [
                const Icon(Icons.favorite_rounded, color: _green, size: 42),
                _space,
                Text('A moment for two', style: font(27, ink)),
                _space,
                Text(
                  'What would you like to do again? Make a plan together or simply enjoy the moment.',
                  style: font(17, ink, FontWeight.w600),
                ),
              ], color: mint),
              _space,
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to pocket dates'),
              ),
              if (!widget.guest)
                TextButton(
                  onPressed: another,
                  child: const Text('Another card'),
                ),
            ],
          ], width: 540),
        ),
      ),
    );
  }
}

typedef PocketAction =
    Future<void> Function(String operation, Map<String, dynamic> arguments);

/// Render only a server-authorized snapshot. Both partners control progress.
class PocketRoom extends StatelessWidget {
  const PocketRoom({
    super.key,
    required this.room,
    required this.partner,
    required this.act,
  });
  final Map<String, dynamic>? room;
  final String partner;
  final PocketAction act;
  @override
  Widget build(BuildContext context) {
    final state = room;
    if (state == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('Pocket dates'), style: font(24)),
          _space,
          const Text(
            'On a call? Invite your partner to the same four steps. Each person taps Ready to move on. Either can end the date at any time.',
          ),
          _space,
          const Text(
            'The service keeps one card, progress and readiness per pair. No spoken answers are collected. End to clear the room. Inactive rooms become unavailable after 24 hours.',
          ),
          _space,
          for (final kind in PocketKind.values)
            Card(
              child: ListTile(
                leading: Icon(_icons[kind.index]),
                title: Text(context.tr(kind.title), style: font(17)),
                subtitle: Text('${kind.minutes} min · ${kind.summary}'),
                trailing: const Icon(Icons.add_rounded),
                onTap: () async {
                  if (await confirm(
                        context,
                        'Invite $partner?',
                        'Share the activity “${kind.title}”. Only start if you both want to play.',
                        'Invite partner',
                      ) &&
                      context.mounted) {
                    await act('invite', {
                      'activity': PocketCard(
                        kind,
                        Random().nextInt(cardsPerPocket),
                      ).id,
                    });
                  }
                },
              ),
            ),
        ],
      );
    }
    final card = PocketCard.fromId(state['activity'] as int);
    final step = state['step'] as int;
    final host = state['host'] == true;
    final ready = state['ready'] == true;
    Future<void> move(String operation) =>
        act(operation, {'room_id': state['id'], 'expected_step': step});
    if (card == null || step < -1 || step > pocketSteps) {
      return const Text('This date needs a newer version of HugShuffle.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (step == -1) ...[
          panel(context, [
            Text(
              host ? 'Invitation sent' : '$partner invited you',
              style: font(17, ink),
            ),
            _space,
            Text(context.tr(card.kind.title), style: font(24, ink)),
            Text(card.kind.summary, style: font(16, ink, FontWeight.w600)),
            _space,
            Text(
              host
                  ? 'Ask your partner to open Pocket dates here.'
                  : 'You can join or pass. No answers are recorded. You both control the pace.',
              style: font(15, ink, FontWeight.w600),
            ),
          ], color: _colors[card.kind.index]),
          _space,
          if (!host)
            FilledButton(
              onPressed: () => move('join'),
              child: const Text('Join date'),
            ),
        ] else if (step < pocketSteps) ...[
          PocketGuide(
            card: card,
            step: step,
            first: host ? 'You start' : '$partner starts',
            second: host ? '$partner responds' : 'You respond',
          ),
          FilledButton(
            onPressed: ready ? null : () => move('ready'),
            child: Text(ready ? 'Waiting for partner' : 'Ready'),
          ),
          if (ready)
            TextButton(
              onPressed: () => move('hold'),
              child: const Text('I need more time'),
            ),
          _space,
          const Text(
            'The card moves on when both are ready. You can stop at any time.',
          ),
        ] else ...[
          Text('A moment for two', style: font(26)),
          _space,
          const Text(
            'You both finished. What would you like to do again? Clear the room to invite each other to another date.',
          ),
        ],
        _space,
        OutlinedButton(
          onPressed: () => move('leave'),
          child: Text(
            step == -1
                ? (host ? 'Cancel invitation' : 'Pass on this date')
                : step == pocketSteps
                ? 'Clear room'
                : 'End for both',
          ),
        ),
      ],
    );
  }
}
