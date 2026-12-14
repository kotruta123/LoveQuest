import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cupid.dart';
import 'cupid_local_stub.dart'
    if (dart.library.js_interop) 'cupid_local_web.dart';
import 'ui.dart';

const _provider = String.fromEnvironment('CUPID_PROVIDER_LABEL');

enum CupidIntent {
  date('Free date', CupidRequest.free),
  remote('Long-distance date', CupidRequest.remote),
  challenge('Quick challenge', CupidRequest.quick),
  question('Conversation starter', CupidRequest.fun),
  gift('Handmade gift', null, [
    'Sketch three scenes from your time together. Fold them into a tiny accordion book and add a caption to each one.',
    'Make a menu of three small favors you would enjoy doing. Invite your partner to pick one for later.',
  ]),
  anniversary('Anniversary plan', null, [
    'Give a walking tour of three places that tell your story. Live far apart? Sketch the map and guide each other on a call.',
    'Set the table for a tiny retrospective. Bring one photo, one song and one wish for the year ahead.',
  ]),
  vacation('Weekend getaway', null, [
    'Pick a nearby town reachable by public transit. One of you finds a free museum and the other chooses a picnic stop. Check the last train home together.',
    'Plan a two-day local holiday. Try a neighborhood café on Saturday and walk a new park trail on Sunday. Agree on a budget before heading out.',
  ]),
  quiz('Couples quiz', null, [
    'Guess each other’s ideal midnight snack, favorite rainy-day sound and first stop on a road trip. Reveal your picks together.',
    'If we opened a shop, what would we sell? Who would name it? What song would play on our first day? Write your guesses, then compare.',
  ]),
  message('Romantic message', CupidRequest.missing),
  poem('Poem', CupidRequest.poem),
  letter('Love letter', CupidRequest.anniversary),
  story('Story starter', null, [
    'Our picnic basket started humming. Inside, two tickets read “Tonight only.” Take turns deciding where the tickets lead.',
    'There was a tiny house in our flowerpot this morning. A little envelope on its doorstep had both our names on it. What was inside?',
  ]),
  adventure('Mini adventure', CupidRequest.outside),
  rephrase('Ask for space', CupidRequest.space),
  appreciation('Appreciation', CupidRequest.thanks),
  caption('Memory caption', null, [
    'A little ordinary magic, caught between laughs.',
    'Saving this moment for a rainy day.',
    'Our favorite detour so far.',
  ]),
  week('Weekly ideas', null, [
    'Monday, send a song. Wednesday, swap childhood snack ideas. Sunday, make one of them together or compare photos.',
    'Start the week with a tiny thank-you note. Midweek, take a ten-minute photo walk. Finish with a two-song dance break.',
  ]);

  const CupidIntent(this.label, this.request, [this.examples = const []]);
  final String label;
  final CupidRequest? request;
  final List<String> examples;

  String template(int index) {
    final matches = request == null
        ? examples
        : const OfflineCupid()
              .suggestions(request!)
              .map((i) => i.text)
              .toList();
    return matches[index % matches.length];
  }
}

enum _Mode { templates, device, cloud }

enum _Style { cozy, playful, creative }

class CloudCupid extends StatefulWidget {
  const CloudCupid({super.key, this.client});
  final SupabaseClient? client;
  @override
  State<CloudCupid> createState() => _CloudCupidState();
}

class _CloudCupidState extends State<CloudCupid> {
  _Mode mode = _Mode.templates;
  CupidIntent intent = CupidIntent.date;
  _Style tone = _Style.cozy;
  bool hasModel = false;
  bool busy = false;
  int cursor = 0;
  String? output, status;

  bool get canSend => widget.client != null && _provider.trim().isNotEmpty;
  String get source => switch (mode) {
    _Mode.cloud => 'AI draft from $_provider',
    _Mode.device => 'AI draft on this device',
    _Mode.templates => 'Offline template',
  };

  @override
  void initState() {
    super.initState();
    supportsLocalModel().then((ready) {
      if (mounted && ready) setState(() => hasModel = true);
    });
  }

  void change(VoidCallback action) {
    if (busy) return;
    setState(() {
      action();
      output = null;
      status = null;
      cursor = 0;
    });
  }

