import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'catalog.dart';
import 'cloud_cupid.dart';
import 'ui.dart';

enum CupidTopic {
  date('Date', Icons.restaurant_rounded),
  activity('Challenge', Icons.bolt_rounded),
  question('Question', Icons.forum_outlined),
  letter('Love note', Icons.favorite_outline_rounded),
  phrasing('Find words', Icons.chat_bubble_outline_rounded);

  const CupidTopic(this.label, this.icon);
  final String label;
  final IconData icon;

  Iterable<CupidRequest> get options =>
      CupidRequest.values.where((request) => request.topic == this);
}

/// Only predefined choices cross the provider boundary. No profiles, draft
/// text, partner answers or other user data are passed to the provider.
enum CupidRequest {
  free(CupidTopic.date, 'Free'),
  home(CupidTopic.date, 'At home'),
  outside(CupidTopic.date, 'Outdoors'),
  remote(CupidTopic.date, 'Long distance'),
  quick(CupidTopic.activity, '5 minutes'),
  unwind(CupidTopic.activity, 'Unwind'),
  create(CupidTopic.activity, 'Get creative'),
  distance(CupidTopic.activity, 'Apart'),
  fun(CupidTopic.question, 'Playful'),
  tender(CupidTopic.question, 'Romantic'),
  deeper(CupidTopic.question, 'Deep talks'),
  plans(CupidTopic.question, 'Future'),
  thanks(CupidTopic.letter, 'Thank you'),
  anniversary(CupidTopic.letter, 'Anniversary'),
  missing(CupidTopic.letter, 'Missing you'),
  poem(CupidTopic.letter, 'Tiny poem'),
  space(CupidTopic.phrasing, 'Ask for space'),
  listening(CupidTopic.phrasing, 'Ask for support'),
  repair(CupidTopic.phrasing, 'Say sorry');

  const CupidRequest(this.topic, this.label);
  final CupidTopic topic;
  final String label;
}

typedef CupidIdea = ({String title, String text, String detail});

/// A provider returns a deck for one intent. A connected implementation would
/// also require a consent flow and clear provider disclosure before use.
abstract interface class CupidProvider {
  List<CupidIdea> suggestions(CupidRequest request);
}

class OfflineCupid implements CupidProvider {
  const OfflineCupid();

  @override
  List<CupidIdea> suggestions(CupidRequest request) {
    switch (request.topic) {
      case CupidTopic.date:
        final setting = switch (request) {
          CupidRequest.home => 'Home',
          CupidRequest.remote => 'Remote',
          CupidRequest.outside => 'Outdoors',
          _ => null,
        };
        return [
          for (final d in dates)
            if (setting == null ? d.cost == 0 : d.setting == setting)
              (
                title: d.title,
                text: d.detail,
                detail:
                    '${d.minutes} min  ·  ${d.setting}  ·  ${d.cost == 0 ? "Free" : "About \$${d.cost} for two"}',
              ),
        ];
      case CupidTopic.activity:
        final category = switch (request) {
          CupidRequest.unwind => 'Slow time',
          CupidRequest.create => 'Creativity',
          CupidRequest.distance => 'Long distance',
          _ => null,
        };
        return [
          for (final c in challenges)
            if (category == null ? c.minutes <= 5 : c.category == category)
              (title: c.category, text: c.text, detail: '${c.minutes} min'),
        ];
      case CupidTopic.question:
        final categories = switch (request) {
          CupidRequest.fun => {'Funny', 'Silly debates', 'Imagination'},
          CupidRequest.tender => {'Romance', 'Memories', 'Appreciation'},
          CupidRequest.deeper => {'Deep talks', 'Values', 'Connection'},
          _ => {'Future', 'Dreams', 'Bucket list'},
        };
        return [
          for (final q in questions)
            if (categories.contains(q.category))
              (title: q.category, text: q.text, detail: 'Take turns answering'),
        ];
      case CupidTopic.letter:
      case CupidTopic.phrasing:
        return [
          for (final text in _letters[request]!)
            (title: request.label, text: text, detail: 'Make this your own'),
        ];
    }
  }

