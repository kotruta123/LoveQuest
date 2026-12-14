import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'languages.dart';
import 'store.dart';
import 'ui.dart';

typedef _CardData = Map<String, dynamic>;

const _papers = {
  'Blush': blush,
  'Peach': peach,
  'Lilac': lilac,
  'Mint': mint,
  'Sky': sky,
};
const _stamps = {
  'Heart': Icons.favorite_rounded,
  'Daisy': Icons.local_florist_rounded,
  'Sun': Icons.wb_sunny_rounded,
  'Moon': Icons.nightlight_round,
  'Sparkles': Icons.auto_awesome_rounded,
};
const _starters = [
  'I love the way you ',
  'I still smile about ',
  'Thank you for ',
  'If we had a free day, I’d ',
  'You made me feel seen when ',
  'I want to learn to ',
];
const _berry = Color(0xff9d2049);
const _gap = SizedBox(height: 16);
const _privacy =
    'Folded notes stay on this device. Anyone using the app can open them. Shared exports include the text.';

String get _reward => 'loveNotes:$today';

bool _validCard(dynamic card) =>
    card is _CardData &&
    card['from'] is String &&
    card['to'] is String &&
    card['body'] is String &&
    card['stamp'] is String &&
    card['day'] is String &&
    DateTime.tryParse(card['day']) != null;

List<_CardData> _inbox(Quest q) {
  final data = q.data['loveNotes'];
  if (data is! List) return [];
  return data
      .whereType<_CardData>()
      .where(
        (card) =>
            card['id'] is String &&
            _validCard(card) &&
            (card['reply'] == null || _validCard(card['reply'])),
      )
      .toList();
}

// The latest card determines who gets the next handoff. Store names as
// written so profile edits don't change the signature on a past note.
_CardData _latest(_CardData thread) => thread['reply'] ?? thread;
Color _paper(_CardData card) => _papers[card['paper']] ?? blush;
String _date(BuildContext context, _CardData card) => MaterialLocalizations.of(
  context,
).formatMediumDate(DateTime.parse(card['day']));

Widget notesBanner(BuildContext context, Quest q) {
  final count = _inbox(q).where((t) => _latest(t)['read'] != true).length;
  return Material(
    color: blush,
    borderRadius: BorderRadius.circular(24),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => open(context, const LoveNotes()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            art('letter', 70),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('Love notes'), style: font(20, ink)),
                  const SizedBox(height: 4),
                  Text(switch (count) {
                    0 => context.tr('Write a card and pass it over'),
                    1 => context.tr('1 envelope to open'),
                    _ => context.tr('{n} envelopes to open', {'n': count}),
                  }, style: font(14, ink, FontWeight.w700)),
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

class LoveNotes extends ConsumerWidget {
  const LoveNotes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final threads = _inbox(q);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Love notes'))),
      body: SafeArea(
        child: page([
          if (threads.isEmpty) ...[
            panel(context, [
              Center(child: art('letter', 134)),
              Text('A little mail for two', style: font(24, ink)),
              const SizedBox(height: 6),
              Text(
                'Pick a stamp, write a few lines and pass the phone. Your partner can send a note back.',
                style: font(16, ink, FontWeight.w600),
              ),
            ], color: peach),
            _gap,
          ],
          FilledButton.icon(
            onPressed: () => open(context, const _Writer()),
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Write a note'),
          ),
          const SizedBox(height: 10),
          Text(
            q.earned.containsKey(_reward)
                ? 'You earned today’s 10 XP together.'
                : 'Open a new note for 10 shared XP once a day.',
            style: font(14),
            textAlign: TextAlign.center,
          ),
          _gap,
          if (threads.isNotEmpty) ...[
            Text('Your mailbox', style: font(21)),
            _gap,
            for (final thread in threads) ...[
              _EnvelopeRow(thread),
              const SizedBox(height: 12),
            ],
          ],
          Text(_privacy, style: font(14, null, FontWeight.w600)),
        ], width: 480),
      ),
    );
  }
}

