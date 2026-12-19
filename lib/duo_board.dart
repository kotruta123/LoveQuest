part of 'duo.dart';

const _stamps = [
  Icons.favorite_rounded,
  Icons.star_rounded,
  Icons.eco_rounded,
  Icons.water_drop_rounded,
];
const _symbols = [
  Icons.nightlight_round,
  Icons.pets_rounded,
  Icons.local_pizza_rounded,
  Icons.umbrella_rounded,
  Icons.train_rounded,
  Icons.cake_rounded,
  Icons.rocket_launch_rounded,
  Icons.key_rounded,
  Icons.cloud_rounded,
  Icons.music_note_rounded,
  Icons.sailing_rounded,
  Icons.local_florist_rounded,
  Icons.castle_rounded,
  Icons.smart_toy_rounded,
];

extension _Boards on _DuoTableState {
  String name(int who) => tr(who == 0 ? 'Player 1' : 'Player 2');
  Widget board(DuoGame g) {
    final title = g.draw
        ? tr("It’s a draw!")
        : g.done
        ? (g.competitive
              ? (online
                    ? tr(myMove ? 'Your partner wins!' : 'You win!')
                    : context.tr('{player} wins!', {
                        'player': name(1 - g.turn),
                      }))
              : tr('You did it together!'))
        : (online
              ? tr(myMove ? 'Your turn' : 'Partner’s turn')
              : context.tr('Turn · {player}', {'player': name(g.turn)}));
    final proposal = room?['again'];
    return panel(
      context,
      [
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(
                g.done ? Icons.celebration_rounded : _games[g.id],
                color: _tones[g.id],
                size: 30,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: font(21, ink))),
            ],
          ),
        ),
        _gap,
        if (!g.done)
          Text(tr(duoRules[g.id]), style: font(16, ink, FontWeight.w600)),
        if (g.done && g.id == 4)
          Text(tr('Invent an ending together.'), style: font(17, ink)),
        if (g.done && g.id == 5)
          Text(tr('Give your picture a name.'), style: font(17, ink)),
        _gap,
        if (g.id >= 6) ...[
          Text(
            g.id == 9
                ? '${tr("Pairs found")}  ${g.tiles.length ~/ 2} / 8'
                : '${tr("Moves")}  ${g.count}',
            style: font(16, ink),
          ),
          _gap,
        ],
        if (g.id == 8) ...[
          Row(
            children: [
              for (int i = 0; i < 4; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: CircleAvatar(
                      backgroundColor: i < g.tiles.length ? mint : Colors.white,
                      child: Icon(
                        i < g.tiles.length
                            ? _stamps[g.tiles[i]]
                            : Icons.question_mark_rounded,
                        color: ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          _gap,
          if (!g.done)
            Wrap(
              spacing: 7,
              runSpacing: 6,
              children: [
                for (int n = 0; n < 4; n++)
                  IconButton.filled(
                    tooltip: tr(inks[n]),
                    style: IconButton.styleFrom(
                      backgroundColor: [
                        rose,
                        _tones[0],
                        _tones[5],
                        _tones[3],
                      ][n],
                      minimumSize: const Size(49, 49),
                    ),
                    onPressed: enabled ? () => play(n) : null,
                    icon: Icon(_stamps[n]),
                  ),
              ],
            ),
          if (g.last >= 0 && !g.done)
            Text(
              tr(g.hit ? 'Correct' : 'Try another symbol'),
              style: font(16, ink),
            ),
        ] else if (g.id == 1) ...[
          Center(child: Text('${g.berries}', style: font(37, ink))),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 7,
              runSpacing: 8,
              children: [for (int i = 0; i < g.berries; i++) art('berry', 34)],
            ),
          ),
          _gap,
          if (!g.done)
            Row(
              children: [
                for (int i = 1; i <= 3; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: FilledButton(
                        onPressed: enabled && g.can(i) ? () => play(i) : null,
                        child: Text('−$i', style: font(17)),
                      ),
                    ),
                  ),
              ],
            ),
        ] else if (g.id == 4) ...[
          if (g.tiles.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final n in g.tiles)
                  Tooltip(
                    message: tr(pictures[n]),
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(_symbols[n], color: ink),
                    ),
                  ),
              ],
            ),
          _gap,
          if (!g.done)
            for (int i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: Icon(_symbols[g.picture(i)], color: _tones[4]),
                    title: Text(
                      tr(pictures[g.picture(i)]),
                      style: font(17, ink),
                    ),
                    onTap: enabled ? () => play(i) : null,
                  ),
                ),
              ),
        ] else ...[
          if (g.id == 5 && !g.done) ...[
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (var n = 0; n < 4; n++)
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: n == brush ? ink : Colors.white,
                      foregroundColor: n == brush ? Colors.white : ink,
                      minimumSize: const Size(46, 46),
                    ),
                    isSelected: brush == n,
                    tooltip: tr(inks[n]),
                    onPressed: () => chooseBrush(n),
                    icon: Icon(_stamps[n]),
                  ),
              ],
            ),
            _gap,
          ],
          if (g.id == 3)
            Text(
              '${g.shells.where(g.tiles.contains).length} / 3',
              style: font(18, ink),
            ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.count(
                  crossAxisCount: g.square3 ? 3 : 4,
                  crossAxisSpacing: 7,
                  mainAxisSpacing: 7,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    for (var n = 0; n < (g.square3 ? 9 : 16); n++) tile(g, n),
                  ],
                ),
              ),
            ),
          ),
          if (g.id == 0 && !g.done)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: ink),
              onPressed: enabled ? showHint : null,
              icon: const Icon(Icons.lightbulb_outline),
              label: Text(tr('Hint')),
            ),
        ],
        if (g.done) ...[
          _gap,
          if (online && proposal != null)
            Text(
              tr(
                proposal['from'] == room!['me']
                    ? 'Waiting for partner'
                    : 'Play again?',
              ),
              style: font(17, ink),
            ),
          FilledButton.icon(
            onPressed: busy || online && proposal?['from'] == room!['me']
                ? null
                : replay,
            icon: const Icon(Icons.refresh),
            label: Text(tr('Play again')),
          ),
          if (!online)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: ink),
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Back to games')),
            ),
        ],
      ],
      color: _backgrounds[g.id],
      pad: 16,
    );
  }

  Widget tile(DuoGame g, int i) {
    final n = g.id == 5 ? brush * 16 + i : i;
    final available = enabled && g.can(n);
    Color bg = Colors.white, fg = ink;
    IconData icon = Icons.add_rounded;
    String? text;
    String label = '';
    switch (g.id) {
      case 0:
        final on = g.board & (1 << i) != 0;
        bg = on ? butter : const Color(0xff463469);
        fg = on ? const Color(0xff99550c) : lilac;
        icon = on ? Icons.star_rounded : Icons.star_outline_rounded;
        label = tr(on ? 'Lit' : 'Off');
      case 2:
        if (g.path.last == i) {
          icon = Icons.pets;
          bg = const Color(0xffac4e18);
          fg = Colors.white;
          label = tr('Fox');
        } else if (g.path.contains(i)) {
          icon = Icons.close_rounded;
          bg = const Color(0xffedd4c8);
          label = tr('Used');
        } else if (g.can(i)) {
          icon = Icons.adjust;
          fg = const Color(0xff8f3907);
          label = tr('Move here');
        } else {
          icon = Icons.circle;
          fg = peach;
        }
      case 3:
        if (g.tiles.contains(i)) {
          if (g.clue(i) == 0) {
            icon = Icons.spa;
            bg = mint;
            label = tr('Shell');
          } else {
            text = g.clue(i).toString();
            label = text;
            bg = const Color(0xffc3def0);
          }
        } else {
          icon = Icons.waves;
          fg = _tones[3];
        }
      case 5:
        final stamp = g.inkAt(i);
        if (stamp != null) {
          icon = _stamps[stamp];
          fg = _tones[[1, 2, 5, 3][stamp]];
          label = tr(inks[stamp]);
        }
      case 6:
        if (g.tiles.contains(i)) {
          icon = Icons.favorite_rounded;
          fg = rose;
          bg = blush;
          label = tr("Heart");
        }
        if (g.tiles.contains(i + 9)) {
          icon = Icons.nightlight_round;
          fg = Colors.white;
          bg = _tones[0];
          label = tr("Moon");
        }
      case 7:
        if (g.tiles[i] == 0) {
          icon = Icons.star_border;
          bg = _tones[0];
          fg = Colors.white;
          label = tr("Empty square");
        } else {
          text = g.tiles[i].toString();
          label = text;
          if (g.tiles[i] == i + 1) bg = mint;
        }
      case 9:
        if (g.tiles.contains(i) || g.flips.contains(i)) {
          icon = _symbols[g.face(i)];
          label = tr(pictures[g.face(i)]);
          bg = g.tiles.contains(i) ? mint : butter;
        } else {
          icon = Icons.local_florist;
          bg = _tones[0];
          fg = Colors.white;
        }
    }
    return Semantics(
      label: '${i + 1} $label',
      button: true,
      enabled: available,
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: hint == i
              ? const BorderSide(color: rose, width: 4)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: available ? () => play(n) : null,
          child: Center(
            child: g.id == 2 && g.path.last == i
                ? art('fox', 40)
                : g.id == 3 && g.tiles.contains(i) && g.clue(i) == 0
                ? art('shell', 38)
                : text == null
                ? Icon(icon, color: fg, size: 30)
                : Text(text, style: font(22, ink)),
          ),
        ),
      ),
    );
  }
}
