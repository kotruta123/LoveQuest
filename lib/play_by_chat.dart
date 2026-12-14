import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'catalog.dart';
import 'languages.dart';
import 'letter_exchange.dart';
import 'store.dart';
import 'ui.dart';

/// A single resumable guest exchange per device. The record includes temporary
/// key material and is intentionally outside the shared diary and its exports.
class PlayByChat extends ConsumerStatefulWidget {
  const PlayByChat({super.key});

  @override
  ConsumerState<PlayByChat> createState() => _PlayByChatState();
}

class _PlayByChatState extends ConsumerState<PlayByChat> {
  static const record = 'chatExchange';
  final answer = TextEditingController();
  final code = TextEditingController();
  LetterExchange? round;
  String? savedRound;
  String? invitation;
  String? error;
  bool joining = false;
  bool damaged = false;
  bool busy = false;
  late int question;

  @override
  void initState() {
    super.initState();
    final q = ref.read(quest);
    question = q.question;
    final saved = savedRound = q.box?.get(record);
    if (saved == null) return;
    try {
      round = LetterExchange.fromJson(jsonDecode(saved));
      question = round!.question;
    } catch (_) {
      damaged = true;
    }
  }

  @override
  void dispose() {
    code.dispose();
    answer.dispose();
    super.dispose();
  }

  void switchMode(bool join) {
    setState(() {
      answer.clear();
      code.clear();
      error = null;
      invitation = null;
      joining = join;
      question = ref.read(quest).question;
    });
  }

  void preview() {
    try {
      final text = code.text.trim();
      final id = LetterExchange.preview(text);
      setState(() {
        invitation = text;
        question = id;
        error = null;
        code.clear();
      });
    } catch (_) {
      setState(
        () => error = 'Paste the full invitation code from your partner.',
      );
    }
  }