class _EnvelopeRow extends StatelessWidget {
  const _EnvelopeRow(this.thread);
  final _CardData thread;

  @override
  Widget build(BuildContext context) {
    final card = _latest(thread);
    final read = card['read'] == true;
    final kind = thread['reply'] == null ? 'note' : 'reply';
    return Material(
      color: _paper(card),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(context, _Reader(thread)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _Seal(card['stamp']),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${read ? 'Opened' : 'New $kind'} · ${_date(context, card)}',
                      style: font(13, _berry),
                    ),
                    Text('For ${card['to']}', style: font(19, ink)),
                    Text(
                      'From ${card['from']}',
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

class _Seal extends StatelessWidget {
  const _Seal(this.stamp, {this.size = 44});
  final String? stamp;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.14,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _berry,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(offset: Offset(1, 3), color: Color(0x2636253e)),
        ],
      ),
      child: Icon(
        _stamps[stamp] ?? Icons.favorite_rounded,
        color: Colors.white,
        size: size * .54,
        semanticLabel: '${stamp ?? 'Heart'} stamp',
      ),
    ),
  );
}

class _Writer extends ConsumerStatefulWidget {
  const _Writer({this.original});
  final _CardData? original;

  @override
  ConsumerState<_Writer> createState() => _WriterState();
}

class _WriterState extends ConsumerState<_Writer> {
  final text = TextEditingController();
  final focus = FocusNode();
  bool swapped = false;
  bool sent = false;
  late String paper = widget.original == null ? 'Blush' : 'Lilac';
  String stamp = 'Heart';
  int starter = 0;

  @override
  void dispose() {
    text.dispose();
    focus.dispose();
    super.dispose();
  }

