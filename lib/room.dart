part of 'duo.dart';

const _quick = [
  'What made you smile today?',
  'Tell me more!',
  'I’m here for you.',
  'Do you want advice or a listening ear?',
  'Can we talk later?',
  'I need a hug.',
  'I’m proud of you.',
  'Let’s celebrate!',
];
const _faces = [
  '❤️',
  '🥰',
  '😘',
  '😊',
  '😍',
  '😂',
  '😉',
  '😭',
  '🤗',
  '😌',
  '💌',
  '💜',
  '✨',
  '🔥',
  '🌹',
  '🌙',
  '⭐',
  '☕',
  '🌈',
  '🎉',
  '🍓',
  '🐰',
  '🐻',
  '🌻',
];

extension _Conversation on _DuoTableState {
  void toggleSound(bool value) {
    change(() => sounds.sound = value);
    if (value) unawaited(sounds.play('hello'));
  }

  void alert(String label) {
    if (!visible || !alerts) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(tr(label)),
        ),
      );
  }

  void announce(Map before) {
    if (!visible) return;
    final cur = room!;
    String? text;
    String chime = 'hello';
    if (before['joined'] != true && active) text = 'Your partner joined';
    if (cur['round'] != before['round'] ||
        cur['game']['count'] != before['game']['count']) {
      chime = game!.done ? 'win' : 'turn';
      if (game!.done) {
        unawaited(sounds.play('win'));
        return;
      }
      if (myMove) text = 'Your turn';
    }
    if (cur['offer'] != null &&
        cur['offer']['by'] != seat &&
        cur['offer']['id'] != before['offer']?['id']) {
      text = 'Game invitation';
    }
    if (cur['date'] != null) {
      if (cur['date']['time'] != before['date']?['time'] &&
          cur['date']['from'] != seat) {
        text = 'Your partner suggested a time';
      }
      if (cur['date']['accepted'] == true &&
          before['date']?['accepted'] != true &&
          cur['date']['from'] == seat) {
        text = 'Your partner accepted';
      }
    }
    final List pins = cur['pins'] ?? [];
    if (pins.isNotEmpty &&
        pins.last['by'] != seat &&
        !(before['pins'] ?? []).any((m) => m['id'] == pins.last['id'])) {
      text = 'Your partner added a place';
    }
    if (messages.isNotEmpty &&
        messages.last['by'] != seat &&
        !(before['messages'] ?? []).any((m) => m['id'] == lastMessage)) {
      text = 'New message';
      chime = 'letter';
    }
    if (text != null) {
      if (!(chatting && text == 'New message')) alert(text);
      unawaited(sounds.play(chime));
    }
  }

  Future<void> signals() async {
    if (!active) return;
    lastBeat = time;
    await send(
      'signals',
      fields: {
        'seq': ++seq,
        'online': presence && visible,
        'typing': typing && chatting && visible && time - typed < 4000,
        'read': receipts ? read : 0,
      },
    );
  }

  Widget roomNav() {
    final unread = messages
        .where((m) => m['by'] != seat && m['id'] > read)
        .length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (tracking)
          Material(
            color: blush,
            child: Row(
              children: [
                const SizedBox(width: 14),
                const Icon(Icons.my_location, color: rose),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    tr('Sharing your location'),
                    style: font(14, ink),
                  ),
                ),
                TextButton(
                  onPressed: stopShare,
                  child: Text(tr('Stop sharing'), style: font(14, rose)),
                ),
              ],
            ),
          ),
        NavigationBar(
          selectedIndex: tab,
          height: 66,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          onDestinationSelected: (i) {
            FocusScope.of(context).unfocus();
            change(() {
              tab = i;
              if (i == 1 && !seeking) read = lastMessage;
            });
            if (typing || receipts) unawaited(signals());
          },
          destinations: [
            NavigationDestination(
              icon: Badge(
                isLabelVisible:
                    room?['offer'] != null && room?['offer']['by'] != seat,
                child: const Icon(Icons.sports_esports_outlined),
              ),
              label: tr('Play'),
            ),
            NavigationDestination(
              icon: Badge.count(
                count: unread,
                isLabelVisible: unread > 0,
                child: const Icon(Icons.chat_bubble_outline_rounded),
              ),
              label: tr('Chat'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.map_outlined),
              label: tr('Map'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune),
              label: tr('Room settings'),
            ),
          ],
        ),
      ],
    );
  }

  Widget settingsView() {
    Widget toggle(
      String text,
      bool current,
      void Function(bool) update, {
      bool sync = true,
    }) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(tr(text), style: font(16)),
      value: current,
      onChanged: (v) {
        change(() => update(v));
        if (sync) unawaited(signals());
      },
    );
    return panel(context, [
      Text(tr('Activity sharing'), style: font(22)),
      _gap,
      Text(tr('Only for this room. Turn off any option at any time.')),
      toggle('Show when I’m online', presence, (v) => presence = v),
      toggle('Show when I’m typing', typing, (v) => typing = v),
      toggle('Send read receipts', receipts, (v) => receipts = v),
      Text(tr('Read receipts show when you open the chat.')),
      const Divider(height: 28),
      Text(tr('Room alerts'), style: font(20)),
      toggle(
        'Show alerts while the room is open',
        alerts,
        (v) => alerts = v,
        sync: false,
      ),
      Text(tr('No message text appears in alerts.')),
      toggle('Play sounds', sounds.sound, toggleSound, sync: false),
      Text(tr('Soft chimes for messages, turns and celebrations.')),
      TextButton.icon(
        onPressed: () => sounds.play('win', test: true),
        icon: const Icon(Icons.music_note),
        label: Text(tr('Test sound')),
      ),
      const Divider(height: 28),
      Text(
        tr(
          'Only the latest 40 messages and 20 pins stay in this room. They disappear when the room ends.',
        ),
      ),
    ]);
  }

  Widget gameSwitch() {
    final offer = room!['offer'];
    return panel(context, [
      Text(tr('Choose a game to play together'), style: font(19)),
      _gap,
      if (offer != null) ...[
        Text(tr(duoTitles[offer['game']]), style: font(19)),
        Text(
          tr(
            'Switching games replaces the current board. The chat and map stay here.',
          ),
        ),
        _gap,
        if (offer['by'] == seat)
          Text(tr('Waiting for an answer'))
        else
          FilledButton(
            onPressed: busy
                ? null
                : () => send(
                    'switch',
                    value: offer['game'],
                    fields: {'accept': offer['id']},
                  ),
            child: Text(tr('Accept game')),
          ),
        TextButton(
          onPressed: busy
              ? null
              : () => send('decline', fields: {'item': offer['id']}),
          child: Text(tr('Keep playing')),
        ),
      ] else
        OutlinedButton.icon(
          icon: const Icon(Icons.casino_outlined),
          label: Text(tr('Suggest a game')),
          onPressed: busy
              ? null
              : () async {
                  final next = await showModalBottomSheet<int>(
                    context: context,
                    useSafeArea: true,
                    showDragHandle: true,
                    builder: (ctx) => ListView(
                      shrinkWrap: true,
                      children: [
                        for (int i = 0; i < duoTitles.length; i++)
                          ListTile(
                            leading: Icon(_games[i]),
                            title: Text(tr(duoTitles[i])),
                            subtitle: Text(tr(duoRules[i])),
                            onTap: () => Navigator.pop(ctx, i),
                          ),
                      ],
                    ),
                  );
                  if (next != null && mounted) {
                    await send('switch', value: next);
                  }
                },
        ),
    ]);
  }

  String label(Map? m) {
    final b = m?['body'];
    if (b == null) return tr('Message removed');
    if (b['text'] is String) return b['text'];
    if (b['quick'] is int) return tr(_quick[b['quick']]);
    return tr(stickerLabels[b['sticker']]);
  }

  Future<void> post(Map content, {bool fromField = false}) async {
    if (busy || !active) return;
    final editing = edit, replyTo = reply, text = draft.text;
    final encrypted = await cipher!.seal('message', seat, content);
    if (!mounted || !active) return;
    await send(
      editing == null ? 'message' : 'edit',
      value: encrypted,
      fields: {
        if (editing != null) 'item': editing,
        if (replyTo != null) 'reply': replyTo,
      },
      saved: () {
        if (fromField && draft.text == text) draft.clear();
        change(() {
          reply = null;
          edit = null;
          typed = 0;
          seeking = false;
          search.clear();
        });
        if (scroll.hasClients) scroll.jumpTo(0);
      },
    );
  }

  void say() {
    final message = draft.text.trim();
    if (message.isNotEmpty) unawaited(post({'text': message}, fromField: true));
  }

  void sheet(int type) {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        void choose(Map content) {
          Navigator.pop(ctx);
          unawaited(post(content));
        }

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * .67,
              maxWidth: 540,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
              child: Column(
                children: [
                  Text(
                    tr(['Stickers', 'Emoji', 'Quick replies'][type]),
                    style: font(21),
                  ),
                  _gap,
                  if (type == 2)
                    for (int i = 0; i < _quick.length; i++)
                      ListTile(
                        leading: const Icon(Icons.favorite_border),
                        title: Text(tr(_quick[i])),
                        onTap: () => choose({'quick': i}),
                      ),
                  if (type == 0)
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        for (int i = 0; i < 12; i++)
                          IconButton(
                            tooltip: tr(stickerLabels[i]),
                            icon: sticker(
                              i,
                              MediaQuery.sizeOf(ctx).width < 410 ? 77 : 96,
                            ),
                            onPressed: () => choose({'sticker': i}),
                          ),
                      ],
                    ),
                  if (type == 1)
                    Wrap(
                      children: [
                        for (final face in _faces)
                          TextButton(
                            onPressed: () => choose({'text': face}),
                            child: Text(
                              face,
                              style: const TextStyle(fontSize: 29),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void options(Map m) {
    final own = m['by'] == seat;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(
            children: [
              Text(
                label(m),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: font(16),
              ),
              Wrap(
                children: [
                  for (int i = 0; i < 4; i++)
                    IconButton.filledTonal(
                      isSelected: m['stars'][seat] == i,
                      tooltip: tr(reactions[i]),
                      onPressed: () {
                        Navigator.pop(ctx);
                        unawaited(
                          send(
                            'star',
                            value: m['stars'][seat] == i ? 4 : i,
                            fields: {'item': m['id']},
                          ),
                        );
                      },
                      icon: Icon(_pings[i]),
                    ),
                ],
              ),
              ListTile(
                leading: const Icon(Icons.reply),
                title: Text(tr('Reply')),
                onTap: () {
                  Navigator.pop(ctx);
                  change(() {
                    if (edit != null) draft.clear();
                    reply = m['id'];
                    edit = null;
                  });
                },
              ),
              if (own && m['body']?['text'] is String)
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: Text(tr('Edit message')),
                  onTap: () {
                    Navigator.pop(ctx);
                    change(() {
                      edit = m['id'];
                      reply = null;
                      draft.text = label(m);
                    });
                  },
                ),
              if (own)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: Text(tr('Delete for both')),
                  onTap: () async {
                    Navigator.pop(ctx);
                    if (await confirm(
                          context,
                          tr('Delete for both'),
                          label(m),
                          tr('Delete for both'),
                        ) &&
                        mounted) {
                      await send(
                        'remove',
                        fields: {'item': m['id']},
                        saved: () {
                          if (edit == m['id']) {
                            edit = null;
                            draft.clear();
                          }
                          if (reply == m['id']) reply = null;
                        },
                      );
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Map? byId(int id) => messages.where((m) => m['id'] == id).firstOrNull;
  Widget bubble(Map m) {
    final mine = m['by'] == seat, mark = m['body']?['sticker'];
    final stamp = TimeOfDay.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(m['at']),
    ).format(context);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: FractionallySizedBox(
          widthFactor: .89,
          child: Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Material(
              color: mine ? blush : lilac,
              borderRadius: BorderRadius.circular(21),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: busy ? null : () => options(m),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (m['reply'] != 0)
                        Text(
                          '↩  ${label(byId(m['reply']))}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: font(14, chill, FontWeight.w700),
                        ),
                      if (mark is int && mark >= 0 && mark < 12)
                        Semantics(label: label(m), child: sticker(mark, 116))
                      else
                        Text(label(m), style: font(17, ink, FontWeight.w600)),
                      const SizedBox(height: 4),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Text(
                            stamp,
                            style: font(
                              13,
                              const Color(0xff644b68),
                              FontWeight.w700,
                            ),
                          ),
                          if (m['edited'] == true)
                            Text(tr('Edited'), style: font(13, chill)),
                          if (mine)
                            Text(
                              tr(
                                (room!['read'] ?? 0) >= m['id']
                                    ? 'Read'
                                    : 'Sent',
                              ),
                              style: font(13, chill),
                            ),
                          for (final i in m['stars'])
                            if (i != null)
                              Icon(
                                _pings[i],
                                semanticLabel: tr(reactions[i]),
                                size: 17,
                                color: rose,
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget chatView() {
    final list = messages.reversed
        .where(
          (m) =>
              !seeking ||
              label(m).toLowerCase().contains(search.text.trim().toLowerCase()),
        )
        .toList();
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 710),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: seeking
                        ? TextField(
                            controller: search,
                            autofocus: true,
                            onChanged: (_) => change(() {}),
                            decoration: InputDecoration(
                              labelText: tr('Search messages'),
                            ),
                          )
                        : Text(
                            tr(
                              room!['typing'] == true
                                  ? 'Typing…'
                                  : room!['online'] == true
                                  ? 'Partner is online'
                                  : 'Tap a message for more options.',
                            ),
                            style: font(15, null, FontWeight.w700),
                          ),
                  ),
                  IconButton(
                    tooltip: tr(seeking ? 'Clear search' : 'Search messages'),
                    onPressed: () => change(() {
                      seeking = !seeking;
                      search.clear();
                      if (!seeking) read = lastMessage;
                    }),
                    icon: Icon(seeking ? Icons.close : Icons.search),
                  ),
                ],
              ),
              if (issue != null)
                Text(
                  tr(issue!),
                  style: font(14, Theme.of(context).colorScheme.error),
                ),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              sticker(0, 112),
                              Text(
                                tr(seeking ? 'No matches' : 'No messages yet'),
                                style: font(20),
                              ),
                              if (!seeking)
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    tr(
                                      'Only the latest 40 messages and 20 pins stay in this room. They disappear when the room ends.',
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: scroll,
                        reverse: true,
                        itemCount: list.length,
                        itemBuilder: (_, i) => bubble(list[i]),
                      ),
              ),
              if (reply != null || edit != null)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        edit == null
                            ? '${tr("Replying to")} · ${label(byId(reply!))}'
                            : tr('Edit message'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => change(() {
                        if (edit != null) draft.clear();
                        edit = null;
                        reply = null;
                      }),
                    ),
                  ],
                ),
              if (edit == null)
                Row(
                  children: [
                    IconButton(
                      onPressed: busy ? null : () => sheet(0),
                      tooltip: tr('Stickers'),
                      icon: sticker(4, 38),
                    ),
                    IconButton(
                      onPressed: busy ? null : () => sheet(1),
                      tooltip: tr('Emoji'),
                      icon: const Icon(Icons.emoji_emotions_outlined),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: busy ? null : () => sheet(2),
                        icon: const Icon(Icons.bolt),
                        label: Text(
                          tr('Quick replies'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: draft,
                      maxLength: 300,
                      maxLines: 2,
                      minLines: 1,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: tr('Write a message'),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => say(),
                      onChanged: (v) {
                        typed = v.isEmpty ? 0 : time;
                        if (typing && (time - lastBeat > 2000 || typed == 0)) {
                          unawaited(signals());
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    onPressed: busy ? null : say,
                    tooltip: tr('Send'),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }
}

extension _Location on _DuoTableState {
  Future<void> startShare() async {
    if (requesting || tracking) return;
    final ok = await confirm(
      context,
      tr('Share approximate location?'),
      tr(
        'Only while this room is visible. Your partner sees your approximate location and could save it. Stop whenever you like.',
      ),
      tr('Share for 15 minutes'),
    );
    if (!ok || !mounted || !active) return;
    change(() {
      requesting = true;
      issue = null;
    });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted || !active) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception();
      }
      if (!visible) return;
      change(() {
        tracking = true;
        localUntil = now + 899000;
      });
      await locate();
    } catch (_) {
      change(() {
        tracking = false;
        issue = 'Location unavailable. Check device permissions.';
      });
    } finally {
      change(() => requesting = false);
    }
  }

  Future<void> locate() async {
    if (!tracking || !visible || !active) return;
    final n = ++locSeq;
    nextGps = time + 15000;
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted ||
          n != locSeq ||
          !tracking ||
          !visible ||
          !active ||
          now >= localUntil) {
        return;
      }
      if ((p.timestamp.millisecondsSinceEpoch - time).abs() > 45000) {
        throw Exception();
      }
      final encrypted = await cipher!.seal('location', seat, {
        'lat': (p.latitude.clamp(-85, 85) * 1000).round() / 1000,
        'lng': (p.longitude * 1000).round() / 1000,
      });
      if (!mounted ||
          n != locSeq ||
          !tracking ||
          !visible ||
          !active ||
          now >= localUntil) {
        return;
      }
      await send(
        'locate',
        value: encrypted,
        fields: {'seq': n, 'until': localUntil},
      );
    } catch (_) {
      if (mounted && n == locSeq) {
        stopShare();
        change(() => issue = 'Location unavailable. Check device permissions.');
      }
    }
  }

  void stopShare() {
    if (!tracking) return;
    change(() {
      tracking = false;
      localUntil = 0;
    });
    unawaited(send('stop', fields: {'seq': ++locSeq}));
  }

  Widget mapView() {
    final pinList = <Map>[
      for (final m in room?['pins'] ?? [])
        if (m['body'] != null)
          {
            'title': m['body']['title'],
            'tag': m['body']['tag'],
            'lat': m['body']['lat'],
            'lng': m['body']['lng'],
            'id': m['id'],
            'other': m['by'] != seat,
          },
    ];
    final people = <Map>[];
    final List positions = room?['positions'] ?? [];
    for (int i = 0; i < positions.length; i++) {
      final p = positions[i];
      if (p?['body'] == null ||
          p['until'] <= now ||
          now - p['at'] >= 45000 ||
          (i == seat && !tracking)) {
        continue;
      }
      people.add({
        'person': true,
        'title': tr(i == seat ? 'Your position' : 'Partner’s position'),
        'tag': i,
        'lat': p['body']['lat'],
        'lng': p['body']['lng'],
        'detail': context.tr('Updated {n} seconds ago', {
          'n': max(0, (now - p['at']) ~/ 1000),
        }),
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        panel(context, [
          Text(tr('Live location'), style: font(21)),
          _gap,
          Text(
            tr(
              'Sharing is off by default. Closing the app stops updates. A position disappears after 45 seconds without an update.',
            ),
          ),
          if (people.isEmpty) Text(tr('No location shared'), style: font(15)),
          if (people.any((p) => p['tag'] != seat))
            Text(tr('Your partner is sharing a location'), style: font(16)),
          _gap,
          if (tracking)
            Text(
              context.tr('About {n} minutes left', {
                'n': max(0, ((localUntil - now) / 60000).ceil()),
              }),
              style: font(17),
            )
          else
            OutlinedButton.icon(
              onPressed: requesting ? null : startShare,
              icon: const Icon(Icons.location_on_outlined),
              label: Text(tr('Share for 15 minutes')),
            ),
        ], pad: 16),
        _gap,
        Text(tr('Shared pins disappear when the room ends.'), style: font(16)),
        _gap,
        Places(
          key: placeKey,
          online: true,
          pins: pinList,
          people: people,
          add: (pin) async {
            var ok = false;
            final body = await cipher!.seal('pin', seat, pin);
            if (!mounted || !active) return false;
            await send('pin', value: body, saved: () => ok = true);
            return ok;
          },
          remove: (pin) => send('unpin', fields: {'item': pin['id']}),
        ),
      ],
    );
  }
}

class ConnectionTray extends ConsumerWidget {
  const ConnectionTray({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = context.tr;
    final q = ref.watch(quest);
    final items = <(IconData, String, Widget)>[
      (Icons.forum_rounded, 'Chat & maps', const ChatLobby()),
      (Icons.place_rounded, 'Our map', DiaryMap(q)),
      (Icons.spa_rounded, 'Shame map', const Reflection()),
      (Icons.person_rounded, 'Account', const SiteAccount()),
    ];
    return LayoutBuilder(
      builder: (ctx, b) {
        final wide = b.maxWidth >= 740;
        final cols = wide
            ? 4
            : b.maxWidth >= 570
            ? 4
            : 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (int i = 0; i < 4; i++)
              SizedBox(
                width: (b.maxWidth - 8 * (cols - 1)) / cols,
                child: Material(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(19),
                    side: BorderSide(
                      color: i.isEven
                          ? const Color(0xfff5cbe0)
                          : const Color(0xffe5d6ff),
                    ),
                  ),
                  color: i.isEven
                      ? const Color(0xffffeef6)
                      : const Color(0xfff2eaff),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => open(context, items[i].$3),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 16 : 9,
                        vertical: wide ? 13 : 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            items[i].$1,
                            color: i.isEven ? rose : chill,
                            size: wide ? 25 : 22,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              tr(items[i].$2),
                              style: font(wide ? 17 : 14, ink, FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class ChatLobby extends StatelessWidget {
  const ChatLobby({super.key});
  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Chat & maps')),
        actions: const [LanguageButton()],
      ),
      body: SafeArea(
        child: page([
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [Color(0xff573588), Color(0xffa54389)],
              ),
            ),
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                art('hughero', 300),
                Text(
                  tr('Start with chat'),
                  textAlign: TextAlign.center,
                  style: font(26, Colors.white),
                ),
                _gap,
                Text(
                  tr(
                    'Choose a game later or just talk. Invite one person you trust.',
                  ),
                  textAlign: TextAlign.center,
                  style: font(16, Colors.white, FontWeight.w700),
                ),
              ],
            ),
          ),
          _gap,
          FilledButton.icon(
            onPressed: () => open(context, const DuoTable(id: 6, chat: true)),
            icon: const Icon(Icons.chat_rounded),
            label: Text(tr('New room')),
          ),
          _gap,
          OutlinedButton.icon(
            onPressed: () => open(context, const DuoTable(chat: true)),
            icon: const Icon(Icons.key),
            label: Text(tr('Join a room')),
          ),
          _gap,
          panel(context, [
            Text(tr('You choose what to share'), style: font(19)),
            _gap,
            Text(
              tr(
                'Messages, map pins and live locations are encrypted on your device. Anyone with the invitation can join first. Use fictional details.',
              ),
            ),
            _gap,
            Text(
              tr(
                'Only the latest 40 messages and 20 pins stay in this room. They disappear when the room ends.',
              ),
            ),
            _gap,
            Text(
              tr(
                'Sharing is off by default. Closing the app stops updates. A position disappears after 45 seconds without an update.',
              ),
            ),
          ]),
          _gap,
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (int i = 0; i < 12; i++)
                  Tooltip(message: tr(stickerLabels[i]), child: sticker(i, 75)),
              ],
            ),
          ),
        ], width: 560),
      ),
    );
  }
}
