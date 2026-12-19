import 'pocket_dates.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hive_flutter/hive_flutter.dart';
import 'privacy.dart';
import 'game_decks.dart';
import 'ui.dart';

part 'distance_game.dart';
part 'distance_mail.dart';

typedef _Data = Map<String, dynamic>;
const _space = SizedBox(height: 14);

/// Live partner play uses separate, account-bound data. A client never
/// submits player IDs, scores, XP, results, or the next round.
class DistanceScreen extends StatefulWidget {
  const DistanceScreen({
    super.key,
    required this.client,
    required this.expectedCouple,
  });
  final SupabaseClient client;
  final String expectedCouple;

  @override
  State<DistanceScreen> createState() => _DistanceState();
}

class _DistanceState extends State<DistanceScreen> with WidgetsBindingObserver {
  late final String? _owner;
  StreamSubscription<AuthState>? _auth;
  _Data? _snapshot;
  final _scroll = ScrollController();
  Timer? _timer;
  bool _busy = false, _polling = false, _closed = false, _visible = true;
  int _revision = 0, _tab = 0;
  String? _error;
  Uint8List? _photo;
  String? _photoId;

  @override
  void initState() {
    super.initState();
    _owner = widget.client.auth.currentUser?.id;
    WidgetsBinding.instance.addObserver(this);
    _auth = widget.client.auth.onAuthStateChange.listen(
      (_) {
        if (mounted && widget.client.auth.currentUser?.id != _owner) {
          _invalidate();
        }
      },
      onError: (_) {
        if (mounted) _invalidate();
      },
    );
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _refresh());
    _refresh();
  }

  void _invalidate() {
    if (!mounted) return;
    _revision++;
    final route = ModalRoute.of(context);
    if (route != null && route.isActive && !route.isCurrent) {
      Navigator.of(context).popUntil((r) => r == route);
    }
    _timer?.cancel();
    setState(() {
      _snapshot = null;
      _closed = true;
      _retry = null;
      _error =
          'This account or pairing has changed. Return to the online lobby.';
      _photo = null;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    if (_visible) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _auth?.cancel();
    _scroll.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<dynamic> _rpc(String method, [_Data fields = const {}]) {
    if (!mounted ||
        _closed ||
        _owner == null ||
        widget.client.auth.currentUser?.id != _owner) {
      throw StateError('Account changed');
    }
    return widget.client
        .rpc(
          method,
          params: {'expected_couple': widget.expectedCouple, ...fields},
        )
        .timeout(const Duration(seconds: 15));
  }

  void _failure(Object e) {
    if (e is StateError ||
        e is PostgrestException &&
            e.code == 'P0001' &&
            (e.message.startsWith('Your connection') ||
                e.message.startsWith('Please sign in'))) {
      _invalidate();
      return;
    }
    setState(() {
      _error = e is PostgrestException && e.code == 'P0001'
          ? e.message
          : e is PostgrestException && e.code == 'PGRST202'
          ? 'Remote play needs the distance database migration.'
          : 'Couldn’t update. Reconnect and refresh before retrying.';
    });
  }

  Future<void> _refresh({bool requested = false}) async {
    if (!mounted || _polling || _closed || !_visible || _busy) return;
    _polling = true;
    final version = _revision;
    try {
      final state = await _rpc('distance_state') as _Data;
      if (!mounted || _revision != version) return;
      setState(() {
        if (_photoId != null &&
            !(state['mail'] as List).any((e) => e['id'] == _photoId)) {
          _photo = null;
          _photoId = null;
        }
        _snapshot = state;
        _error = null;
      });
      if (requested) _tell('Caught up.');
    } catch (e) {
      if (mounted && _revision == version) _failure(e);
    } finally {
      _polling = false;
    }
  }

  void _tell(String message) {
    final bar = ScaffoldMessenger.of(context);
    bar.clearSnackBars();
    bar.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _change(
    String action,
    _Data payload, {
    String? confirmation,
    VoidCallback? success,
  }) async {
    if (_busy || !mounted || _closed) return;
    final version = ++_revision;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await _rpc(action, payload);
      if (!mounted || version != _revision) return;
      success?.call();
      if (action == 'open_postcard_photo') {
        final bytes = base64Decode(
          (result as String).replaceAll(RegExp(r'\s+'), ''),
        );
        setState(() {
          _photoId = payload['item'];
          _photo = bytes;
        });
      } else {
        if (confirmation != null) _tell(confirmation);
        final state = await _rpc('distance_state') as _Data;
        if (!mounted || version != _revision) return;
        setState(() {
          _snapshot = state;
        });
        if (_tab == 0 || _tab == 3) _top();
      }
    } catch (e) {
      if (!mounted || version != _revision) return;
      _failure(e);
      if (!_closed && _error != null) _tell(_error!);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _draftKey => 'remote-draft:$_owner:${widget.expectedCouple}';
  bool get _stored =>
      Hive.isBoxOpen('hugshuffle') &&
      Hive.box<String>('hugshuffle').containsKey(_draftKey);
  bool _active() =>
      mounted && !_closed && widget.client.auth.currentUser?.id == _owner;
  _Data? _retry;

  Future<void> _load() async {
    final cipher = Hive.box<String>('hugshuffle').get(_draftKey);
    if (cipher == null) return;
    final phrase = await passphrase(context, 'Unlock draft');
    if (phrase == null || !mounted || !_active()) return;
    final d = await busy(
      context,
      () async => jsonDecode(await unseal(cipher, phrase, _draftKey)) as _Data,
    );
    if (d != null && _active()) await _write(draft: d, stored: true);
  }

  Future<void> _write({String? kind, _Data? draft, bool stored = false}) async {
    if (!_active() || _snapshot == null) return;
    final name = _snapshot!['partner'] as String;
    final payload = await Navigator.of(context).push<_Data>(
      MaterialPageRoute(
        builder: (_) => _Composer(
          kind: kind,
          draft: draft,
          partner: name,
          keyName: _draftKey,
          active: _active,
        ),
      ),
    );
    if (!_active() || payload == null) return;
    if (payload['saved'] == true) {
      setState(() => _retry = null);
      _tell('Draft saved on this device.');
      return;
    }
    setState(() => _retry = payload);
    bool sent = false;
    await _change(
      'send_postcard',
      payload,
      confirmation: payload['delivery_time'] != null ? 'Scheduled.' : 'Sent.',
      success: () {
        sent = true;
        _retry = null;
      },
    );
    if (sent && stored && _stored) {
      await Hive.box<String>('hugshuffle').delete(_draftKey);
      if (mounted) setState(() {});
    }
    if (mounted) _top();
  }

  List<Widget> _dashboard(_Data state) {
    final partner = state['partner'] as String;
    final seat = state['seat'] as int;
    final game = state['game'] as _Data?;
    final history = (state['history'] as List).cast<_Data>();
    final mail = (state['mail'] as List).cast<_Data>();
    final now = DateTime.now();
    final plans = mail.where((m) => m['meeting'] != null).toList()
      ..sort(
        (a, b) => DateTime.parse(
          a['meeting'],
        ).compareTo(DateTime.parse(b['meeting'])),
      );
    final upcoming = plans
        .where((m) => DateTime.parse(m['meeting']).isAfter(now))
        .firstOrNull;
    final time = mail
        .where(
          (m) =>
              m['kind'] == 'available' &&
              !m['mine'] &&
              DateTime.parse(m['meeting']).isAfter(now),
        )
        .firstOrNull;
    return [
      if (game == null || _tab != 0) ...[
        panel(context, [
          Text('You & $partner', style: font(23, ink)),
          Text(
            "${state['xp']} XP together",
            style: font(15, ink, FontWeight.w700),
          ),
          if (upcoming != null) ...[
            _space,
            Text(
              "${upcoming['body']} · ${_remaining(upcoming['meeting'])}",
              style: font(16, ink),
            ),
          ],
          if (time != null) ...[
            _space,
            Text(
              '$partner shared • ${_description(time['body'])}',
              style: font(14, ink, FontWeight.w600),
            ),
          ],
        ], color: lilac),
        _space,
      ],
      if (_tab != 3 && state['pocket'] != null) ...[
        OutlinedButton.icon(
          icon: const Icon(Icons.favorite_border_rounded),
          onPressed: () {
            setState(() => _tab = 3);
            _top();
          },
          label: const Text('Open shared pocket date'),
        ),
        _space,
      ],
      Wrap(
        spacing: 10,
        runSpacing: 6,
        children: [
          for (final (i, label) in [
            'Games',
            'Postcards',
            'Plans',
            if (state.containsKey('pocket')) 'Pocket dates',
          ].indexed)
            ChoiceChip(
              label: Text(label),
              selected: _tab == i,
              showCheckmark: false,
              onSelected: (_) {
                setState(() => _tab = i);
                _top();
              },
            ),
        ],
      ),
      _space,
      if (_tab == 3 && state.containsKey('pocket')) ...[
        PocketRoom(
          room: state['pocket'] as _Data?,
          partner: partner,
          act: (op, arguments) =>
              _change('change_pocket_date', {'operation': op, ...arguments}),
        ),
      ] else if (_tab == 0) ...[
        if (game != null) ...[
          _OnlineRound(
            key: ValueKey("${game['id']}:${game['turn']}:${game['played']}"),
            game: game,
            seat: seat,
            partner: partner,
            onSubmit: (choice, hint) => _change('play_turn', {
              'session_id': game['id'],
              'turn_no': game['turn'],
              'answer': choice,
              'hint': hint,
            }),
          ),
          TextButton(
            onPressed: () async {
              if (await confirm(
                context,
                'End this game?',
                'Both players lose this game and any hidden answers. There is no penalty.',
                'End game',
              )) {
                await _change('end_game', {'session_id': game['id']});
              }
            },
            child: const Text('End game'),
          ),
          if ((game['results'] as List).isNotEmpty)
            _results(context, game, seat, partner, open: true),
        ] else ...[
          if (history.isNotEmpty) ...[
            _results(context, history.first, seat, partner, open: true),
            _space,
            OutlinedButton.icon(
              onPressed: () =>
                  _change('start_game', {'mode': history.first['mode']}),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Rematch'),
            ),
            _space,
          ],
          Text('Play from anywhere', style: font(23)),
          const Text(
            'One game at a time. Take turns now or return later. Finish a game for 20 shared XP once per UTC day.',
          ),
          _space,
          for (final (i, title) in gameTitles.indexed)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: palette[i % palette.length],
                  child: Text('${i + 1}', style: font(16, ink)),
                ),
                title: Text(title, style: font(17)),
                subtitle: Text(_howTo(i)),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () => _change('start_game', {'mode': i}),
              ),
            ),
        ],
        if (history.length > 1 || history.isNotEmpty && game != null) ...[
          _space,
          Text('Recent games', style: font(21)),
          for (final h in history.skip(game == null ? 1 : 0))
            _results(context, h, seat, partner),
        ],
      ] else ...[
        if (_stored)
          ListTile(
            title: const Text('Open encrypted draft'),
            leading: const Icon(Icons.lock_outline),
            onTap: _load,
            trailing: IconButton(
              tooltip: 'Discard draft',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(
                      context,
                      'Discard saved draft?',
                      'This erases your draft on this device.',
                      'Discard',
                    ) &&
                    mounted) {
                  await Hive.box<String>('hugshuffle').delete(_draftKey);
                  if (mounted) setState(() {});
                }
              },
            ),
          ),
        if (_retry != null)
          ListTile(
            title: const Text('Review unconfirmed message'),
            subtitle: const Text('Refresh first to avoid sending a duplicate.'),
            onTap: () => _write(draft: _retry),
            trailing: IconButton(
              tooltip: 'Discard',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => _retry = null),
            ),
          ),
        if (_tab == 1) ...[
          Text('Little gestures', style: font(22)),
          const Text('Tap to send directly to your partner.'),
          _space,
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (kind, label) in [
                ('hug', 'A big hug'),
                ('kiss', 'A kiss'),
                ('thinking', 'Thinking of you'),
                ('gift', 'A flower for you'),
              ])
                ActionChip(
                  avatar: Icon(_types[kind]!.$2),
                  label: Text(label),
                  onPressed: () => _change('send_postcard', {
                    'kind': kind,
                    'body': label,
                  }, confirmation: 'Sent.'),
                ),
            ],
          ),
          _space,
        ],
        FilledButton.icon(
          icon: Icon(_tab == 1 ? Icons.edit_note_rounded : Icons.event_rounded),
          onPressed: () => _write(kind: _tab == 2 ? 'date' : null),
          label: Text(_tab == 1 ? 'Write a postcard' : 'Plan time together'),
        ),
        _space,
        Text(
          _tab == 1 ? 'Letters, gifts & memories' : 'Plans in your local time',
          style: font(20),
        ),
        const Text(
          'Only you two can open this shared space through the app. It clears when you disconnect.',
        ),
        _space,
        if (_tab == 1 && mail.where((m) => m['meeting'] == null).isEmpty)
          const Text(
            'Send the first postcard. Your partner can reply whenever they’re ready.',
          ),
        if (_tab == 2 && plans.isEmpty)
          const Text(
            'Set a call time, share your availability or count down to a reunion.',
          ),
        for (final m
            in _tab == 1 ? mail.where((m) => m['meeting'] == null) : plans)
          _postcard(context, m, partner),
      ],
    ];
  }

  Widget _postcard(BuildContext context, _Data item, String partner) {
    final mine = item['mine'] == true;
    final kind = _types[item['kind']]!;
    final sent = _when(context, item['delivery']);
    final scheduled = item['pending'] == true;
    final event = item['meeting'] as String?;
    final selected = _photoId == item['id'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: panel(context, [
        Row(
          children: [
            Icon(kind.$2, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "${mine ? 'You' : partner} · ${kind.$1}",
                style: font(17),
              ),
            ),
            if (mine)
              IconButton(
                tooltip: 'Remove for both',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await confirm(
                    context,
                    scheduled ? 'Cancel delivery?' : 'Remove for both?',
                    'Copies saved outside the app will remain.',
                    'Remove',
                  )) {
                    await _change('remove_postcard', {'item': item['id']});
                  }
                },
              ),
          ],
        ),
        if (event != null)
          Text(
            '${_when(context, event)} • ${_remaining(event)}',
            style: font(16),
          ),
        if (item['kind'] == 'available') Text(_localClock(item['body'])),
        _space,
        SelectableText(
          item['kind'] == 'available'
              ? _description(item['body'])
              : item['body'],
        ),
        if (item['photo'] == true)
          if (selected && _photo != null)
            Image.memory(
              _photo!,
              semanticLabel: 'Shared memory',
              errorBuilder: (_, _, _) =>
                  const Text('Unable to display this photo.'),
            )
          else
            TextButton.icon(
              onPressed: () =>
                  _change('open_postcard_photo', {'item': item['id']}),
              icon: const Icon(Icons.photo_outlined),
              label: const Text('Open photo'),
            ),
        _space,
        Text(
          scheduled ? 'Scheduled for $sent' : sent,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (!mine)
          Wrap(
            spacing: 6,
            children: [
              for (final reaction in ['❤️', '😂', '🥰', '✨'])
                ChoiceChip(
                  label: Text(reaction),
                  selected: reaction == item['reaction'],
                  showCheckmark: false,
                  onSelected: (v) => _change('react_postcard', {
                    'item': item['id'],
                    'icon': v ? reaction : null,
                  }),
                ),
            ],
          )
        else if (item['reaction'] != null)
          Text("$partner reacted ${item['reaction']}"),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = _snapshot;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Play & stay close'),
        actions: [
          if (!_closed)
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _busy ? null : () => _refresh(requested: true),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            if (state == null && _error == null)
              const Expanded(child: Center(child: CircularProgressIndicator())),
            if (state != null)
              Expanded(
                child: AbsorbPointer(
                  absorbing: _busy,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 670),
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 48),
                          children: _dashboard(state),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
