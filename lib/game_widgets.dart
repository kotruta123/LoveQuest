import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'game_decks.dart';
import 'languages.dart';

class RoundClock extends StatefulWidget {
  const RoundClock(this.seconds, {super.key});
  final int seconds;
  @override
  State<RoundClock> createState() => _RoundClockState();
}

class _RoundClockState extends State<RoundClock> {
  late int left;
  late Timer timer;
  @override
  void initState() {
    super.initState();
    left = widget.seconds;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => left--);
      if (left == 0) t.cancel();
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    left == 0
        ? context.tr('Time! Finish at your own pace.')
        : context.tr('{n} seconds', {'n': left}),
    textAlign: TextAlign.center,
    style: TextStyle(
      color: Theme.of(context).colorScheme.primary,
      fontWeight: FontWeight.w800,
    ),
  );
}

class SketchPad extends StatefulWidget {
  const SketchPad({super.key, required this.lines, required this.readOnly});
  final List<({Color color, List<Offset> path})> lines;
  final bool readOnly;
  @override
  State<SketchPad> createState() => _SketchPadState();
}

class _SketchPadState extends State<SketchPad> {
  static const inks = [
    Color(0xff291b46),
    Color(0xffd82e61),
    Color(0xff286dcc),
    Color(0xff168675),
  ];
  Color ink = inks.first;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox.square(
        dimension: math.min(320.0, MediaQuery.sizeOf(context).width - 100),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: ColoredBox(
            color: Colors.white,
            child: LayoutBuilder(
              builder: (context, box) {
                Offset normalize(Offset p) => p / box.maxWidth;
                final canvas = CustomPaint(
                  painter: _SketchPainter(widget.lines),
                  size: Size.infinite,
                );
                if (widget.readOnly) return canvas;
                return RawGestureDetector(
                  gestures: {
                    EagerGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          EagerGestureRecognizer
                        >(EagerGestureRecognizer.new, (recognizer) {}),
                  },
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (d) => setState(
                      () => widget.lines.add((
                        color: ink,
                        path: [normalize(d.localPosition)],
                      )),
                    ),
                    onPointerMove: (d) {
                      if (widget.lines.isNotEmpty) {
                        setState(
                          () => widget.lines.last.path.add(
                            normalize(d.localPosition),
                          ),
                        );
                      }
                    },
                    child: canvas,
                  ),
                );
              },
            ),
          ),
        ),
      ),
      if (!widget.readOnly)
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final (i, c) in inks.indexed)
              IconButton(
                tooltip: context.tr(['Ink', 'Rose', 'Blue', 'Green'][i]),
                onPressed: () => setState(() => ink = c),
                icon: Icon(
                  ink == c ? Icons.check_circle : Icons.circle,
                  color: c,
                ),
              ),
            IconButton(
              tooltip: context.tr('Undo stroke'),
              onPressed: widget.lines.isEmpty
                  ? null
                  : () => setState(() => widget.lines.removeLast()),
              icon: const Icon(Icons.undo),
            ),
          ],
        ),
    ],
  );
}

class _SketchPainter extends CustomPainter {
  final List<({Color color, List<Offset> path})> lines;
  _SketchPainter(this.lines);
  @override
  void paint(Canvas canvas, Size size) {
    for (final line in lines) {
      final ink = Paint()
        ..color = line.color
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      final points = line.path;
      canvas.drawCircle(points.first * size.width, 2, ink);
      for (int i = 1; i < points.length; i++) {
        canvas.drawLine(
          points[i - 1] * size.width,
          points[i] * size.width,
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SketchPainter oldDelegate) => true;
}

class SpinWheel extends StatefulWidget {
  const SpinWheel({super.key, required this.onDone});
  final ValueChanged<String> onDone;
  @override
  State<SpinWheel> createState() => _SpinWheelState();
}

class _SpinWheelState extends State<SpinWheel> {
  double turns = 0;
  int index = -1;
  bool busy = false;
  void spin() {
    setState(() {
      busy = true;
      index = math.Random().nextInt(wheelOptions.length);
      turns = turns.ceil() + 4 - index / wheelOptions.length;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Icon(
        Icons.arrow_drop_down,
        size: 42,
        color: Theme.of(context).colorScheme.primary,
      ),
      AnimatedRotation(
        turns: turns,
        curve: Curves.easeOutCubic,
        duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 10 : 1800,
        ),
        onEnd: () => setState(() => busy = false),
        child: const SizedBox.square(
          dimension: 214,
          child: CustomPaint(painter: _WheelPainter()),
        ),
      ),
      const SizedBox(height: 20),
      if (index >= 0 && !busy) ...[
        Text(
          context.tr(wheelOptions[index]),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => widget.onDone(context.tr(wheelOptions[index])),
          child: Text(context.tr('We did it!')),
        ),
      ],
      OutlinedButton(
        onPressed: busy ? null : spin,
        child: Text(context.tr(index < 0 ? 'Spin the wheel' : 'Spin again')),
      ),
    ],
  );
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final step = math.pi * 2 / wheelOptions.length;
    final colors = [
      const Color(0xffd53766),
      const Color(0xff693fbc),
      const Color(0xff9c3768),
      const Color(0xff503590),
    ];
    final icons = [
      Icons.music_note,
      Icons.restaurant,
      Icons.favorite,
      Icons.brush,
      Icons.photo,
      Icons.headphones,
      Icons.handshake,
      Icons.mood,
    ];
    for (final (i, icon) in icons.indexed) {
      final angle = i * step - math.pi / 2;
      canvas.drawArc(
        Offset.zero & size,
        angle - step / 2,
        step,
        true,
        Paint()..color = colors[i % colors.length],
      );
      final glyph = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            color: Colors.white,
            fontFamily: icon.fontFamily,
            fontSize: 24,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      glyph.paint(
        canvas,
        center +
            Offset.fromDirection(angle, size.width * 0.34) -
            Offset(glyph.width / 2, glyph.height / 2),
      );
    }
    canvas.drawCircle(center, size.width * 0.11, Paint()..color = Colors.white);
    canvas.drawCircle(center, size.width * 0.07, Paint()..color = colors.first);
  }

  @override
  bool shouldRepaint(_WheelPainter oldDelegate) => false;
}
