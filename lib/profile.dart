import 'love_notes.dart';
import 'help_center.dart';
import 'languages.dart';
import 'privacy.dart';
import 'alerts.dart';
import 'together.dart';
import 'billing.dart';
import 'share_result.dart';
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
      Text(context.tr('Our space'), style: font(30)),
      const SizedBox(height: 16),
      panel(context, [
        if (d['portraita'] == null && d['portraitb'] == null)
          Center(child: pair(200))
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  portrait(q, 'a', radius: 43),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(Icons.favorite_rounded, color: rose),
                  ),
                  portrait(q, 'b', radius: 43),
                ],
              ),
            ),
          ),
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
        if (d['anniversary'] != null)
          Center(
            child: TextButton.icon(
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: () => open(
                context,
                ResultCard(
                  title: 'Our journey',
                  detail: '${daysSince(d['anniversary'])} days together',
                ),
              ),
              label: Text('Preview anniversary card'),
            ),
          ),
        const SizedBox(height: 12),
        Center(
          child: FilledButton(
            onPressed: () => open(context, const Settings(edit: true)),
            child: Text(
              d['ready'] == true
                  ? context.tr('Edit profiles')
                  : context.tr('Set up profiles'),
            ),
          ),
        ),
      ], color: blush),
      const SizedBox(height: 18),
      panel(context, [
        for (final item in <(IconData, String, String, Widget)>[
          (
            Icons.devices_rounded,
            'Play apart',
            'Chat codes, remote games and postcards',
            ConnectScreen(name: q.a),
          ),
          (
            Icons.mark_email_unread_outlined,
            'Love notes',
            'Fold a card or send a reply',
            const LoveNotes(),
          ),
          (
            Icons.tune_rounded,
            'Our preferences',
            'Interests, avatars and questions',
            const Preferences(),
          ),
          (
            Icons.local_activity_rounded,
            'Together club',
            'Missions, game history and rewards',
            const Together(),
          ),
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
            Icons.lock_outline,
            'Private journal',
            'Personal, passphrase-protected reflections',
            const JournalScreen(),
          ),
          (
            Icons.notifications_outlined,
            'Reminders & widgets',
            'Calendar and alert preferences',
            const AlertsScreen(),
          ),
          (
            Icons.workspace_premium_outlined,
            'HugShuffle Plus',
            'Plans and game packs',
            const BillingScreen(),
          ),
          (
            Icons.help_outline_rounded,
            'Privacy & help',
            'Storage, safety and support',
            const HelpCenter(),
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
            title: Text(context.tr(item.$2), style: font(17)),
            subtitle: Text(context.tr(item.$3)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(context, item.$4),
          ),
      ], pad: 8),
      const SizedBox(height: 18),
      line(
        context.tr('Shared check-ins'),
        context.tr('Add'),
        () => mood(context, q),
      ),
      Text(
        context.tr(
          'Anyone with this device can read these notes. Only share what you’re comfortable with.',
        ),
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
        title: Text(context.tr('Shared check-in')),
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
              Text(context.tr('I feel…')),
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
                      label: Text(context.tr(name)),
                      selected: feeling == name,
                      onSelected: (_) => update(() => feeling = name),
                    ),
                ],
              ),
              Text(context.tr('I could use…')),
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
                      label: Text(context.tr(name)),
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
            child: Text(context.tr('Cancel')),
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
            child: Text(context.tr('Share on device')),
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
      appBar: AppBar(
        title: Text(
          widget.edit ? context.tr('Our profiles') : context.tr('Settings'),
        ),
      ),
      body: SafeArea(
        child: page(
          widget.edit
              ? [
                  Center(child: pair(210)),
                  const SizedBox(height: 16),
                  Text(context.tr('One device, two players'), style: font(26)),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'Take turns answering, then reveal your picks together. Your scrapbook and history are shared on this device.',
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: a,
                    maxLength: 20,
                    decoration: InputDecoration(
                      labelText: context.tr('Your nickname'),
                    ),
                  ),
                  TextField(
                    controller: b,
                    maxLength: 20,
                    decoration: InputDecoration(
                      labelText: context.tr('Partner’s nickname'),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month),
                    title: Text(
                      start ?? context.tr('Add anniversary (optional)'),
                    ),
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
                    title: Text(context.tr('We are both 18 or older.')),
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
                    child: Text(context.tr('Save profiles')),
                  ),
                ]
              : [
                  panel(context, [
                    ListTile(
                      title: Text(context.tr('Language')),
                      leading: const Icon(Icons.language),
                      trailing: Text(q.language.toUpperCase()),
                      onTap: () => open(context, const LanguageScreen()),
                    ),
                    ListTile(
                      title: Text(context.tr('Security & backup')),
                      leading: const Icon(Icons.lock_outline),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => open(context, const SafetyScreen()),
                    ),
                    ListTile(
                      title: Text(context.tr('Reminders & widgets')),
                      leading: const Icon(Icons.notifications_outlined),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => open(context, const AlertsScreen()),
                    ),
                    ListTile(
                      title: Text(context.tr('Edit profiles')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => open(context, const Settings(edit: true)),
                    ),
                    SwitchListTile(
                      value: q.data['dark'] == true,
                      title: Text(context.tr('Dark mode')),
                      onChanged: (v) {
                        q.data['dark'] = v;
                        q.save();
                      },
                    ),
                    SwitchListTile(
                      title: Text(context.tr('Reduce motion')),
                      subtitle: Text(
                        context.tr(
                          'Uses less animation in games, notes and activities.',
                        ),
                      ),
                      value: q.data['reduceMotion'] == true,
                      onChanged: (v) {
                        q.data['reduceMotion'] = v;
                        q.save();
                      },
                    ),
                    ListTile(
                      title: Text(context.tr('Privacy & help')),
                      leading: const Icon(Icons.help_outline_rounded),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => open(context, const HelpCenter()),
                    ),
                    ListTile(
                      title: Text(context.tr('Play apart')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => open(context, ConnectScreen(name: q.a)),
                    ),
                    ListTile(
                      title: Text(context.tr('Export local data')),
                      trailing: const Icon(Icons.ios_share),
                      onTap: () => export(q),
                    ),
                    ListTile(
                      title: Text(
                        context.tr('Erase local data'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      trailing: const Icon(Icons.delete_outline),
                      onTap: () async {
                        if (!await confirm(
                          context,
                          'Erase this device?',
                          'Both profiles, journals, app lock, progress, memories, recordings and answers will be lost. This does not delete your online account.',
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
                        if (q.box != null) {
                          await q.box!.clear();
                        }
                        q.data = Quest.fresh();
                        q.save();
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  ], pad: 8),
                  const SizedBox(height: 24),
                  Text(
                    context.tr('Privacy on a shared device'),
                    style: font(21),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'HugShuffle is designed for adults. Guest mode saves data locally without additional encryption. Anyone who can access this browser or device can see it. Clearing site or app data may erase everything. Online pairing is optional and separate. It only shares online information you submit. A paired partner sees shared activities, messages and photos. Daily answers are hidden until both submit. Your password-protected journals stay separate. No advertising SDKs are enabled.',
                  ),
                  TextButton(
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: 'HugShuffle',
                      applicationVersion: '0.3.0',
                    ),
                    child: Text(context.tr('Open source licenses')),
                  ),
                ],
          width: 560,
        ),
      ),
    );
  }
}
