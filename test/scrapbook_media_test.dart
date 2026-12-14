import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugshuffle/memories.dart';
import 'package:hugshuffle/scrapbook_export.dart';
import 'package:hugshuffle/scrapbook_media.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final entry = <String, dynamic>{
    'id': 'entry',
    'title': 'Rainy day',
    'body': 'We ran home.',
    'date': '2025-05-01',
    'type': 'memory',
    'location': 'Pine Street',
  };
  final letter = <String, dynamic>{
    ...entry,
    'id': 'letter',
    'title': 'Tomorrow',
    'type': 'letter',
    'author': 'Finn',
    'paper': 1,
    'delivery': '2100-01-01T08:30:00',
    'body': 'A secret location',
  };
  final capsule = <String, dynamic>{
    ...entry,
    'id': 'capsule',
    'title': 'Birthday',
    'type': 'capsule',
    'opened': false,
    'opens': '2025-01-01',
    'body': 'A hidden message',
  };

  test(
    'WAV encoding validates sample length and computes exact storage quota',
    () {
      final pcm = Uint8List.fromList([0, 0, 127, 0, 15, 35]);
      final wav = voiceWav(pcm);
      final header = ByteData.sublistView(wav);
      expect(ascii.decode(wav.sublist(0, 4)), 'RIFF');
      expect(header.getUint32(24, Endian.little), 16000);
      expect(header.getUint32(40, Endian.little), pcm.length);
      expect(wav.sublist(44), pcm);
      expect(() => voiceWav(Uint8List(1)), throwsFormatException);
      expect(() => voiceWav(Uint8List(960002)), throwsFormatException);
      expect(
        mediaUsage([
          {'voice': base64Encode(wav)},
          {
            'video': base64Encode([1, 2, 3, 4]),
          },
          {},
        ]),
        wav.length + 4,
      );
      expect(() => videoMime(wav), throwsFormatException);
      expect(
        videoMime(Uint8List.fromList([0, 0, 0, 20, ...'ftypisom'.codeUnits])),
        'video/mp4',
      );
    },
  );

  test('Delivery time and explicit capsule reveal gate all exports', () async {
    expect(sealedEntry(letter, DateTime(2100, 1, 1, 8, 29)), isTrue);
    expect(sealedEntry(letter, DateTime(2100, 1, 1, 8, 30)), isFalse);
    expect(canOpen(capsule, DateTime(2025, 1, 1)), isTrue);
    expect(sealedEntry(capsule, DateTime(2025, 1, 2)), isTrue);
    await expectLater(scrapbookPdf([letter, capsule]), throwsFormatException);
    final archive = ZipDecoder().decodeBytes(
      photoCollection([
        {
          ...letter,
          'photo': base64Encode([8]),
        },
        {
          ...capsule,
          'photo': base64Encode([9]),
        },
        {
          ...entry,
          'photo': base64Encode([1, 2]),
        },
      ]),
    );
    expect(archive.files.single.name, 'hugshuffle-2025-05-01-1.png');
    expect(archive.files.single.content, [1, 2]);
  });

  test('PDF scrapbook uses bundled fonts, a long message and a photo', () async {
    final result = await scrapbookPdf([
      {
        ...entry,
        'body': 'A bright day. ' * 240,
        'photo':
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      },
      letter,
    ]);
    expect(ascii.decode(result.take(4).toList()), '%PDF');
    expect(latin1.decode(result).trim(), endsWith('%%EOF'));
  });

  testWidgets(
    'Search places, export only current results and reveal a due capsule',
    (tester) async {
      final data = {
        'a': 'A',
        'b': 'B',
        'memories': [
          entry,
          letter,
          {...capsule},
        ],
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Memories(data: data, save: () {}, award: (_, _) {}),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pine street');
      await tester.pumpAndSettle();
      expect(find.text('Rainy day'), findsOneWidget);
      await tap(find.byTooltip('Export filtered entries'));
      expect(find.text('Rainy day'), findsOneWidget);
      expect(find.text('Tomorrow'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.text('Letters'));
      expect(find.text('A secret location'), findsNothing);
      expect(find.byTooltip('Export filtered entries'), findsNothing);
      await tap(find.text('Capsules'));
      await tap(find.text('Birthday'));
      expect(find.text('A hidden message'), findsNothing);
      await tap(find.text('We’re ready · Open together'));
      expect(find.text('A hidden message'), findsOneWidget);
      expect((data['memories'] as List).last['opened'], true);
    },
  );
}
