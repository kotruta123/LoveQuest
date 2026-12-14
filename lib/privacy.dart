import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:share_plus/share_plus.dart';

import 'catalog.dart';
import 'game_decks.dart' show gameTitles;
import 'store.dart';
import 'ui.dart';

/// Each backup and journal is authenticated separately. This prevents swapping
/// two partners' encrypted records, including when they chose the same words.
Future<String> _transform((String, String, String, bool) args) async {
  final (input, password, scope, encrypt) = args;
  final cipher = AesGcm.with256bits();
  final rng = Random.secure();
  final record = encrypt ? null : jsonDecode(input);
  if (!encrypt &&
      (record is! Map ||
          record['format'] != 'HS1' ||
          record['salt'] is! String ||
          record['salt'].length != 24 ||
          record['payload'] is! String ||
          record['payload'].length < 40)) {
    throw const FormatException();
  }
  final salt = encrypt
      ? List<int>.generate(16, (_) => rng.nextInt(256))
      : base64Decode(record!['salt']);
  if (salt.length != 16) throw const FormatException();
  final key = await Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  ).deriveKeyFromPassword(password: password, nonce: salt);
  final aad = utf8.encode('HugShuffle-v1-$scope');
  if (encrypt) {
    final box = await cipher.encrypt(
      utf8.encode(input),
      secretKey: key,
      aad: aad,
    );
    return jsonEncode({
      'format': 'HS1',
      'salt': base64Encode(salt),
      'payload': base64Encode(box.concatenation()),
    });
  }
  final payload = SecretBox.fromConcatenation(
    base64Decode(record!['payload']),
    nonceLength: 12,
    macLength: 16,
  );
  return utf8.decode(await cipher.decrypt(payload, secretKey: key, aad: aad));
}

Future<String> seal(String input, String password, String scope) =>
    compute(_transform, (input, password, scope, true));
Future<String> unseal(String input, String password, String scope) =>
    compute(_transform, (input, password, scope, false));

const _maxBackupBytes = 32 * 1024 * 1024;

/// Bound the actual read even if a file provider reports an incorrect size.
Future<String> readBackupStream(Stream<List<int>> stream) {
  var total = 0;
  return stream
      .map((chunk) {
        total += chunk.length;
        if (total > _maxBackupBytes) throw const FormatException();
        return chunk;
      })
      .transform(utf8.decoder)
      .join();
}

/// These values belong to this installation. Keep them out of shared files
/// in both directions, including legacy files containing alert preferences.
Map<String, dynamic> sharedBackupData(Map<String, dynamic> diary) {
  const local = {
    'pin',
    'biometric',
    'chatExchange',
    'partnerAlertOwner',
    'notifications',
    'widget',
  };
  return Map<String, dynamic>.of(diary)..removeWhere(
    (key, _) =>
        local.contains(key) ||
        key.startsWith('journal-') ||
        key.startsWith('remote-draft:'),
  );
}

