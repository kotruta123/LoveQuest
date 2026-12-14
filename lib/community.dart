import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'questions.dart';
import 'ui.dart';

/// Bulletin text is plain text. No external links or executable markup.
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key, required this.client});
  final SupabaseClient client;
  @override
  State<CommunityScreen> createState() => _CommunityState();
}

class _CommunityState extends State<CommunityScreen> {
  late final String? owner;
  late final StreamSubscription<AuthState> sessions;
  late String locale;
  final message = TextEditingController(), friend = TextEditingController();
  Map<String, dynamic>? feed, bonus;
  bool busy = false;
  String? error;
  String topic = 'support';
  bool get current =>
      mounted && owner != null && owner == widget.client.auth.currentUser?.id;
  @override
  void initState() {
    super.initState();
    owner = widget.client.auth.currentUser?.id;
    sessions = widget.client.auth.onAuthStateChange.listen(
      (_) {
        if (!current && mounted) {
          message.clear();
          friend.clear();
          setState(() {
            feed = bonus = null;
            error = 'The account changed. Close this screen and sign in again.';
          });
        }
      },
      onError: (_) {
        if (mounted) {
          setState(() {
            feed = bonus = null;
            error = 'Check your connection and sign in again.';
          });
        }
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        locale = Localizations.localeOf(context).languageCode;
        _load(visit: true);
      }
    });
  }

  @override
  void dispose() {
    sessions.cancel();
    message.dispose();
    friend.dispose();
    super.dispose();
  }

  void _say(String text) {
    if (current) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _count(String kind) async {
    if (!current || feed?['tracking'] != true) return;
    try {
      await widget.client.rpc(
        'community_count',
        params: {'activity_kind': kind},
      );
    } catch (_) {
      // Optional counts are best effort. Never retry after consent changes.
    }
  }

  Future<void> _load({
    bool visit = false,
    Future<void> Function()? change,
  }) async {
    if (busy || !current) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (change != null) await change();
      if (!current) return;
      final data = await widget.client.rpc(
        'community_feed',
        params: {'language_code': locale},
      );
      if (!current) return;
      final rewards = await widget.client.rpc('friend_bonus');
      if (!current) return;
      feed = Map.from(data);
      bonus = Map.from(rewards);
      if (visit) {
        unawaited(_count('visit'));
      }
    } catch (_) {
      if (current) {
        error =
            'Could not update. Check your connection and refresh before retrying.';
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> _submit() async {
    final text = message.text.trim();
    if (text.isEmpty) {
      _say('Write a message first.');
      return;
    }
    if (!await confirm(
      context,
      'Send to support?',
      'The support team can read your message. Do not include passwords, private conversations or payment information.',
      'Send',
    )) {
      return;
    }
    await _load(
      change: () async {
        await widget.client.rpc(
          'community_request',
          params: {'category': topic, 'note': text},
        );
        if (current) {
          message.clear();
          _say('Sent. Check this inbox for a reply.');
        }
      },
    );
  }

  Future<void> _share(String code, BuildContext ctx) async {
    const base = String.fromEnvironment('REFERRAL_URL');
    final parsed = Uri.tryParse(base);
    final link =
        parsed != null && parsed.scheme == 'https' && parsed.host.isNotEmpty
        ? parsed.replace(queryParameters: {'ref': code}).toString()
        : '';
    final bounds = ctx.findRenderObject() as RenderBox;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text:
              'Try HugShuffle! After completing your first online daily question with your partner, open Community › Friends and enter $code for five bonus questions. $link'
                  .trim(),
          sharePositionOrigin: bounds.localToGlobal(Offset.zero) & bounds.size,
        ),
      );
    } catch (_) {
      _say('Sharing unavailable. Copy the code instead.');
    }
  }

  Widget _activity(Map item, int i) {
    final kind = item['kind'] as String;
    final prompt = item['body'] as String;
    final end = DateTime.tryParse(item['ends'] ?? '')?.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: panel(context, [
        Text(
          kind.toUpperCase(),
          style: font(12, ink).copyWith(letterSpacing: 1.4),
        ),
        const SizedBox(height: 8),
        Text(item['title'], style: font(23, ink)),
        const SizedBox(height: 8),
        Text(prompt, style: font(16, ink, FontWeight.w600)),
        if (end != null)
          Text(
            'Ends ${MaterialLocalizations.of(context).formatMediumDate(end)}',
            style: font(13, ink),
          ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () {
            unawaited(_count(kind));
            if (kind == 'question') {
              ask(context, prompt);
              return;
            }
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(item['title']),
                content: SingleChildScrollView(child: SelectableText(prompt)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
          icon: Icon(
            kind == 'question'
                ? Icons.chat_rounded
                : Icons.open_in_full_rounded,
          ),
          label: Text(kind == 'question' ? 'Play on this device' : 'Open card'),
        ),
      ], color: palette[i % palette.length]),
    );
  }

  Widget _friends() {
    final code = bonus?['code'] as String?;
    final rewards = bonus?['rewards'] as List? ?? [];
    return page([
      panel(context, [
        const Icon(Icons.card_giftcard_rounded, color: ink, size: 36),
        const SizedBox(height: 8),
        Text('Five questions for friends', style: font(22, ink)),
        const SizedBox(height: 8),
        Text(
          'Invite a different couple. When a newer pair uses your code, you and both friends unlock five questions. A friend code never connects your accounts.',
          style: font(16, ink, FontWeight.w600),
        ),
      ], color: peach),
      const SizedBox(height: 14),
      if (code == null)
        const Text(
          'Pair with your partner and reveal a daily question online to get a friend code.',
        )
      else ...[
        panel(context, [
          Text('Your friend code', style: font(18)),
          SelectableText(code, style: font(20)),
          const SizedBox(height: 12),
          Builder(
            builder: (ctx) => FilledButton.icon(
              onPressed: () => _share(code, ctx),
              icon: const Icon(Icons.share_rounded),
              label: const Text('Share invitation'),
            ),
          ),
        ]),
        if (rewards.isEmpty) ...[
          const SizedBox(height: 18),
          TextField(
            controller: friend,
            decoration: const InputDecoration(labelText: 'Code from a friend'),
            maxLength: 16,
            autocorrect: false,
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () {
                    if (!RegExp(
                      r'^[a-fA-F0-9]{16}$',
                    ).hasMatch(friend.text.trim())) {
                      _say('Enter the full 16-character code.');
                      return;
                    }
                    _load(
                      change: () async {
                        final result = await widget.client.rpc(
                          'friend_bonus',
                          params: {'invitation': friend.text.trim()},
                        );
                        _say(
                          result['claimed'] == true
                              ? 'Questions unlocked!'
                              : 'Code unavailable. Check eligibility and wait 15 seconds before retrying.',
                        );
                      },
                    );
                  },
            child: const Text('Unlock bonus questions'),
          ),
        ],
      ],
      if (rewards.isNotEmpty) ...[
        const SizedBox(height: 18),
        Text('Your bonus pack', style: font(22)),
        for (final prompt in rewards)
          ListTile(
            title: Text(prompt),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => ask(context, prompt),
          ),
      ],
    ], width: 620);
  }

  Widget _support() {
    final requests = feed!['requests'] as List;
    final logs = feed!['activity'] as List;
    return page([
      Text('How can we help?', style: font(23)),
      const SizedBox(height: 8),
      const Text(
        'Only the support team receives your request. To leave a pairing, block a partner or delete your account, use the online account controls. Reports alone do not take those actions.',
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: topic,
        items: [
          for (final choice in const {
            'support': 'Get help',
            'abuse': 'Report abuse',
            'content': 'Report content',
            'billing': 'Billing question',
            'deletion': 'Account deletion help',
          }.entries)
            DropdownMenuItem(value: choice.key, child: Text(choice.value)),
        ],
        onChanged: busy ? null : (v) => setState(() => topic = v!),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: message,
        decoration: const InputDecoration(labelText: 'Your message'),
        minLines: 3,
        maxLines: 6,
        maxLength: 1400,
        enabled: !busy,
      ),
      FilledButton(
        onPressed: busy ? null : _submit,
        child: const Text('Send request'),
      ),
      const SizedBox(height: 16),
      Text('Your inbox', style: font(20)),
      if (requests.isEmpty)
        const Text('Replies appear here after you send a request.'),
      for (final r in requests)
        ExpansionTile(
          title: Text('${r['topic']} · ${r['status']}'),
          subtitle: Text(
            r['message'],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          children: [
            ListTile(
              title: SelectableText(r['message']),
              subtitle: Text('Sent ${r['sent'].substring(0, 10)}'),
            ),
            if (r['reply'] != '')
              ListTile(
                title: const Text('Support reply'),
                subtitle: SelectableText(r['reply']),
              ),
          ],
        ),
      const Divider(height: 36),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Share community usage'),
        subtitle: const Text(
          'Save a daily record of visits and card types opened with your account. No answers or message text. Turning this off erases these usage records.',
        ),
        value: feed!['tracking'] == true,
        onChanged: busy
            ? null
            : (v) => _load(
                change: () async {
                  await widget.client.rpc(
                    'community_consent',
                    params: {'enabled': v},
                  );
                },
              ),
      ),
      if (logs.isNotEmpty)
        ExpansionTile(
          title: const Text('My usage records'),
          children: [
            for (final e in logs)
              ListTile(title: Text(e['kind']), subtitle: Text(e['day'])),
          ],
        ),
    ], width: 620);
  }

  @override
  Widget build(BuildContext context) {
    final items = feed?['items'] as List? ?? [];
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Community'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: busy || !current ? null : () => _load(),
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Discover'),
              Tab(text: 'Friends'),
              Tab(text: 'Support'),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (busy) const LinearProgressIndicator(),
              if (error != null)
                Padding(padding: const EdgeInsets.all(16), child: Text(error!)),
              if (feed != null && current)
                Expanded(
                  child: TabBarView(
                    children: [
                      page([
                        Text('Ideas for two', style: font(26)),
                        const SizedBox(height: 14),
                        if (items.isEmpty)
                          const Text('No new activities today.'),
                        for (var i = 0; i < items.length; i++)
                          _activity(items[i], i),
                      ], width: 620),
                      _friends(),
                      _support(),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
