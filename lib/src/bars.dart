import 'dart:math' as math;

import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/material.dart';

/// Track and level of a progress bar without a family frame.
class LevelBar extends StatelessWidget {
  const LevelBar({
    required this.value,
    required this.color,
    required this.track,
    this.label,
    this.height = 8,
    this.radius = 0,
    this.rounded = false,
    this.hairline = false,
    super.key,
  });

  final double value, height, radius;
  final bool rounded, hairline;
  final Color color, track;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    value: '${(value * 100).round()}%',
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: LevelPaint(
          0,
          value,
          color,
          track,
          math.min(radius, height / 2),
          Directionality.of(context) == TextDirection.rtl,
          rounded: rounded,
          hairline: hairline,
        ),
      ),
    ),
  );
}

/// A track with one filled run, in fractions from the start edge.
class LevelPaint extends CustomPainter {
  const LevelPaint(
    this.from,
    this.to,
    this.color,
    this.track,
    this.radius,
    this.rtl, {
    this.rounded = false,
    this.hairline = false,
  });
  final double from, to, radius;
  final Color color, track;
  final bool rtl, rounded;

  /// Track and run end on whole device pixels.
  final bool hairline;

  @override
  void paint(Canvas canvas, Size size) {
    final PixelGrid? grid = hairline ? PixelGrid(canvas) : null;
    Rect placed(Rect part) => grid?.frame(part) ?? part;
    final RRect box = RRect.fromRectAndRadius(
      placed(Offset.zero & size),
      Radius.circular(radius),
    );
    canvas
      ..clipRRect(box)
      ..drawRRect(box, Paint()..color = track);
    if (to <= from) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        placed(_span(size, from, to, rtl: rtl)),
        rounded ? Radius.circular(radius) : Radius.zero,
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(LevelPaint old) =>
      old.from != from ||
      old.to != to ||
      old.color != color ||
      old.track != track ||
      old.radius != radius ||
      old.rtl != rtl ||
      old.rounded != rounded ||
      old.hairline != hairline;
}

Rect _span(Size size, double from, double to, {required bool rtl}) {
  final double start = size.width * from, end = size.width * to;
  return rtl
      ? Rect.fromLTRB(size.width - end, 0, size.width - start, size.height)
      : Rect.fromLTRB(start, 0, end, size.height);
}

/// Track and arc of a ring, starting at the top.
class RingGauge extends StatelessWidget {
  const RingGauge({
    required this.value,
    required this.stroke,
    required this.color,
    required this.track,
    this.rounded = false,
    this.child,
    super.key,
  });
  final double value, stroke;
  final bool rounded;
  final Color color, track;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RingPaint(this),
    child: Center(child: child),
  );
}

class _RingPaint extends CustomPainter {
  const _RingPaint(this.ring);
  final RingGauge ring;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: math.max(0, (size.shortestSide - ring.stroke) / 2),
    );
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ring.stroke
      ..color = ring.track;
    canvas.drawOval(box, paint);
    if (ring.value <= 0) return;
    canvas.drawArc(
      box,
      -math.pi / 2,
      2 * math.pi * ring.value.clamp(0, 1),
      false,
      paint
        ..color = ring.color
        ..strokeCap = ring.rounded ? StrokeCap.round : StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(_RingPaint old) =>
      old.ring.value != ring.value ||
      old.ring.stroke != ring.stroke ||
      old.ring.rounded != ring.rounded ||
      old.ring.color != ring.color ||
      old.ring.track != ring.track;
}
