import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'connect.dart';
import 'duo_state.dart';
import 'languages.dart';
import 'ui.dart';
import 'store.dart';

const stickerLabels = [
  'Heart hug',
  'Laughing',
  'Happy dance',
  'Good night',
  'Hello',
  'Need a hug',
  'Celebrating',
  'I’m sorry',
  'Kiss',
  'Tea together',
  'Adventure',
  'Thank you',
];
const chill = Color(0xff7045a4);
const fade = SizedBox(height: 14);
Widget sticker(int id, double size) => art('hug$id', size);

class Reflection extends StatefulWidget {
  const Reflection({super.key});
  @override
  State<Reflection> createState() => _ReflectionState();
}

class _ReflectionState extends State<Reflection> with WidgetsBindingObserver {
  static const prompts = [
    [
      'What happened?',
      'A mistake',
      'Being compared',
      'Feeling left out',
      'Being criticized',
    ],
    [
      'What did you notice?',
      'Heat in my face',
      'Tension',
      'Wanting to hide',
      'Going quiet',
    ],
    [
      'What do you need?',
      'Reassurance',
      'Space',
      'Someone to listen',
      'A chance to make things right',
    ],
    [
      'What would you say to a friend?',
      'One moment does not define me.',
      'I can take a break.',
      'I can ask for help.',
    ],
  ];
  final selections = <int, String>{};
  final notes = List.generate(4, (_) => TextEditingController());
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in notes) {
      c.dispose();
    }
    super.dispose();
  }

  void clear() {
    for (final c in notes) {
      c.clear();
    }
    setState(selections.clear);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Shame map'))),
      body: SafeArea(
        child: page([
          panel(context, [
            Row(
              children: [
                sticker(9, 79),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(tr('Take a slow breath'), style: font(23, ink)),
                ),
              ],
            ),
            fade,
            Text(
              tr(
                'Choose any steps that feel useful. You can stop at any time.',
              ),
              style: font(16, ink, FontWeight.w700),
            ),
            fade,
            Text(
              tr(
                'Only you can see this reflection while the screen is open. Leaving clears it. Nothing is sent or saved.',
              ),
              style: font(15, ink, FontWeight.w600),
            ),
            Text(
              tr('This is a reflection exercise, not therapy.'),
              style: font(14, ink, FontWeight.w700),
            ),
          ], color: lilac),
          for (int i = 0; i < 4; i++) ...[
            fade,
            panel(context, [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: i.isEven ? blush : lilac,
                    foregroundColor: ink,
                    child: Text('${i + 1}'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(tr(prompts[i][0]), style: font(19))),
                ],
              ),
              fade,
              Wrap(
                spacing: 6,
                runSpacing: 5,
                children: [
                  for (final word in prompts[i].skip(1))
                    ChoiceChip(
                      label: Text(tr(word), style: font(15)),
                      selected: selections[i] == word,
                      onSelected: (v) => setState(() {
                        if (v) {
                          selections[i] = word;
                        } else {
                          selections.remove(i);
                        }
                      }),
                    ),
                ],
              ),
              fade,
              TextField(
                controller: notes[i],
                enableSuggestions: false,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                maxLength: 200,
                maxLines: 2,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: tr('Your words are optional'),
                  counterText: '',
                ),
              ),
            ], pad: 16),
          ],
          if (selections.isNotEmpty ||
              notes.any((n) => n.text.trim().isNotEmpty)) ...[
            fade,
            panel(context, [
              Text(tr('My reflection'), style: font(22, ink)),
              for (int i = 0; i < 4; i++)
                if (selections.containsKey(i) ||
                    notes[i].text.trim().isNotEmpty) ...[
                  fade,
                  Text(tr(prompts[i][0]), style: font(15, chill)),
                  Text(
                    [
                      if (selections[i] != null) tr(selections[i]!),
                      notes[i].text.trim(),
                    ].join(' ').trim(),
                    style: font(17, ink, FontWeight.w700),
                  ),
                ],
            ], color: blush),
          ],
          fade,
          FilledButton(
            onPressed: () {
              clear();
              Navigator.pop(context);
            },
            child: Text(tr('Clear and leave')),
          ),
          TextButton(onPressed: clear, child: Text(tr('Start over'))),
        ], width: 625),
      ),
    );
  }
}

class SiteAccount extends ConsumerStatefulWidget {
  const SiteAccount({super.key});
  @override
  ConsumerState<SiteAccount> createState() => _SiteAccountState();
}

class _SiteAccountState extends ConsumerState<SiteAccount> {
  bool signed = false, busy = false, error = false;
  int avatar = 0;
  Map? profile;
  @override
  void initState() {
    super.initState();
    if (kIsWeb) call('load');
  }

