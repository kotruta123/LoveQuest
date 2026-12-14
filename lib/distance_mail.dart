part of 'distance.dart';

const _types = <String, (String, IconData)>{
  'note': ('Postcard', Icons.markunread_outlined),
  'letter': ('Love letter', Icons.mail_outline),
  'capsule': ('Time capsule', Icons.lock_clock),
  'memory': ('Memory', Icons.photo_outlined),
  'playlist': ('Music link', Icons.music_note),
  'date': ('Date or call', Icons.event),
  'movie': ('Movie night', Icons.movie_outlined),
  'trip': ('Shared trip', Icons.flight_takeoff),
  'reunion': ('Reunion', Icons.favorite),
  'available': ('Available until', Icons.access_time),
  'hug': ('Hug', Icons.diversity_1),
  'gift': ('Gift', Icons.card_giftcard),
  'kiss': ('Kiss', Icons.favorite_rounded),
  'thinking': ('Thinking of you', Icons.auto_awesome),
};
const _planned = {'available', 'date', 'trip', 'movie', 'reunion'};

String _when(BuildContext context, String iso) {
  final t = DateTime.parse(iso).toLocal();
  return '${MaterialLocalizations.of(context).formatMediumDate(t)} · ${TimeOfDay.fromDateTime(t).format(context)} ${t.timeZoneName}';
}

String _remaining(String iso) {
  final d = DateTime.parse(iso).difference(DateTime.now());
  if (d.isNegative) return 'Passed';
  if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h left';
  if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m left';
  return d.inMinutes < 1 ? 'Now' : '${d.inMinutes}m left';
}

String _localClock(String body) {
  final zone = RegExp(r'^\[UTC([+-]\d{1,4})\]').firstMatch(body);
  if (zone == null) return '';
  final minutes = int.parse(zone[1]!);
  if (minutes.abs() > 14 * 60) return '';
  final clock = DateTime.now().toUtc().add(Duration(minutes: minutes));
  String two(int v) => v.toString().padLeft(2, '0');
  return 'At the shared offset • ${two(clock.hour)}:${two(clock.minute)}';
}

String _description(String body) =>
    body.replaceFirst(RegExp(r'^\[UTC[+-]\d{1,4}\]\s*'), '');

