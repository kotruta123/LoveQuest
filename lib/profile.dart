import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'connect.dart';
import 'cupid.dart';
import 'progress.dart';
import 'questions.dart';
import 'store.dart';
import 'ui.dart';

class Profile extends ConsumerWidget {
  const Profile({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final d = q.data;
    final List moods = d['moods'];
    return page([
      Text('Our space', style: font(30)),
      const SizedBox(height: 16),
      panel(context, [
        Center(child: pair(200)),
        Center(
          child: Text(
            '${q.a} & ${q.b}',
            style: font(26, ink),
            textAlign: TextAlign.center,
          ),
        ),
        if (d['anniversary'] != null)
          Center(
            child: Text(
              anniversary(d['anniversary']),
              textAlign: TextAlign.center,
              style: font(16, ink),
            ),
          ),
        const SizedBox(height: 12),
        Center(
          child: FilledButton(
            onPressed: () => open(context, const Settings(edit: true)),
            child: Text(
              d['ready'] == true ? 'Edit profiles' : 'Set up profiles',
            ),
          ),
        ),
      ], color: blush),
      const SizedBox(height: 18),
      panel(context, [
        for (final item in <(IconData, String, String, Widget)>[
          (
            Icons.emoji_events_rounded,
            'Level ${q.level + 1} · ${levels[q.level]}',
            '${q.xp} XP · Achievements',
            const Progress(),
          ),
          (
            Icons.pets_rounded,
            'Visit ${d['pet']}',
            'Our virtual pet',
            const Pet(),
          ),
          (
            Icons.bookmark_outline_rounded,
            'Question library',
            'Favorites and answer history',
            const Library(),
          ),
          (
            Icons.auto_awesome_rounded,
            'Ask Cupid',
            'Offline suggestions',
            const CupidScreen(),
          ),
          (
            Icons.devices_rounded,
            'Connect online',
            'Pair two devices for daily questions',
            ConnectScreen(name: q.a),
          ),
          (
            Icons.settings_rounded,
            'Settings',
            'Appearance, data and privacy',
            const Settings(),
          ),
        ])
          ListTile(
            leading: Icon(
              item.$1,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(item.$2, style: font(17)),
            subtitle: Text(item.$3),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(context, item.$4),
          ),
      ], pad: 8),
      const SizedBox(height: 18),
      line('Shared check-ins', 'Add', () => mood(context, q)),
      const Text(
        'Anyone with this device can read these notes. Only share what you’re comfortable with.',
      ),
      const SizedBox(height: 12),
      for (final m in moods)
        Card(
          child: ListTile(
            title: Text("${m['who']} · ${m['mood']}"),
            subtitle: Text("${m['date']}\n${m['need']}"),
            trailing: IconButton(
              tooltip: 'Delete check-in',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(
                  context,
                  'Delete check-in?',
                  'This will remove the entry from this device.',
                  'Delete',
                )) {
                  moods.remove(m);
                  q.save();
                }
              },
            ),
          ),
        ),
    ], width: 680);
  }
}

String anniversary(String when) {
  final start = DateTime.parse(when);
  final now = DateTime.parse(today);
  var next = DateTime(now.year, start.month, start.day);
  if (next.isBefore(now)) next = DateTime(now.year + 1, start.month, start.day);
  final left = -daysSince(day(next));
  return "${daysSince(when)} days together · ${left == 0 ? 'Happy anniversary!' : '${left}d to our anniversary'}";
}

Future<void> mood(BuildContext context, Quest q) async {
  String who = q.a, feeling = 'Happy', need = 'A hug';
  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => AlertDialog(
        title: const Text('Shared check-in'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final name in {q.a, q.b})
                    ChoiceChip(
                      label: Text(name),
                      selected: who == name,
                      onSelected: (_) => update(() => who = name),
                    ),
                ],
              ),
              const Text('I feel…'),
              Wrap(
                spacing: 6,
                children: [
                  for (final name in [
                    'Happy',
                    'Excited',
                    'Calm',
                    'Tired',
                    'Stressed',
                    'Sad',
                    'Anxious',
                    'Overwhelmed',
                    'Grateful',
                    'Lonely',
                    'Loved',
                  ])
                    ChoiceChip(
                      label: Text(name),
                      selected: feeling == name,
                      onSelected: (_) => update(() => feeling = name),
                    ),
                ],
              ),
              const Text('I could use…'),
              Wrap(
                spacing: 6,
                children: [
                  for (final name in [
                    'A hug',
                    'Space',
                    'Encouragement',
                    'A listener',
                    'Time together',
                    'Practical help',
                    'A distraction',
                  ])
                    ChoiceChip(
                      label: Text(name),
                      selected: need == name,
                      onSelected: (_) => update(() => need = name),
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
            onPressed: () {
              q.data['moods'].insert(0, {
                'date': today,
                'who': who,
                'mood': feeling,
                'need': need,
              });
              q.save();
              Navigator.pop(ctx);
            },
            child: const Text('Share on device'),
          ),
        ],
      ),
    ),
  );
}

