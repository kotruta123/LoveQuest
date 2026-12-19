import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'alerts.dart' show calendarFile;
import 'duo_state.dart';
import 'languages.dart';
import 'ui.dart';

part 'duo_board.dart';

const _games = [
  Icons.auto_awesome_rounded,
  Icons.spa_rounded,
  Icons.pets_rounded,
  Icons.waves_rounded,
  Icons.casino_rounded,
  Icons.grid_view_rounded,
];
const _tones = [
  Color(0xff63479d),
  Color(0xffaf285a),
  Color(0xffa44718),
  Color(0xff126680),
  Color(0xff88498b),
  Color(0xff136752),
];
const _backgrounds = [lilac, blush, peach, sky, Color(0xfff7dff8), mint];
const _gap = SizedBox(height: 14);
const _pings = [
  Icons.favorite_rounded,
  Icons.sentiment_very_satisfied_rounded,
  Icons.star_rounded,
  Icons.back_hand_rounded,
];

class DuoBanner extends StatelessWidget {
  const DuoBanner({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 610;
      return Material(
        color: const Color(0xff382661),
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => open(context, const DuoHub()),
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xff392660),
                  Color(0xff664699),
                  Color(0xff493476),
                ],
              ),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned(
                  right: wide ? 12 : -7,
                  bottom: 0,
                  child: art('night', wide ? 235 : box.maxWidth * .45),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    wide ? 30 : 18,
                    18,
                    wide ? 318 : box.maxWidth * .38,
                    18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.sports_esports_rounded,
                            color: Color(0xffffdf98),
                            size: 20,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              context.tr('6 new games'),
                              style: font(
                                14,
                                const Color(0xffffdf98),
                                FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr('Play for two'),
                        style: font(wide ? 28 : 22, Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr('One screen or online'),
                        style: font(16, Colors.white, FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class DuoHub extends StatelessWidget {
  const DuoHub({super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Play for two')),
        actions: [const LanguageButton()],
      ),
      body: SafeArea(
        child: page([
          Text(t('How will you play?'), style: font(27)),
          _gap,
          panel(context, [
            Text(t('On separate devices'), style: font(20, ink)),
            const SizedBox(height: 8),
            Text(
              t(
                'Invite your partner or join with a code. Each of you can play in your own language.',
              ),
              style: font(16, ink, FontWeight.w600),
            ),
            _gap,
            FilledButton.icon(
              onPressed: () => open(context, const DuoTable()),
              icon: const Icon(Icons.key_rounded),
              label: Text(t('Join a room')),
            ),
          ], color: lilac),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 900
                  ? 3
                  : box.maxWidth >= 600
                  ? 2
                  : 1;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (int i = 0; i < 6; i++)
                    SizedBox(
                      width: (box.maxWidth - 14 * (cols - 1)) / cols,
                      child: panel(context, [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: _backgrounds[i],
                              foregroundColor: _tones[i],
                              child: switch (i) {
                                1 => art('berry', 29),
                                2 => art('fox', 32),
                                3 => art('shell', 29),
                                _ => Icon(_games[i]),
                              },
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(t(duoTitles[i]), style: font(21)),
                            ),
                          ],
                        ),
                        _gap,
                        Text(
                          t(duoRules[i]),
                          style: font(16, null, FontWeight.w600),
                        ),
                        _gap,
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            FilledButton(
                              onPressed: () =>
                                  open(context, DuoTable(id: i, local: true)),
                              child: Text(t('One screen')),
                            ),
                            OutlinedButton(
                              onPressed: () => open(context, DuoTable(id: i)),
                              child: Text(t('Online')),
                            ),
                          ],
                        ),
                      ], pad: 17),
                    ),
                ],
              );
            },
          ),
        ], width: 1050),
      ),
    );
  }
}

class DuoTable extends StatefulWidget {
  final int? id;
  final bool local;
  final http.Client? client;
  const DuoTable({super.key, this.id, this.local = false, this.client});
  @override
  State<DuoTable> createState() => _DuoTableState();
}

class _DuoTableState extends State<DuoTable> with WidgetsBindingObserver {
  late final http.Client client = widget.client ?? http.Client();
  final code = TextEditingController();
  late final String token = roomSecret();
  Timer? timer;
  Map? room;
  DuoGame? game;
  bool busy = false, foreground = true, ended = false, polling = false;
  int brush = 0, hint = -1;
  String? issue;
  String tr(String text) => context.tr(text);
  bool get online => !widget.local;
  bool get active => room?['joined'] == true;
  bool get myMove => !online || game?.turn == room?['me'];
  bool get enabled => myMove && !busy && !ended;
  int seenVersion = -1;
  @override
  void initState() {
    super.initState();
    if (widget.local) {
      game = DuoGame(widget.id!, Random().nextInt(65535));
    } else {
      WidgetsBinding.instance.addObserver(this);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground && room != null && !ended) unawaited(send('poll'));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    code.dispose();
    if (online && widget.client == null) client.close();
    super.dispose();
  }

