part of 'arcade.dart';

const _suits = [
  ('Heart', Icons.favorite_rounded, _darkPink, blush),
  ('Star', Icons.star_rounded, Color(0xff915311), butter),
  ('Moon', Icons.dark_mode_rounded, Color(0xff653888), lilac),
  ('Leaf', Icons.eco_rounded, Color(0xff0b6c56), mint),
  ('Cloud', Icons.cloud_rounded, Color(0xff235990), sky),
  ('Flower', Icons.local_florist_rounded, Color(0xffa63c14), peach),
];

Widget _symbol(int suit, double size) =>
    Icon(_suits[suit].$2, size: size, color: _suits[suit].$3);

// Each tile is one keyboard and screen-reader target, even if it contains
// several icons. A face-down tile must never announce its hidden symbol.
class _Tile extends StatelessWidget {
  const _Tile(
    this.label,
    this.child, {
    this.color = Colors.transparent,
    this.onTap,
  });
  final String label;
  final Widget child;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    button: onTap != null,
    onTap: onTap,
    excludeSemantics: true,
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: child),
    ),
  );
}

class _Pairs extends StatefulWidget {
  const _Pairs(this.people, this.finish);
  final _Players people;
  final _Finish finish;

  @override
  State<_Pairs> createState() => _PairsState();
}

class _PairsState extends State<_Pairs> {
  final deck = List.generate(12, (i) => i ~/ 2)..shuffle();
  final found = <int>{};
  final flipped = <int>[];
  final scores = [0, 0];
  int turn = 0;
  int get current => turn % 2;
  bool get reviewing => flipped.length == 2;

  void flip(int i) {
    if (reviewing || flipped.contains(i) || found.contains(i)) return;
    setState(() {
      flipped.add(i);
      if (reviewing && deck[flipped.first] == deck[i]) {
        found.addAll(flipped);
        scores[current]++;
      }
    });
    if (found.length == deck.length) {
      final winner = scores.first > scores.last
          ? widget.people.first
          : widget.people.second;
      widget.finish((
        headline: scores.first == scores.last
            ? 'An even match!'
            : '$winner wins!',
        score: '${scores.first}–${scores.last} pairs in ${turn + 1} turns',
        board: board(),
      ));
    }
  }

  Widget tile(int i) {
    final suit = deck[i];
    final matched = found.contains(i);
    final visible = matched || flipped.contains(i);
    final state = visible ? _suits[suit].$1 : 'hidden';
    return _Tile(
      'Card ${i + 1}, $state${matched ? ", matched" : ""}',
      Stack(
        alignment: Alignment.center,
        children: [
          if (visible)
            _symbol(suit, 32)
          else
            const Icon(Icons.auto_awesome_rounded, color: lilac, size: 25),
          if (matched)
            const Positioned(
              right: 3,
              top: 3,
              child: Icon(Icons.check_circle_rounded, size: 16, color: ink),
            ),
        ],
      ),
      color: matched
          ? _suits[suit].$4
          : visible
          ? Colors.white
          : const Color(0xff544073),
      onTap: reviewing || visible ? null : () => flip(i),
    );
  }

