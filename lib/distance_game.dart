part of 'distance.dart';

const _remoteRules = [
  'One of you picks, the other predicts. Swap roles each turn.',
  'Pick independently and compare your choices.',
  'Vote for yourself or your partner and compare.',
  'Choose a favorite without overthinking.',
  'Answer a truth or try a dare. Skip freely.',
  'Write two truths and a lie. Your partner guesses which statement is false.',
  'Give a hint about a shared memory and guess in turns.',
  'You both need the right answer for a point.',
  'Finish the same sentence in secret.',
  'Send an emoji clue and let your partner decode it.',
  'Each complete a row, column or diagonal of activities.',
  'Get a random activity, then share how it went.',
  'Take turns sketching a secret word and guessing the drawing.',
  'Combine your different clues on a call. Both enter the code.',
  'Each gets a different surprise mission. Reveal when ready.',
  'Bid on experiences using 100 imaginary coins across five rounds.',
  'Choose your picks in secret. Take turns breaking ties.',
  'Rank five picks. Your partner predicts your exact order.',
  'Take turns adding one sentence to a six-line tale.',
  'Take on five games together. Can you get all five points?',
];
String _howTo(int index) => _remoteRules[index];
const _lines = ['012', '345', '678', '036', '147', '258', '048', '246'];

String _pretty(String raw, int kind, int seat, String partner) {
  if (kind == 2) return raw == '$seat' ? 'You' : partner;
  if (kind == 10) {
    return 'Squares ${raw.split('').map((n) => int.parse(n) + 1).join(', ')}';
  }
  if (kind == 15) return '$raw coins';
  if (kind == 17) return raw.split('\n').join(' › ');
  return raw;
}

