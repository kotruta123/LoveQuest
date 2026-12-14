import 'languages.dart';
import 'share_result.dart';
import 'ui.dart' show open;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'game_decks.dart';
import 'game_widgets.dart';
export 'game_decks.dart' show gameTitles, gameRules;

enum _Stage { intro, first, pass, second, review, reveal, recap }

/// A single session keeps its answers only in memory. Passing the device
/// replaces the previous widget tree immediately, with no reverse navigation.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.index,
    required this.a,
    required this.b,
    required this.onWin,
    this.memoryHint,
    this.saveStory,
  });
  final int index;
  final String a, b;
  final String? memoryHint;
  final void Function(String title, String body)? saveStory;
  final VoidCallback onWin;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late List<CardData> deck;
  String truthMode = truthModes.keys.first;
  final fields = List.generate(3, (_) => TextEditingController());
  final scroll = ScrollController();
  final drawing = <({Color color, List<Offset> path})>[];
  final picked = <String>[];
  final log = <String>[];
  final bids = [100, 100];
  final checked = <int>{};

  _Stage stage = _Stage.intro;
  int round = 0, cursor = 0, score = 0, bid = 0;
  bool hit = false, hint = false, saved = false;
  String one = '', two = '', error = '', detail = '';
  List<String> options = [];
  int get total => roundsFor(widget.index);
  int get game => widget.index == 19 ? championship[round] : widget.index;
  CardData get card => deck[cursor % deck.length];
  bool get second => stage == _Stage.second;
  String get a => widget.a == widget.b ? '${widget.a} (1)' : widget.a;
  String get b => widget.a == widget.b ? '${widget.b} (2)' : widget.b;
  int get leader => round % 2;
  String get firstName => leader == 0 ? a : b;
  String get secondName => leader == 0 ? b : a;
  String get current => second ? secondName : firstName;
  ColorScheme get colors => Theme.of(context).colorScheme;
  TextTheme get type => Theme.of(context).textTheme;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  void _deal() {
    deck = widget.index == 4
        ? dealTruth(truthMode)
        : dealGame(widget.index, a, b);
    round = cursor = score = 0;
    log.clear();
    saved = false;
    bids[0] = bids[1] = 100;
    _reset();
  }

  void _reset() {
    for (final f in fields) {
      f.clear();
    }
    checked.clear();
    picked.clear();
    drawing.clear();
    one = two = detail = error = '';
    hit = hint = false;
    bid = 0;
    options = [...card.picks];
    if (game == 7) {
      options = options.take(3).toList()..shuffle();
    }
    if (game == 10) {
      options = [..._bingo]..shuffle();
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    for (final field in fields) {
      field.dispose();
    }
    super.dispose();
  }

  void _go(_Stage to) {
    FocusScope.of(context).unfocus();
    error = '';
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => stage = to);
  }

  void _pass(String answer) {
    one = answer;
    for (final field in fields) {
      field.clear();
    }
    bid = 0;
    picked.clear();
    _go(_Stage.pass);
  }

  void _result(bool success, String text, {String? save}) {
    if (stage == _Stage.reveal || stage == _Stage.recap) return;
    hit = success;
    detail = text;
    log.add(save ?? text);
    if (hit) score++;
    final last = round + 1 == total;
    _go(_Stage.reveal);
    if (last) widget.onWin();
  }

  void _next() {
    if (round + 1 == total) {
      _go(_Stage.recap);
    } else {
      cursor++;
      round++;
      _reset();
      _go(_Stage.first);
    }
  }

  void _skip() {
    if (widget.index == 19) {
      deck[round] = dealGame(game, a, b).first;
    } else if (game == 18 && round == 0) {
      deck.add(deck.removeAt(0));
    } else if (game != 16) {
      cursor++;
    }
    _reset();
    _go(_Stage.first);
  }

  void _compare(String value) {
    if (!second) {
      _pass(value);
      return;
    }
    two = value;
    final combined = '$firstName  ·  $one\n$secondName  ·  $two';
    if (game == 16) {
      if (one == two) {
        _result(true, combined, save: one);
      } else {
        _go(_Stage.review);
      }
    } else {
      _result(one == two, combined);
    }
  }

  String get mainButton => round + 1 == total ? 'See results' : 'Next round';

  @override
  Widget build(BuildContext context) {
    final intro = stage == _Stage.intro;
    final recap = stage == _Stage.recap;
    final passing = stage == _Stage.pass;
    final reveal = stage == _Stage.reveal;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(gameTitles[widget.index]),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (!intro && !recap) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('Round {n} of {total}', {
                            'n': round + 1,
                            'total': total,
                          }),
                          style: type.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(Icons.star_rounded, size: 20, color: colors.primary),
                      Text(' $score', style: type.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: (round + (reveal ? 1 : 0)) / total,
                    borderRadius: BorderRadius.circular(10),
                    minHeight: 8,
                  ),
                  const SizedBox(height: 22),
                  if (widget.index == 19) _label(gameTitles[game]),
                ],
                Material(
                  key: ValueKey((round, cursor, stage, card.question)),
                  color: colors.surfaceContainerLowest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                    side: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (intro) ...[
                          _bubble(
                            const [
                              Icons.psychology_rounded,
                              Icons.alt_route_rounded,
                              Icons.group_rounded,
                              Icons.bolt_rounded,
                              Icons.bubble_chart_rounded,
                              Icons.theater_comedy_rounded,
                              Icons.photo_library_rounded,
                              Icons.question_mark_rounded,
                              Icons.edit_note_rounded,
                              Icons.emoji_emotions_rounded,
                              Icons.grid_view_rounded,
                              Icons.casino_rounded,
                              Icons.brush_rounded,
                              Icons.lock_open_rounded,
                              Icons.visibility_off_rounded,
                              Icons.toll_rounded,
                              Icons.restaurant_rounded,
                              Icons.format_list_numbered_rounded,
                              Icons.auto_stories_rounded,
                              Icons.emoji_events_rounded,
                            ][widget.index],
                          ),
                          _heading(gameTitles[widget.index]),
                          _text(gameRules[widget.index]),
                          _label(
                            "${total == 1 ? context.tr('1 round') : context.tr('{n} rounds', {'n': total})}   •   ${context.tr('One device')}",
                          ),
                          if (widget.index == 4)
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 6,
                              children: [
                                for (final mode in truthModes.keys)
                                  ChoiceChip(
                                    label: Text(context.tr(mode)),
                                    selected: truthMode == mode,
                                    onSelected: (_) => setState(() {
                                      truthMode = mode;
                                      _deal();
                                    }),
                                  ),
                              ],
                            ),
                          _button('Start game', () => _go(_Stage.first)),
                        ] else if (recap)
                          ..._summary()
                        else if (passing) ...[
                          _bubble(Icons.swap_horiz_rounded),
                          _heading(
                            context.tr('Pass to {name}', {'name': secondName}),
                          ),
                          _text(
                            'The first turn is hidden. Hand over the device before continuing.',
                          ),
                          _button(
                            context.tr('I’m {name}', {'name': secondName}),
                            () => _go(_Stage.second),
                          ),
                        ] else if (reveal) ...[
                          _bubble(
                            hit
                                ? Icons.auto_awesome_rounded
                                : Icons.chat_bubble_outline_rounded,
                          ),
                          _heading(
                            hit
                                ? 'Nice work!'
                                : game == 7
                                ? 'Here’s the answer'
                                : 'Different picks',
                          ),
                          _text(detail, literal: true),
                          _button(mainButton, _next),
                        ] else if (stage == _Stage.review)
                          ..._review()
                        else
                          ..._play(),
                        if (error.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              context.tr(error),
                              textAlign: TextAlign.center,
                              style: TextStyle(color: colors.error),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (!(intro || recap || reveal || passing))
                  TextButton(
                    onPressed: _skip,
                    child: Text(
                      context.tr(switch (game) {
                        16 => 'Restart this vote',
                        18 =>
                          round == 0 ? 'New story starter' : 'Clear this line',
                        5 || 6 => 'Restart this round',
                        10 => 'Shuffle the board',
                        11 => 'Reset the wheel',
                        _ => 'Skip this prompt',
                      }),
                    ),
                  ),
                if (intro)
                  _text(
                    'Answers stay on this device for this game. Play with someone you trust and look away during private turns.',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bubble(IconData icon) => Center(
    child: Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TweenAnimationBuilder<double>(
        duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 375,
        ),
        tween: Tween(begin: .7, end: 1),
        curve: Curves.easeOutBack,
        builder: (ctx, s, child) => Transform.scale(scale: s, child: child),
        child: CircleAvatar(
          radius: 38,
          backgroundColor: colors.primaryContainer,
          child: Icon(icon, size: 36, color: colors.onPrimaryContainer),
        ),
      ),
    ),
  );
  Widget _heading(String text, {bool literal = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Text(
      literal ? text : context.tr(text),
      textAlign: TextAlign.center,
      style: type.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
    ),
  );
  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      context.tr(text),
      textAlign: TextAlign.center,
      style: type.titleSmall?.copyWith(
        color: colors.primary,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
  Widget _text(String text, {bool literal = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      literal ? text : context.tr(text),
      textAlign: TextAlign.center,
      style: type.bodyLarge?.copyWith(height: 1.4),
    ),
  );
  Widget _button(
    String title,
    VoidCallback? action, {
    bool outline = false,
    bool literal = false,
  }) {
    final child = Text(
      literal ? title : context.tr(title),
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
    );
    const padding = EdgeInsets.symmetric(vertical: 14, horizontal: 14);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: outline
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(padding: padding),
              onPressed: action,
              child: child,
            )
          : FilledButton(
              style: FilledButton.styleFrom(padding: padding),
              onPressed: action,
              child: child,
            ),
    );
  }

  Widget _field(String label, [int index = 0]) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextField(
      controller: fields[index],
      maxLength: 140,
      maxLines: 2,
      minLines: 1,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      onChanged: (_) {
        if (error.isNotEmpty) setState(() => error = '');
      },
      decoration: InputDecoration(
        labelText: context.tr(label),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
  );
  String _answer([int index = 0]) => fields[index].text.trim();
  Widget _submit(String label, ValueChanged<String> action, {int count = 1}) =>
      _button(label, () {
        final values = List<String>.generate(count, _answer);
        if (values.contains('')) {
          setState(() => error = 'Fill in each answer first.');
        } else if (values.map((v) => v.toLowerCase()).toSet().length != count) {
          setState(() => error = 'Make each answer different.');
        } else {
          action(values.first);
        }
      });

  static const _bingo = [
    'Trade a song',
    'Share a wish',
    'Tell a joke',
    'Silly faces',
    'High five',
    'Pick a date',
    'Tiny toast',
    'Learn a word',
    'Give thanks',
    'Name a star',
    'Trade stories',
    'Invent a dance',
    'Make a rhyme',
    'Draw a pet',
    'Hum a tune',
  ];
  bool get _line => const [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ].any((line) => line.every(checked.contains));

  List<Widget> _play() {
    final q = card.question;
    final turn = _label(context.tr('{name}, your turn', {'name': current}));
    final lock = second ? 'Reveal answers' : 'Lock in & pass';
    switch (game) {
      case 0:
      case 1:
      case 2:
      case 3:
      case 16:
        return [
          turn,
          if (game == 3) RoundClock(5, key: ValueKey(second)),
          if (game == 0 && second)
            _text(context.tr('Predict {name}’s pick', {'name': firstName})),
          if (game == 2) _text('Who’s more likely to…'),
          _heading(q),
          for (final option in options)
            _button(
              option,
              () => _compare(game == 2 ? option : context.tr(option)),
              outline: true,
              literal: game == 2,
            ),
        ];
      case 4:
        return [
          turn,
          if (one.isEmpty) ...[
            _heading('Truth or dare?'),
            _button('Truth', () => setState(() => one = options.first)),
            _button(
              'Dare',
              () => setState(() => one = options.last),
              outline: true,
            ),
          ] else ...[
            _heading(one),
            _text('Only if you both want to. Skip anytime.'),
            _button(
              'Done!',
              () => _result(
                true,
                '$firstName completed a ${one == options.first ? 'truth' : 'dare'}.',
              ),
            ),
          ],
        ];
      case 5:
        return [
          turn,
          if (!second) ...[
            _heading('Mix in a lie'),
            _field('First truth'),
            _field('Second truth', 1),
            _field('The lie', 2),
            _submit(lock, (_) {
              options = List.generate(3, _answer)..shuffle();
              _pass(_answer(2));
            }, count: 3),
          ] else ...[
            _heading('Spot the lie'),
            for (final item in options)
              _button(
                item,
                () => _result(
                  item == one,
                  '$secondName picked “$item”.\n\nThe lie was “$one”.',
                ),
                outline: true,
                literal: true,
              ),
          ],
        ];
      case 6:
      case 9:
        return [
          turn,
          if (!second) ...[
            _heading(game == 6 ? 'Choose a shared memory' : q),
            _field('Secret answer'),
            _field(game == 6 ? 'Write a clue' : 'Emoji clue', 1),
            _submit(lock, (v) {
              detail = _answer(1);
              _pass(v);
            }, count: 2),
            if (game == 6 && widget.memoryHint?.isNotEmpty == true)
              _button('Use a saved memory', () {
                final suggestion = widget.memoryHint!;
                fields.first.text = suggestion.characters.take(140).toString();
              }, outline: true),
          ] else ...[
            _label(q),
            _heading(detail, literal: true),
            _field('Your guess'),
            _submit('Check together', (v) {
              two = v;
              _go(_Stage.review);
            }),
          ],
        ];
      case 7:
        return [
          _label('Play together'),
          _heading(q),
          for (final option in options)
            _button(
              option,
              () => _result(
                option == card.picks.first,
                '${context.tr(card.picks.first)}\n\n${context.tr(card.picks.last)}',
              ),
              outline: true,
            ),
        ];
      case 8:
        return [
          turn,
          _heading(q),
          _field('Your ending'),
          _submit(lock, (v) {
            if (second) {
              _result(true, '$q\n\n$firstName  ·  $one\n$secondName  ·  $v');
            } else {
              _pass(v);
            }
          }),
        ];
      case 10:
        return [
          _heading('Three in a row'),
          for (int r = 0; r < 3; r++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int c = 0; c < 3; c++)
                    Expanded(child: _square(3 * r + c)),
                ],
              ),
            ),
          _button(
            _line ? 'Bingo!' : 'Finish a line',
            _line
                ? () => _result(
                    true,
                    'You completed ${checked.length} activities together.',
                  )
                : null,
          ),
        ];
      case 11:
        return [SpinWheel(onDone: (s) => _result(true, s))];
      case 12:
        return [
          turn,
          _heading(
            second
                ? 'What’s the drawing?'
                : context.tr('Draw a {word}', {'word': context.tr(q)}),
          ),
          if (!second) const RoundClock(45),
          SketchPad(lines: drawing, readOnly: second),
          if (!second)
            _button(lock, () {
              if (drawing.isEmpty) {
                setState(() => error = 'Sketch something first.');
              } else {
                _pass(context.tr(q));
              }
            })
          else ...[
            _field('Your guess'),
            _submit('Check together', (v) {
              two = v;
              _go(_Stage.review);
            }),
          ],
        ];
      case 13:
        return [
          turn,
          _heading(q),
          _text(card.picks[second ? 1 : 0]),
          if (second)
            _button('Solve together', () => _go(_Stage.review))
          else
            _button('Hide clue & pass', () => _pass('')),
        ];
      case 14:
        return [
          turn,
          _label('Your secret mission'),
          _heading(second ? deck[(cursor + 1) % deck.length].question : q),
          if (second)
            _button('Hide mission', () => _go(_Stage.review))
          else
            _button('Hide & pass', () => _pass(q)),
        ];
      case 15:
        final wallet = second ? 1 - leader : leader;
        final funds = bids[wallet];
        return [
          turn,
          _heading(q),
          _text('$funds coins left'),
          _heading('$bid coins'),
          Slider(
            value: bid.toDouble(),
            max: math.max(1, funds.toDouble()),
            divisions: math.max(funds, 1),
            onChanged: funds == 0
                ? null
                : (v) => setState(() => bid = v.round()),
          ),
          _button(lock, () {
            if (second) {
              final theirBid = int.parse(one);
              bids[leader] -= theirBid;
              bids[wallet] -= bid;
              final winner = bid == theirBid
                  ? 'Tie!'
                  : bid > theirBid
                  ? '$secondName wins!'
                  : '$firstName wins!';
              _result(
                true,
                '$winner\n\n$firstName  ·  $one\n$secondName  ·  $bid',
                save: '$q  ·  $winner',
              );
            } else {
              _pass('$bid');
            }
          }),
        ];
      case 17:
        return [
          turn,
          _heading(q),
          _text(
            second
                ? 'Predict $firstName’s order'
                : 'Favorite first, least favorite last',
          ),
          for (final (i, s) in picked.indexed) _text('${i + 1}. $s'),
          for (final s in options.where((v) => !picked.contains(v)))
            _button(s, () => setState(() => picked.add(s)), outline: true),
          if (picked.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => picked.clear()),
              child: Text(context.tr('Start over')),
            ),
          _button(
            lock,
            picked.length != 5
                ? null
                : () {
                    if (second) {
                      final matches = List.generate(
                        5,
                        (i) => one.split('\n')[i] == picked[i],
                      ).where((v) => v).length;
                      _result(
                        matches == 5,
                        '$matches of 5 positions correct\n\n$firstName\n$one\n\n$secondName’s guess\n${picked.join('\n')}',
                      );
                    } else {
                      options.shuffle();
                      _pass(picked.join('\n'));
                    }
                  },
          ),
        ];
      case 18:
        return [
          turn,
          _heading(deck.first.question),
          if (log.isNotEmpty) _text(log.join(' '), literal: true),
          _field(round + 1 == total ? 'The ending' : 'Your next line'),
          _submit('Add line', (v) => _result(true, v)),
        ];
      default:
        throw StateError('Unknown game');
    }
  }

  Widget _square(int i) {
    final done = checked.contains(i);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 86),
          padding: const EdgeInsets.all(4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          foregroundColor: done
              ? colors.onPrimary
              : colors.onSecondaryContainer,
          backgroundColor: done ? colors.primary : colors.secondaryContainer,
        ),
        onPressed: () => setState(() {
          if (!checked.add(i)) checked.remove(i);
        }),
        child: Text(
          '${done ? '✓ ' : ''}${context.tr(options[i])}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  List<Widget> _review() {
    switch (game) {
      case 13:
        return [
          _heading(card.question),
          _field('Enter the code'),
          _submit('Try the lock', (v) {
            if (v == card.picks[2]) {
              _result(true, 'Lock ${round + 1} opened!');
            } else {
              setState(() => error = 'Still locked. Compare your clues again.');
            }
          }),
          TextButton(
            onPressed: () => setState(() => hint = true),
            child: Text(context.tr('Show hint')),
          ),
          if (hint) _text(card.picks[3]),
          _button('Read clues again', _skipClue, outline: true),
        ];
      case 14:
        return [
          _heading('Go undercover'),
          _text(
            'Set the phone down and try your missions. Come back when you’re both ready.',
          ),
          _button(
            'Reveal missions',
            () => _result(
              true,
              '$firstName\n$one\n\n$secondName\n${deck[(cursor + 1) % deck.length].question}',
            ),
          ),
        ];
      case 16:
        return [
          _heading('$firstName breaks the tie'),
          _text('Pick one for your date plan.'),
          for (final pick in [one, two])
            _button(
              pick,
              () => _result(false, 'You chose “$pick” together.', save: pick),
              outline: true,
            ),
        ];
      default:
        final result = 'Answer  ·  $one\nGuess  ·  $two';
        return [
          _heading('Close enough?'),
          _text(result),
          _button('Yes, a match', () => _result(true, result)),
          _button('Not quite', () => _result(false, result), outline: true),
        ];
    }
  }

  void _skipClue() {
    _reset();
    _go(_Stage.first);
  }

  List<Widget> _summary() {
    final plan = game == 16;
    final story = game == 18;
    return [
      _bubble(Icons.emoji_events_rounded),
      _heading(
        plan
            ? 'Your date plan'
            : story
            ? 'Our story'
            : game == 13
            ? 'You escaped!'
            : score == total
            ? 'Perfect round!'
            : 'That’s a wrap!',
      ),
      if (story)
        SelectableText(
          '${deck.first.question}\n\n${log.join(' ')}',
          textAlign: TextAlign.center,
          style: type.bodyLarge,
        )
      else if (plan || game == 15)
        SelectableText(
          log.join('\n\n'),
          textAlign: TextAlign.center,
          style: type.bodyLarge,
        )
      else
        _text(
          context.tr('{n} of {total} points', {'n': score, 'total': total}),
        ),
      if (game == 15) _text('Coins left\n$a  ·  ${bids[0]}\n$b  ·  ${bids[1]}'),
      const SizedBox(height: 14),
      if ((story || plan) && widget.saveStory != null)
        _button(
          saved ? 'Saved to memories' : 'Save to memories',
          saved
              ? null
              : () {
                  widget.saveStory!(
                    story ? deck.first.question : 'Our date plan',
                    log.join(story ? ' ' : ' · '),
                  );
                  setState(() => saved = true);
                },
          outline: true,
        ),
      _button(
        'Share result',
        () => open(
          context,
          ResultCard(
            title: context.tr(gameTitles[widget.index]),
            detail: plan || story || game == 15
                ? context.tr('Played together')
                : context.tr('{n} of {total} points', {
                    'n': score,
                    'total': total,
                  }),
          ),
        ),
        outline: true,
      ),
      _button('Play again', () {
        _deal();
        _go(_Stage.first);
      }),
      _button(
        'Back to games',
        () => Navigator.of(context).pop(),
        outline: true,
      ),
    ];
  }
}
