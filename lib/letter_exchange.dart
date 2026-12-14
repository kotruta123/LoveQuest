import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'catalog.dart';

// Version 1 uses the first 210 immutable catalog indices. The question is
// public. A commits before B answers, B replies, then A opens the commitment.
// Each body is canonical base64url. Fixed-width fields are in bytes.
// A = question(1) | public A(32) | SHA-256 commitment(32)
// B = public B(32) | AES-GCM(answer B)
// C = AES-GCM(salt(16) | answer A)
// Each AES-GCM box contains a 12-byte nonce and 16-byte tag.
const _offer = 'HS1A.';
const _reply = 'HS1B.';
const _final = 'HS1C.';
const _maxBytes = 240 * 3;
final _cipher = AesGcm.with256bits();
final _dh = X25519();

Never _invalid() => throw const FormatException('Invalid HugShuffle round');

String _answer(String value) {
  final text = value.trim();
  if (text.isEmpty ||
      text.length > 240 ||
      utf8.decode(utf8.encode(text)) != text) {
    _invalid();
  }
  return text;
}

String _readAnswer(List<int> bytes) {
  final value = utf8.decode(bytes);
  if (_answer(value) != value || utf8.encode(value).length != bytes.length) {
    _invalid();
  }
  return value;
}

List<int> _decode(String code, String prefix, int min, int max) {
  if (code.length > 2048 || !code.startsWith(prefix)) _invalid();
  final body = code.substring(prefix.length);
  final bytes = base64Url.decode(body);
  if (bytes.length < min ||
      bytes.length > max ||
      base64Url.encode(bytes) != body) {
    _invalid();
  }
  return bytes;
}

List<int> _invite(String code) {
  final offer = _decode(code, _offer, 65, 65);
  if (offer.first >= 210 || offer.first >= questions.length) _invalid();
  _checkPublicKey(offer.sublist(1, 33));
  return offer;
}

void _checkPublicKey(List<int> peer) {
  if (peer.last > 127 || peer.every((b) => b == 0)) _invalid();
}

Future<Hash> _commit(List<int> header, List<int> salt, String text) => Sha256()
    .hash([...ascii.encode(_offer), ...header, ...salt, ...utf8.encode(text)]);

Future<SecretKey> _shared(SimpleKeyPair pair, List<int> peer) async {
  _checkPublicKey(peer);
  final SecretKey secret;
  try {
    secret = await _dh.sharedSecretKey(
      keyPair: pair,
      remotePublicKey: SimplePublicKey(peer, type: KeyPairType.x25519),
    );
  } on StateError {
    // Web Crypto rejects low-order peer keys before returning a secret.
    _invalid();
  }
  // Reject low-order points, including non-canonical representations.
  if (Hash(await secret.extractBytes()) == Hash(List.filled(32, 0))) _invalid();
  return secret;
}

Future<SecretKey> _key(
  SecretKey shared,
  String invite,
  String direction,
) async {
  final salt = await Sha256().hash(ascii.encode(invite));
  return Hkdf(hmac: Hmac.sha256(), outputLength: 32).deriveKey(
    secretKey: shared,
    nonce: salt.bytes,
    info: ascii.encode('HugShuffle/letter/$direction'),
  );
}

Future<List<int>> _open(SecretKey key, List<int> box, String context) async {
  try {
    return await _cipher.decrypt(
      SecretBox.fromConcatenation(box, nonceLength: 12, macLength: 16),
      secretKey: key,
      aad: ascii.encode(context),
    );
  } on SecretBoxAuthenticationError {
    _invalid();
  }
}

List<int> _random(int length) {
  final random = Random.secure();
  return List.generate(length, (_) => random.nextInt(256));
}

/// A private chat is needed to authenticate the other person. Anyone with the
/// invitation can reply. The transcript alone does not identify the sender.
/// Local persistence includes readable answers and pending secret material.
class LetterExchange {
  final String _inviteCode;
  final List<int>? _secret;
  final bool initiator;
  final String mine;
  final String? theirs;
  final String? outgoing;

  LetterExchange._(
    this._inviteCode,
    this.initiator,
    this.mine,
    this.theirs,
    this.outgoing,
    this._secret,
  );

  int get question => preview(_inviteCode);

  static int preview(String invite) => _invite(invite).first;

