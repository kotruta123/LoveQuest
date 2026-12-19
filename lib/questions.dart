import 'languages.dart';
import 'translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'catalog.dart';
import 'store.dart';
import 'ui.dart';

void ask(
  BuildContext context,
  String text, {
  bool daily = false,
  Map? past,
  String? source,
}) {
  open(
    context,
    _Question(
      daily ? context.tr(text) : text,
      daily,
      past,
      daily ? text : source,
    ),
  );
}

class _Question extends ConsumerStatefulWidget {
  final String text;
  final bool daily;
  final Map? past;
  final String? source;
  const _Question(this.text, this.daily, this.past, this.source);
  @override
  ConsumerState<_Question> createState() => _QuestionState();
}

class _QuestionState extends ConsumerState<_Question> {
  final field = TextEditingController();
  final date = today;
  String? first;
  bool ready = false;
  Map? result;

  @override
  void initState() {
    super.initState();
    result = widget.past;
    if (widget.daily) {
      result = (ref.read(quest).data['history'] as List)
          .where((r) => r['daily'] == date)
          .firstOrNull;
    }
  }

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void lock(Quest q) {
    final text = field.text.trim();
    if (text.isEmpty) {
      note(context.tr('Write a few words to continue.'));
      return;
    }
    field.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      if (first == null) {
        first = text;
        return;
      }
      result = <String, dynamic>{
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'date': date,
        'text': widget.text,
        if (widget.source != null) 'source': widget.source,
        'a': q.a,
        'b': q.b,
        'one': first,
        'two': text,
        if (widget.daily) 'daily': date,
      };
      q.data['history'].insert(0, result);
      if (widget.daily) {
        q.award('question:$date', 10);
      } else {
        q.save();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final r = result;
    String displayName(String value) =>
        q.data['ready'] == true ? value : context.tr(value);
    final pass = first != null && !ready;
    final id = 'answers-${r?['id']}';
    final saved = (q.data['memories'] as List).any((m) => m['id'] == id);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(widget.daily ? 'Daily question' : 'Conversation'),
        ),
      ),
      body: SafeArea(
        child: page([
          Center(child: art(r != null ? 'letter' : '0', 110)),
          const SizedBox(height: 24),
          Text(widget.text, textAlign: TextAlign.center, style: font(28)),
          const SizedBox(height: 30),
          if (r != null) ...[
            for (final side in ['one', 'two'])
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: panel(context, [
                  Text(r[side == 'one' ? 'a' : 'b'], style: font(16, ink)),
                  const SizedBox(height: 6),
                  Text(r[side], style: font(19, ink, FontWeight.w600)),
                ], color: side == 'one' ? blush : lilac),
              ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              children: [
                for (final icon in ['❤️', '😂', '🥰', '✨'])
                  ChoiceChip(
                    label: Text(icon, style: font(22)),
                    selected: r['reaction'] == icon,
                    onSelected: (on) {
                      r['reaction'] = on ? icon : null;
                      q.save();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: Icon(saved ? Icons.check : Icons.bookmark_add_outlined),
              label: Text(
                context.tr(saved ? 'In your scrapbook' : 'Save as a memory'),
              ),
              onPressed: saved
                  ? null
                  : () {
                      q.data['memories'].insert(0, <String, dynamic>{
                        'id': id,
                        'title': widget.text,
                        'body':
                            "${r['a']}\n${r['one']}\n\n${r['b']}\n${r['two']}",
                        'date': r['date'],
                        'type': 'memory',
                      });
                      q.award('memory:$id', 15);
                    },
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('Done')),
            ),
          ] else if (pass) ...[
            Text(
              context.tr('Pass the device to {name}', {
                'name': displayName(q.b),
              }),
              style: font(22),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              context.tr(
                'The first answer is hidden. You’ll see both after your turn.',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => setState(() => ready = true),
              child: Text(context.tr('I’m {name}', {'name': displayName(q.b)})),
            ),
          ] else ...[
            Text(
              context.tr('{name}, your turn', {
                'name': displayName(first == null ? q.a : q.b),
              }),
              style: font(18),
            ),
            const SizedBox(height: 14),
            TextField(
              key: ValueKey(ready),
              controller: field,
              minLines: 3,
              maxLines: 6,
              maxLength: 800,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                hintText: context.tr('Write your answer…'),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => lock(q),
              child: Text(
                context.tr(
                  first == null ? 'Hide & pass' : 'Reveal both answers',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              context.tr(
                'Both answers stay in your shared history on this device. Leaving before the reveal discards this round.',
              ),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('Skip for now')),
            ),
          ],
        ], width: 540),
      ),
    );
  }
}

class Library extends ConsumerStatefulWidget {
  const Library({super.key});
  @override
  ConsumerState<Library> createState() => _LibraryState();
}

class _LibraryState extends ConsumerState<Library> {
  String filter = 'All';
  String search = '';
  final field = TextEditingController();
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final List history = q.data['history'], likes = q.data['likes'];
    final items = questions
        .where(
          (e) =>
              (filter == 'All' ||
                  filter == 'In my language' &&
                      translations.containsKey(e.text) ||
                  e.category == filter ||
                  filter == 'Favorites' && likes.contains(e.text)) &&
              context.tr(e.text).toLowerCase().contains(search),
        )
        .toList();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('Question library')),
          bottom: TabBar(
            tabs: [
              Tab(text: context.tr('Browse')),
              Tab(text: context.tr('History')),
              Tab(text: context.tr('Create')),
            ],
          ),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: TabBarView(
                children: [
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: context.tr('Search questions'),
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                          onChanged: (s) =>
                              setState(() => search = s.trim().toLowerCase()),
                        ),
                      ),
                      SizedBox(
                        height: 46,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            for (final category in {
                              'All',
                              'Favorites',
                              if (q.language != 'en') 'In my language',
                              ...questions.map((e) => e.category),
                            })
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(context.tr(category)),
                                  selected: category == filter,
                                  onSelected: (_) =>
                                      setState(() => filter = category),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: items.isEmpty
                            ? Center(
                                child: Text(
                                  context.tr('No questions here yet.'),
                                ),
                              )
                            : ListView.builder(
                                itemCount: items.length,
                                itemBuilder: (ctx, i) {
                                  final e = items[i];
                                  final liked = likes.contains(e.text);
                                  return ListTile(
                                    title: Text(
                                      context.tr(e.text),
                                      style: font(16),
                                    ),
                                    subtitle: Text(context.tr(e.category)),
                                    onTap: () => ask(
                                      context,
                                      context.tr(e.text),
                                      source: e.text,
                                    ),
                                    trailing: IconButton(
                                      tooltip: liked
                                          ? context.tr('Unfavorite')
                                          : context.tr('Favorite'),
                                      icon: Icon(
                                        liked
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        color: rose,
                                      ),
                                      onPressed: () {
                                        liked
                                            ? likes.remove(e.text)
                                            : likes.add(e.text);
                                        q.save();
                                      },
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                  history.isEmpty
                      ? Center(
                          child: Text(
                            context.tr(
                              'Your revealed answers will appear here.',
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: history.length,
                          itemBuilder: (ctx, i) {
                            final e = history[i];
                            return ListTile(
                              title: Text(
                                e['source'] == null
                                    ? e['text']
                                    : context.tr(e['source']),
                              ),
                              subtitle: Text(e['date']),
                              onTap: () => ask(
                                context,
                                e['source'] == null
                                    ? e['text']
                                    : context.tr(e['source']),
                                past: e,
                              ),
                              trailing: IconButton(
                                tooltip: context.tr('Delete answers'),
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  if (await confirm(
                                    context,
                                    context.tr('Delete answers?'),
                                    context.tr(
                                      'Any copies saved in Memories will remain.',
                                    ),
                                    context.tr('Delete'),
                                  )) {
                                    history.remove(e);
                                    q.save();
                                  }
                                },
                              ),
                            );
                          },
                        ),
                  page([
                    Text(
                      context.tr('Ask each other anything'),
                      style: font(24),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: field,
                      maxLength: 180,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: context.tr('Your question…'),
                      ),
                    ),
                    FilledButton(
                      onPressed: () {
                        if (field.text.trim().isNotEmpty) {
                          ask(context, field.text.trim());
                        }
                      },
                      child: Text(context.tr('Answer together')),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
