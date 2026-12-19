import 'dart:math';

const duoTitles = [
  'Star lights',
  'Berry basket',
  'Fox trail',
  'Shell hunt',
  'Story dice',
  'Pixel duet',
  'Hearts and moons',
  'Sliding stars',
  'Color code',
  'Petal pairs',
];
const duoRules = [
  'Take turns tapping a star. It switches that star and its neighbors above, below, left and right. Light up all nine together.',
  'Take one, two or three berries. Whoever takes the last berry wins.',
  'Move the fox to an empty square next to it, without going diagonally. The last player who can move wins.',
  'Find three shells together. Each number tells you how many steps away the nearest shell is. Count across and down.',
  'Choose a picture and add a funny sentence to the story. Say it aloud or use your own chat. After six pictures, invent an ending together.',
  'Choose a symbol and fill one empty square per turn. Make a picture together. When all 16 squares are full, give it a name.',
  'Take turns placing a heart or a moon. Make a line of three across, down or diagonally to win.',
  'Slide a tile next to the gap. Put the numbers in order together, with the gap at the bottom right.',
  'Find the four hidden symbols together. Pick a symbol for each slot. A correct guess stays in place.',
  'Find the matching pairs together. Two different pictures turn over when you pick the next card.',
];
const pictures = [
  'Moon',
  'Cat',
  'Pizza',
  'Umbrella',
  'Train',
  'Cake',
  'Rocket',
  'Key',
  'Cloud',
  'Guitar',
  'Boat',
  'Flower',
  'Castle',
  'Robot',
];
const inks = ['Heart', 'Star', 'Leaf', 'Drop'];
const reactions = ['Love it', 'That made me laugh', 'Nice move', 'High five'];
const hostedOrigin = String.fromEnvironment(
  'DUO_ORIGIN',
  defaultValue: 'https://hugshuffle-play.honeyloach1024.chatgpt.site',
);
String roomSecret() {
  final secure = Random.secure();
  return List.generate(
    16,
    (_) => secure.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

String? parseInvite(String raw) {
  final code = raw.trim().toLowerCase();
  return RegExp(r'^[a-f0-9]{32}$').hasMatch(code) ? code : null;
}

int distance(int x, int y, int n) =>
    (x % n - y % n).abs() + ((x ~/ n) - (y ~/ n)).abs();
int cross(int index) {
  int bits = 0;
  for (var i = 0; i < 9; i++) {
    if (distance(i, index, 3) <= 1) bits |= 1 << i;
  }
  return bits;
}

class DuoGame {
  final int id, seed;
  int count = 0, turn = 0, last = -1, board = 511;
  bool done = false, draw = false, hit = false;
  final List<int> flips = [];
  int face(int n) =>
      (((n + seed % 16) * [3, 5, 7, 11][(seed >> 4) % 4]) % 16) >> 1;
  bool get square3 => id == 0 || id == 6 || id == 7;
  int get solution => (seed >> (2 * tiles.length)) & 3;
  final List<int> tiles = [], path = [];
  late int berries;
  DuoGame(this.id, this.seed) {
    if (id == 7) {
      tiles.addAll(
        seed.isOdd ? [1, 2, 3, 5, 0, 6, 4, 7, 8] : [1, 2, 3, 4, 0, 8, 7, 6, 5],
      );
    }
    berries = 13 + seed % 5;
    path.add(seed % 16);
    for (var i = 0; i < 9; i++) {
      if ((seed + 1) & (1 << i) != 0) board ^= cross(i);
    }
    if (board == 511) board ^= cross(4);
  }
  factory DuoGame.fromMap(Map m) {
    final g = DuoGame(m['game'], m['seed']);
    g.count = m['count'];
    g.turn = m['turn'];
    g.last = m['last'];
    g.done = m['done'];
    g.berries = m['berries'];
    g.board = m['board'];
    g.path
      ..clear()
      ..addAll(List<int>.from(m['path']));
    g.tiles
      ..clear()
      ..addAll(List<int>.from(m['tiles']));
    g.flips.addAll(List<int>.from(m['flips'] ?? []));
    g.draw = m['draw'] == true;
    g.hit = m['hit'] == true;
    return g;
  }
  List<int> get shells => [
    for (var k in [0, 5, 11])
      (seed % 16 + k * (1 + 2 * ((seed >> 4) % 8))) % 16,
  ];
  int clue(int n) => shells.map((i) => distance(i, n, 4)).reduce(min);
  int picture(int n) => (seed + 5 * count + n * 3) % 14;
  int? inkAt(int n) {
    for (final i in tiles) {
      if (i % 16 == n) return i ~/ 16;
    }
    return null;
  }

  bool get competitive => id == 1 || id == 2 || id == 6;
  int get hint {
    for (var mask = 1; mask < 512; mask++) {
      int b = board;
      for (var i = 0; i < 9; i++) {
        if (mask & (1 << i) != 0) b ^= cross(i);
      }
      if (b == 511) return (mask & -mask).bitLength - 1;
    }
    return -1;
  }

  bool can(int i) =>
      !done &&
      i >= 0 &&
      switch (id) {
        0 => i < 9,
        1 => i > 0 && i <= 3 && i <= berries,
        2 => i < 16 && !path.contains(i) && distance(i, path.last, 4) == 1,
        3 => i < 16 && !tiles.contains(i),
        4 => i < 3,
        5 => i < 64 && inkAt(i % 16) == null,
        6 => i < 9 && !tiles.any((v) => v % 9 == i),
        7 => i < 9 && distance(i, tiles.indexOf(0), 3) == 1,
        8 => i < 4,
        9 =>
          i < 16 &&
              !tiles.contains(i) &&
              (flips.length == 2 || !flips.contains(i)),
        _ => false,
      };
  void play(int i) {
    if (!can(i)) throw ArgumentError.value(i);
    switch (id) {
      case 0:
        board ^= cross(i);
        done = board == 511;
      case 1:
        berries -= i;
        done = berries == 0;
      case 2:
        path.add(i);
        done = !List.generate(16, (x) => x).any(can);
      case 3:
        tiles.add(i);
        done = shells.every(tiles.contains);
      case 4:
        tiles.add(picture(i));
        done = tiles.length == 6;
      case 5:
        tiles.add(i);
        done = tiles.length == 16;
      case 6:
        tiles.add(i + 9 * turn);
        final win = ['012', '345', '678', '036', '147', '258', '048', '246']
            .any(
              (line) => line
                  .split('')
                  .every((v) => tiles.contains(int.parse(v) + 9 * turn)),
            );
        draw = !win && tiles.length == 9;
        done = win || draw;
      case 7:
        tiles[tiles.indexOf(0)] = tiles[i];
        tiles[i] = 0;
        done = tiles.join() == '123456780';
      case 8:
        hit = i == solution;
        if (hit) tiles.add(i);
        done = tiles.length == 4;
      case 9:
        if (flips.length == 2) flips.clear();
        flips.add(i);
        if (flips.length == 2 && face(flips.first) == face(i)) {
          tiles.addAll(flips);
          flips.clear();
        }
        done = tiles.length == 16;
    }
    count++;
    turn = 1 - turn;
    last = i;
  }
}
