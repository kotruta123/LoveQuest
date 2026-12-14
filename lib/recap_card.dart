import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

// Yearly recaps are limited to aggregate counts. Other share flows provide
// a short title and public summary, with a preview before anything leaves.
class RecapCard extends StatefulWidget {
  const RecapCard({
    super.key,
    required this.year,
    required this.entries,
    required this.days,
    required this.favorites,
  }) : publicResult = null;
  const RecapCard.result({
    super.key,
    required String title,
    required String detail,
  }) : year = 0,
       entries = 0,
       days = 0,
       favorites = 0,
       publicResult = (title, detail);
  final (String, String)? publicResult;
  final int year;
  final int entries;
  final int days;
  final int favorites;

  @override
  State<RecapCard> createState() => _RecapCardState();
}

enum _Format {
  story('Story', 1080, 1920),
  square('Square', 1080, 1080),
  wide('Wide', 1200, 630);

  const _Format(this.label, this.width, this.height);
  final String label;
  final int width;
  final int height;
}

class _RecapCardState extends State<RecapCard> {
  _Format format = _Format.story;
  late Future<Uint8List> preview = render(format);
  bool consent = false;
  bool busy = false;

  Future<Uint8List> render(_Format shape) async {
    final data = await rootBundle.load('assets/pair.png');
    final image = await decodeImageFromList(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final width = shape.width.toDouble();
    final height = shape.height.toDouble();
    final rect = Rect.fromLTWH(0, 0, width, height);
    const colors = [Color(0xFFFFE2E9), Color(0xFFFFF4DA), Color(0xFFE2DBFF)];
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );

    final wide = shape == _Format.wide;
    final story = shape == _Format.story;
    final custom = widget.publicResult;
    final center = width * (wide ? .30 : .50);
    final offset = Offset(
      width * (wide ? .76 : .50),
      height *
          (wide
              ? .50
              : custom != null
              ? 0.49
              : .435),
    );
    final artWidth =
        width *
        (wide
            ? .47
            : story
            ? .90
            : custom != null
            ? 0.54
            : .62);
    paintImage(
      canvas: canvas,
      rect: Rect.fromCenter(
        center: offset,
        width: artWidth,
        height: artWidth * .67,
      ),
      image: image,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
    void caption(String text, double y, double size, {bool pink = false}) {
      final painter = TextPainter(
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            fontSize: size,
            color: pink ? const Color(0xFFA52E5C) : const Color(0xFF3E2546),
          ),
        ),
      )..layout();
      painter.paint(
        canvas,
        Offset(center - painter.width / 2, height * y - painter.height / 2),
      );
      painter.dispose();
    }

    if (custom != null) {
      void block(
        String raw,
        double y,
        double maxHeight,
        double size, {
        bool accent = false,
      }) {
        final message = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
        for (double point = size; point >= 18; point -= 2) {
          final painter = TextPainter(
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            text: TextSpan(
              text: message,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: accent ? FontWeight.w800 : FontWeight.w900,
                fontSize: point,
                height: 1.1,
                color: accent
                    ? const Color(0xffa52e5c)
                    : const Color(0xff3e2546),
              ),
            ),
          )..layout(maxWidth: width * (wide ? 0.46 : .86));
          if (painter.height <= maxHeight * height) {
            painter.paint(
              canvas,
              Offset(
                center - painter.width / 2,
                height * y - painter.height / 2,
              ),
            );
            painter.dispose();
            return;
          }
          painter.dispose();
        }
        throw const FormatException('The caption is too long.');
      }

      caption('HugShuffle', wide ? 0.15 : .07, wide ? 36 : 44, pink: true);
      block(
        custom.$1,
        wide ? 0.39 : .205,
        wide ? 0.27 : .20,
        wide
            ? 68
            : story
            ? 98
            : 78,
      );
      block(
        custom.$2,
        wide ? 0.72 : .805,
        wide ? 0.29 : .225,
        wide
            ? 42
            : story
            ? 70
            : 54,
        accent: true,
      );
    } else {
      caption('HugShuffle', wide ? .19 : .085, wide ? 35 : 46, pink: true);
      caption(
        'Our ${widget.year}',
        wide
            ? .35
            : story
            ? .19
            : .177,
        wide ? 88 : 106,
      );
      caption(
        '${widget.entries} ${widget.entries == 1 ? 'moment' : 'moments'} saved',
        wide ? .52 : .696,
        wide ? 48 : 71,
      );
      caption(
        'across ${widget.days} ${widget.days == 1 ? 'day' : 'days'}',
        wide ? .63 : .776,
        wide ? 41 : 58,
      );
      caption(
        '${widget.favorites} ${widget.favorites == 1 ? 'favorite' : 'favorites'}',
        wide ? .78 : .88,
        wide ? 40 : 50,
        pink: true,
      );
    }
    final picture = recorder.endRecording();
    try {
      final result = await picture.toImage(shape.width, shape.height);
      try {
        final bytes = await result.toByteData(format: ui.ImageByteFormat.png);
        if (bytes == null) throw StateError('PNG encoding unavailable');
        return bytes.buffer.asUint8List(
          bytes.offsetInBytes,
          bytes.lengthInBytes,
        );
      } finally {
        result.dispose();
      }
    } finally {
      picture.dispose();
      image.dispose();
    }
  }

  Future<void> share(BuildContext anchor, Uint8List image) async {
    final box = anchor.findRenderObject() as RenderBox;
    final filename =
        'hugshuffle-${widget.publicResult == null ? widget.year : 'result'}-${format.name}.png';
    setState(() => busy = true);
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(image, mimeType: 'image/png', name: filename)],
          fileNameOverrides: [filename],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
          downloadFallbackEnabled: true,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open sharing on this device.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Preview card')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                children: [
                  for (final item in _Format.values)
                    ChoiceChip(
                      selected: format == item,
                      label: Text(item.label),
                      onSelected: busy
                          ? null
                          : (_) => setState(() {
                              consent = false;
                              format = item;
                              preview = render(format);
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              FutureBuilder<Uint8List>(
                key: ValueKey(format),
                future: preview,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text(
                      'Could not draw this card on your device.',
                    );
                  }
                  final png = snapshot.data;
                  if (png == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Column(
                    children: [
                      Image.memory(
                        png,
                        fit: BoxFit.contain,
                        height: MediaQuery.sizeOf(context).height * .45,
                        semanticLabel: widget.publicResult != null
                            ? '${widget.publicResult!.$1}. ${widget.publicResult!.$2}'
                            : 'Our ${widget.year}. ${widget.entries} moments saved across ${widget.days} days. ${widget.favorites} favorites.',
                      ),
                      const SizedBox(height: 10),
                      Text('${format.width} × ${format.height} px'),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: consent,
                        onChanged: busy
                            ? null
                            : (value) =>
                                  setState(() => consent = value == true),
                        title: const Text('We both agree to share this card.'),
                        subtitle: const Text(
                          'Only what you see in this preview is shared.',
                        ),
                      ),
                      Builder(
                        builder: (anchor) => FilledButton.icon(
                          onPressed: consent && !busy
                              ? () => share(anchor, png)
                              : null,
                          icon: const Icon(Icons.ios_share_rounded),
                          label: const Text('Share or save image'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