class _Composer extends StatefulWidget {
  final String? kind;
  final _Data? draft;
  final String keyName;
  final String partner;
  final bool Function() active;
  const _Composer({
    this.kind,
    this.draft,
    required this.partner,
    required this.keyName,
    required this.active,
  });
  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  late String kind;
  late TextEditingController caption;
  DateTime? delivery, meeting;
  String? error, photo;
  bool processing = false;
  bool get planned => _planned.contains(kind);
  bool get requiredSchedule => kind == 'capsule';
  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    kind = d?['kind'] ?? widget.kind ?? 'note';
    caption = TextEditingController(text: _description(d?['body'] ?? ''));
    delivery = DateTime.tryParse(d?['delivery_time'] ?? '')?.toLocal();
    meeting = DateTime.tryParse(d?['meeting_time'] ?? '')?.toLocal();
    photo = d?['photo_data'];
  }

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }

  Future<void> chooseTime(bool send) async {
    final now = DateTime.now();
    final value = send ? delivery : meeting;
    final initial = value != null && value.isAfter(now)
        ? value
        : now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateUtils.dateOnly(now),
      lastDate: DateTime(now.year + 20, now.month, now.day),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (send) {
        delivery = picked;
      } else {
        meeting = picked;
      }
    });
  }

  Future<void> pickPhoto() async {
    setState(() {
      processing = true;
      error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 180,
        maxHeight: 180,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 8000000) throw const FormatException();
      final buffer = await ui.ImmutableBuffer.fromUint8List(
        await file.readAsBytes(),
      );
      final codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (int w, int h) {
          final ratio = math.min(1, 175 / math.max(w, h));
          return ui.TargetImageSize(
            width: math.max(1, (w * ratio).round()),
            height: math.max(1, (h * ratio).round()),
          );
        },
      );
      try {
        final frame = await codec.getNextFrame();
        final image = frame.image;
        try {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          if (png == null ||
              png.lengthInBytes > 131072 ||
              image.width > 512 ||
              image.height > 512) {
            throw const FormatException();
          }
          if (mounted) {
            setState(
              () => photo = base64Encode(
                png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
              ),
            );
          }
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Choose a smaller photo in a supported format.');
      }
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  _Data payload() {
    final offset = DateTime.now().timeZoneOffset.inMinutes;
    final prefix = kind == 'available'
        ? '[UTC${offset >= 0 ? '+' : ''}$offset] '
        : '';
    return {
      'kind': kind,
      'body': prefix + caption.text.trim(),
      'meeting_time': planned ? meeting?.toUtc().toIso8601String() : null,
      'delivery_time': delivery?.toUtc().toIso8601String(),
      'photo_data': kind == 'memory' ? photo : null,
    };
  }

  Future<void> save() async {
    final box = Hive.box<String>('hugshuffle');
    if (box.containsKey(widget.keyName) &&
        !await confirm(
          context,
          'Replace saved draft?',
          'This replaces the previous draft for this pairing.',
          'Replace',
        )) {
      return;
    }
    if (!mounted || !widget.active()) return;
    final phrase = await passphrase(
      context,
      'Protect local draft',
      create: true,
    );
    if (!mounted || phrase == null || !widget.active()) return;
    final saved = await busy(context, () async {
      final encrypted = await seal(
        jsonEncode(payload()),
        phrase,
        widget.keyName,
      );
      if (!mounted || !widget.active()) return false;
      await box.put(widget.keyName, encrypted);
      return true;
    });
    if (mounted && saved == true) Navigator.pop(context, {'saved': true});
  }

  Future<void> send() async {
    final now = DateTime.now();
    String? reason;
    if (caption.text.trim().isEmpty) {
      reason = 'Write a message before sending.';
    } else if (delivery != null && !delivery!.isAfter(now)) {
      reason = 'Choose a future delivery time.';
    } else if (requiredSchedule && delivery == null) {
      reason = 'Choose an opening time.';
    } else if (planned &&
        (meeting == null || !meeting!.isAfter(delivery ?? now))) {
      reason = 'Choose a time after delivery for this plan.';
    } else if (!widget.active()) {
      reason = 'Your connection changed. Close this screen.';
    }
    if (reason != null) {
      setState(() => error = reason);
      return;
    }
    if (!await confirm(
      context,
      'Share with ${widget.partner}?',
      'This sends the text and any selected photo to your shared online space. Only share with permission.',
      'Send',
    )) {
      return;
    }
    if (mounted && widget.active()) Navigator.pop(context, payload());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('To ${widget.partner}')),
    body: SafeArea(
      child: AbsorbPointer(
        absorbing: processing,
        child: page([
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final e in _types.entries.take(10))
                ChoiceChip(
                  label: Text(e.value.$1),
                  selected: kind == e.key,
                  onSelected: (_) => setState(() {
                    kind = e.key;
                    error = null;
                  }),
                ),
            ],
          ),
          _space,
          if (kind == 'available')
            const Text(
              'By sending this, you share your current UTC offset and availability end time. No location or automatic status is shared.',
            ),
          if (kind == 'memory') ...[
            if (photo != null) Image.memory(base64Decode(photo!), height: 170),
            TextButton.icon(
              icon: const Icon(Icons.image_outlined),
              onPressed: photo == null
                  ? pickPhoto
                  : () => setState(() => photo = null),
              label: Text(photo == null ? 'Add small photo' : 'Remove photo'),
            ),
          ],
          if (processing) const LinearProgressIndicator(),
          _space,
          TextField(
            controller: caption,
            minLines: 3,
            maxLines: 7,
            maxLength: 1150,
            decoration: InputDecoration(
              labelText: kind == 'playlist' ? 'Music link and note' : 'Message',
            ),
          ),
          if (planned)
            ListTile(
              title: Text(
                kind == 'available' ? 'Available until' : 'Plan starts',
              ),
              subtitle: Text(
                meeting == null
                    ? 'Choose a time'
                    : _when(context, meeting!.toIso8601String()),
              ),
              leading: const Icon(Icons.event),
              onTap: () => chooseTime(false),
            ),
          ListTile(
            title: Text(requiredSchedule ? 'Open on' : 'Deliver'),
            subtitle: Text(
              delivery == null
                  ? requiredSchedule
                        ? 'Choose a time'
                        : 'Immediately'
                  : _when(context, delivery!.toIso8601String()),
            ),
            leading: const Icon(Icons.schedule),
            onTap: () => chooseTime(true),
            trailing: delivery != null && !requiredSchedule
                ? IconButton(
                    tooltip: 'Deliver now',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => delivery = null),
                  )
                : null,
          ),
          const Text(
            'Choose times on your local clock. Your partner sees the same moment in their time zone.',
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          _space,
          FilledButton(
            onPressed: send,
            child: Text(
              delivery == null ? 'Review & send' : 'Review & schedule',
            ),
          ),
          if (Hive.isBoxOpen('hugshuffle')) ...[
            OutlinedButton(
              onPressed: save,
              child: const Text('Save encrypted draft'),
            ),
            const Text(
              'One local draft per pairing. Saved drafts never send automatically. Reopen from Postcards or Plans after reconnecting.',
            ),
          ],
        ], width: 580),
      ),
    ),
  );
}