  Widget board() => Container(
    decoration: BoxDecoration(
      color: lilac,
      borderRadius: BorderRadius.circular(22),
    ),
    padding: const EdgeInsets.all(8),
    child: Column(
      children: [
        for (int row = 0; row < 3; row++)
          Row(
            children: [
              for (int col = 0; col < 4; col++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: AspectRatio(
                      aspectRatio: .87,
                      child: tile(row * 4 + col),
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final people = widget.people;
    final active = current == 0 ? people.first : people.second;
    final next = current == 1 ? people.first : people.second;
    final message = reviewing
        ? found.contains(flipped.first)
              ? 'A pair for $active!'
              : 'No match this time'
        : '$active’s turn';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _status(
          message,
          '${people.first}  ${scores.first}   ·   ${people.second}  ${scores.last}',
          lilac,
        ),
        _gap,
        board(),
        _gap,
        if (reviewing)
          FilledButton(
            onPressed: () => setState(() {
              flipped.clear();
              turn++;
            }),
            child: Text('Pass to $next'),
          )
        else
          Text(
            flipped.isEmpty
                ? 'Flip two cards. Take turns until you find all six pairs.'
                : 'Find the other ${_suits[deck[flipped.first]].$1.toLowerCase()}.',
          ),
      ],
    );
  }
}

class _Bloom extends StatefulWidget {
  const _Bloom(this.people, this.finish);
  final _Players people;
  final _Finish finish;

  @override
  State<_Bloom> createState() => _BloomState();
}

class _BloomState extends State<_Bloom> {
  static const width = 6, height = 5;
  static const pieces = [
    ('Flower', Icons.local_florist_rounded, _darkPink),
    ('Leaf', Icons.eco_rounded, Color(0xff086453)),
  ];
  // Rows are numbered from the bottom. Only occupied cells are stored.
  final columns = List.generate(width, (_) => <int>[]);
  int moves = 0;
  int get player => moves % 2;
  String get active => player == 0 ? widget.people.first : widget.people.second;

  Set<(int, int)> line(int x, int y, int owner) {
    for (final (dx, dy) in [(1, 0), (0, 1), (1, 1), (1, -1)]) {
      final run = {(x, y)};
      for (final direction in [-1, 1]) {
        int col = x + dx * direction;
        int row = y + dy * direction;
        while (col >= 0 &&
            col < width &&
            row >= 0 &&
            row < columns[col].length &&
            columns[col][row] == owner) {
          run.add((col, row));
          col += dx * direction;
          row += dy * direction;
        }
      }
      if (run.length >= 4) return run;
    }
    return {};
  }

  void plant(int col) {
    if (columns[col].length >= height) return;
    final name = active;
    final owner = player;
    setState(() {
      columns[col].add(owner);
      moves++;
    });
    final run = line(col, columns[col].length - 1, owner);
    if (run.isNotEmpty || moves == width * height) {
      widget.finish((
        headline: run.isEmpty ? 'A garden tie!' : '$name wins!',
        score: run.isEmpty
            ? 'A draw in $moves moves'
            : '${pieces[owner].$1} wins in $moves moves',
        board: board(winning: run),
      ));
    }
  }

  Widget cell(int col, int row, bool winner) {
    final owner = columns[col].elementAtOrNull(row);
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: winner ? butter : Colors.white,
          border: winner ? Border.all(width: 2.5, color: ink) : null,
        ),
        child: owner == null
            ? null
            : FractionallySizedBox(
                widthFactor: .78,
                heightFactor: .78,
                child: FittedBox(
                  child: Icon(pieces[owner].$2, color: pieces[owner].$3),
                ),
              ),
      ),
    );
  }

  Widget board({Set<(int, int)>? winning}) => Container(
    decoration: BoxDecoration(
      color: blush,
      borderRadius: BorderRadius.circular(19),
    ),
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        for (int i = 0; i < width; i++)
          Expanded(
            child: _Tile(
              'Column ${i + 1}, ${description(i)}',
              Column(
                children: [
                  if (winning == null)
                    Icon(
                      columns[i].length == height
                          ? Icons.block_rounded
                          : Icons.arrow_drop_down_rounded,
                      color: ink,
                      size: 22,
                    ),
                  for (int row = height - 1; row >= 0; row--)
                    cell(i, row, winning?.contains((i, row)) ?? false),
                ],
              ),
              onTap: winning != null || columns[i].length == height
                  ? null
                  : () => plant(i),
            ),
          ),
      ],
    ),
  );

  String description(int i) {
    if (columns[i].isEmpty) return 'empty';
    final stack = columns[i].map((id) => pieces[id].$1).join(', ');
    return '${columns[i].length == height ? "full, " : ""}bottom to top, $stack';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _status(
        '$active’s turn',
        'Plant a ${pieces[player].$1.toLowerCase()} in any open column.',
        player == 0 ? blush : mint,
      ),
      _gap,
      board(),
      _gap,
      for (int i = 0; i < 2; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: i == 0 ? blush : mint,
                child: Icon(pieces[i].$2, size: 24, color: pieces[i].$3),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${i == 0 ? widget.people.first : widget.people.second}  ·  ${pieces[i].$1}',
                  style: font(16),
                ),
              ),
            ],
          ),
        ),
      const Text('Connect four across, down or diagonally to win.'),
    ],
  );
}
