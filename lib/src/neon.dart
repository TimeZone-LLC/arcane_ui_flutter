import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:flutter/material.dart';

bool isNeon(a.ArcaneTheme theme) =>
    theme.colors.roles != null &&
    theme.controls.buttonStyle == a.ButtonStyleId.neon;

/// Light around the focused control.
BoxShadow neonHalo(Color tone) =>
    BoxShadow(color: tone.withValues(alpha: tone.a * .45), blurRadius: 14);

/// Focus ring with its halo. A negative [gap] draws it inside the control.
class NeonRing extends CustomPainter {
  const NeonRing(this.tone, {this.radius = 4, this.gap = 2});
  final Color tone;
  final double radius, gap;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect shape = BorderRadius.circular(radius)
        .toRRect(Offset.zero & size);
    OuterCardShadow(
      BorderRadius.circular(radius),
      neonHalo(tone),
    ).paint(canvas, size);
    canvas.drawDRRect(
      shape.inflate(gap + 2),
      shape.inflate(gap),
      Paint()..color = tone,
    );
  }

  @override
  bool shouldRepaint(NeonRing old) =>
      tone != old.tone || radius != old.radius || gap != old.gap;
}

/// Marks the keyboard focus of a control painted by [child].
Widget neonFocus(
  a.ThemePalette palette,
  Widget child, {
  required bool on,
  double radius = 4,
  double gap = 2,
}) => CustomPaint(
  foregroundPainter: on
      ? NeonRing(Color(palette.ring), radius: radius, gap: gap)
      : null,
  child: child,
);

/// Writes the label and the icon of a key in [ink].
Widget neonLabel(Widget child, int ink) => IconTheme.merge(
  data: IconThemeData(color: Color(ink)),
  child: DefaultTextStyle.merge(
    style: TextStyle(color: Color(ink)),
    child: child,
  ),
);

/// The lamp near the lower edge of a key.
class NeonLamp extends CustomPainter {
  const NeonLamp(this.palette, {required this.on});
  final a.ThemePalette palette;
  final bool on;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTWH(size.width / 2 - 7, size.height - 6, 14, 2),
    Paint()..color = Color(palette.lamp(on)),
  );

  @override
  bool shouldRepaint(NeonLamp old) => palette != old.palette || on != old.on;
}

/// Row of segments, lit between [from] and [to]. A segment is never cut.
class SegmentRow extends CustomPainter {
  const SegmentRow(this.face, this.from, this.to, {required this.rtl});
  final MeterFace face;
  final double from, to;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const double step = MeterFace.tick + MeterFace.tickGap;
    final Paint lit = Paint()..color = Color(face.ink);
    final Paint unlit = Paint()..color = Color(face.unlit);
    final double start = size.width * from, end = size.width * to;
    canvas.clipRect(Offset.zero & size);
    for (double x = 0; x < size.width; x += step) {
      final bool on = x < end - .01 && x + MeterFace.tick > start;
      canvas.drawRect(
        Rect.fromLTWH(
          rtl ? size.width - x - MeterFace.tick : x,
          0,
          MeterFace.tick,
          size.height,
        ),
        on ? lit : unlit,
      );
    }
  }

  @override
  bool shouldRepaint(SegmentRow old) =>
      face != old.face || from != old.from || to != old.to || rtl != old.rtl;
}

/// Segments around a circle, clockwise from the top. [shade] colors each one.
class SegmentDial extends CustomPainter {
  const SegmentDial({
    required this.count,
    required this.breadth,
    required this.shade,
    this.inset = 0,
    this.turn = 0,
    this.key,
  });
  final int count, turn;
  final double breadth, inset;
  final Color Function(int index) shade;

  /// Changes whenever [shade] does.
  final Object? key;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = (Offset.zero & size).deflate(inset + breadth / 2);
    final double step = 2 * math.pi / count;
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = breadth;
    for (int i = 0; i < count; i++) {
      canvas.drawArc(
        rect,
        (i + turn) * step - math.pi / 2,
        step * .6,
        false,
        paint..color = shade(i),
      );
    }
  }

  @override
  bool shouldRepaint(SegmentDial old) =>
      count != old.count ||
      turn != old.turn ||
      breadth != old.breadth ||
      inset != old.inset ||
      key != old.key;
}
