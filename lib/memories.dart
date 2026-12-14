import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'recap_card.dart';
import 'scrapbook_export.dart';
import 'scrapbook_media.dart';

typedef _Entry = Map<String, dynamic>;

enum _Book {
  memory('Timeline', 'memory', Icons.photo_library_rounded, Color(0xFFFFDBE7)),
  letter('Letters', 'letter', Icons.mark_email_read_rounded, Color(0xFFFFE6C9)),
  capsule(
    'Capsules',
    'capsule',
    Icons.hourglass_top_rounded,
    Color(0xFFE2DBFF),
  );

  final String label;
  final String singular;
  final IconData icon;
  final Color color;
  const _Book(this.label, this.singular, this.icon, this.color);
}

String _day(DateTime date) => date.toIso8601String().substring(0, 10);
String get _today => _day(DateTime.now());
String _dateText(BuildContext context, String iso) =>
    MaterialLocalizations.of(context).formatShortDate(DateTime.parse(iso));
_Book _book(_Entry entry) => _Book.values.firstWhere(
  (type) => type.name == entry['type'],
  orElse: () => _Book.memory,
);

bool _sealed(_Entry entry) => sealedEntry(entry, DateTime.now());

String _arrival(BuildContext context, String value) {
  final time = DateTime.parse(value);
  return '${_dateText(context, value)} at ${TimeOfDay.fromDateTime(time).format(context)}';
}

String _caption(BuildContext context, _Entry entry) {
  final labels = [
    _dateText(context, entry['date']),
    if (entry['album'] != null) entry['album'] as String,
    if (_book(entry) == _Book.letter) 'From ${entry['author']}',
    if (_sealed(entry) && _book(entry) == _Book.capsule)
      canOpen(entry, DateTime.now())
          ? 'Ready to open'
          : 'Opens ${_dateText(context, entry['opens'])}',
    if (_sealed(entry) && _book(entry) == _Book.letter)
      'Arrives ${_arrival(context, entry['delivery'])}',
    if (!_sealed(entry)) ...[
      if (entry['location'] != null) entry['location'],
      if (entry['voice'] != null) 'Voice',
      if (entry['video'] != null) 'Video',
      if (entry['reaction'] != null) entry['reaction'],
    ],
  ];
  return labels.join('  •  ');
}

class Memories extends StatefulWidget {
  const Memories({
    super.key,
    required this.data,
    required this.save,
    required this.award,
  });
  final Map<String, dynamic> data;
  final VoidCallback save;
  final void Function(String key, int xp) award;

  @override
  State<Memories> createState() => _MemoriesState();
}

class _MemoriesState extends State<Memories> {
  _Book book = _Book.memory;
  bool favorites = false;
  String? album;
  final search = TextEditingController();
  Timer? clock;

  List<_Entry> get entries =>
      ((widget.data['memories'] ??= <_Entry>[]) as List).cast<_Entry>();
  List<String> get names => [
    widget.data['a'] as String,
    widget.data['b'] as String,
  ];

  @override
  void initState() {
    super.initState();
    // Refresh delivery badges as the local clock advances.
    clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    search.dispose();
    clock?.cancel();
    super.dispose();
  }

  void toggle(_Entry entry) {
    setState(() => entry['favorite'] = entry['favorite'] != true);
    widget.save();
  }

  void clear() {
    favorites = false;
    album = null;
    search.clear();
  }

  Future<void> edit([_Entry? original]) async {
    final used = entries
        .where((e) => e != original)
        .fold<int>(
          0,
          (sum, entry) => sum + ((entry['photo'] as String?)?.length ?? 0),
        );
    final entry = await Navigator.of(context).push<_Entry>(
      MaterialPageRoute(
        builder: (_) => _Editor(
          book: original == null ? book : _book(original),
          names: names,
          albums:
              entries
                  .map((e) => e['album'])
                  .whereType<String>()
                  .toSet()
                  .toList()
                ..sort(),
          original: original,
          used: used,
          mediaUsed: mediaUsage(entries.where((e) => e != original)),
        ),
      ),
    );
    if (!mounted || entry == null) return;
    if (original == null) {
      setState(() {
        clear();
        entries.insert(0, entry);
      });
      widget.award('memory:${entry['id']}', 15);
    } else {
      setState(() => entries[entries.indexOf(original)] = entry);
      widget.save();
    }
  }