  Uri get endpoint =>
      Uri.parse(kIsWeb ? Uri.base.origin : hostedOrigin).resolve('/api/duo');
  Future<void> send(String op, {int? value}) async {
    if (ended || !mounted || busy) return;
    final input = parseInvite(code.text);
    if (op == 'join' && input == null) {
      setState(() => issue = 'Check the room code.');
      return;
    }
    final poll = op == 'poll';
    if (poll && polling) return;
    if (!poll) {
      setState(() => busy = true);
    } else {
      polling = true;
    }
    final request = {
      'op': op,
      'token': token,
      'id': op == 'join' ? input : room?['id'],
      if (op == 'create') 'game': widget.id,
      if (value != null) 'value': value,
      if (room != null) ...{
        'round': room!['round'],
        'rev': room!['rev'],
        'count': game!.count,
      },
    };
    try {
      final res = await client
          .post(
            endpoint,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(request),
          )
          .timeout(const Duration(seconds: 9));
      if (!mounted || ended) return;
      if (res.statusCode == 404 && room != null) {
        setState(() {
          ended = true;
          room = null;
          game = null;
        });
        timer?.cancel();
        return;
      }
      if (res.statusCode != 200) {
        setState(
          () => issue = switch (res.statusCode) {
            404 when op == 'join' =>
              'Room unavailable. Check the code or start a new room.',
            409 => 'The room changed. Check the board and try again.',
            429 => 'Please wait a moment and try again.',
            _ => 'Could not connect. Try again or play on one screen.',
          },
        );
        return;
      }
      final data = jsonDecode(res.body) as Map;
      if (data['closed'] == true) {
        ended = true;
        timer?.cancel();
        Navigator.of(context).pop();
        return;
      }
      if (data['rev'] < seenVersion ||
          data['rev'] == seenVersion && poll && issue == null) {
        return;
      }
      final next = DuoGame.fromMap(data['game']);
      setState(() {
        if (data['round'] != room?['round']) brush = 0;
        if (data['round'] != room?['round'] || game?.count != next.count) {
          hint = -1;
        }
        game = next;
        room = data;
        seenVersion = data['rev'];
        issue = null;
      });
      timer ??= Timer.periodic(const Duration(seconds: 3), (_) {
        if (foreground && !busy && !ended && mounted) unawaited(send('poll'));
      });
    } catch (_) {
      if (mounted && !ended) {
        setState(
          () => issue = 'Could not connect. Try again or play on one screen.',
        );
      }
    } finally {
      if (poll) {
        polling = false;
      } else if (mounted && !ended) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> leave() async {
    if (room == null || ended) {
      Navigator.pop(context);
      return;
    }
    final yes = await confirm(
      context,
      tr('End for both'),
      tr(
        'This deletes the board and proposed time. Save any agreed date first.',
      ),
      tr('End for both'),
    );
    if (yes && mounted) await send('close');
  }

  void chooseBrush(int n) => setState(() => brush = n);
  void showHint() => setState(() => hint = game!.hint);
  void replay() {
    if (online) {
      unawaited(send("again", value: game!.id));
    } else {
      setState(() {
        game = DuoGame(game!.id, Random().nextInt(65535));
        brush = 0;
        hint = -1;
      });
    }
  }

  void play(int n) {
    if (!enabled || !game!.can(n)) return;
    if (online) {
      unawaited(send('move', value: n));
    } else {
      setState(() {
        game!.play(n);
        hint = -1;
      });
    }
  }

  Future<void> plan() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 19, minute: 0),
    );
    if (time == null || !mounted) return;
    final date = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (date.isBefore(DateTime.now()) ||
        date.hour != time.hour ||
        date.minute != time.minute) {
      setState(() => issue = 'Choose a valid time in the future.');
      return;
    }
    if (await confirm(
          context,
          tr('Suggest a date'),
          format(date),
          tr('Send'),
        ) &&
        mounted) {
      await send('propose', value: date.millisecondsSinceEpoch);
    }
  }

  String format(DateTime date) =>
      '${MaterialLocalizations.of(context).formatFullDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}';
  Future<void> export(DateTime date) async {
    final box = context.findRenderObject()! as RenderBox;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(
                utf8.encode(
                  calendarFile([date]).replaceFirst(
                    'SUMMARY:Time together',
                    'SUMMARY:${tr('Time together')}',
                  ),
                ),
              ),
              mimeType: 'text/calendar',
            ),
          ],
          fileNameOverrides: ['HugShuffle.ics'],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) setState(() => issue = 'Could not export the calendar.');
    }
  }

  Widget controls() {
    final r = room!;
    final d = r['date'] as Map?;
    final ping = r['reactions'][1 - r['me']];
    final date = d == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(d['time']);
    return panel(context, [
      Text(tr('Send a reaction'), style: font(18)),
      Wrap(
        spacing: 8,
        children: [
          for (var i = 0; i < 4; i++)
            IconButton.filledTonal(
              tooltip: tr(reactions[i]),
              onPressed: busy ? null : () => send('react', value: i),
              icon: Icon(_pings[i]),
            ),
        ],
      ),
      if (ping != null)
        Semantics(
          liveRegion: true,
          child: Text(
            context.tr('Partner · {reaction}', {
              'reaction': tr(reactions[ping['icon']]),
            }),
            style: font(16),
          ),
        ),
      const Divider(height: 26),
      Text(tr('Your next date'), style: font(19)),
      const SizedBox(height: 6),
      Text(tr('Times appear in each person’s local time.')),
      if (date == null)
        OutlinedButton.icon(
          onPressed: busy ? null : plan,
          icon: const Icon(Icons.calendar_month),
          label: Text(tr('Suggest a date')),
        )
      else ...[
        _gap,
        Text(format(date), style: font(17)),
        if (d!['accepted']) ...[
          Text(tr('You both agreed. Save the time before leaving.')),
          OutlinedButton(
            onPressed: () => export(date),
            child: Text(tr('Export calendar')),
          ),
        ] else if (d['from'] == r['me'])
          Text(tr('Waiting for partner'))
        else
          FilledButton(
            onPressed: busy ? null : () => send('accept', value: d['time']),
            child: Text(tr('Accept time')),
          ),
        TextButton(
          onPressed: busy ? null : () => send('clear', value: d['time']),
          child: Text(tr('Clear time for both')),
        ),
      ],
    ], pad: 18);
  }

  Widget intro() => panel(context, [
    Text(
      tr(widget.id == null ? 'Join a room' : duoTitles[widget.id!]),
      style: font(26),
    ),
    _gap,
    Text(
      tr(
        'Share the code only with your partner. The first person to join takes the second seat. Use test data.',
      ),
      style: font(16, null, FontWeight.w600),
    ),
    _gap,
    Text(
      tr(
        'The server receives moves, reactions and proposed times. Close the room to clear it. It expires after 60 minutes of inactivity or two hours in total.',
      ),
    ),
    _gap,
    if (widget.id == null) ...[
      TextField(
        controller: code,
        enableSuggestions: false,
        autocorrect: false,
        maxLength: 32,
        decoration: InputDecoration(labelText: tr('Room code')),
      ),
      _gap,
    ],
    FilledButton(
      onPressed: busy
          ? null
          : () => send(widget.id == null ? 'join' : 'create'),
      child: Text(tr(widget.id == null ? 'Join a room' : 'Create room')),
    ),
  ]);
  Widget waiting() => panel(context, [
    Text(tr('Waiting for partner'), style: font(24)),
    _gap,
    Text(
      tr(
        'Send this code privately. Your partner has 15 minutes to tap Join a room. Keep this screen open.',
      ),
    ),
    _gap,
    SelectableText(room!['id'], style: font(18)),
    _gap,
    FilledButton.icon(
      icon: const Icon(Icons.copy_rounded),
      onPressed: () async {
        try {
          await Clipboard.setData(ClipboardData(text: room!['id']));
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(tr('Code copied'))));
          }
        } catch (_) {
          if (mounted) setState(() => issue = 'Select and copy the code.');
        }
      },
      label: Text(tr('Copy room code')),
    ),
  ]);
  @override
  Widget build(BuildContext context) {
    final g = game;
    final connected = room != null && !ended;
    final wide = active && MediaQuery.sizeOf(context).width >= 840;
    return PopScope(
      canPop: !connected,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && !busy) unawaited(leave());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(g == null ? 'Play for two' : duoTitles[g.id])),
          actions: [const LanguageButton()],
        ),
        body: SafeArea(
          child: page([
            if (issue != null) ...[
              Text(
                tr(issue!),
                style: font(16, Theme.of(context).colorScheme.error),
              ),
              _gap,
            ],
            if (ended) ...[
              Text(tr('This room has closed.'), style: font(24)),
              _gap,
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('Back to games')),
              ),
            ] else if (g == null)
              intro()
            else if (online && !active)
              waiting()
            else if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: board(g)),
                  const SizedBox(width: 24),
                  Expanded(flex: 4, child: controls()),
                ],
              )
            else ...[
              board(g),
              if (active) ...[_gap, controls()],
            ],
            if (connected) ...[
              _gap,
              OutlinedButton(
                onPressed: busy ? null : leave,
                child: Text(tr('End for both')),
              ),
              if (issue != null)
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(tr('Leave this device only')),
                ),
            ],
          ], width: wide ? 930 : 510),
        ),
      ),
    );
  }
}