  void fold(Quest q, String from, String to) {
    final body = text.text.trim();
    if (sent || body.isEmpty) return;
    setState(() => sent = true);
    FocusScope.of(context).unfocus();
    final card = <String, dynamic>{
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'from': from,
      'to': to,
      'day': today,
      'body': body,
      'paper': paper,
      'stamp': stamp,
      'read': false,
    };
    final original = widget.original;
    if (original != null) {
      original['reply'] = card;
      (q.data['loveNotes'] as List)
        ..remove(original)
        ..insert(0, original);
      q.save();
      Navigator.pop(context);
    } else {
      final inbox = q.data['loveNotes'];
      if (inbox is List) {
        inbox.insert(0, card);
      } else {
        q.data['loveNotes'] = [card];
      }
      q.save();
      Navigator.pushReplacement<void, void>(
        context,
        MaterialPageRoute(builder: (_) => _Reader(card)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Hide writing as soon as the handoff starts, even during route transitions.
    if (sent) return const Scaffold();
    final q = ref.watch(quest);
    final original = widget.original;
    final first = q.a == q.b ? '${q.a} (1)' : q.a;
    final second = q.a == q.b ? '${q.b} (2)' : q.b;
    final from = original?['to'] ?? (swapped ? second : first);
    final to = original?['from'] ?? (swapped ? first : second);
    return Scaffold(
      appBar: AppBar(
        title: Text(original == null ? 'Write a note' : 'Write a reply'),
      ),
      body: SafeArea(
        child: page([
          panel(
            context,
            [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('For $to', style: font(21, ink)),
                        Text(
                          'From $from',
                          style: font(15, ink, FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  if (original == null)
                    IconButton(
                      tooltip: 'Swap sender and recipient',
                      icon: const Icon(Icons.swap_horiz_rounded, color: ink),
                      onPressed: () => setState(() => swapped = !swapped),
                    ),
                  _Seal(stamp),
                ],
              ),
              _gap,
              // Keep the writing surface and cursor legible in either app theme.
              TextField(
                controller: text,
                focusNode: focus,
                minLines: 4,
                maxLines: 7,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                style: font(17, ink, FontWeight.w600),
                cursorColor: _berry,
                decoration: InputDecoration(
                  hintText: 'In your own words…',
                  hintStyle: font(16, const Color(0xff694e64), FontWeight.w600),
                  counterStyle: font(13, ink, FontWeight.w600),
                  filled: true,
                  fillColor: Colors.white70,
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: _berry, width: 2),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (text.text.trim().isEmpty)
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: _berry,
                          padding: const EdgeInsets.all(6),
                        ),
                        onPressed: () {
                          final line = _starters[starter];
                          text.value = TextEditingValue(
                            text: line,
                            selection: TextSelection.collapsed(
                              offset: line.length,
                            ),
                          );
                          focus.requestFocus();
                          setState(() {});
                        },
                        child: Text('${_starters[starter].trim()}…'),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.shuffle_rounded, color: _berry),
                      tooltip: 'Another starter',
                      onPressed: () => setState(
                        () => starter = (starter + 1) % _starters.length,
                      ),
                    ),
                  ],
                ),
            ],
            color: _papers[paper],
            pad: 16,
          ),
          _gap,
          Text('Paper', style: font(17)),
          Wrap(
            spacing: 6,
            children: [
              for (final entry in _papers.entries)
                IconButton(
                  tooltip: entry.key,
                  isSelected: entry.key == paper,
                  style: IconButton.styleFrom(
                    backgroundColor: entry.value,
                    foregroundColor: ink,
                    side: BorderSide(
                      color: entry.key == paper ? ink : Colors.black12,
                      width: 2,
                    ),
                    minimumSize: const Size.square(48),
                  ),
                  icon: Icon(entry.key == paper ? Icons.check_rounded : null),
                  onPressed: () => setState(() => paper = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Stamp', style: font(17)),
          Wrap(
            spacing: 6,
            children: [
              for (final entry in _stamps.entries)
                IconButton.filledTonal(
                  tooltip: entry.key,
                  isSelected: entry.key == stamp,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(48),
                    backgroundColor: entry.key == stamp ? _berry : blush,
                    foregroundColor: entry.key == stamp ? Colors.white : ink,
                  ),
                  icon: Icon(entry.value),
                  onPressed: () => setState(() => stamp = entry.key),
                ),
            ],
          ),
          _gap,
          Text(_privacy, style: font(14, null, FontWeight.w600)),
          _gap,
          FilledButton.icon(
            onPressed: text.text.trim().isEmpty
                ? null
                : () => fold(q, from, to),
            icon: const Icon(Icons.mail_rounded),
            label: const Text('Fold and pass'),
          ),
        ], width: 480),
      ),
    );
  }
}

class _Reader extends ConsumerWidget {
  const _Reader(this.thread);
  final _CardData thread;
  String get memoryId => 'loveNote-${thread['id']}';

  bool saved(Quest q) =>
      (q.data['memories'] as List).any((m) => m['id'] == memoryId);

  Future<void> remove(BuildContext context, Quest q) async {
    if (await confirm(
          context,
          'Delete this note?',
          'This removes the note and any reply from your mailbox. Separate scrapbook copies and exports will stay.',
          'Delete',
        ) &&
        context.mounted) {
      (q.data['loveNotes'] as List).remove(thread);
      q.save();
      Navigator.pop(context);
    }
  }

  Future<void> save(BuildContext context, Quest q) async {
    if (!await confirm(
          context,
          'Save a shared copy?',
          'Make sure you both agree. The note, any reply and current reactions will be visible in Memories. Later changes here won’t affect that copy.',
          'We both agree',
        ) ||
        !context.mounted ||
        saved(q)) {
      return;
    }
    String entry(_CardData c) => [
      'From ${c['from']} to ${c['to']}',
      c['body'],
      if (c['reaction'] != null) '${c['to']} reacted with ${c['reaction']}',
    ].join('\n');
    q.data['memories'].insert(0, <String, dynamic>{
      'id': memoryId,
      'type': 'memory',
      'date': thread['day'],
      'title': 'Love note for ${thread['to']}',
      'body': [
        entry(thread),
        if (thread['reply'] != null) entry(thread['reply']),
      ].join('\n\n'),
    });
    q.save();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final card = _latest(thread);
    final folded = card['read'] != true;
    final reply = thread['reply'] != null;
    final copy = saved(q);
    void reveal() {
      if (card['read'] == true) return;
      card['read'] = true;
      if (reply) {
        q.save();
      } else {
        q.award(_reward, 10);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(reply ? 'Reply' : 'Love note'),
        actions: [
          IconButton(
            tooltip: 'Delete note',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => remove(context, q),
          ),
        ],
      ),
      body: SafeArea(
        child: KeyedSubtree(
          key: ValueKey(folded),
          child: page(
            folded
                ? [
                    Center(
                      child: Text(
                        'Pass to ${card['to']}',
                        style: font(26),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'A ${reply ? 'reply' : 'note'} from ${card['from']}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    Center(
                      child: Semantics(
                        button: true,
                        label: 'Break the seal',
                        child: GestureDetector(
                          onTap: reveal,
                          child: Transform.rotate(
                            angle: -.065,
                            child: Container(
                              alignment: Alignment.center,
                              width: 232,
                              height: 156,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: _paper(card),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: ink, width: 2),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x3036253e),
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: CustomPaint(
                                painter: const _Flap(),
                                child: Center(
                                  child: _Seal(card['stamp'], size: 64),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    FilledButton(
                      onPressed: reveal,
                      child: Text(reply ? 'Open reply' : 'Open note'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Open later'),
                    ),
                  ]
                : [
                    for (final item in [if (reply) card, thread]) ...[
                      _Paper(item, q),
                      _gap,
                    ],
                    if (!reply)
                      FilledButton.icon(
                        onPressed: () =>
                            open(context, _Writer(original: thread)),
                        icon: const Icon(Icons.reply_rounded),
                        label: const Text('Write a reply'),
                      ),
                    TextButton.icon(
                      onPressed: copy ? null : () => save(context, q),
                      icon: Icon(
                        copy
                            ? Icons.check_rounded
                            : Icons.bookmark_add_outlined,
                      ),
                      label: Text(
                        copy ? 'In your scrapbook' : 'Save as a memory',
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Back to mailbox'),
                    ),
                  ],
            width: 480,
          ),
        ),
      ),
    );
  }
}

class _Flap extends CustomPainter {
  const _Flap();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(size.width * .5, size.height * .6)
      ..lineTo(size.width, 0);
    canvas.drawPath(path, Paint()..color = Colors.white54);
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_Flap oldDelegate) => false;
}

class _Paper extends StatelessWidget {
  const _Paper(this.card, this.q);
  final _CardData card;
  final Quest q;
  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        panel(context, [
          Row(
            children: [
              Expanded(
                child: Text('Dear ${card['to']},', style: font(21, ink)),
              ),
              _Seal(card['stamp']),
            ],
          ),
          _gap,
          Text(
            card['body'],
            style: font(19, ink, FontWeight.w600).copyWith(height: 1.45),
          ),
          _gap,
          Text('Love, ${card['from']}', style: font(18, _berry)),
          Text(_date(context, card), style: font(13, ink, FontWeight.w600)),
        ], color: _paper(card)),
        const SizedBox(height: 12),
        Text('${card['to']}’s reaction', style: font(16)),
        Wrap(
          spacing: 6,
          children: [
            for (final item in const {
              'Love': Icons.favorite_rounded,
              'Hug': Icons.diversity_1_rounded,
              'Smile': Icons.sentiment_very_satisfied_rounded,
            }.entries)
              ChoiceChip(
                avatar: Icon(item.value, size: 18),
                label: Text(item.key),
                selected: card['reaction'] == item.key,
                onSelected: (on) {
                  card['reaction'] = on ? item.key : null;
                  q.save();
                },
              ),
          ],
        ),
      ],
    );
    if (MediaQuery.disableAnimationsOf(context)) return content;
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 390),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 36 * (1 - t)),
          child: Transform.rotate(angle: -.065 * (1 - t), child: child),
        ),
      ),
      child: content,
    );
  }
}
