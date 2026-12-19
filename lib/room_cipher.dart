import 'dart:convert';
import 'package:cryptography/cryptography.dart';

/// One random invitation, two separate purposes. The service receives only
/// the room locator. Never put an invitation in a URL, analytics or storage.
class RoomCipher {
  final String locator;
  final SecretKey _key;
  final _algorithm = AesGcm.with256bits();
  final Map<String, Map> _cache = {};
  RoomCipher._(this.locator, this._key);
  static Future<RoomCipher> from(String code) async {
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(code)) {
      throw const FormatException();
    }
    final digest = await Sha256().hash(utf8.encode('HugShuffle/room/v1/$code'));
    final key = await Sha256().hash(utf8.encode('HugShuffle/content/v1/$code'));
    return RoomCipher._(
      digest.bytes
          .take(16)
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join(),
      SecretKey(key.bytes),
    );
  }

  Future<String> seal(String kind, int seat, Map content) async {
    final box = await _algorithm.encrypt(
      utf8.encode(jsonEncode(content)),
      secretKey: _key,
      aad: utf8.encode('$locator/$kind/$seat'),
    );
    return base64Encode(box.concatenation());
  }

  Future<Map> read(String kind, int seat, String value) async {
    final cacheKey = '$kind/$seat/$value';
    if (_cache[cacheKey] != null) return _cache[cacheKey]!;
    final box = SecretBox.fromConcatenation(
      base64Decode(value),
      nonceLength: 12,
      macLength: 16,
    );
    final plain = await _algorithm.decrypt(
      box,
      secretKey: _key,
      aad: utf8.encode('$locator/$kind/$seat'),
    );
    final data = jsonDecode(utf8.decode(plain)) as Map;
    if (_cache.length >= 90) _cache.clear();
    if (kind != 'location') _cache[cacheKey] = data;
    return data;
  }

  Future<void> openRoom(Map data) async {
    final keep = <String>{};
    Future<void> unpack(Map row, String kind, int by) async {
      try {
        final id = row['value'] as String;
        final item = await read(kind, by, id);
        if (kind == 'message') {
          if (item.length != 1) return;
          final t = item['text'], s = item['sticker'], quick = item['quick'];
          if (!(t is String && t.isNotEmpty && t.length <= 640) &&
              !(s is int && s >= 0 && s < 12) &&
              !(quick is int && quick >= 0 && quick < 8)) {
            return;
          }
        } else {
          if (item['lat'] is! num ||
              item['lng'] is! num ||
              item['lat'].abs() > 85.05 ||
              item['lng'].abs() > 180) {
            return;
          }
          if (kind == 'pin' &&
              (item['title'] is! String ||
                  item['tag'] is! int ||
                  item['tag'] < 0 ||
                  item['tag'] > 2)) {
            return;
          }
        }
        row['body'] = item;
        keep.add('$kind/$by/$id');
      } catch (_) {
        /* Ignore a malformed payload without losing the board. */
      }
    }

    for (final kind in ['messages', 'pins']) {
      for (final row in data[kind] ?? []) {
        await unpack(row, kind == 'messages' ? 'message' : 'pin', row['by']);
      }
    }
    final list = data['positions'] ?? [];
    for (var i = 0; i < list.length; i++) {
      if (list[i] != null) await unpack(list[i], 'location', i);
    }
    _cache.removeWhere((k, _) => !keep.contains(k));
  }
}
