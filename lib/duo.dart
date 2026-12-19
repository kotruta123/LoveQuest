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
import 'spaces.dart';
import 'room_cipher.dart';
import 'room_audio.dart';
import 'places.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'store.dart' show quest;

part 'room.dart';

part 'duo_board.dart';

const _games = [
  Icons.auto_awesome_rounded,
  Icons.spa_rounded,
  Icons.pets_rounded,
  Icons.waves_rounded,
  Icons.casino_rounded,
  Icons.grid_view_rounded,
  Icons.favorite_rounded,
  Icons.view_module_rounded,
  Icons.palette_rounded,
  Icons.local_florist,
];
const _tones = [
  Color(0xff63479d),
  Color(0xffaf285a),
  Color(0xffa44718),
  Color(0xff126680),
  Color(0xff88498b),
  Color(0xff136752),
  rose,
  Color(0xff604198),
  Color(0xff804080),
  Color(0xff4a3065),
];
const _backgrounds = [
  lilac,
  blush,
  peach,
  sky,
  Color(0xfff7dff8),
  mint,
  blush,
  lilac,
  Color(0xfff9e0fb),
  lilac,
];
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
                  Color(0xff512d82),
                  Color(0xff8448ad),
                  Color(0xffb54380),
                ],
              ),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned(
                  right: wide ? 12 : -7,
                  bottom: 0,
                  child: art('hughero', wide ? 235 : box.maxWidth * .45),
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
                              context.tr('10 games for two'),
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
                  for (int i = 0; i < duoTitles.length; i++)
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
  final bool chat;
  final http.Client? client;
  const DuoTable({
    super.key,
    this.id,
    this.local = false,
    this.chat = false,
    this.client,
  });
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
  final draft = TextEditingController(), search = TextEditingController();
  final sounds = RoomAudio();
  final scroll = ScrollController();
  final placeKey = GlobalKey();
  RoomCipher? cipher;
  String invite = '';
  int tab = 0,
      read = 0,
      lastHere = 0,
      seq = 0,
      locSeq = 0,
      localUntil = 0,
      offset = 0,
      typed = 0,
      nextGps = 0,
      lastBeat = 0;
  int? reply, edit;
  bool presence = false,
      typing = false,
      receipts = false,
      alerts = true,
      seeking = false,
      requesting = false;
  bool tracking = false;
  int get time => DateTime.now().millisecondsSinceEpoch;
  int get now => time + offset;
  int get seat => room?['me'] ?? 0;
  List<Map> get messages => List<Map>.from(room?['messages'] ?? []);
  int get lastMessage => messages.isEmpty ? 0 : messages.last['id'];
  bool get chatting => tab == 1;
  bool get visible =>
      mounted && foreground && ModalRoute.of(context)?.isCurrent == true;
  void change(void Function() fn) {
    if (mounted) setState(fn);
  }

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
    tab = widget.chat ? 1 : 0;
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
    if (!foreground && active) {
      if (tracking) stopShare();
      if (presence || typing) unawaited(signals());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    code.dispose();
    draft.dispose();
    search.dispose();
    sounds.dispose();
    scroll.dispose();
    if (online && widget.client == null) client.close();
    super.dispose();
  }

  Uri get endpoint =>
      Uri.parse(kIsWeb ? Uri.base.origin : hostedOrigin).resolve('/api/duo');
  Future<void> send(
    String op, {
    Object? value,
    Map<String, dynamic> fields = const {},
    VoidCallback? saved,
  }) async {
    final silent = const ['signals', 'locate', 'stop'].contains(op);
    if (ended || !mounted || (busy && !silent)) return;
    final input = parseInvite(code.text);
    if (op == 'join' && input == null) {
      setState(() => issue = 'Check the room code.');
      return;
    }
    final poll = op == 'poll';
    if (poll && polling) return;
    if (!poll && !silent) {
      setState(() => busy = true);
    } else if (poll) {
      polling = true;
    }
    try {
      if (op == 'create' || op == 'join') {
        invite = op == 'create' ? roomSecret() : input!;
        cipher = await RoomCipher.from(invite);
        if (!mounted) return;
      }
      final request = {
        ...fields,
        if (op == 'create') 'roomId': cipher!.locator,
        'op': op,
        'token': token,
        'id': op == 'join' ? cipher!.locator : room?['id'],
        if (op == 'create') 'game': widget.id,
        if (value != null) 'value': value,
        if (room != null) ...{
          'round': room!['round'],
          'rev': room!['rev'],
          'count': game!.count,
        },
      };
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
          tracking = false;
          draft.clear();
          search.clear();
          room = null;
          game = null;
        });
        timer?.cancel();
        return;
      }
      if (res.statusCode != 200) {
        if (silent && op != 'locate') return;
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
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
      if (data['closed'] == true) {
        ended = true;
        timer?.cancel();
        Navigator.of(context).pop();
        return;
      }
      await cipher!.openRoom(data);
      if (!mounted || ended) return;
      saved?.call();
      if (data['rev'] < seenVersion) return;
      final next = DuoGame.fromMap(data['game']);
      final before = room;
      if (data['now'] != null) offset = data['now'] - time;
      setState(() {
        if (data['round'] != room?['round']) {
          brush = 0;
          if (before != null) tab = 0;
        }
        if (data['round'] != room?['round'] || game?.count != next.count) {
          hint = -1;
        }
        game = next;
        room = data;
        seenVersion = data['rev'];
        if (!poll && !silent) issue = null;
        if (chatting && visible && !seeking) read = lastMessage;
      });
      if (before != null) announce(before);
      timer ??= Timer.periodic(const Duration(seconds: 3), (_) {
        if (!mounted || ended) return;
        if (tracking && (!visible || now >= localUntil)) stopShare();
        if (!foreground || busy) return;
        if (active && tracking && time >= nextGps) unawaited(locate());
        if (active &&
            (presence || typing || receipts) &&
            time - lastBeat >= 6000) {
          unawaited(signals());
        } else {
          unawaited(send('poll'));
        }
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
      } else if (mounted && !ended && !silent) {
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
        'Close this room and delete the chat, pins, board and proposed time for both players?',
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
        unawaited(sounds.play(game!.done ? "win" : "turn"));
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
      tr(
        widget.id == null
            ? 'Join a room'
            : widget.chat
            ? 'Chat & maps'
            : duoTitles[widget.id!],
      ),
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
    _gap,
    Text(
      tr(
        'Messages, map pins and live locations are encrypted on your device. Anyone with the invitation can join first. Use fictional details.',
      ),
    ),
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
    SelectableText(invite, style: font(18)),
    _gap,
    FilledButton.icon(
      icon: const Icon(Icons.copy_rounded),
      onPressed: () async {
        try {
          await Clipboard.setData(ClipboardData(text: invite));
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
          title: Text(
            tr(
              !active
                  ? g == null
                        ? 'Play for two'
                        : duoTitles[g.id]
                  : [duoTitles[g!.id], 'Chat', 'Our map', 'Room settings'][tab],
            ),
            style: font(19),
          ),
          actions: [
            if (active || widget.local)
              IconButton(
                tooltip: tr('Play sounds'),
                icon: Icon(
                  sounds.sound ? Icons.volume_up : Icons.volume_off_outlined,
                ),
                onPressed: () => toggleSound(!sounds.sound),
              ),
            const LanguageButton(),
          ],
        ),
        bottomNavigationBar: active ? roomNav() : null,
        body: SafeArea(
          child: active && chatting
              ? chatView()
              : page(
                  [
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
                    else if (active && tab == 2)
                      mapView()
                    else if (active && tab == 3)
                      settingsView()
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
                    if (active && tab == 0) ...[_gap, gameSwitch()],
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
                  ],
                  width: tab == 2
                      ? 680
                      : wide && tab == 0
                      ? 930
                      : 510,
                ),
        ),
      ),
    );
  }
}
