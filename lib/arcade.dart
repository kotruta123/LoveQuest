import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'languages.dart';
import 'share_result.dart';
import 'store.dart';
import 'ui.dart';

part 'arcade_boards.dart';
part 'arcade_signals.dart';

enum _Game {
  pairs(
    'Pocket Pairs',
    'Take turns finding the six matching pairs.',
    'Versus',
    lilac,
    Icons.style_rounded,
  ),
  relay(
    'Pattern Relay',
    'Build a pattern for your partner to remember.',
    'Team',
    mint,
    Icons.touch_app_rounded,
  ),
  signals(
    'Secret Signals',
    'Give spoken clues while avoiding two forbidden words.',
    'Team',
    peach,
    Icons.record_voice_over_rounded,
  ),
  bloom(
    'Four in Bloom',
    'Plant a line of four before your partner does.',
    'Versus',
    blush,
    Icons.local_florist_rounded,
  );

  const _Game(this.title, this.description, this.mode, this.color, this.icon);
  final String title, description, mode;
  final Color color;
  final IconData icon;

  String get reward => 'arcade:$name:$today';
}

const _darkPink = Color(0xff9c214e);
const _gap = SizedBox(height: 16);

int _complete(Quest q) =>
    _Game.values.where((g) => q.earned.containsKey(g.reward)).length;

class ArcadeBanner extends ConsumerWidget {
  const ArcadeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = _complete(ref.watch(quest));
    return _Link(
      color: butter,
      title: context.tr('Couples arcade'),
      caption: context.tr('4 mini-games  ·  {n} of 4 today', {'n': count}),
      picture: const _Tickets(),
      onTap: () => open(context, const Arcade()),
    );
  }
}

// Two overlapping playing cards. The same suits appear on the game boards.
class _Tickets extends StatelessWidget {
  const _Tickets();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 70,
      height: 70,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final card in [(0, -12.0, -.25), (1, 12.0, .23)])
            Transform.translate(
              offset: Offset(card.$2, 0),
              child: Transform.rotate(
                angle: card.$3,
                child: Container(
                  width: 40,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: ink, width: 1.6),
                    boxShadow: const [
                      BoxShadow(offset: Offset(0, 3), color: Color(0x4536253e)),
                    ],
                  ),
                  child: _symbol(card.$1, 24),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Link extends StatelessWidget {
  const _Link({
    required this.title,
    required this.caption,
    required this.picture,
    required this.color,
    required this.onTap,
    this.badge,
  });
  final String title, caption;
  final String? badge;
  final Widget picture;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (badge != null) Text(badge!, style: font(13, _darkPink)),
        Text(title, style: font(20, ink)),
        const SizedBox(height: 4),
        Text(caption, style: font(14, ink, FontWeight.w700)),
      ],
    );
    const arrow = Icon(Icons.chevron_right_rounded, color: ink);
    return Semantics(
      button: true,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Keep the whole width for copy at larger accessibility sizes.
                if (constraints.maxWidth <
                    MediaQuery.textScalerOf(context).scale(20) * 7 + 110) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [picture, const Spacer(), arrow]),
                      const SizedBox(height: 8),
                      copy,
                    ],
                  );
                }
                return Row(
                  children: [
                    picture,
                    const SizedBox(width: 12),
                    Expanded(child: copy),
                    arrow,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class Arcade extends ConsumerWidget {
  const Arcade({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final count = _complete(q);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Couples arcade'))),
      body: SafeArea(
        child: page([
          Text('One phone, two players', style: font(25)),
          const SizedBox(height: 8),
          Text(
            count == 4
                ? 'You collected all 80 XP today. Replay any favorite.'
                : 'Finish each game for 20 shared XP once a day. Play again as often as you like.',
          ),
          _gap,
          for (final game in _Game.values) ...[
            _Link(
              title: game.title,
              caption: game.description,
              badge:
                  '${game.mode}   ·   ${q.earned.containsKey(game.reward) ? "Done today" : "+20 XP"}',
              picture: CircleAvatar(
                backgroundColor: Colors.white70,
                radius: 25,
                child: Icon(game.icon, color: ink, size: 27),
              ),
              color: game.color,
              onTap: () => open(context, _Match(game)),
            ),
            _gap,
          ],
        ], width: 490),
      ),
    );
  }
}

// Only the public score is sent to the share preview. Player names stay local.
typedef _Outcome = ({String headline, String score, Widget? board});
typedef _Finish = void Function(_Outcome result);
typedef _Players = ({String first, String second});

class _Match extends ConsumerStatefulWidget {
  const _Match(this.game);
  final _Game game;
  @override
  ConsumerState<_Match> createState() => _MatchState();
}

class _MatchState extends ConsumerState<_Match> {
  _Outcome? result;
  int attempt = 0;
  bool earned = false;
  final scroll = ScrollController();

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void finish(_Outcome outcome) {
    if (!mounted || result != null) return;
    final key = widget.game.reward;
    final q = ref.read(quest);
    setState(() {
      earned = !q.earned.containsKey(key);
      result = outcome;
    });
    q.award(key, 20);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void replay() {
    setState(() {
      result = null;
      attempt++;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final a = q.a == q.b ? '${q.a} (1)' : q.a;
    final b = q.a == q.b ? '${q.b} (2)' : q.b;
    final people = attempt.isEven
        ? (first: a, second: b)
        : (first: b, second: a);
    final game = widget.game;
    final recap = result;
    return Scaffold(
      appBar: AppBar(title: Text(game.title)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              child: recap == null
                  ? switch (game) {
                      _Game.pairs => _Pairs(people, finish),
                      _Game.relay => _Relay(people, finish),
                      _Game.signals => _Signals(people, finish),
                      _Game.bloom => _Bloom(people, finish),
                    }
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        panel(context, [
                          Icon(game.icon, size: 38, color: _darkPink),
                          const SizedBox(height: 8),
                          Semantics(
                            liveRegion: true,
                            child: Text(recap.headline, style: font(24, ink)),
                          ),
                          Text(recap.score, style: font(18, ink)),
                          const SizedBox(height: 8),
                          Text(
                            earned
                                ? '+20 shared XP'
                                : 'Today’s XP already earned',
                            style: font(15, _darkPink),
                          ),
                        ], color: game.color),
                        if (recap.board != null) ...[_gap, recap.board!],
                        _gap,
                        FilledButton.icon(
                          onPressed: replay,
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Play again'),
                        ),
                        TextButton.icon(
                          onPressed: () => open(
                            context,
                            ResultCard(title: game.title, detail: recap.score),
                          ),
                          icon: const Icon(Icons.ios_share_rounded),
                          label: const Text('Preview score card'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Back to arcade'),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _status(String heading, String detail, Color color) => Semantics(
  liveRegion: true,
  child: Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 17),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(heading, style: font(21, ink)),
        const SizedBox(height: 5),
        Text(detail, style: font(15, ink, FontWeight.w700)),
      ],
    ),
  ),
);
