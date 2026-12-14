import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/letter_exchange.dart';

LetterExchange reload(LetterExchange exchange) =>
    LetterExchange.fromJson(jsonDecode(jsonEncode(exchange.toJson())));

String changed(String code, [int index = -1]) {
  final bytes = base64Url.decode(code.substring(5));
  bytes[index < 0 ? bytes.length - 1 : index] ^= 1;
  return code.substring(0, 5) + base64Url.encode(bytes);
}

void main() {
  test('version 1 matches independent X25519, HKDF and AES-GCM vectors', () async {
    // Python cryptography fixture. Private seeds 0..31 and 32..63,
    // salt 64..79 and nonce 0..11 for both distinct directional keys.
    const invite =
        'HS1A.Ao9Axa22jyViSuWyFOp2em7JTYKdPXteGtG6bz4hOChf2k0wHXENup_1RQ9zh3hwH0d6y0arnl-9c7zT83vZsLM=';
    const reply =
        'HS1B.NYBy1jZYgNGu6jKa35EhODhR7SGijjt16WXQ0s0WYlQAAQIDBAUGBwgJCguhuUxyemDNSUAFr99dyPCa5GL-sQ==';
    const reveal =
        'HS1C.AAECAwQFBgcICQoLsdfUx1sbPxknC38U-3yjEMxaWEhMkXLHdd7PVYaxcxrhkMWe';
    final a = LetterExchange.fromJson({
      'invite': invite,
      'initiator': true,
      'mine': 'June',
      'outgoing': invite,
      'secret':
          'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh9AQUJDREVGR0hJSktMTU5P',
    });
    final b = LetterExchange.fromJson({
      'invite': invite,
      'initiator': false,
      'mine': 'July',
      'outgoing': reply,
      'secret': 'gGO_rVDDO2XniAyXrOzh6BM4WcjhDvLSLc85nXfdabQ=',
    });
    expect((await a.receive(reply)).theirs, 'July');
    expect((await b.receive(reveal)).theirs, 'June');
  });
  test(
    'two phones can resume at each step and finish without keeping keys',
    () async {
      final a = reload(await LetterExchange.start(209, '   💐 first trip!  '));
      expect(a.initiator, true);
      expect(a.mine, '💐 first trip!');
      expect(a.theirs, isNull);
      expect(LetterExchange.preview(a.outgoing!), 209);
      final b = reload(await LetterExchange.join(a.outgoing!, '  é\n二  '));
      expect(b.initiator, false);
      expect(b.question, 209);
      expect(b.theirs, isNull);
      final aDone = reload(await a.receive(b.outgoing!));
      final bDone = reload(await b.receive(aDone.outgoing!));
      expect(aDone.theirs, 'é\n二');
      expect(bDone.theirs, a.mine);
      expect(bDone.mine, aDone.theirs);
      expect(bDone.outgoing, isNull);
      expect(aDone.toJson().containsKey('secret'), false);
      expect(bDone.toJson().containsKey('secret'), false);
      await expectLater(aDone.receive(b.outgoing!), throwsFormatException);
      await expectLater(bDone.receive(aDone.outgoing!), throwsFormatException);
    },
  );

  test('question, recipient, role and every ciphertext must match', () async {
    final a = await LetterExchange.start(2, 'first');
    final a2 = await LetterExchange.start(2, 'first');
    expect(a.outgoing, isNot(a2.outgoing));
    final b = await LetterExchange.join(a.outgoing!, 'second');
    final b2 = await LetterExchange.join(a.outgoing!, 'another');
    final b3 = await LetterExchange.join(changed(a.outgoing!, 0), 'second');
    await expectLater(a.receive(a.outgoing!), throwsFormatException);
    await expectLater(b.receive(b.outgoing!), throwsFormatException);
    await expectLater(a2.receive(b.outgoing!), throwsFormatException);
    await expectLater(a.receive(b3.outgoing!), throwsFormatException);
    await expectLater(a.receive(changed(b.outgoing!)), throwsFormatException);
    final done = await a.receive(b.outgoing!);
    await expectLater(b2.receive(done.outgoing!), throwsFormatException);
    await expectLater(
      b.receive(changed(done.outgoing!)),
      throwsFormatException,
    );
    expect((await b.receive(done.outgoing!)).theirs, 'first');
  });

  test(
    'committed first answer cannot be edited after seeing invitation',
    () async {
      final a = await LetterExchange.start(1, 'ice cream');
      final b = await LetterExchange.join(a.outgoing!, 'cookie');
      final edited = LetterExchange.fromJson({...a.toJson(), 'mine': 'cookie'});
      await expectLater(edited.receive(b.outgoing!), throwsFormatException);
    },
  );

  test(
    'bounds, canonical codes, malformed records and low order keys',
    () async {
      for (final id in [-1, 210]) {
        await expectLater(
          LetterExchange.start(id, 'hello'),
          throwsFormatException,
        );
      }
      for (final answer in ['   ', '🚵' * 121, 'x' * 241]) {
        await expectLater(
          LetterExchange.start(0, answer),
          throwsFormatException,
        );
      }
      final a = await LetterExchange.start(0, '猫' * 240);
      final b = await LetterExchange.join(a.outgoing!, '犬' * 240);
      final done = await a.receive(b.outgoing!);
      expect((await b.receive(done.outgoing!)).theirs, a.mine);
      for (final code in [a.outgoing!, b.outgoing!, done.outgoing!]) {
        expect(code.length, lessThanOrEqualTo(2048));
        final payload = latin1.decode(base64Url.decode(code.substring(5)));
        expect(payload, isNot(contains(latin1.decode(utf8.encode('猫' * 10)))));
        expect(payload, isNot(contains(latin1.decode(utf8.encode('犬' * 10)))));
      }
      for (final invalid in [
        '',
        'HS1A.%%%',
        'HS1A.${'a' * 2044}',
        b.outgoing!,
        '${a.outgoing!.trimRight()}=',
      ]) {
        expect(() => LetterExchange.preview(invalid), throwsFormatException);
      }
      final low = base64Url.decode(a.outgoing!.substring(5));
      low.fillRange(1, 33, 0);
      low[1] = 1;
      await expectLater(
        LetterExchange.join('HS1A.${base64Url.encode(low)}', 'hi'),
        throwsFormatException,
      );
      expect(
        () => LetterExchange.fromJson({...a.toJson(), 'secret': ''}),
        throwsFormatException,
      );
      expect(
        () => LetterExchange.fromJson({...b.toJson(), 'initiator': true}),
        throwsFormatException,
      );
    },
  );
}