/// Check the data used on startup before replacing the current diary. A
/// correctly authenticated file can still contain an incompatible save.
Map<String, dynamic> readSharedData(String raw) {
  final d = jsonDecode(raw);
  if (d is! Map<String, dynamic>) throw const FormatException();
  bool validDay(dynamic value) {
    if (value is! String || value.length != 10) return false;
    final date = DateTime.tryParse(value);
    return date != null && day(date) == value;
  }

  bool timestamp(dynamic value) =>
      value is String && DateTime.tryParse(value) != null;
  bool index(dynamic value, int count) =>
      value is int && value >= 0 && value < count;
  void attachment(dynamic value) {
    if (value == null) return;
    if (value is! String || base64Decode(value).isEmpty) {
      throw const FormatException();
    }
  }

  for (final key in ['a', 'b', 'pet']) {
    if (d[key] is! String) throw const FormatException();
  }
  if (!validDay(d['since']) ||
      d['anniversary'] != null && !validDay(d['anniversary'])) {
    throw const FormatException();
  }
  for (final key in ['history', 'memories', 'moods']) {
    if (d[key] is! List || (d[key] as List).any((row) => row is! Map)) {
      throw const FormatException();
    }
  }
  for (final row in d['history']) {
    if (!validDay(row['date']) ||
        ['a', 'b', 'one', 'two', 'text'].any((key) => row[key] is! String) ||
        row['source'] != null && row['source'] is! String) {
      throw const FormatException();
    }
  }
  for (final row in d['memories']) {
    if (!validDay(row['date']) ||
        row['title'] is! String ||
        [
          'body',
          'tags',
          'location',
          'album',
          'author',
        ].any((key) => row[key] != null && row[key] is! String) ||
        row['type'] == 'capsule' && !validDay(row['opens']) ||
        row['type'] == 'letter' && !index(row['paper'], 3) ||
        row['delivery'] != null && !timestamp(row['delivery']) ||
        row['video'] != null && row['videoType'] is! String) {
      throw const FormatException();
    }
    // A legacy title-only memory has no text, but the reader expects a string.
    row['body'] ??= '';
    for (final key in ['photo', 'voice', 'video']) {
      attachment(row[key]);
    }
  }
  for (final key in ['portraita', 'portraitb']) {
    final portrait = d[key];
    if (!index(portrait, 12)) attachment(portrait);
  }
  if (d['active'] is! List ||
      (d['active'] as List).any((v) => !validDay(v)) ||
      d['likes'] is! List ||
      d['earned'] is! Map ||
      (d['earned'] as Map).values.any((n) => n is! int || n < 0)) {
    throw const FormatException();
  }
  for (final key in [
    'topics',
    'excluded',
    'interests',
    'adventurePlans',
    'adventureGoals',
    'adventureFavorites',
    'adventureMatches',
    'gameHistory',
    'gifts',
    'custom',
    'owned',
  ]) {
    if (d[key] != null && d[key] is! List) throw const FormatException();
  }
  for (final row in d['gameHistory'] ?? []) {
    if (row is! Map ||
        !timestamp(row['date']) ||
        !index(row['game'], gameTitles.length)) {
      throw const FormatException();
    }
  }
  for (final row in d['custom'] ?? []) {
    if (row is! Map || row['text'] is! String || row['done'] is! bool) {
      throw const FormatException();
    }
  }
  for (final key in ['adventurePlans', 'adventureGoals']) {
    for (final row in d[key] ?? []) {
      if (row is! Map ||
          (key == 'adventurePlans' || row['when'] != null) &&
              !timestamp(row['when']) ||
          row['title'] is! String ||
          row['detail'] is! String ||
          row['steps'] is! List ||
          (row['steps'] as List).any(
            (step) =>
                step is! Map ||
                step['title'] is! String ||
                step['done'] is! bool,
          )) {
        throw const FormatException();
      }
    }
  }
  for (final key in ['petRoom', 'petDecor', 'petHat']) {
    if (d[key] != null && !index(d[key], 5)) throw const FormatException();
  }
  if ((d['owned'] as List?)?.any((id) => id is! int) == true) {
    throw const FormatException();
  }
  for (final key in ['accent', 'swap']) {
    if (d[key] != null && d[key] is! int) throw const FormatException();
  }
  final fixed = d['fixedQuestion'];
  if (fixed != null &&
      (fixed is! Map ||
          !validDay(fixed['day']) ||
          fixed['id'] is! int ||
          fixed['id'] < 0 ||
          fixed['id'] >= questions.length)) {
    throw const FormatException();
  }
  return sharedBackupData(d);
}

Future<String?> passphrase(
  BuildContext context,
  String title, {
  bool create = false,
  bool pin = false,
}) async {
  String value = '', again = '', error = '';
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (create)
                Text(
                  pin
                      ? 'Use at least 6 digits. If forgotten, recovering access may require erasing local data.'
                      : 'Choose a unique passphrase of at least 12 characters. There is no recovery option.',
                ),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                enableIMEPersonalizedLearning: false,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: pin ? 'PIN' : 'Passphrase',
                ),
                keyboardType: pin ? TextInputType.number : null,
                onChanged: (v) => value = v,
              ),
              if (create) ...[
                const SizedBox(height: 12),
                TextField(
                  obscureText: true,
                  enableIMEPersonalizedLearning: false,
                  enableSuggestions: false,
                  autocorrect: false,
                  keyboardType: pin ? TextInputType.number : null,
                  decoration: const InputDecoration(
                    labelText: 'Repeat to confirm',
                  ),
                  onChanged: (v) => again = v,
                ),
              ],
              if (error.isNotEmpty)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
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
              if (value.isEmpty ||
                  create &&
                      (again != value ||
                          (pin
                              ? !RegExp(r'^\d{6,16}$').hasMatch(value)
                              : value.trim().length < 12))) {
                update(
                  () => error = 'Check the length and that both entries match.',
                );
                return;
              }
              Navigator.pop(ctx, value);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    ),
  );
}