  Future<void> generate() async {
    if (busy) return;
    final client = widget.client;
    if (mode == _Mode.cloud) {
      if (client == null || !canSend) return;
      final owner = client.auth.currentUser?.id;
      final consent = await confirm(
        context,
        'Send this request?',
        'HugShuffle checks your account and usage allowance. $_provider will receive only a preset for “${intent.label}” in a ${tone.name} tone. No names, notes or answers are sent to the provider. One request can use one credit even if generation fails. This permission applies once.',
        'Send once',
      );
      if (!mounted ||
          !consent ||
          owner == null ||
          owner != client.auth.currentUser?.id) {
        return;
      }
    }
    setState(() {
      busy = true;
      output = null;
      status = null;
    });
    String? text, notice;
    try {
      if (mode == _Mode.cloud) {
        final response = await client!.functions
            .invoke(
              'cupid',
              body: {
                'provider': _provider,
                'intent': intent.name,
                'style': tone.name,
                'consent': true,
              },
            )
            .timeout(const Duration(seconds: 28));
        text = (response.data['text'] as String).trim();
      } else {
        text = (await askLocalModel(
          'Write one ${tone.name}, optional ${intent.label} idea for two adults in English. Under 75 words, plain text. Keep it kind and safe. No links, diagnoses, pressure, spying, sensitive topics or therapy.',
        )).trim();
      }
      if (text.isEmpty ||
          text.length > 900 ||
          RegExp(r'https?:|www\.', caseSensitive: false).hasMatch(text)) {
        throw const FormatException();
      }
    } catch (e) {
      final code = e is FunctionException && e.details is Map
          ? e.details['error']
          : null;
      notice = switch (code) {
        'quota' => 'Your monthly request limit has been reached.',
        'wait' => 'Please wait 30 seconds between requests.',
        _ => 'AI is unavailable for this request.',
      };
      text = null;
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      if (text == null) {
        mode = _Mode.templates;
        status = '$notice Showing a local template.';
      }
      output = text;
    });
  }

  @override
  Widget build(BuildContext context) {
    final generated = output != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Cupid studio')),
      body: SafeArea(
        child: page([
          panel(context, [
            Text('A little spark for two', style: font(23, ink)),
            const SizedBox(height: 6),
            Text(
              'Offline templates are ready. AI is optional and only uses preset choices.',
              style: font(15, ink, FontWeight.w600),
            ),
          ], color: blush),
          const SizedBox(height: 18),
          Text('Choose a source', style: font(19)),
          Wrap(
            spacing: 8,
            children: [
              for (final choice in _Mode.values)
                ChoiceChip(
                  label: Text(switch (choice) {
                    _Mode.templates => 'Templates',
                    _Mode.device => 'On this device',
                    _Mode.cloud => 'Cloud AI',
                  }),
                  selected: mode == choice,
                  onSelected:
                      busy ||
                          choice == _Mode.device && !hasModel ||
                          choice == _Mode.cloud && !canSend
                      ? null
                      : (_) => change(() => mode = choice),
                ),
            ],
          ),
          if (!hasModel)
            const Text('On-device AI needs an installed browser model.'),
          if (!canSend)
            const Text(
              'Cloud AI needs a configured provider and a signed-in account.',
            ),
          const SizedBox(height: 20),
          DropdownButtonFormField<CupidIntent>(
            initialValue: intent,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'What would you like?',
            ),
            items: [
              for (final item in CupidIntent.values)
                DropdownMenuItem(value: item, child: Text(item.label)),
            ],
            onChanged: busy
                ? null
                : (v) {
                    if (v != null) change(() => intent = v);
                  },
          ),
          const SizedBox(height: 14),
          if (mode != _Mode.templates) ...[
            Wrap(
              spacing: 8,
              children: [
                for (final t in _Style.values)
                  ChoiceChip(
                    label: Text(t.name),
                    selected: t == tone,
                    onSelected: busy ? null : (_) => change(() => tone = t),
                  ),
              ],
            ),
            Text(
              mode == _Mode.cloud
                  ? 'Sends a preset to $_provider only after you confirm.'
                  : 'Uses the model installed in this browser.',
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: busy ? null : generate,
              icon: const Icon(Icons.auto_awesome),
              label: Text(busy ? 'Preparing…' : 'Generate an idea'),
            ),
            const SizedBox(height: 12),
          ],
          if (status != null) Text(status!),
          if (generated || mode == _Mode.templates)
            panel(context, [
              Text(
                source,
                style: font(15, Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(height: 8),
              SelectableText(
                output ?? intent.template(cursor),
                style: font(18, null, FontWeight.w600),
              ),
              if (generated)
                const Text('Read and adapt this draft before using it.')
              else
                TextButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Another template'),
                  onPressed: () => setState(() => cursor++),
                ),
            ]),
        ], width: 640),
      ),
    );
  }
}