Widget _results(
  BuildContext context,
  _Data game,
  int seat,
  String partner, {
  bool open = false,
}) {
  final entries = (game['results'] as List).cast<_Data>();
  return Card(
    child: ExpansionTile(
      initiallyExpanded: open,
      title: Text(gameTitles[game['mode']], style: font(17)),
      subtitle: Text(
        "${game['score']} of ${entries.length} points${game['date'] == null ? '' : ' · ${_when(context, game['date'])}'}",
      ),
      childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      children: [
        if (game['mode'] == 16)
          Text(
            "Your date • ${entries.map((e) => e['plan']).join(' · ')}",
            style: font(17),
          ),
        if (game['mode'] == 18)
          SelectableText(
            entries.map((e) => e['a'] ?? e['b']).join(' '),
            style: font(17),
          ),
        for (final e in entries) ...[
          const Divider(),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e['question'], style: font(16)),
                if (e['hint'] != null) Text(e['hint']),
                for (int n = 1; n <= 2; n++)
                  if (e[n == 1 ? 'a' : 'b'] != null)
                    Text(
                      "${n == seat ? 'You' : partner} • ${e['kind'] == 14 ? "${e['clue$n']} — " : ''}${_pretty(e[n == 1 ? 'a' : 'b'], e['kind'], seat, partner)}",
                    ),
                if (e['solution'] != null) Text("Answer • ${e['solution']}"),
                if (e['explanation'] != null) Text(e['explanation']),
                if (e['scored'] == true) const Text('+1 point'),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class _OnlineRound extends StatefulWidget {
  final _Data game;
  final int seat;
  final String partner;
  final void Function(String, String?) onSubmit;
  const _OnlineRound({
    super.key,
    required this.game,
    required this.seat,
    required this.partner,
    required this.onSubmit,
  });
  @override
  State<_OnlineRound> createState() => _RoundState();
}

class _RoundState extends State<_OnlineRound> {
  final answers = List.generate(3, (_) => TextEditingController());
  String? selected, error;
  final ranks = <String>[];
  final squares = <int>{};
  final strokes = <List<Offset>>[];
  int count = 0, offer = 0;
  bool spun = false;
  _Data get game => widget.game;
  int get kind => game['kind'];
  bool get leading => game['leader'] == widget.seat;
  List<String> get opts => (game['opts'] as List? ?? []).cast<String>();
  String? get clue => game['clue'];
  int get coins =>
      100 -
      (game['results'] as List).fold<int>(
        0,
        (sum, m) => sum + int.parse(m[widget.seat == 1 ? 'a' : 'b']),
      );
  @override
  void dispose() {
    for (final c in answers) {
      c.dispose();
    }
    super.dispose();
  }

  void fail(String message) => setState(() => error = message);
  void submit() {
    final values = answers.map((f) => f.text.trim()).toList();
    String? move = values.first, hint;
    if ([0, 1, 2, 3, 7, 16].contains(kind)) move = selected;
    if (kind == 5) {
      if (leading) {
        if (values.any((v) => v.isEmpty) || values.toSet().length != 3) {
          return fail('Write three different statements.');
        }
        move = values.last;
        hint = (values..shuffle()).join('\n');
      } else {
        move = selected;
      }
    }
    if ([6, 9].contains(kind) && leading) {
      hint = values[1];
      if (hint.isEmpty || hint.toLowerCase() == move?.toLowerCase()) {
        return fail('Give a separate hint without the answer.');
      }
    }
    if (kind == 10) {
      move = _lines
          .where(
            (l) => l.split('').every((s) => squares.contains(int.parse(s))),
          )
          .firstOrNull;
      if (move == null) return fail('Finish a full line first.');
    }
    if (kind == 12 && leading) {
      if (count < 2) return fail('Draw something to share.');
      hint = strokes
          .map((s) => s.map((p) => '${p.dx.round()},${p.dy.round()}').join(';'))
          .join('|');
      move = 'sketch';
    }
    if (kind == 15) move = '$offer';
    if (kind == 17) {
      if (ranks.length != 5) return fail('Rank all five.');
      move = ranks.join('\n');
    }
    if (move == null || move.isEmpty) {
      return fail('Choose or write your answer first.');
    }
    widget.onSubmit(move, hint);
  }

  Widget field(int i, String label, {int max = 500}) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextField(
      controller: answers[i],
      maxLength: max,
      maxLines: kind == 5 ? 1 : 3,
      minLines: 1,
      decoration: InputDecoration(labelText: label),
    ),
  );
  Widget pick(List<String> options) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final o in options)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: ChoiceChip(
            label: Text(_pretty(o, kind, widget.seat, widget.partner)),
            selected: selected == o,
            onSelected: (_) => setState(() => selected = o),
          ),
        ),
    ],
  );
  void addPoint(Offset p, double w, {bool start = false}) {
    if (count >= 2400) return;
    if (start || strokes.isEmpty) strokes.add([]);
    strokes.last.add(
      Offset((p.dx * 300 / w).clamp(0, 300), (p.dy * 300 / w).clamp(0, 300)),
    );
    setState(() => count++);
  }

  Widget sketch() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (_, box) => GestureDetector(
            onPanStart: leading
                ? (d) => addPoint(d.localPosition, box.maxWidth, start: true)
                : null,
            onPanUpdate: leading
                ? (d) => addPoint(d.localPosition, box.maxWidth)
                : null,
            child: CustomPaint(
              painter: _Sketch(leading ? strokes : _readSketch(clue!), count),
            ),
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final wait =
        game['played'] == true ||
        !leading &&
            ([5, 6, 9, 12].contains(kind) && clue == null || kind == 18);
    final partner = widget.partner;
    return panel(context, [
      Text(
        "${gameTitles[game['mode']]} · ${game['turn'] + 1}/${game['total']}",
        style: font(19),
      ),
      _space,
      Text(_howTo(kind)),
      _space,
      if (wait) ...[
        Text('Waiting for $partner', style: font(20)),
        const Text('You can leave this screen and return later.'),
      ] else ...[
        if (kind != 11 || spun) Text(game['q'], style: font(22)),
        if ([0, 17].contains(kind))
          Text(leading ? 'Choose for yourself.' : 'Predict $partner’s picks.'),
        if ([0, 1, 2, 3, 7, 16].contains(kind)) pick(opts),
        if (kind == 5)
          if (leading) ...[
            for (int i = 0; i < 3; i++)
              field(i, i == 2 ? 'Lie' : 'Truth ${i + 1}', max: 150),
          ] else
            pick(clue!.split('\n')),
        if ([6, 9].contains(kind) && leading) ...[
          field(0, 'Secret answer'),
          field(1, kind == 9 ? 'Emoji hint' : 'Hint for $partner'),
        ],
        if ([6, 9].contains(kind) && !leading) ...[
          SelectableText(clue!, style: font(22)),
          field(0, 'Your guess'),
        ],
        if (kind == 12) ...[
          if (leading) Text('Sketch in secret • $clue'),
          _space,
          sketch(),
          if (leading)
            TextButton(
              onPressed: () => setState(() {
                count = 0;
                strokes.clear();
              }),
              child: const Text('Clear drawing'),
            )
          else
            field(0, 'What did $partner draw?'),
        ],
        if (kind == 13 || kind == 14) ...[
          _space,
          Text(clue!, style: font(19)),
          field(0, kind == 13 ? 'Combination' : 'How did it go?'),
        ],
        if (kind == 17) ...[
          for (final o in opts)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                child: Text(
                  ranks.contains(o) ? '${ranks.indexOf(o) + 1}' : '–',
                ),
              ),
              title: Text(o),
              onTap: () => setState(() {
                if (!ranks.remove(o)) ranks.add(o);
              }),
            ),
        ],
        if (kind == 15) ...[
          Text('$offer of $coins coins', style: font(18)),
          Slider(
            value: offer.toDouble(),
            max: math.max(1, coins).toDouble(),
            divisions: math.max(1, coins),
            onChanged: coins == 0
                ? null
                : (v) => setState(() => offer = v.round()),
          ),
        ],
        if (kind == 10)
          LayoutBuilder(
            builder: (_, box) => Wrap(
              spacing: 3,
              runSpacing: 6,
              children: [
                for (final (i, label) in opts.indexed)
                  SizedBox(
                    width: (box.maxWidth - 6) / 3,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: squares.contains(i) ? mint : null,
                        foregroundColor: squares.contains(i) ? ink : null,
                        padding: const EdgeInsets.all(6),
                        minimumSize: const Size(0, 94),
                      ),
                      onPressed: () => setState(() {
                        if (!squares.remove(i)) squares.add(i);
                      }),
                      child: Text(
                        '${i + 1} · $label',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (kind == 11) ...[
          Center(
            child: AnimatedRotation(
              turns: spun ? 3.25 : 0,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 950),
              child: const Icon(Icons.casino, size: 62),
            ),
          ),
          if (!spun)
            FilledButton(
              onPressed: () => setState(() => spun = true),
              child: const Text('Spin for our activity'),
            )
          else
            field(0, 'How did it go?'),
        ],
        if (kind == 4 || kind == 8)
          field(
            0,
            kind == 4 ? 'Answer, describe the dare or skip' : 'Your ending',
          ),
        if (kind == 18) ...[
          for (final m in game['results']) Text(m['a'] ?? m['b']),
          field(0, 'Continue the story'),
        ],
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        _space,
        if (kind != 11 || spun)
          FilledButton(
            onPressed: submit,
            child: Text(
              kind == 18
                  ? 'Add sentence'
                  : leading && [5, 6, 9, 12].contains(kind)
                  ? 'Send clue'
                  : 'Submit turn',
            ),
          ),
        if ([4, 11, 14].contains(kind))
          TextButton(
            onPressed: () => widget.onSubmit('Skipped', null),
            child: const Text('Skip this activity'),
          ),
      ],
    ]);
  }
}

List<List<Offset>> _readSketch(String raw) {
  final strokes = <List<Offset>>[];
  if (raw.length > 26000) return strokes;
  for (final line in raw.split('|')) {
    final points = <Offset>[];
    for (final p in line.split(';')) {
      final xy = p.split(',');
      if (xy.length != 2) continue;
      final x = int.tryParse(xy[0]), y = int.tryParse(xy[1]);
      if (x != null && y != null && x >= 0 && y >= 0 && x <= 300 && y <= 300) {
        points.add(Offset(x.toDouble(), y.toDouble()));
      }
    }
    if (points.isNotEmpty) strokes.add(points);
  }
  return strokes;
}

class _Sketch extends CustomPainter {
  final List<List<Offset>> strokes;
  final int revision;
  _Sketch(this.strokes, this.revision);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 300, 300),
        const Radius.circular(18),
      ),
      Paint()..color = const Color(0xfffff5e8),
    );
    final pen = Paint()
      ..color = ink
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final line in strokes) {
      canvas.drawPoints(ui.PointMode.polygon, line, pen);
    }
  }

  @override
  bool shouldRepaint(_Sketch oldDelegate) =>
      revision != oldDelegate.revision || strokes != oldDelegate.strokes;
}