Future<T?> busy<T>(BuildContext context, Future<T> Function() task) async {
  final nav = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  nav.push(route);
  try {
    return await task();
  } catch (_) {
    note('Couldn’t complete this. Check your passphrase, file and storage.');
    return null;
  } finally {
    if (nav.mounted && route.isActive) nav.removeRoute(route);
  }
}

class AppGate extends ConsumerStatefulWidget {
  final Widget child;
  const AppGate({super.key, required this.child});
  @override
  ConsumerState<AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<AppGate> with WidgetsBindingObserver {
  late bool locked;
  bool checking = false;
  int backgroundCount = 0;
  int failures = 0;
  String message = '';
  final field = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    locked = ref.read(quest).box?.containsKey('pin') == true;
  }

  @override
  void dispose() {
    field.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        ref.read(quest).box?.containsKey('pin') == true) {
      backgroundCount++;
      field.clear();
      setState(() => locked = true);
    }
  }

  Future<void> unlock(bool biometric) async {
    if (checking) return;
    final started = backgroundCount;
    setState(() {
      checking = true;
      message = '';
    });
    final box = ref.read(quest).box!;
    bool ok = false;
    try {
      if (biometric && box.get('biometric') == 'yes') {
        ok = await LocalAuthentication().authenticate(
          localizedReason: 'Unlock HugShuffle',
          options: const AuthenticationOptions(biometricOnly: true),
        );
      } else {
        ok = await unseal(box.get('pin')!, field.text, 'lock') == 'unlock';
      }
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      failures++;
      if (failures > 3) {
        await Future<void>.delayed(Duration(seconds: min(failures, 20)));
      }
    }
    if (!mounted) return;
    field.clear();
    setState(() {
      checking = false;
      // Never apply a PIN or biometric result from an earlier foreground
      // session. Verification may finish well after the app was hidden.
      if (started != backgroundCount) return;
      locked = !ok;
      if (ok) failures = 0;
      if (!ok) message = 'Couldn’t unlock. Try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!locked) return widget.child;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: style(false),
      home: Scaffold(
        body: SafeArea(
          child: page([
            Center(child: art('pet', 120)),
            Text(
              'HugShuffle is locked',
              style: font(24),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: field,
              enableIMEPersonalizedLearning: false,
              keyboardType: TextInputType.number,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'PIN'),
              onSubmitted: (_) => unlock(false),
            ),
            Text(message),
            FilledButton(
              onPressed: checking ? null : () => unlock(false),
              child: Text(checking ? 'Checking…' : 'Unlock'),
            ),
            if (ref.read(quest).box?.get('biometric') == 'yes')
              TextButton(
                onPressed: checking ? null : () => unlock(true),
                child: const Text('Use biometrics'),
              ),
          ], width: 380),
        ),
      ),
    );
  }
}

class SafetyScreen extends ConsumerStatefulWidget {
  const SafetyScreen({super.key});
  @override
  ConsumerState<SafetyScreen> createState() => _Safety();
}

class _Safety extends ConsumerState<SafetyScreen> {
  Future<void> togglePin(Quest q) async {
    final box = q.box!;
    final stored = box.get('pin');
    final code = await passphrase(
      context,
      stored == null ? 'Set app PIN' : 'Remove app PIN',
      create: stored == null,
      pin: true,
    );
    if (code == null || !mounted) return;
    await busy(context, () async {
      if (stored == null) {
        await box.put('pin', await seal('unlock', code, 'lock'));
      } else if (await unseal(stored, code, 'lock') == 'unlock') {
        await box.deleteAll(['pin', 'biometric']);
      }
      return true;
    });
    if (mounted) setState(() {});
  }