class Settings extends ConsumerStatefulWidget {
  final bool edit;
  const Settings({super.key, this.edit = false});
  @override
  ConsumerState<Settings> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<Settings> {
  final a = TextEditingController(), b = TextEditingController();
  String? start;
  bool adults = false;
  @override
  void initState() {
    super.initState();
    final q = ref.read(quest);
    if (q.data['ready'] == true) {
      a.text = q.a;
      b.text = q.b;
      adults = true;
    }
    start = q.data['anniversary'];
  }

  @override
  void dispose() {
    a.dispose();
    b.dispose();
    super.dispose();
  }

  Future<void> export(Quest q) async {
    final box = context.findRenderObject() as RenderBox;
    if (!await confirm(
      context,
      'Export all local data?',
      'Your copy includes both players’ answers, photos, check-ins, letters and sealed capsules in readable form. Only share with both players’ permission.',
      'Export',
    )) {
      return;
    }
    if (!mounted) return;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(jsonEncode(q.data)),
              mimeType: 'application/json',
            ),
          ],
          fileNameOverrides: ['HugShuffle-$today.json'],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      note('Sharing is unavailable on this device.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    return Scaffold(
      appBar: AppBar(title: Text(widget.edit ? 'Our profiles' : 'Settings')),
      body: SafeArea(
        child: page(
          widget.edit
              ? [
                  Center(child: pair(210)),
                  const SizedBox(height: 16),
                  Text('One device, two players', style: font(26)),
                  const SizedBox(height: 8),
                  const Text(
                    'Take turns answering, then reveal your picks together. Your scrapbook and history are shared on this device.',
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: a,
                    maxLength: 20,
                    decoration: const InputDecoration(
                      labelText: 'Your nickname',
                    ),
                  ),
                  TextField(
                    controller: b,
                    maxLength: 20,
                    decoration: const InputDecoration(
                      labelText: 'Partner’s nickname',
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month),
                    title: Text(start ?? 'Add anniversary (optional)'),
                    trailing: start == null
                        ? null
                        : IconButton(
                            tooltip: 'Remove date',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() => start = null),
                          ),
                    onTap: () async {
                      final choice = await showDatePicker(
                        context: context,
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                        initialDate:
                            DateTime.tryParse(start ?? '') ?? DateTime.now(),
                      );
                      if (choice != null && mounted) {
                        setState(() => start = day(choice));
                      }
                    },
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('We are both 18 or older.'),
                    value: adults,
                    onChanged: (v) => setState(() => adults = v == true),
                  ),
                  FilledButton(
                    onPressed: adults
                        ? () {
                            if (a.text.trim().isEmpty ||
                                b.text.trim().isEmpty ||
                                a.text.trim() == b.text.trim()) {
                              note('Choose two distinct nicknames.');
                              return;
                            }
                            q.data.addAll({
                              'a': a.text.trim(),
                              'b': b.text.trim(),
                              'anniversary': start,
                              'ready': true,
                            });
                            q.save();
                            Navigator.pop(context);
                          }
                        : null,
                    child: const Text('Save profiles'),
                  ),
                ]
              : [
                  panel(context, [
                    ListTile(
                      title: const Text('Edit profiles'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => open(context, const Settings(edit: true)),
                    ),
                    SwitchListTile(
                      value: q.data['dark'] == true,
                      title: const Text('Dark mode'),
                      onChanged: (v) {
                        q.data['dark'] = v;
                        q.save();
                      },
                    ),
                    ListTile(
                      title: const Text('Connect online'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => open(context, ConnectScreen(name: q.a)),
                    ),
                    ListTile(
                      title: const Text('Export local data'),
                      trailing: const Icon(Icons.ios_share),
                      onTap: () => export(q),
                    ),
                    ListTile(
                      title: Text(
                        'Erase local data',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      trailing: const Icon(Icons.delete_outline),
                      onTap: () async {
                        if (!await confirm(
                          context,
                          'Erase this device?',
                          'Both profiles, progress, memories and answers will be lost. This does not delete your online account.',
                          'Erase',
                        )) {
                          return;
                        }
                        try {
                          await ConnectScreen.signOut();
                        } catch (_) {
                          note('Sign out of online play before erasing.');
                          return;
                        }
                        q.data = Quest.fresh();
                        q.save();
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  ], pad: 8),
                  const SizedBox(height: 24),
                  Text('Privacy on a shared device', style: font(21)),
                  const SizedBox(height: 8),
                  const Text(
                    'HugShuffle is designed for adults. Guest mode saves data locally without additional encryption. Anyone who can access this browser or device can see it. Clearing site or app data may erase everything. Online pairing is optional and separate. It only shares your online profile and daily answers with a confirmed partner after the reveal. No advertising or analytics SDKs are enabled.',
                  ),
                  TextButton(
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: 'HugShuffle',
                      applicationVersion: '0.1.0',
                    ),
                    child: const Text('Open source licenses'),
                  ),
                ],
          width: 560,
        ),
      ),
    );
  }
}
