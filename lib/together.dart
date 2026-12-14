import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as im;

import 'catalog.dart';
import 'game_decks.dart';
import 'languages.dart';
import 'share_result.dart';
import 'store.dart';
import 'ui.dart';

String weekOf(DateTime now) =>
    day(DateTime(now.year, now.month, now.day - now.weekday + 1));
int activeCount(Quest q, String period) => (q.data['active'] as List)
    .cast<String>()
    .toSet()
    .where((s) => s.compareTo(period) >= 0 && s.compareTo(today) <= 0)
    .length;
int price(int index) => index < 3 ? 0 : (index - 2) * 10;
int balance(Quest q) =>
    q.xp ~/ 5 +
    (q.data['gifts'] as List? ?? []).length * 3 -
    (q.data['owned'] as List? ?? []).cast<int>().toSet().fold<int>(
      0,
      (sum, i) => sum + price(i),
    );
const _skins = ['Rose', 'Lavender', 'Mint', 'Apricot', 'Ocean', 'Berry'];
const _events = [
  (
    'Fresh starts',
    'Make a time capsule with three things you hope to try this year.',
  ),
  (
    'A valentine for two',
    'Exchange handmade valentines and tell each other which detail you noticed first.',
  ),
  (
    'Soundtrack swap',
    'Choose three songs each for a spring playlist and share the stories behind them.',
  ),
  (
    'Rainy day studio',
    'Draw a postcard from an imaginary island and swap it with your partner.',
  ),
  (
    'Small discoveries',
    'Find a new place to sit, in person or on a video tour. Give it a secret name.',
  ),
  (
    'Golden hour',
    'Photograph the evening light and trade one thing you liked about the day.',
  ),
  (
    'A summer adventure',
    'Build a two-stop walking tour with a shared treat along the way.',
  ),
  (
    'Picnic club',
    'Pack three little bites for a picnic. An indoor picnic counts too.',
  ),
  (
    'Back to class',
    'Teach each other a skill in ten minutes. Make a playful certificate.',
  ),
  (
    'Mystery night',
    'Build a three-clue Halloween treasure hunt using objects already at home.',
  ),
  (
    'A week of thanks',
    'Give each other a specific thank-you every day for a week.',
  ),
  (
    'Winter wishes',
    'Make a paper decoration and tuck a wish for next year inside.',
  ),
];
const _avatars = [
  '🐰',
  '🐻',
  '🦊',
  '🐼',
  '🐨',
  '🐱',
  '🐶',
  '🦉',
  '🐸',
  '🐣',
  '🐙',
  '🐧',
];

Widget portrait(Quest q, String side, {double radius = 28}) {
  final profile = q.data['portrait$side'];
  return CircleAvatar(
    radius: radius,
    backgroundColor: side == 'a' ? peach : lilac,
    backgroundImage: profile is String
        ? MemoryImage(base64Decode(profile))
        : null,
    child: profile is String
        ? null
        : Text(
            _avatars[profile is int ? profile : (side == 'a' ? 0 : 1)],
            style: TextStyle(fontSize: radius * .95),
          ),
  );
}

class TogetherBanner extends StatelessWidget {
  const TogetherBanner({super.key, required this.q});
  final Quest q;
  @override
  Widget build(BuildContext context) {
    final n = activeCount(q, weekOf(DateTime.now()));
    return Material(
      color: const Color(0xffffecf1),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(context, const Together()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              art('pet', 60),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('This week together', style: font(18, ink)),
                    const SizedBox(height: 5),
                    Text(
                      '${min(n, 3)} of 3 days  ·  ${balance(q)} coins',
                      style: font(14, ink, FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: min(n, 3) / 3,
                      backgroundColor: Colors.white,
                      color: rose,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              const Icon(Icons.chevron_right_rounded, color: ink),
            ],
          ),
        ),
      ),
    );
  }
}