  Future<void> backup(Quest q) async {
    final password = await passphrase(
      context,
      'Encrypt a shared backup',
      create: true,
    );
    if (!mounted || password == null) return;
    final contents = await busy(
      context,
      () => seal(jsonEncode(sharedBackupData(q.data)), password, 'backup'),
    );
    if (contents == null || !mounted) return;
    // The encrypted envelope contains only ASCII. Never offer a backup
    // which would be rejected by this app's restore size limit.
    if (contents.length > _maxBackupBytes) {
      note('Backup exceeds 32 MB. Export your media separately first.');
      return;
    }
    final rect = context.findRenderObject() as RenderBox;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(contents),
              mimeType: 'application/octet-stream',
            ),
          ],
          fileNameOverrides: ['HugShuffle-$today.hsb'],
          sharePositionOrigin: rect.localToGlobal(Offset.zero) & rect.size,
        ),
      );
    } catch (_) {
      note('Sharing is unavailable on this device.');
    }
  }

  Future<void> restore(Quest q) async {
    try {
      final selected = await FilePicker.platform.pickFiles(
        withData: false,
        withReadStream: true,
      );
      if (selected == null || !mounted) return;
      final f = selected.files.single;
      if (f.size > _maxBackupBytes || f.readStream == null) {
        note('Select a HugShuffle backup up to 32 MB.');
        return;
      }
      final password = await passphrase(context, 'Unlock backup');
      if (password == null || !mounted) return;
      final restored = await busy(context, () async {
        final file = await readBackupStream(f.readStream!);
        final raw = await unseal(file, password, 'backup');
        return readSharedData(raw);
      });
      if (restored == null || !mounted) return;
      if (!await confirm(
        context,
        'Replace shared data?',
        'This will replace local progress, profiles and memories with the selected backup. Private journals and online accounts stay separate.',
        'Restore',
      )) {
        return;
      }
      if (!mounted) return;
      await q.box!.put('diary', jsonEncode(restored));
      q.data = restored;
      q.save();
      note('Backup restored.');
    } catch (_) {
      note('Couldn’t restore this file. Your original data is still here.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    final box = q.box;
    final locked = box?.containsKey('pin') == true;
    return Scaffold(
      appBar: AppBar(title: const Text('Security & backup')),
      body: SafeArea(
        child: page([
          panel(context, [
            Text('App lock', style: font(21)),
            const Text(
              'Requires your PIN at startup and after backgrounding. This protects the interface. Shared data in device storage remains readable.',
            ),
            if (box != null)
              SwitchListTile(
                title: const Text('Require PIN'),
                value: locked,
                onChanged: (_) => togglePin(q),
              ),
            if (locked && !kIsWeb)
              SwitchListTile(
                title: const Text('Biometric unlock'),
                value: box!.get('biometric') == 'yes',
                onChanged: (on) async {
                  try {
                    if (on &&
                        !await LocalAuthentication().authenticate(
                          localizedReason: 'Allow biometric unlock',
                          options: const AuthenticationOptions(
                            biometricOnly: true,
                          ),
                        )) {
                      return;
                    }
                    await box.put('biometric', on ? 'yes' : 'no');
                    if (mounted) setState(() {});
                  } catch (_) {
                    note('Biometrics aren’t available on this device.');
                  }
                },
              ),
          ]),
          const SizedBox(height: 16),
          panel(context, [
            Text('Encrypted backups', style: font(21)),
            const Text(
              'Includes both players’ shared answers, photos, recordings and sealed letters. Excludes private journals, unlock codes and online accounts. Keep your passphrase safe.',
            ),
            ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: const Text('Save encrypted backup'),
              onTap: () => backup(q),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Restore encrypted backup'),
              onTap: () => restore(q),
            ),
          ]),
        ], width: 620),
      ),
    );
  }
}

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});
  @override
  ConsumerState<JournalScreen> createState() => _Journal();
}