  Future<void> view(_Entry entry) async {
    final outcome = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => _Reader(
          entry: entry,
          onFavorite: () => toggle(entry),
          onChange: () {
            if (mounted) setState(() {});
            widget.save();
          },
        ),
      ),
    );
    if (!mounted) return;
    if (outcome == 'edit') await edit(entry);
    if (outcome == 'delete') {
      setState(() => entries.remove(entry));
      widget.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = entries.where((e) => _book(e) == book).toList();
    final query = search.text.toLowerCase().trim();
    final albums =
        all.map((e) => e['album']).whereType<String>().toSet().toList()..sort();
    final filter = albums.contains(album) ? album : null;
    final shown =
        all.where((e) {
          if (filter != null && e['album'] != filter) return false;
          if (favorites && e['favorite'] != true) return false;
          final searchable = [
            e['title'],
            e['date'],
            if (!_sealed(e)) e['body'],
            e['author'] ?? '',
            e['album'] ?? '',
            if (!_sealed(e)) e['tags'] ?? '',
            if (!_sealed(e)) e['location'] ?? '',
          ];
          return searchable.join(' ').toLowerCase().contains(query);
        }).toList()..sort((a, b) {
          final byDate = (b['date'] as String).compareTo(a['date']);
          return byDate != 0
              ? byDate
              : b['id'].toString().compareTo(a['id'].toString());
        });
    final available = entries.where((e) => !_sealed(e)).toList();
    final today = _today;
    final flashback = available
        .where(
          (e) =>
              e['date'] != today &&
              (e['date'] as String).endsWith(today.substring(4)),
        )
        .firstOrNull;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1050),
        child: ListView.builder(
          key: ValueKey(book),
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 48),
          itemCount: shown.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Memories',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (available.isNotEmpty)
                        TextButton.icon(
                          onPressed: () async {
                            final selected = await Navigator.push<_Entry>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _Recap(entries: available),
                              ),
                            );
                            if (mounted && selected != null) view(selected);
                          },
                          icon: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                          ),
                          label: const Text('Yearly recap'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final section in _Book.values)
                        ChoiceChip(
                          showCheckmark: false,
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 2,
                          ),
                          label: Text(section.label),
                          selected: section == book,
                          onSelected: (_) => setState(() {
                            book = section;
                            clear();
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (book == _Book.memory &&
                      flashback != null &&
                      query.isEmpty &&
                      !favorites &&
                      filter == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        tileColor: theme.colorScheme.secondaryContainer,
                        title: const Text('On this day'),
                        subtitle: Text(
                          flashback['title'],
                          overflow: TextOverflow.ellipsis,
                        ),
                        leading: const Icon(Icons.history_rounded),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => view(flashback),
                      ),
                    ),
                  if (all.isEmpty)
                    _BlankPage(book: book)
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: search,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              isDense: true,
                              prefixIcon: const Icon(Icons.search_rounded),
                              hintText: 'Search ${book.label.toLowerCase()}',
                              suffixIcon: search.text.isEmpty
                                  ? null
                                  : IconButton(
                                      onPressed: () => setState(search.clear),
                                      tooltip: 'Clear search',
                                      icon: const Icon(Icons.close_rounded),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (shown.any((e) => !_sealed(e)))
                          IconButton(
                            tooltip: 'Export filtered entries',
                            icon: const Icon(Icons.file_download_outlined),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ScrapbookExport(items: shown),
                              ),
                            ),
                          ),
                        IconButton(
                          tooltip: favorites ? 'Show all' : 'Favorites only',
                          onPressed: () =>
                              setState(() => favorites = !favorites),
                          icon: Icon(
                            favorites ? Icons.favorite : Icons.favorite_border,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    if (albums.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 8,
                          children: [
                            for (final name in albums)
                              ChoiceChip(
                                label: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                selected: name == filter,
                                onSelected: (chosen) => setState(
                                  () => album = chosen ? name : null,
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                  Align(
                    alignment: all.isEmpty
                        ? Alignment.center
                        : Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: edit,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(switch (book) {
                        _Book.memory => 'Add memory',
                        _Book.letter => 'Write a letter',
                        _Book.capsule => 'Make a time capsule',
                      }),
                    ),
                  ),
                  if (all.isNotEmpty && shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(28),
                      child: Center(
                        child: TextButton(
                          onPressed: () => setState(clear),
                          child: const Text('No matches · Clear filters'),
                        ),
                      ),
                    ),
                ],
              );
            }
            final entry = shown[i - 1];
            final date = DateTime.parse(entry['date']);
            final monthLabel = MaterialLocalizations.of(
              context,
            ).formatMonthYear;
            final newMonth =
                i == 1 ||
                monthLabel(DateTime.parse(shown[i - 2]['date'])) !=
                    monthLabel(date);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (newMonth)
                  Padding(
                    padding: const EdgeInsets.only(top: 24, bottom: 6),
                    child: Text(
                      monthLabel(date),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                _EntryCard(
                  entry: entry,
                  read: () => view(entry),
                  favorite: () => toggle(entry),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BlankPage extends StatelessWidget {
  const _BlankPage({required this.book});
  final _Book book;
  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (book) {
      _Book.memory => (
        'Your story starts here',
        'Keep a photo, an inside joke or a little moment you want to revisit.',
      ),
      _Book.letter => (
        'Love, in your words',
        'Leave a note for your partner to read here on this device.',
      ),
      _Book.capsule => (
        'A gift for future you',
        'Capture your predictions and plans, then pick a day to open them together.',
      ),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 36, 12, 22),
      child: Column(
        children: [
          SizedBox(
            width: 160,
            height: 136,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final front in [false, true])
                  Transform.translate(
                    offset: Offset(front ? 17 : -17, front ? 3 : -5),
                    child: Transform.rotate(
                      angle: front ? .14 : -.22,
                      child: Container(
                        width: 91,
                        height: 106,
                        padding: const EdgeInsets.fromLTRB(6, 6, 6, 20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          color: Colors.white,
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x253E1548),
                              blurRadius: 12,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ColoredBox(
                          color: front ? book.color : const Color(0xFFFFECC9),
                          child: Icon(
                            front ? book.icon : Icons.sunny,
                            size: 45,
                            color: front
                                ? const Color(0xFFC9446F)
                                : Colors.amber,
                          ),
                        ),
                      ),
                    ),
                  ),
                const Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 24,
                    color: Colors.amber,
                  ),
                ),
                const Positioned(
                  bottom: 8,
                  left: 14,
                  child: Icon(
                    Icons.favorite_rounded,
                    size: 28,
                    color: Color(0xFFE54070),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 370),
            child: Text(body, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.read,
    required this.favorite,
  });
  final _Entry entry;
  final VoidCallback read;
  final VoidCallback favorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sealed = _sealed(entry);
    final type = _book(entry);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: read,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 4, 16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox.square(
                  dimension: 60,
                  child: !sealed && entry['photo'] != null
                      ? Image.memory(
                          base64Decode(entry['photo']),
                          fit: BoxFit.cover,
                          cacheWidth: 144,
                        )
                      : ColoredBox(
                          color: type.color,
                          child: Icon(
                            sealed ? Icons.lock_clock_rounded : type.icon,
                            color: const Color(0xFF753558),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry['title'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _caption(context, entry),
                      style: theme.textTheme.bodySmall,
                    ),
                    if (!sealed && entry['body'] != '')
                      Text(
                        entry['body'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: entry['favorite'] == true
                    ? 'Remove from favorites'
                    : 'Add to favorites',
                onPressed: favorite,
                icon: Icon(
                  entry['favorite'] == true
                      ? Icons.favorite_rounded
                      : Icons.favorite_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Always re-encode. Original EXIF, including GPS coordinates, stays outside the app.
Future<Uint8List> _compressPhoto(XFile file) async {
  if (await file.length() > 10000000) {
    throw const FormatException('Choose a photo smaller than 10 MB.');
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(
    await file.readAsBytes(),
  );
  try {
    final source = await ui.ImageDescriptor.encoded(buffer);
    try {
      if (source.width * source.height > 25000000) {
        throw const FormatException('Choose a smaller photo.');
      }
      for (final limit in [960, 640, 440, 300]) {
        final scale = math.min(
          1.0,
          limit / math.max(source.width, source.height),
        );
        final codec = await source.instantiateCodec(
          targetWidth: math.max(1, (source.width * scale).round()),
          targetHeight: math.max(1, (source.height * scale).round()),
        );
        try {
          final frame = await codec.getNextFrame();
          try {
            final data = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (data != null && data.lengthInBytes <= 500000) {
              return data.buffer.asUint8List(
                data.offsetInBytes,
                data.lengthInBytes,
              );
            }
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      }
    } finally {
      source.dispose();
    }
  } finally {
    buffer.dispose();
  }
  throw const FormatException(
    'Could not shrink this photo. Try a smaller one.',
  );
}

class _Editor extends StatefulWidget {
  const _Editor({
    required this.book,
    required this.original,
    required this.names,
    required this.albums,
    required this.used,
    required this.mediaUsed,
  });
  final _Book book;
  final _Entry? original;
  final List<String> names;
  final List<String> albums;
  final int used, mediaUsed;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.original?['title']);
  late final body = TextEditingController(text: widget.original?['body']);
  late final album = TextEditingController(text: widget.original?['album']);
  late final tags = TextEditingController(text: widget.original?['tags']);
  late final location = TextEditingController(
    text: widget.original?['location'],
  );
  late String? voice = widget.original?['voice'];
  late String? video = widget.original?['video'];
  late String? videoType = widget.original?['videoType'];
  String? delivery;
  late String date = widget.original?['date'] ?? _today;
  late String author = widget.original?['author'] ?? widget.names.first;
  late String? photo = widget.original?['photo'];
  late int paper = widget.original?['paper'] ?? 0;
  String? opens;
  bool loading = false;

  @override
  void dispose() {
    location.dispose();
    album.dispose();
    tags.dispose();
    title.dispose();
    body.dispose();
    super.dispose();
  }

  bool get capsule => widget.book == _Book.capsule;
  bool get letter => widget.book == _Book.letter;

  void error(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> pickPhoto() async {
    setState(() => loading = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final encoded = base64Encode(await _compressPhoto(file));
      if (!mounted) return;
      if (encoded.length + widget.used > 2666664) {
        error('Your 2 MB photo album is full. Remove an older photo first.');
        return;
      }
      setState(() => photo = encoded);
    } on FormatException catch (e) {
      if (mounted) error(e.message);
    } catch (_) {
      if (mounted) {
        error('Could not add this photo. Check photo access or try a JPEG.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pickVideo() async {
    final allowed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add a short video?'),
        content: const Text(
          'Choose a clip up to 30 seconds and 5 MB. Keep everyone’s permission in mind. Original video files can contain location or other metadata. This clip stays on this device unless you export all local data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Choose video'),
          ),
        ],
      ),
    );
    if (!mounted || allowed != true) return;
    setState(() => loading = true);
    try {
      final clip = await pickClip(
        mediaLimit - widget.mediaUsed - attachmentSize(voice),
      );
      if (clip != null && mounted) {
        setState(() {
          video = clip.bytes;
          videoType = clip.mime;
        });
      }
    } on FormatException catch (e) {
      if (mounted) error(e.message);
    } catch (_) {
      if (mounted) error('This clip cannot be played. Try a short MP4 video.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> recordVoice() async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const RecordSheet(),
    );
    if (!mounted || note == null) return;
    if (widget.mediaUsed + attachmentSize(note) + attachmentSize(video) >
        mediaLimit) {
      error(
        'The 8 MB audio and video library is full. Remove a clip and retry.',
      );
      return;
    }
    setState(() => voice = note);
  }

  Future<void> scheduleLetter() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      helpText: 'Deliver locally on',
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: DateTime(now.year + 100),
    );
    if (!mounted || selected == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (!mounted || time == null) return;
    final when = selected.copyWith(hour: time.hour, minute: time.minute);
    if (!when.isAfter(DateTime.now())) {
      error('Choose a future delivery time.');
      return;
    }
    setState(() => delivery = when.toIso8601String());
  }

  Future<void> chooseDate() async {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final selected = await showDatePicker(
      context: context,
      helpText: capsule ? 'Open this capsule on' : 'When was this?',
      initialDate: capsule
          ? (opens == null ? tomorrow : DateTime.parse(opens!))
          : DateTime.parse(date),
      firstDate: capsule ? tomorrow : DateTime(1900),
      lastDate: capsule ? DateTime(now.year + 100) : now,
    );
    if (selected != null && mounted) {
      setState(() {
        if (capsule) {
          opens = _day(selected);
        } else {
          date = _day(selected);
        }
      });
    }
  }

  void submit() {
    if (!form.currentState!.validate()) return;
    if (capsule && (opens == null || opens!.compareTo(_today) <= 0)) {
      error('Choose an opening date after today.');
      return;
    }
    Navigator.pop<_Entry>(context, {
      ...?widget.original,
      'id':
          widget.original?['id'] ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      'type': widget.book.name,
      'date': date,
      'title': title.text.trim(),
      'body': body.text.trim(),
      'photo': photo,
      'video': video,
      'videoType': videoType,
      'voice': voice,
      if (!capsule && !letter)
        'location': location.text.trim().isEmpty ? null : location.text.trim(),
      if (letter) 'delivery': delivery,
      if (capsule) 'opened': false,
      if (!capsule && !letter)
        'album': album.text.trim().isEmpty ? null : album.text.trim(),
      if (!capsule && !letter) 'tags': tags.text.trim(),
      if (letter) 'author': author,
      if (letter) 'paper': paper,
      if (capsule) 'opens': opens,
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verb = widget.original != null ? 'Edit' : 'New';
    final noun = widget.book.singular;
    return Scaffold(
      appBar: AppBar(title: Text('$verb $noun')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Form(
              key: form,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (letter) ...[
                      Text('From', style: theme.textTheme.titleSmall),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final name in {author, ...widget.names})
                            ChoiceChip(
                              label: Text(name),
                              selected: author == name,
                              onSelected: (_) => setState(() => author = name),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('Stationery', style: theme.textTheme.titleSmall),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (index, option) in _papers.indexed)
                            ChoiceChip(
                              avatar: CircleAvatar(backgroundColor: option.$2),
                              label: Text(option.$1),
                              selected: paper == index,
                              onSelected: (_) => setState(() => paper = index),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    TextFormField(
                      controller: title,
                      maxLength: 120,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        hintText: capsule
                            ? 'Our wishes for next year'
                            : letter
                            ? 'A little thank you'
                            : 'Our first picnic',
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Give this $noun a title.'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    if (letter)
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: body,
                        builder: (_, value, _) => value.text.isNotEmpty
                            ? const SizedBox.shrink()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Start with a prompt',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      for (final (name, text) in const [
                                        (
                                          'Appreciation',
                                          'Something I love about you that I rarely say is ',
                                        ),
                                        (
                                          'Anniversary',
                                          'If I could frame one moment from this year, it would be ',
                                        ),
                                        (
                                          'Encouragement',
                                          'I see how much effort you put into ',
                                        ),
                                        (
                                          'Birthday',
                                          'This year I hope you get to ',
                                        ),
                                        (
                                          'Good morning',
                                          'Before your day gets busy, I want you to know ',
                                        ),
                                        (
                                          'Good night',
                                          'Before I fall asleep, I keep thinking about ',
                                        ),
                                        (
                                          'Valentine',
                                          'Today I want to celebrate the way you ',
                                        ),
                                        (
                                          'Apology',
                                          'I’m sorry for how I handled ',
                                        ),
                                        (
                                          'Long distance',
                                          'When we meet again, the very first thing I want to do is ',
                                        ),
                                      ])
                                        ActionChip(
                                          label: Text(name),
                                          onPressed: () =>
                                              setState(() => body.text = text),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              ),
                      ),
                    TextFormField(
                      controller: body,
                      minLines: 4,
                      maxLines: 12,
                      maxLength: 3000,
                      decoration: InputDecoration(
                        alignLabelWithHint: true,
                        labelText: capsule
                            ? 'To our future selves'
                            : letter
                            ? 'Your message'
                            : 'What happened?',
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      validator: (value) =>
                          (value ?? '').trim().isEmpty &&
                              photo == null &&
                              voice == null &&
                              video == null
                          ? 'Write a few words or attach something.'
                          : null,
                    ),
                    if (!capsule && !letter) ...[
                      TextField(
                        controller: album,
                        maxLength: 36,
                        decoration: InputDecoration(
                          labelText: 'Album (optional)',
                          hintText: 'Weekend trips',
                          suffixIcon: widget.albums.isEmpty
                              ? null
                              : PopupMenuButton<String>(
                                  tooltip: 'Choose existing album',
                                  icon: const Icon(
                                    Icons.arrow_drop_down_rounded,
                                  ),
                                  onSelected: (name) => album.text = name,
                                  itemBuilder: (_) => [
                                    for (final name in widget.albums)
                                      PopupMenuItem(
                                        value: name,
                                        child: Text(name),
                                      ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: tags,
                        maxLength: 100,
                        decoration: const InputDecoration(
                          labelText: 'Tags (optional)',
                          hintText: 'Picnic, summer, lakeside',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: location,
                        maxLength: 70,
                        decoration: const InputDecoration(
                          labelText: 'Place label (optional)',
                          hintText: 'Our favorite café',
                        ),
                      ),
                    ],
                    if (letter) ...[
                      OutlinedButton.icon(
                        icon: const Icon(Icons.schedule_send_outlined),
                        onPressed: scheduleLetter,
                        label: Text(
                          delivery == null
                              ? 'Schedule delivery'
                              : 'Delivers ${_arrival(context, delivery!)}',
                        ),
                      ),
                      if (delivery != null) ...[
                        const Text(
                          'The title and sender remain visible. Contents appear here at the selected local time. The clock and device files can be changed.',
                        ),
                        TextButton(
                          onPressed: () => setState(() => delivery = null),
                          child: const Text('Remove schedule'),
                        ),
                      ],
                    ],
                    if (!letter)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.edit_calendar_rounded),
                        label: Text(
                          capsule
                              ? (opens == null
                                    ? 'Choose opening date'
                                    : 'Opens ${_dateText(context, opens!)}')
                              : _dateText(context, date),
                        ),
                        onPressed: chooseDate,
                      ),
                    const SizedBox(height: 8),
                    if (photo != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.memory(
                          base64Decode(photo!),
                          height: 195,
                          fit: BoxFit.contain,
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Remove photo'),
                        onPressed: loading
                            ? null
                            : () => setState(() => photo = null),
                      ),
                    ] else
                      OutlinedButton.icon(
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(loading ? 'Preparing photo…' : 'Add photo'),
                        onPressed: loading ? null : pickPhoto,
                      ),
                    const SizedBox(height: 8),
                    if (voice != null) ...[
                      VoicePlayer(key: ObjectKey(voice), voice: voice!),
                      TextButton(
                        onPressed: loading
                            ? null
                            : () => setState(() => voice = null),
                        child: const Text('Remove voice note'),
                      ),
                    ] else
                      OutlinedButton.icon(
                        onPressed: loading ? null : recordVoice,
                        icon: const Icon(Icons.mic_none_rounded),
                        label: const Text('Add voice note'),
                      ),
                    if (video != null) ...[
                      ClipViewer(
                        key: ObjectKey(video),
                        video: video!,
                        type: videoType!,
                      ),
                      TextButton(
                        onPressed: loading
                            ? null
                            : () => setState(() {
                                video = null;
                                videoType = null;
                              }),
                        child: const Text('Remove video'),
                      ),
                    ] else
                      OutlinedButton.icon(
                        onPressed: loading ? null : pickVideo,
                        icon: const Icon(Icons.video_library_outlined),
                        label: const Text('Add short video'),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      '${((mediaLimit - widget.mediaUsed - attachmentSize(voice) - attachmentSize(video)) / 1000000).toStringAsFixed(2)} MB available for recordings and video.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      capsule
                          ? 'The title stays visible. Contents are hidden in the app until the opening date. Anyone with access to local storage can read them. You can delete a sealed capsule, but cannot edit it.'
                          : 'Saved only on this device. Both partners can read this $noun here. Photos are resized to fit the 2 MB shared album.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: loading ? null : submit,
                      child: Text(capsule ? 'Seal capsule' : 'Save $noun'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _papers = [
  ('Rose', Color(0xFFFFE2E9)),
  ('Honey', Color(0xFFFFF1CE)),
  ('Sky', Color(0xFFE0F0FF)),
];

class _Reader extends StatefulWidget {
  const _Reader({
    required this.entry,
    required this.onChange,
    required this.onFavorite,
  });
  final VoidCallback onChange;
  final _Entry entry;
  final VoidCallback onFavorite;

  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  Timer? clock;
  @override
  void initState() {
    super.initState();
    if (_sealed(widget.entry)) {
      clock = Timer.periodic(const Duration(seconds: 15), (_) {
        if (mounted) setState(() {});
        if (!_sealed(widget.entry)) clock?.cancel();
      });
    }
  }

  @override
  void dispose() {
    clock?.cancel();
    super.dispose();
  }

  Future<void> confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete this ${_book(widget.entry).singular}?'),
        content: const Text(
          'This removes it from your shared scrapbook permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (mounted && ok == true) Navigator.pop(context, 'delete');
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final book = _book(entry);
    final theme = Theme.of(context);
    final letter = book == _Book.letter;
    final locked = _sealed(entry);
    final color = letter
        ? const Color(0xFF401E39)
        : theme.colorScheme.onSurface;
    return Scaffold(
      appBar: AppBar(
        title: Text(book.label),
        actions: [
          IconButton(
            tooltip: 'Favorite',
            icon: Icon(
              entry['favorite'] == true
                  ? Icons.favorite_rounded
                  : Icons.favorite_outline_rounded,
            ),
            onPressed: () => setState(widget.onFavorite),
          ),
          if (book != _Book.capsule && !locked)
            IconButton(
              onPressed: () => Navigator.pop(context, 'edit'),
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
            ),
          IconButton(
            onPressed: confirmDelete,
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: letter
                        ? _papers[entry['paper'] as int].$2
                        : theme.colorScheme.surfaceContainerLow,
                  ),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        locked ? Icons.lock_clock_outlined : book.icon,
                        color: letter
                            ? const Color(0xFFB1355F)
                            : theme.colorScheme.primary,
                        size: 32,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        entry['title'],
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _caption(context, entry),
                        style: TextStyle(color: color),
                      ),
                      if (!locked &&
                          entry['tags'] != null &&
                          entry['tags'] != '')
                        Text(entry['tags'], style: theme.textTheme.bodySmall),
                      const Divider(height: 36),
                      if (locked) ...[
                        if (letter)
                          Text(
                            'This letter arrives here on ${_arrival(context, entry['delivery'])}.',
                            style: TextStyle(color: color),
                          )
                        else if (canOpen(entry, DateTime.now()))
                          FilledButton.icon(
                            icon: const Icon(Icons.lock_open_rounded),
                            label: const Text('We’re ready · Open together'),
                            onPressed: () => setState(() {
                              entry['opened'] = true;
                              widget.onChange();
                            }),
                          )
                        else
                          Text(
                            'Sealed until ${_dateText(context, entry['opens'])}. ${DateTime.parse(entry['opens']).difference(DateTime.now()).inDays} full days to go. Come back together to read your message.',
                          ),
                      ] else ...[
                        if (entry['video'] != null)
                          ClipViewer(
                            video: entry['video'],
                            type: entry['videoType'],
                          ),
                        if (entry['voice'] != null)
                          VoicePlayer(voice: entry['voice']),
                        if (entry['photo'] != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.memory(
                              base64Decode(entry['photo']),
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        SelectableText(
                          entry['body'],
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: color,
                            height: 1.6,
                            fontStyle: letter
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!locked)
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final reaction in ['❤️', '🥰', '😂', '✨', '🤗'])
                        ChoiceChip(
                          label: Text(
                            reaction,
                            style: const TextStyle(fontSize: 21),
                          ),
                          selected: entry['reaction'] == reaction,
                          onSelected: (on) => setState(() {
                            entry['reaction'] = on ? reaction : null;
                            widget.onChange();
                          }),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Recap extends StatefulWidget {
  const _Recap({required this.entries});
  final List<_Entry> entries;

  @override
  State<_Recap> createState() => _RecapState();
}

class _RecapState extends State<_Recap> {
  String yearOf(_Entry e) => (e['date'] as String).substring(0, 4);
  late final years = widget.entries.map(yearOf).toSet().toList()
    ..sort((a, b) => b.compareTo(a));
  late String year = years.first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = widget.entries.where((e) => yearOf(e) == year).toList()
      ..sort((a, b) => (a['date'] as String).compareTo(b['date']));
    final photos = entries.where((e) => e['photo'] != null);
    final days = entries.map((e) => e['date']).toSet().length;
    final highlights = entries.where((e) => e['favorite'] == true);
    final picks = <_Entry>{...highlights.take(6), entries.first, entries.last};
    return Scaffold(
      appBar: AppBar(title: const Text('Yearly recap')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (years.length > 1)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final item in years)
                      ChoiceChip(
                        label: Text(item),
                        selected: item == year,
                        onSelected: (_) => setState(() => year = item),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE2E9), Color(0xFFE2DBFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 38,
                        color: Color(0xFFA43057),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Our $year',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: const Color(0xFF401E39),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'} across $days ${days == 1 ? 'day' : 'days'}\n${photos.length} ${photos.length == 1 ? 'photo' : 'photos'}  •  ${highlights.length} ${highlights.length == 1 ? 'favorite' : 'favorites'}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF401E39),
                          height: 1.6,
                        ),
                      ),
                      if (photos.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final e in photos.take(8))
                              InkWell(
                                onTap: () => Navigator.pop(context, e),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.memory(
                                    base64Decode(e['photo']),
                                    width: 88,
                                    height: 88,
                                    fit: BoxFit.cover,
                                    semanticLabel: e['title'],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Preview share card'),
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RecapCard(
                      year: int.parse(year),
                      entries: entries.length,
                      days: days,
                      favorites: highlights.length,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Moments to revisit', style: theme.textTheme.titleLarge),
              for (final e in picks)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _book(e).icon,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(e['title']),
                  subtitle: Text(_dateText(context, e['date'])),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(context, e),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