class Together extends ConsumerWidget {
  const Together({super.key});
  Future<void> custom(BuildContext context, Quest q) async {
    String text = '';
    int minutes = 15;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: const Text('Make a mission'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  onChanged: (v) => update(() => text = v.trim()),
                  maxLines: 3,
                  maxLength: 170,
                  decoration: const InputDecoration(
                    labelText: 'What would be fun for both of you?',
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final length in [5, 15, 30, 60])
                      ChoiceChip(
                        label: Text('$length min'),
                        selected: length == minutes,
                        onSelected: (_) => update(() => minutes = length),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: text.isEmpty ? null : () => Navigator.pop(ctx, true),
              child: const Text('Add mission'),
            ),
          ],
        ),
      ),
    );
    if (result == true) {
      (q.data['custom'] ??= []).add(<String, dynamic>{
        'text': text,
        'minutes': minutes,
        'done': false,
      });
      q.save();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final now = DateTime.now();
    final month = today.substring(0, 7);
    final week = weekOf(now);
    final event = _events[now.month - 1];
    final days = activeCount(q, week);
    final monthly = activeCount(q, '$month-01');
    final List tasks = q.data['custom'] ?? [];
    final List gifts = q.data['gifts'] ?? [];
    final List games = q.data['gameHistory'] ?? [];
    final List owned = q.data['owned'] ?? [];
    final chosen = q.data['accent'] ?? 0;
    Widget goal(String title, int current, int limit, String key, int points) {
      final done = q.earned.containsKey(key);
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: font(17)),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: min(current, limit) / limit,
              borderRadius: BorderRadius.circular(4),
              minHeight: 7,
            ),
            const SizedBox(height: 6),
            Text('${min(current, limit)} / $limit days  ·  +$points XP'),
            if (current >= limit)
              TextButton.icon(
                onPressed: done ? null : () => q.award(key, points),
                icon: Icon(done ? Icons.check : Icons.redeem),
                label: Text(done ? 'Claimed' : 'Collect reward'),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Together club')),
      body: SafeArea(
        child: page([
          panel(context, [
            Row(
              children: [
                Expanded(child: Text('Your daily gift', style: font(22, ink))),
                Text('${balance(q)} coins', style: font(16, ink)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Earn one coin per 5 XP and three more for opening today’s gift.',
              style: font(15, ink, FontWeight.w600),
            ),
            const SizedBox(height: 14),
            if (gifts.contains(today))
              Text('You collected today’s gift.', style: font(16, ink))
            else
              FilledButton.icon(
                onPressed: () {
                  if (!gifts.contains(today)) {
                    gifts.add(today);
                    q.data['gifts'] = gifts;
                    q.save();
                    note('3 coins added');
                  }
                },
                icon: const Icon(Icons.redeem),
                label: const Text('Open gift  +3'),
              ),
          ], color: butter),
          const SizedBox(height: 16),
          panel(context, [
            Text('Shared milestones', style: font(22)),
            const Text(
              'Complete an XP activity on different days. They don’t have to be consecutive.',
            ),
            goal('This week', days, 3, 'week:$week', 100),
            goal('This month', monthly, 12, 'month:$month', 200),
            TextButton.icon(
              onPressed: () => open(
                context,
                ResultCard(
                  title: 'Our week together',
                  detail:
                      '$days active days and ${games.where((g) => g["date"].compareTo(week) >= 0).length} games played.',
                ),
              ),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Preview weekly recap'),
            ),
          ]),
          const SizedBox(height: 16),
          panel(context, [
            Text(event.$1, style: font(21, ink)),
            const SizedBox(height: 8),
            Text(event.$2, style: font(16, ink, FontWeight.w600)),
            const SizedBox(height: 14),
            if (q.earned.containsKey('event:$month'))
              Text('Monthly activity complete', style: font(16, ink))
            else
              FilledButton(
                onPressed: () => q.award('event:$month', 50),
                child: const Text('We did it  +50 XP'),
              ),
          ], color: lilac),
          const SizedBox(height: 18),
          line('Our missions', 'Add', () => custom(context, q)),
          if (tasks.isEmpty)
            const Text(
              'Pick a small adventure of your own. You can change your mind at any time.',
            ),
          for (final item in tasks)
            Card(
              child: ListTile(
                leading: Checkbox(
                  value: item['done'],
                  onChanged: (v) {
                    item['done'] = v;
                    if (v == true) {
                      q.award('custom:$today', 30);
                    } else {
                      q.save();
                    }
                  },
                ),
                title: Text(item['text']),
                subtitle: Text(
                  "${item['minutes']} min · first mission each day earns 30 XP",
                ),
                trailing: IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    tasks.remove(item);
                    q.save();
                  },
                ),
              ),
            ),
          const SizedBox(height: 20),
          Text('Theme shop', style: font(22)),
          const Text('Use earned coins to change your accent color.'),
          for (int i = 0; i < themeAccents.length; i++)
            Builder(
              builder: (ctx) {
                final unlocked = price(i) == 0 || owned.contains(i);
                return ListTile(
                  leading: CircleAvatar(backgroundColor: themeAccents[i]),
                  title: Text(_skins[i]),
                  trailing: chosen == i
                      ? const Icon(Icons.check_circle)
                      : Text(unlocked ? 'Use' : '${price(i)} coins'),
                  onTap: () async {
                    if (!unlocked) {
                      if (balance(q) < price(i)) {
                        note('Earn ${price(i) - balance(q)} more coins.');
                        return;
                      }
                      if (!await confirm(
                        ctx,
                        'Unlock ${_skins[i]}?',
                        'Spend ${price(i)} earned coins to keep this theme on this device.',
                        'Unlock',
                      )) {
                        return;
                      }
                      if (!owned.contains(i) && balance(q) >= price(i)) {
                        owned.add(i);
                        q.data['owned'] = owned;
                      }
                    }
                    q.data['accent'] = i;
                    q.save();
                  },
                );
              },
            ),
          const SizedBox(height: 18),
          Text('Game history', style: font(22)),
          if (games.isEmpty)
            const Text('Games you finish together appear here.'),
          for (final item in games.take(40))
            ListTile(
              leading: const Icon(Icons.sports_esports),
              title: Text(context.tr(gameTitles[item['game']])),
              subtitle: Text(
                MaterialLocalizations.of(
                  context,
                ).formatMediumDate(DateTime.parse(item['date'])),
              ),
            ),
        ], width: 640),
      ),
    );
  }
}