class _Journal extends ConsumerState<JournalScreen>
    with WidgetsBindingObserver {
  final field = TextEditingController();
  String? password, owner, loadedRecord;
  String mood = 'Grateful';
  List entries = [];
  int generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    generation++;
    field.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      close();
    }
  }

  void close() {
    generation++;
    field.clear();
    setState(() {
      password = null;
      loadedRecord = null;
      mood = 'Grateful';
      entries = [];
      owner = null;
    });
  }

  Future<void> access(Quest q, String side) async {
    final key = 'journal-$side';
    final record = q.box!.get(key);
    final rev = generation;
    final phrase = await passphrase(
      context,
      '${q.data[side]}’s private journal',
      create: record == null,
    );
    if (phrase == null || !mounted || rev != generation) return;
    final loaded = await busy(context, () async {
      if (record == null) {
        final cipher = await seal('[]', phrase, key);
        if (rev != generation) return null;
        if (q.box!.containsKey(key)) {
          note('Journal changed. Please reopen it.');
          return null;
        }
        await q.box!.put(key, cipher);
        return (cipher, <dynamic>[]);
      }
      return (record, jsonDecode(await unseal(record, phrase, key)) as List);
    });
    if (loaded != null && mounted && rev == generation) {
      setState(() {
        password = phrase;
        owner = key;
        loadedRecord = loaded.$1;
        entries = loaded.$2;
      });
    }
  }

  Future<void> change(Quest q, List next) async {
    final key = owner!;
    final rev = generation;
    final ok = await busy(context, () async {
      final cipher = await seal(jsonEncode(next), password!, key);
      if (rev != generation) return false;
      if (q.box!.get(key) != loadedRecord) {
        note('Journal changed. Lock and reopen it before saving.');
        return false;
      }
      await q.box!.put(key, cipher);
      if (rev == generation) loadedRecord = cipher;
      return true;
    });
    if (mounted && ok == true && rev == generation) {
      field.clear();
      setState(() => entries = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(quest);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Private journal'),
        actions: [
          if (owner != null)
            IconButton(
              onPressed: close,
              tooltip: 'Lock journal',
              icon: const Icon(Icons.lock),
            ),
        ],
      ),
      body: SafeArea(
        child: page([
          if (owner == null) ...[
            Center(child: art('letter', 124)),
            Text('A space just for you', style: font(25)),
            const SizedBox(height: 8),
            const Text(
              'Each player uses a separate passphrase. Entries are encrypted on this device and excluded from exports. There’s no recovery if you forget the passphrase or clear your data. Lock before handing over your device.',
            ),
            for (final side in ['a', 'b'])
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: FilledButton.icon(
                  onPressed: () => access(q, side),
                  icon: const Icon(Icons.lock_outline),
                  label: Text(
                    '${q.data[side]} • ${q.box?.containsKey("journal-$side") == true ? "Unlock" : "Create"}',
                  ),
                ),
              ),
          ] else ...[
            Text('How do you feel?', style: font(22)),
            Wrap(
              spacing: 6,
              children: [
                for (final m in [
                  'Grateful',
                  'Happy',
                  'Calm',
                  'Stressed',
                  'Sad',
                  'Anxious',
                  'Loved',
                  'Tired',
                  'Other',
                ])
                  ChoiceChip(
                    label: Text(m),
                    selected: m == mood,
                    onSelected: (_) => setState(() => mood = m),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: field,
              enableIMEPersonalizedLearning: false,
              minLines: 4,
              maxLines: 8,
              maxLength: 4000,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(
                hintText: 'What do I want to remember about today?',
              ),
            ),
            FilledButton(
              onPressed: () {
                if (field.text.trim().isNotEmpty) {
                  change(q, [
                    {'mood': mood, 'text': field.text.trim(), 'day': today},
                    ...entries,
                  ]);
                }
              },
              child: const Text('Save privately'),
            ),
            const SizedBox(height: 24),
            for (final item in entries)
              Card(
                child: ListTile(
                  title: Text("${item['day']} · ${item['mood']}"),
                  subtitle: Text(item['text']),
                  trailing: IconButton(
                    tooltip: 'Delete entry',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await confirm(
                            context,
                            'Remove entry?',
                            'This private note will be lost.',
                            'Delete',
                          ) &&
                          mounted &&
                          password != null) {
                        change(q, [...entries]..remove(item));
                      }
                    },
                  ),
                ),
              ),
          ],
        ], width: 590),
      ),
    );
  }
}