  static const _letters = {
    CupidRequest.thanks: [
      'I noticed how much you did today. I have a little more room to breathe because of you. Thank you.',
      'You remembered something I only mentioned once. That tiny detail made me feel so loved.',
      'I keep thinking about the way you listened today. Thank you for giving me time to find the words.',
    ],
    CupidRequest.anniversary: [
      'If I could put a ribbon around this year, I’d tuck our little everyday jokes under the bow. Happy anniversary, love.',
      'My favorite part of our story is still the way we make each other laugh in the middle of an ordinary day. Happy anniversary!',
      'Another trip around the sun with you. For the next one, I’m wishing us more lazy mornings and a few excellent detours.',
    ],
    CupidRequest.missing: [
      'I caught myself saving you a seat. I’m looking forward to the next time I get to reach across and take your hand.',
      'I wish I could pass you a sip of my coffee through the screen. Want to meet for a cup on a call this week?',
      'Something made me laugh today and I wanted to hear your laugh beside mine. I’m saving the story for you.',
    ],
    CupidRequest.poem: [
      'Two cups on the sill,\nthe morning taking its time.\nI lean into you.',
      'Our footprints in sand\nkeep drifting into each other\nall the way home.',
      'Out in the hallway\nyour keys sing against the door.\nMy day gets brighter.',
    ],
    CupidRequest.space: [
      'I need a little quiet time to gather my thoughts. Could we pick this up after dinner?',
      'I’m running low on energy. I’d like to spend the next hour on my own and check in after that.',
      'I want to give this conversation my full attention. Can we pause and choose a time to come back to it?',
    ],
    CupidRequest.listening: [
      'I’ve got a lot on my mind. Do you have ten minutes to just listen while I sort it out?',
      'I’m having a hard day and could use some company. Would you sit with me for a bit?',
      'I feel stuck on a decision. When you have a moment, could we talk through the options together?',
    ],
    CupidRequest.repair: [
      'I interrupted you earlier. I’m sorry. If you’d like to finish what you were saying, I’m ready to listen.',
      'I’m sorry I spoke so sharply. Next time I feel that frustrated, I’ll take a breath before I speak.',
      'I’m sorry I changed our plans without checking with you. I’ll ask first next time. What would help now?',
    ],
  };
}

class CupidScreen extends StatefulWidget {
  const CupidScreen({super.key});

  @override
  State<CupidScreen> createState() => _CupidScreenState();
}

class _CupidScreenState extends State<CupidScreen> {
  static const CupidProvider _provider = OfflineCupid();
  CupidRequest _request = CupidRequest.free;
  late List<CupidIdea> _ideas = _provider.suggestions(_request)..shuffle();
  int _index = 0;

  void _select(CupidRequest request) {
    if (request == _request) return;
    setState(() {
      _request = request;
      _ideas = _provider.suggestions(request)..shuffle();
      _index = 0;
    });
  }

  Future<void> _copy(String text) async {
    var message = 'Copied to clipboard';
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (_) {
      message = 'Clipboard unavailable. Select the text to copy it.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit(String initial) async {
    var draft = initial;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Make it yours', style: font(22)),
          scrollable: true,
          content: TextFormField(
            initialValue: initial,
            onChanged: (value) => draft = value,
            maxLines: null,
            minLines: 4,
            maxLength: 1200,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'Draft'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, draft.trim()),
              child: const Text('Use draft'),
            ),
          ],
        );
      },
    );
    if (!mounted || result == null || result.isEmpty) return;
    final idea = _ideas[_index];
    setState(
      () => _ideas[_index] = (
        title: idea.title,
        text: result,
        detail: 'Your draft',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topic = _request.topic;
    final current = _ideas[_index];
    final letter = topic == CupidTopic.letter || topic == CupidTopic.phrasing;
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: Text('Cupid', style: font(23)),
        actions: [
          TextButton.icon(
            onPressed: () => open(context, const CloudCupid()),
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('Studio'),
          ),
        ],
      ),
      body: SafeArea(
        child: page([
          panel(
            context,
            [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('A little inspiration', style: font(24, ink)),
                        const SizedBox(height: 6),
                        Text(
                          'Offline ideas and writing templates. Nothing gets sent.',
                          style: font(15, ink, FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  art('letter', 72),
                ],
              ),
            ],
            color: blush,
            pad: 18,
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final t in CupidTopic.values)
                ChoiceChip(
                  selected: t == topic,
                  showCheckmark: false,
                  avatar: Icon(t.icon, size: 19),
                  label: Text(t.label),
                  onSelected: (_) {
                    if (topic != t) _select(t.options.first);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(switch (topic) {
            CupidTopic.date => 'What fits today?',
            CupidTopic.activity => 'What sounds good?',
            CupidTopic.question => 'Set the mood',
            CupidTopic.letter => 'Pick an occasion',
            CupidTopic.phrasing => 'What would you like to do?',
          }, style: font(19)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in topic.options)
                ChoiceChip(
                  selected: _request == option,
                  label: Text(option.label),
                  onSelected: (_) => _select(option),
                ),
            ],
          ),
          const SizedBox(height: 14),
          panel(context, [
            Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current.detail,
                    style: font(14, accent, FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (!letter) ...[
                    Text(current.title, style: font(22)),
                    const SizedBox(height: 8),
                  ],
                  SelectableText(
                    current.text,
                    style: font(
                      17,
                      null,
                      FontWeight.w600,
                    ).copyWith(height: 1.43),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Another'),
                  onPressed: () =>
                      setState(() => _index = (_index + 1) % _ideas.length),
                ),
                if (letter)
                  TextButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    label: const Text('Edit'),
                    onPressed: () => _edit(current.text),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy'),
                  onPressed: () => _copy(
                    topic == CupidTopic.date
                        ? '${current.title}\n${current.detail}\n${current.text}'
                        : current.text,
                  ),
                ),
              ],
            ),
          ]),
          if (letter)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Changing categories or closing Cupid clears your drafts. Copy any you want to keep.',
              ),
            ),
        ], width: 660),
      ),
    );
  }
}