class Preferences extends ConsumerStatefulWidget {
  const Preferences({super.key});
  @override
  ConsumerState<Preferences> createState() => _Prefs();
}

class _Prefs extends ConsumerState<Preferences> {
  Future<void> photo(Quest q, String side) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 500,
        maxHeight: 500,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 6000000) throw const FormatException();
      final decoded = im.decodeImage(await file.readAsBytes());
      if (decoded == null) throw const FormatException();
      final thumb = im.copyResizeCropSquare(
        im.bakeOrientation(decoded),
        size: 200,
      );
      final clean = im.Image.fromBytes(
        width: 200,
        height: 200,
        bytes: thumb.getBytes(order: im.ChannelOrder.rgb).buffer,
        numChannels: 3,
      );
      if (!mounted) return;
      q.data['portrait$side'] = base64Encode(im.encodeJpg(clean, quality: 82));
      q.save();
    } catch (_) {
      note('Couldn’t read that photo. Try a smaller JPEG or PNG.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final d = q.data;
    final cats = questions.map((e) => e.category).toSet().toList()..sort();
    Widget options(
      String key,
      String title,
      List<String> choices, {
      bool many = false,
    }) {
      final List selected = many ? (d[key] ?? []) : [d[key]];
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: font(18)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              children: [
                for (final item in choices)
                  FilterChip(
                    label: Text(context.tr(item)),
                    selected: selected.contains(item),
                    onSelected: (on) {
                      if (many) {
                        if (on &&
                            key == 'excluded' &&
                            selected.length >= choices.length - 1) {
                          note('Leave one category available.');
                          return;
                        }
                        if (on) {
                          selected.add(item);
                          if (key == 'topics') {
                            d['excluded']?.remove(item);
                          }
                          if (key == 'excluded') {
                            d['topics']?.remove(item);
                          }
                        } else {
                          selected.remove(item);
                        }
                        d[key] = selected;
                      } else {
                        d[key] = on ? item : null;
                      }
                      q.save();
                    },
                  ),
              ],
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Our preferences')),
      body: SafeArea(
        child: page([
          const Text(
            'Optional choices for this device. Changes save as you go.',
          ),
          for (final side in ['a', 'b'])
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: panel(context, [
                Row(
                  children: [
                    portrait(q, side),
                    const SizedBox(width: 12),
                    Expanded(child: Text(d[side], style: font(21))),
                    IconButton(
                      tooltip: 'Choose photo',
                      icon: const Icon(Icons.add_a_photo_outlined),
                      onPressed: () => photo(q, side),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  children: [
                    for (int i = 0; i < _avatars.length; i++)
                      IconButton(
                        tooltip: 'Avatar ${i + 1}',
                        icon: Text(_avatars[i], style: font(22)),
                        onPressed: () {
                          d['portrait$side'] = i;
                          q.save();
                        },
                      ),
                  ],
                ),
                TextFormField(
                  initialValue: d['pronouns$side'] ?? '',
                  maxLength: 30,
                  decoration: const InputDecoration(
                    labelText: 'Pronouns (optional)',
                  ),
                  onChanged: (v) {
                    d['pronouns$side'] = v;
                    q.save();
                  },
                ),
              ]),
            ),
          options('relationship', 'Our relationship', [
            'Dating',
            'Engaged',
            'Married',
            'Living together',
            'Long distance',
            'Newly dating',
            'Long term',
          ]),
          options('interests', 'Things we like', [
            'Cooking',
            'Travel',
            'Music',
            'Adventure',
            'Creativity',
            'Sports',
            'Movies',
            'Books',
            'Nature',
            'Games',
          ], many: true),
          options('communication', 'How we connect', [
            'Words',
            'Small favors',
            'Time together',
            'Affection',
            'Surprises',
          ]),
          const SizedBox(height: 22),
          Text('Daily questions', style: font(24)),
          const Text(
            'Applies to the local home card. Online questions and games have separate decks. Skip any prompt you prefer not to answer.',
          ),
          options('topics', 'Rotate through these topics', cats, many: true),
          options('excluded', 'Keep these off the home card', cats, many: true),
        ], width: 650),
      ),
    );
  }
}