  Future<void> call(String op) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = false;
    });
    try {
      final url = Uri.base.resolve('/api/account');
      final res =
          await (op == 'load'
                  ? http.get(url)
                  : http.post(
                      url,
                      headers: {'Content-Type': 'application/json'},
                      body: jsonEncode({
                        'op': op,
                        'avatar': avatar,
                        'locale': ref.read(quest).language,
                      }),
                    ))
              .timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (res.statusCode != 200) throw const FormatException();
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
      if (op == 'load') {
        signed = data['signedIn'] == true;
        profile = data['profile'];
        avatar = profile?['avatar'] ?? 0;
      } else {
        busy = false;
        if (op == 'save') note(context.tr('Profile saved'));
        await call('load');
      }
    } catch (_) {
      error = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> auth([bool exit = false]) async {
    final target = kIsWeb ? Uri.base.origin : hostedOrigin;
    final url = Uri.parse(
      '$target/${exit ? "signout" : "signin"}-with-chatgpt?return_to=%2F',
    );
    try {
      if (!await launchUrl(
        url,
        webOnlyWindowName: '_top',
        mode: LaunchMode.externalApplication,
      )) {
        throw Exception();
      }
    } catch (_) {
      if (mounted) setState(() => error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final q = ref.watch(quest);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Account')),
        actions: const [LanguageButton()],
      ),
      body: SafeArea(
        child: page([
          Center(child: sticker(signed ? avatar : 4, 120)),
          fade,
          if (const String.fromEnvironment('SUPABASE_URL') != '') ...[
            panel(context, [
              Text(tr('Email and password'), style: font(22, ink)),
              fade,
              Text(
                tr(
                  'For partner accounts, use email and password. Your website profile is separate.',
                ),
                style: font(16, ink, FontWeight.w600),
              ),
              fade,
              FilledButton.icon(
                onPressed: () =>
                    open(context, ConnectScreen(name: q.a, authFirst: true)),
                icon: const Icon(Icons.mail_outline),
                label: Text(tr('Sign in')),
              ),
              TextButton(
                onPressed: () => open(
                  context,
                  ConnectScreen(name: q.a, authFirst: true, register: true),
                ),
                child: Text(tr('Create account'), style: font(16, rose)),
              ),
            ], color: lilac),
            fade,
            Text(tr('Website profile'), style: font(20)),
            fade,
          ],
          if (error) ...[
            Text(tr('Could not load your account. Try again.')),
            TextButton(
              onPressed: () => call('load'),
              child: Text(tr('Try again')),
            ),
          ],
          if (busy)
            const LinearProgressIndicator()
          else if (!signed)
            panel(context, [
              Text(tr('Sign in'), style: font(23)),
              fade,
              Text(
                tr(
                  'Use your ChatGPT account. You can sign up or choose Google on the secure sign-in screen.',
                ),
                style: font(16, null, FontWeight.w600),
              ),
              if (!kIsWeb) Text(tr('Open the website to manage your account.')),
              fade,
              FilledButton(
                onPressed: auth,
                child: Text(tr('Continue with ChatGPT')),
              ),
              TextButton(onPressed: auth, child: Text(tr('Create account'))),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(tr('Forgot your password?')),
                children: [
                  Text(
                    tr(
                      'For email sign-in, enter your email and choose Forgot password. If you used Google, recover your account with Google.',
                    ),
                  ),
                  TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://help.openai.com/en/articles/4936828-how-do-i-change-my-account-password',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(tr('Password help')),
                  ),
                ],
              ),
            ])
          else
            panel(context, [
              Text(tr('Your profile'), style: font(23)),
              fade,
              Text(
                tr(
                  'Your sticker and language are saved to this account. Your diary stays on this device.',
                ),
              ),
              if (profile != null && q.language != profile!['locale'])
                TextButton(
                  onPressed: () {
                    q.data['language'] = profile!['locale'];
                    q.save();
                  },
                  child: Text('${tr("Language")} · ${profile!["locale"]}'),
                ),
              fade,
              Text(tr('Choose a sticker'), style: font(17)),
              fade,
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  for (int i = 0; i < 12; i++)
                    IconButton(
                      isSelected: avatar == i,
                      style: IconButton.styleFrom(
                        backgroundColor: avatar == i ? blush : null,
                      ),
                      tooltip: tr(stickerLabels[i]),
                      icon: sticker(i, 53),
                      onPressed: () => setState(() => avatar = i),
                    ),
                ],
              ),
              fade,
              FilledButton(
                onPressed: () => call('save'),
                child: Text(tr('Save profile')),
              ),
              TextButton(
                onPressed: () => auth(true),
                child: Text(tr('Sign out')),
              ),
              if (profile != null)
                TextButton(
                  onPressed: () async {
                    if (await confirm(
                          context,
                          tr('Remove profile'),
                          tr(
                            'Remove your sticker and language from this account? The diary stays on this device.',
                          ),
                          tr('Remove profile'),
                        ) &&
                        mounted) {
                      await call('delete');
                    }
                  },
                  child: Text(tr('Remove profile')),
                ),
            ]),
        ], width: 510),
      ),
    );
  }
}
