import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

typedef ScrapbookRecord = Map<String, dynamic>;

bool canOpen(ScrapbookRecord entry, DateTime now) {
  if (entry['type'] == 'capsule') {
    final opens = DateTime.tryParse(entry['opens'] ?? '');
    return opens != null && !opens.isAfter(now);
  }
  if (entry['type'] == 'letter' && entry['delivery'] != null) {
    final opens = DateTime.tryParse(entry['delivery']);
    return opens != null && !opens.isAfter(now);
  }
  return true;
}

/// Legacy capsules became visible automatically on their opening day.
/// New capsules also require an explicit joint reveal.
bool sealedEntry(ScrapbookRecord entry, DateTime now) =>
    !canOpen(entry, now) ||
    (entry['type'] == 'capsule' && entry['opened'] == false);

List<ScrapbookRecord> _released(Iterable<ScrapbookRecord> source) =>
    source.where((entry) => !sealedEntry(entry, DateTime.now())).toList();

Uint8List photoCollection(Iterable<ScrapbookRecord> entries) {
  final archive = Archive();
  var n = 0;
  for (final e in _released(entries)) {
    if (e['photo'] == null) continue;
    // Names never incorporate arbitrary user-entered file paths.
    final date = DateTime.parse(e['date']).toIso8601String().substring(0, 10);
    archive.addFile(
      ArchiveFile.bytes(
        'hugshuffle-$date-${++n}.png',
        base64Decode(e['photo']),
      ),
    );
  }
  if (n == 0) throw const FormatException('No available photos.');
  return ZipEncoder().encodeBytes(archive);
}

Future<Uint8List> scrapbookPdf(Iterable<ScrapbookRecord> source) async {
  final entries = _released(source);
  if (entries.isEmpty) throw const FormatException('No available entries.');
  final regular = pw.Font.ttf(await rootBundle.load('assets/Nunito400.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/Nunito900.ttf'));
  final pdf = pw.Document(
    title: 'Our scrapbook',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  const ink = PdfColor.fromInt(0xff392740);
  const accent = PdfColor.fromInt(0xffaf2e57);
  const blush = PdfColor.fromInt(0xffffe8f0);
  final style = pw.TextStyle(fontSize: 12, color: ink);
  for (final (index, entry) in entries.indexed) {
    final photo = entry['photo'] == null
        ? null
        : pw.MemoryImage(base64Decode(entry['photo']));
    final meta = [
      entry['date'],
      entry['author'],
      entry['album'],
      entry['location'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join('   /   ');
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(44),
        header: (ctx) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 30),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'HugShuffle',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: accent,
                  fontSize: 19,
                ),
              ),
              pw.Text(
                'Our scrapbook    /    ${index + 1} of ${entries.length}',
                style: style,
              ),
            ],
          ),
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('${ctx.pageNumber}', style: style),
        ),
        build: (ctx) => [
          pw.Container(
            width: double.infinity,
            color: blush,
            padding: const pw.EdgeInsets.all(18),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(meta, style: pw.TextStyle(color: accent, fontSize: 12)),
                pw.SizedBox(height: 8),
                pw.Text(
                  entry['title'],
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          if (photo != null) ...[
            pw.Center(
              child: pw.Image(
                photo,
                height: 260,
                width: 480,
                fit: pw.BoxFit.contain,
              ),
            ),
            pw.SizedBox(height: 18),
          ],
          pw.Text(
            entry['body'] ?? '',
            style: pw.TextStyle(fontSize: 14, color: ink, lineSpacing: 4),
            overflow: pw.TextOverflow.span,
          ),
        ],
      ),
    );
  }
  return pdf.save();
}

/// A second tap after generation preserves the browser's user activation for
/// the system share dialog. Downloads also work without the Web Share API.
class ScrapbookExport extends StatefulWidget {
  const ScrapbookExport({super.key, required this.items});
  final List<ScrapbookRecord> items;
  @override
  State<ScrapbookExport> createState() => _ScrapbookExportState();
}

class _ScrapbookExportState extends State<ScrapbookExport> {
  bool pdf = true, consent = false, busy = false;
  Uint8List? bytes;
  String? error;
  Future<void> action(BuildContext anchor) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (bytes == null) {
        bytes = pdf
            ? await scrapbookPdf(widget.items)
            : photoCollection(widget.items);
      } else {
        final box = anchor.findRenderObject() as RenderBox;
        final filename = pdf
            ? 'HugShuffle-scrapbook.pdf'
            : 'HugShuffle-photos.zip';
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                bytes!,
                name: filename,
                mimeType: pdf ? 'application/pdf' : 'application/zip',
              ),
            ],
            fileNameOverrides: [filename],
            sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
            downloadFallbackEnabled: true,
          ),
        );
      }
    } catch (_) {
      error = 'Could not export. Try fewer entries or another device.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = _released(widget.items);
    final photos = available.where((entry) => entry['photo'] != null).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Export scrapbook')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Export your filtered list',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Only visible entries in this collection are included. Sealed items, videos and voice notes are excluded.',
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final mode in [true, false])
                      ChoiceChip(
                        label: Text(mode ? 'PDF book' : 'Photo ZIP'),
                        selected: pdf == mode,
                        onSelected: busy || (!mode && photos == 0)
                            ? null
                            : (_) => setState(() {
                                pdf = mode;
                                consent = false;
                                bytes = null;
                                error = null;
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  pdf
                      ? 'Includes titles, message text, authors, albums, place labels and $photos photos.'
                      : 'Includes $photos resized photos.',
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: consent,
                  onChanged: busy
                      ? null
                      : (v) => setState(() => consent = v == true),
                  title: const Text('We both agree to export this content.'),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                Builder(
                  builder: (ctx) => FilledButton.icon(
                    onPressed: !consent || busy || available.isEmpty
                        ? null
                        : () => action(ctx),
                    icon: Icon(
                      bytes == null
                          ? Icons.file_copy_outlined
                          : Icons.ios_share_rounded,
                    ),
                    label: Text(
                      busy
                          ? 'Working…'
                          : bytes == null
                          ? 'Prepare file'
                          : 'Save or share file',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Included entries',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final item in available.where(
                  (e) => pdf || e['photo'] != null,
                ))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item['title']),
                    subtitle: Text(item['date']),
                    leading: Icon(
                      item['photo'] != null
                          ? Icons.photo_outlined
                          : Icons.notes,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