  static Future<LetterExchange> start(int question, String answer) async {
    if (question < 0 || question >= 210 || question >= questions.length) {
      _invalid();
    }
    final text = _answer(answer);
    final seed = _random(32);
    final salt = _random(16);
    final pair = await _dh.newKeyPairFromSeed(seed);
    final header = [question, ...(await pair.extractPublicKey()).bytes];
    final digest = await _commit(header, salt, text);
    final invite = _offer + base64Url.encode([...header, ...digest.bytes]);
    return LetterExchange._(invite, true, text, null, invite, [
      ...seed,
      ...salt,
    ]);
  }

  static Future<LetterExchange> join(String invite, String answer) async {
    final offer = _invite(invite);
    final text = _answer(answer);
    final pair = await _dh.newKeyPairFromSeed(_random(32));
    final public = (await pair.extractPublicKey()).bytes;
    final secret = await _shared(pair, offer.sublist(1, 33));
    final box = await _cipher.encrypt(
      utf8.encode(text),
      secretKey: await _key(secret, invite, _reply),
      aad: ascii.encode(invite + _reply + base64Url.encode(public)),
    );
    final reply =
        _reply + base64Url.encode([...public, ...box.concatenation()]);
    final finalKey = await _key(secret, invite, _final);
    return LetterExchange._(
      invite,
      false,
      text,
      null,
      reply,
      await finalKey.extractBytes(),
    );
  }

  Future<LetterExchange> receive(String code) async {
    if (theirs != null) _invalid();
    final secret = _secret!;
    final offer = _invite(_inviteCode);
    if (initiator) {
      final reply = _decode(code, _reply, 61, 60 + _maxBytes);
      final peer = reply.sublist(0, 32);
      final pair = await _dh.newKeyPairFromSeed(secret.sublist(0, 32));
      final shared = await _shared(pair, peer);
      final answer = await _open(
        await _key(shared, _inviteCode, _reply),
        reply.sublist(32),
        _inviteCode + _reply + base64Url.encode(peer),
      );
      final text = _readAnswer(answer);
      final salt = secret.sublist(32);
      if (await _commit(offer.sublist(0, 33), salt, mine) !=
          Hash(offer.sublist(33))) {
        _invalid();
      }
      final box = await _cipher.encrypt(
        [...salt, ...utf8.encode(mine)],
        secretKey: await _key(shared, _inviteCode, _final),
        aad: ascii.encode(_inviteCode + code + _final),
      );
      final reveal = _final + base64Url.encode(box.concatenation());
      return LetterExchange._(_inviteCode, true, mine, text, reveal, null);
    }
    final box = _decode(code, _final, 45, 44 + _maxBytes);
    final opened = await _open(
      SecretKey(secret),
      box,
      _inviteCode + outgoing! + _final,
    );
    final text = _readAnswer(opened.sublist(16));
    final digest = await _commit(
      offer.sublist(0, 33),
      opened.sublist(0, 16),
      text,
    );
    if (digest != Hash(offer.sublist(33))) _invalid();
    return LetterExchange._(_inviteCode, false, mine, text, null, null);
  }

  Map<String, dynamic> toJson() => {
    'invite': _inviteCode,
    'initiator': initiator,
    'mine': mine,
    'theirs': theirs,
    'outgoing': outgoing,
    if (_secret != null) 'secret': base64Url.encode(_secret),
  };

  factory LetterExchange.fromJson(Map<String, dynamic> json) {
    final invite = json['invite'];
    final first = json['initiator'];
    final mine = json['mine'];
    final theirs = json['theirs'];
    final outgoing = json['outgoing'];
    final secret = json['secret'];
    if (invite is! String ||
        first is! bool ||
        mine is! String ||
        mine != _answer(mine)) {
      _invalid();
    }
    _invite(invite);
    // Both transmitted boxes are fixed overhead plus this player's UTF-8
    // answer. A truncated saved copy cannot be sent again or resumed.
    final answerBytes = utf8.encode(mine).length;
    if (theirs == null) {
      if (secret is! String || outgoing is! String) _invalid();
      if (first) {
        if (outgoing != invite) _invalid();
      } else {
        final size = 60 + answerBytes;
        final reply = _decode(outgoing, _reply, size, size);
        _checkPublicKey(reply.sublist(0, 32));
      }
      final count = first ? 48 : 32;
      return LetterExchange._(
        invite,
        first,
        mine,
        null,
        outgoing,
        _decode(secret, '', count, count),
      );
    }
    if (theirs is! String || theirs != _answer(theirs) || secret != null) {
      _invalid();
    }
    if (first) {
      if (outgoing is! String) _invalid();
      final size = 44 + answerBytes;
      _decode(outgoing, _final, size, size);
    } else if (outgoing != null) {
      _invalid();
    }
    return LetterExchange._(invite, first, mine, theirs, outgoing, null);
  }
}