  Future<void> submit() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    final text = answer.text.trim();
    if (round == null && (text.isEmpty || text.length > 240)) {
      setState(() => error = 'Write a short answer of up to 240 characters.');
      return;
    }
    setState(() {
      error = null;
      busy = true;
    });
    final box = ref.read(quest).box;
    try {
      final next = round != null
          ? await round!.receive(code.text.trim())
          : invitation != null
          ? await LetterExchange.join(invitation!, text)
          : await LetterExchange.start(question, text);
      if (!mounted) return;
      if (box?.get(record) != savedRound) {
        setState(() => error = 'The saved round changed. Reopen Play by chat.');
        return;
      }
      if (box != null) {
        final data = jsonEncode(next.toJson());
        await box.put(record, data);
        savedRound = data;
      }
      if (!mounted) return;
      setState(() {
        round = next;
        code.clear();
        answer.clear();
        invitation = null;
      });
    } on FormatException {
      if (mounted) {
        setState(
          () => error =
              'That code did not match. Check that it’s the complete code for this round.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Couldn’t save this step. Check storage and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> clear() async {
    if (busy) return;
    if (!await confirm(
          context,
          'Clear this round?',
          'This removes the answers and codes on this device. Your partner may still have a copy. Send any final code before clearing.',
          'Clear round',
        ) ||
        !mounted) {
      return;
    }
    try {
      final box = ref.read(quest).box;
      if (box?.get(record) != savedRound) {
        setState(() => error = 'The saved round changed. Reopen Play by chat.');
        return;
      }
      setState(() => busy = true);
      await box?.delete(record);
      if (!mounted) return;
      savedRound = null;
      round = null;
      damaged = false;
      switchMode(false);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Couldn’t remove the saved round. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> send(String text, bool copy) async {
    try {
      if (copy) {
        await Clipboard.setData(ClipboardData(text: text));
        if (mounted) note('Copied. Send this code in your private chat.');
      } else {
        final box = context.findRenderObject() as RenderBox;
        await SharePlus.instance.share(
          ShareParams(
            text: text,
            sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        note('Sharing unavailable. Select and copy the code instead.');
      }
    }
  }

  Widget input(String label, String action, VoidCallback onPressed) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: code,
        enableIMEPersonalizedLearning: false,
        enableSuggestions: false,
        autocorrect: false,
        maxLength: 2048,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(labelText: label, counterText: ''),
      ),
      const SizedBox(height: 12),
      FilledButton(onPressed: onPressed, child: Text(action)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final current = round;
    final revealed = current?.theirs != null;
    final outgoing = current?.outgoing;
    final picking = current == null && !damaged;
    final showQuestion =
        !damaged && !(picking && joining && invitation == null);
    return Scaffold(
      appBar: AppBar(title: const Text('Play by chat')),
      body: SafeArea(
        child: AbsorbPointer(
          key: ValueKey((current, joining, invitation != null)),
          absorbing: busy,
          child: page([
            if (damaged)
              const Text(
                'This saved round can’t be opened. Clear it to play again.',
              ),
            if (picking) ...[
              Text('One question, two phones', style: font(24)),
              const SizedBox(height: 6),
              const Text(
                'Send three codes in a private chat you trust. You send the first, your partner replies and you send the final reveal. Both of you need HugShuffle.',
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                children: [
                  ChoiceChip(
                    label: const Text('Start a round'),
                    selected: !joining,
                    onSelected: (v) {
                      if (v) switchMode(false);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Join a round'),
                    selected: joining,
                    onSelected: (v) {
                      if (v) switchMode(true);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (showQuestion)
              panel(context, [
                if (revealed) Text('Your reveal', style: font(15, rose)),
                Text(
                  context.tr(questions[question].text),
                  style: font(23, ink),
                ),
                if (revealed) ...[
                  const SizedBox(height: 16),
                  Text('You', style: font(15, rose)),
                  Text(current!.mine, style: font(17, ink, FontWeight.w600)),
                  const SizedBox(height: 14),
                  Text('Your partner', style: font(15, rose)),
                  Text(current.theirs!, style: font(17, ink, FontWeight.w600)),
                ],
              ], color: lilac),
            if (picking && showQuestion) ...[
              const SizedBox(height: 16),
              TextField(
                controller: answer,
                enableIMEPersonalizedLearning: false,
                minLines: 2,
                maxLines: 5,
                maxLength: 240,
                enableSuggestions: false,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Your answer'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.lock_outline_rounded, size: 18),
                label: Text(joining ? 'Seal my reply' : 'Create invitation'),
                onPressed: submit,
              ),
              if (joining)
                TextButton(
                  onPressed: () => switchMode(true),
                  child: const Text('Choose another invitation'),
                ),
            ] else if (picking)
              input('Invitation code', 'See the question', preview),
            if (outgoing != null) ...[
              const SizedBox(height: 20),
              Text(
                revealed
                    ? '3 · Send the final reveal'
                    : current!.initiator
                    ? '1 · Send your invitation'
                    : '2 · Send your reply',
                style: font(21),
              ),
              Text(
                revealed
                    ? 'Your partner needs this last code to see your answer.'
                    : 'Ask your partner to open Us › Play apart › Play by chat and ${current!.initiator ? "choose Join a round" : "paste your reply"}.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => send(outgoing, false),
                    icon: const Icon(Icons.ios_share_rounded),
                    label: const Text('Share code'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => send(outgoing, true),
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Copy code'),
                  ),
                ],
              ),
              ExpansionTile(
                title: const Text('Show code'),
                tilePadding: EdgeInsets.zero,
                children: [SelectableText(outgoing)],
              ),
              if (!revealed) ...[
                const SizedBox(height: 15),
                input(
                  current!.initiator ? 'Reply code' : 'Final code',
                  'Reveal both answers',
                  submit,
                ),
              ],
            ],
            if (busy) const LinearProgressIndicator(),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (current != null || damaged)
              TextButton(
                onPressed: clear,
                child: const Text('Clear this round'),
              ),
            const SizedBox(height: 16),
            const Text(
              'Your question is public in the invitation. The codes can’t verify identity. Keep them in one trusted chat. This device saves the active round, including answers and keys, until you clear it. It isn’t included in diary backups.',
            ),
          ], width: 520),
        ),
      ),
    );
  }
}
