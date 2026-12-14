part of 'arcade.dart';

enum _Step { build, pass, study, repeat, review }

class _Relay extends StatefulWidget {
  const _Relay(this.people, this.finish);
  final _Players people;
  final _Finish finish;
  @override
  State<_Relay> createState() => _RelayState();
}

class _RelayState extends State<_Relay> {
  int round = 1;
  int score = 0;
  final pattern = <int>[];
  final answer = <int>[];
  _Step step = _Step.build;
  int get length => round + 2;

  Widget strip(String label, List<int> values) => Semantics(
    label:
        '$label, ${values.isEmpty ? "empty" : values.map((s) => _suits[s].$1).join(", ")}',
    liveRegion: true,
    excludeSemantics: true,
    child: Row(
      children: [
        for (int i = 0; i < length; i++)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              height: 58,
              decoration: BoxDecoration(
                color: i < values.length
                    ? _suits[values[i]].$4
                    : const Color(0xffede7ee),
                borderRadius: BorderRadius.circular(12),
              ),
              child: i < values.length
                  ? _symbol(values[i], 28)
                  : const Icon(Icons.more_horiz_rounded, color: ink),
            ),
          ),
      ],
    ),
  );

  void next() {
    if (round == 4) {
      widget.finish((
        headline: score == 4 ? 'Perfect recall!' : 'Relay complete!',
        score: '$score of 4 patterns matched',
        board: null,
      ));
      return;
    }
    setState(() {
      round++;
      pattern.clear();
      answer.clear();
      step = _Step.build;
    });
  }

  @override
  Widget build(BuildContext context) {
    final maker = round.isOdd ? widget.people.first : widget.people.second;
    final partner = round.isOdd ? widget.people.second : widget.people.first;
    final creating = step == _Step.build;
    final values = creating ? pattern : answer;
    final full = values.length == length;
    final matched = listEquals(pattern, answer);
    final instruction = switch (step) {
      _Step.build =>
        '$maker, make a pattern of $length symbols. Repeats are welcome.',
      _Step.pass => 'Pass to $partner',
      _Step.study =>
        '$partner, memorize these symbols in order. Hide them when you’re ready.',
      _Step.repeat => '$partner, repeat the pattern from memory.',
      _Step.review => matched ? 'Perfect match!' : 'Compare your patterns.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _status('Round $round of 4   ·   $score matched', instruction, mint),
        _gap,
        if (step == _Step.pass)
          FilledButton(
            onPressed: () => setState(() => step = _Step.study),
            child: const Text('Show pattern'),
          )
        else if (step == _Step.study) ...[
          strip('Pattern', pattern),
          _gap,
          FilledButton(
            onPressed: () => setState(() => step = _Step.repeat),
            child: const Text('Hide and repeat'),
          ),
        ] else if (step == _Step.review) ...[
          Text('Original', style: font(16)),
          strip('Original', pattern),
          _gap,
          Text('Your answer', style: font(16)),
          strip('Your answer', answer),
          _gap,
          FilledButton(
            onPressed: next,
            child: Text(round == 4 ? 'See results' : 'Next round'),
          ),
        ] else ...[
          strip(creating ? 'Pattern' : 'Your answer', values),
          _gap,
          for (int row = 0; row < 2; row++)
            Row(
              children: [
                for (int i = row * 3; i < row * 3 + 3; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: _Tile(
                        _suits[i].$1,
                        SizedBox(height: 68, child: _symbol(i, 34)),
                        color: _suits[i].$4,
                        onTap: full
                            ? null
                            : () {
                                if (values.length < length) {
                                  setState(() => values.add(i));
                                }
                              },
                      ),
                    ),
                  ),
              ],
            ),
          _gap,
          FilledButton(
            onPressed: full
                ? () => setState(() {
                    if (!creating && matched) score++;
                    step = creating ? _Step.pass : _Step.review;
                  })
                : null,
            child: Text(creating ? 'Hide and pass' : 'Check pattern'),
          ),
          TextButton.icon(
            onPressed: values.isEmpty
                ? null
                : () {
                    if (values.isNotEmpty) setState(values.removeLast);
                  },
            icon: const Icon(Icons.undo_rounded),
            label: const Text('Undo'),
          ),
        ],
      ],
    );
  }
}

const _clues = [
  ('Picnic', 'basket', 'park'),
  ('Karaoke', 'sing', 'microphone'),
  ('Stargazing', 'night', 'sky'),
  ('Pancakes', 'breakfast', 'syrup'),
  ('Hammock', 'swing', 'tree'),
  ('Sunset', 'evening', 'orange'),
  ('Passport', 'travel', 'stamp'),
  ('Umbrella', 'rain', 'wet'),
  ('Popcorn', 'movie', 'butter'),
  ('Camping', 'tent', 'fire'),
  ('Coffee', 'beans', 'morning'),
  ('Dolphin', 'ocean', 'fin'),
  ('Birthday', 'cake', 'candles'),
  ('Fireworks', 'light', 'boom'),
  ('Snowman', 'cold', 'carrot'),
  ('Cinema', 'film', 'screen'),
  ('Sunglasses', 'eyes', 'bright'),
  ('Bicycle', 'wheels', 'ride'),
  ('Chocolate', 'sweet', 'brown'),
  ('Library', 'books', 'quiet'),
  ('Rainbow', 'colors', 'rain'),
  ('Lemonade', 'sour', 'drink'),
  ('Pizza', 'cheese', 'slice'),
  ('Dance', 'music', 'feet'),
];

class _Signals extends StatefulWidget {
  const _Signals(this.people, this.finish);
  final _Players people;
  final _Finish finish;
  @override
  State<_Signals> createState() => _SignalsState();
}

class _SignalsState extends State<_Signals> {
  final deck = _clues.toList()..shuffle();
  int round = 0;
  int guessed = 0;
  bool revealed = false;

  void mark(bool success) {
    if (!revealed) return;
    setState(() {
      revealed = false;
      if (success) guessed++;
      round++;
    });
    if (round == 6) {
      widget.finish((
        headline: guessed == 6 ? 'Six for six!' : 'Team round complete!',
        score: '$guessed of 6 words guessed',
        board: null,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final clueGiver = round.isEven ? widget.people.first : widget.people.second;
    final partner = round.isEven ? widget.people.second : widget.people.first;
    final (word, first, second) = deck[round];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _status(
          'Card ${round + 1} of 6   ·   $guessed guessed',
          revealed
              ? 'Help $partner guess the word aloud.'
              : 'Pass to $clueGiver',
          peach,
        ),
        _gap,
        if (!revealed) ...[
          Text('$partner, look away. Only $clueGiver should see this card.'),
          _gap,
          const Text(
            'Describe the secret word without saying it or either of the two forbidden words. Skip if you slip up.',
          ),
          _gap,
          FilledButton.icon(
            onPressed: () => setState(() => revealed = true),
            icon: const Icon(Icons.visibility_rounded),
            label: const Text('Reveal my card'),
          ),
        ] else ...[
          panel(context, [
            Text('Secret word', style: font(16, ink)),
            Text(word, style: font(30, ink)),
            _gap,
            Text('Avoid saying', style: font(16, _darkPink)),
            Text('$first  ·  $second', style: font(21, ink)),
          ], color: butter),
          _gap,
          FilledButton.icon(
            onPressed: () => mark(true),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Guessed it'),
          ),
          TextButton(
            onPressed: () => mark(false),
            child: const Text('Skip card'),
          ),
        ],
      ],
    );
  }
}
