import 'dart:math' as math;
import 'dart:ui' show ClipOp, PathMetric;

import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/material.dart';

/// How the strokes of a character frame run.
enum CellRule { single, dashed, twin, heavy }

/// The cell where two strokes of a frame meet.
enum CellCorner { round, square, plus }

/// A sign set into the top rule of a frame, three cells from its corner. A
/// [tick] hangs from the unbroken rule over the first letter of a field.
enum CellMark { star, spark, alert, cross, equal, caption, tick }

/// Inset of a frame on each side: one cell of the character grid.
const double cellWidth = 10, cellHeight = 16;

/// Dash and gap of a dotted rule.
const double cellDash = 2.2, cellGap = 1;

/// A frame of box characters at any size. Each stroke runs through the middle
/// of its cell, so corners, sides and marks always meet, which text cannot
/// promise once its size or its container changes. [ends] leaves only the two
/// sides, as around a field that opens a list, and a short run of the top rule
/// where a mark needs one to sit in. The far sides of a [shaded] frame are
/// ruled twice.
@immutable
class CellFrame {
  const CellFrame({
    required this.ink,
    this.corner = CellCorner.round,
    this.rule = CellRule.single,
    this.mark,
    this.markInk,
    this.ends = false,
    this.shaded = false,
    this.weight = 1.5,
  });

  final Color ink;
  final CellCorner corner;
  final CellRule rule;
  final CellMark? mark;
  final Color? markInk;
  final bool ends, shaded;
  final double weight;

  void paint(Canvas canvas, Size room, {TextDirection? textDirection}) {
    if (room.width < cellWidth * 2 || room.height < cellHeight) return;
    final Paint pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = rule == CellRule.heavy ? weight * 2 : weight;
    // Its strokes meet the pixels only from a whole one.
    final Rect whole = PixelGrid(canvas).frame(Offset.zero & room);
    final Size size = whole.size;
    canvas
      ..save()
      ..translate(whole.left, whole.top);
    if (textDirection == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.save();
    if (ends) {
      canvas.clipPath(
        Path()
          ..addRect(Rect.fromLTWH(-1, 0, 13, size.height))
          ..addRect(Rect.fromLTWH(size.width - 12, 0, 13, size.height))
          ..addRect(
            mark == null ? Rect.zero : const Rect.fromLTRB(0, 0, 20, 12),
          )
          ..addRect(
            mark == null ? Rect.zero : const Rect.fromLTRB(46, 0, 60, 12),
          ),
      );
    } else if (mark != null && mark != CellMark.tick) {
      canvas.clipRect(
        const Rect.fromLTRB(20, 0, 46, cellHeight),
        clipOp: ClipOp.difference,
      );
    }
    switch (rule) {
      case CellRule.single:
        canvas.drawPath(_box(size, 4.75, 8.25), pen);
      case CellRule.dashed:
        canvas.drawPath(dashed(_box(size, 4.75, 8.25)), pen);
      case CellRule.twin:
        canvas.drawPath(_box(size, 3.25, 6.75), pen);
        canvas.drawPath(_box(size, 6.25, 9.75), pen);
      case CellRule.heavy:
        canvas.drawPath(_box(size, 5, 8.5), pen);
    }
    canvas.restore();
    if (corner == CellCorner.plus) {
      for (final double x in <double>[0, size.width - 9.5]) {
        for (final double y in <double>[0, size.height - 16.5]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, y + 8.25)
              ..relativeLineTo(9.5, 0)
              ..moveTo(x + 4.75, y + 3.5)
              ..relativeLineTo(0, 9.5),
            pen,
          );
        }
      }
    }
    if (shaded) {
      final Paint shade = Paint()..color = ink.withValues(alpha: ink.a * .55);
      final double right = size.width, foot = size.height;
      canvas.drawRect(
        Rect.fromLTRB(right - 2.5, 12, right - 1, foot - 4.5),
        shade,
      );
      canvas.drawRect(Rect.fromLTRB(9, foot - 6, right - 1, foot - 4.5), shade);
    }
    if (mark case final CellMark mark) _sign(canvas, mark);
    canvas.restore();
  }

  Path _box(Size size, double x, double y) {
    final Rect box = Rect.fromLTRB(x, y, size.width - x, size.height - y);
    return corner == CellCorner.round
        ? (Path()..addRRect(RRect.fromRectAndRadius(box, _round)))
        : (Path()..addRect(box));
  }

  void _sign(Canvas canvas, CellMark mark) {
    final Paint pen = Paint()
      ..color = markInk ?? ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    switch (mark) {
      case CellMark.star:
        canvas.drawPath(_star(3, 5.25), pen..style = PaintingStyle.fill);
      case CellMark.spark:
        canvas.drawPath(_star(3.5, 4.75), pen..strokeWidth = 1);
      case CellMark.alert:
        pen.strokeWidth = 2;
        canvas.drawLine(const Offset(33, 2.75), const Offset(33, 9.5), pen);
        canvas.drawLine(const Offset(33, 11.5), const Offset(33, 13.5), pen);
      case CellMark.cross:
        canvas.drawLine(
          const Offset(29.5, 4.75),
          const Offset(36.5, 11.75),
          pen,
        );
        canvas.drawLine(
          const Offset(36.5, 4.75),
          const Offset(29.5, 11.75),
          pen,
        );
      case CellMark.equal:
        canvas.drawLine(
          const Offset(28.5, 6.25),
          const Offset(37.5, 6.25),
          pen,
        );
        canvas.drawLine(
          const Offset(28.5, 10.25),
          const Offset(37.5, 10.25),
          pen,
        );
      case CellMark.caption:
        final Paint cap = Paint()
          ..color = ink
          ..strokeWidth = 1.5;
        canvas.drawLine(const Offset(20, 4.5), const Offset(20, 12), cap);
        canvas.drawLine(const Offset(46, 4.5), const Offset(46, 12), cap);
        canvas.drawPath(
          Path()..addPolygon(const <Offset>[
            Offset(33, 3.25),
            Offset(38, 8.25),
            Offset(33, 13.25),
            Offset(28, 8.25),
          ], true),
          pen..style = PaintingStyle.fill,
        );
      case CellMark.tick:
        canvas.drawLine(
          const Offset(24.75, 8.25),
          const Offset(24.75, 13.25),
          pen,
        );
    }
  }

  static const Radius _round = Radius.circular(4);

  /// Four concave sides around the middle of the mark's cell.
  static Path _star(double top, double reach) {
    const double x = 33, y = 8.25, waist = .6;
    return Path()
      ..moveTo(x, top)
      ..quadraticBezierTo(x + waist, y - waist, x + reach, y)
      ..quadraticBezierTo(x + waist, y + waist, x, y * 2 - top)
      ..quadraticBezierTo(x - waist, y + waist, x - reach, y)
      ..quadraticBezierTo(x - waist, y - waist, x, top);
  }

  @override
  bool operator ==(Object other) =>
      other is CellFrame &&
      other.ink == ink &&
      other.corner == corner &&
      other.rule == rule &&
      other.mark == mark &&
      other.markInk == markInk &&
      other.ends == ends &&
      other.shaded == shaded &&
      other.weight == weight;

  @override
  int get hashCode =>
      Object.hash(ink, corner, rule, mark, markInk, ends, shaded, weight);
}

/// [path] in the dashes of a dotted rule.
Path dashed(Path path) {
  final Path run = Path();
  for (final PathMetric line in path.computeMetrics()) {
    for (double at = 0; at < line.length; at += cellDash + cellGap) {
      run.addPath(
        line.extractPath(at, math.min(line.length, at + cellDash)),
        Offset.zero,
      );
    }
  }
  return run;
}

/// Keyboard focus as dashes around the cells of a control. Every side ends in
/// a dash and has one in its middle, so the corners are always closed.
class CellFocus extends Border {
  CellFocus(Color ink) : super.fromBorderSide(BorderSide(color: ink, width: 2));

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    final double weight = top.width;
    final Paint paint = Paint()..color = top.color;
    void side(double length, Rect Function(double at) dash) {
      final int pairs = math.max(1, ((length - _dash) / 16).round());
      final double step = (length - _dash) / (2 * pairs);
      for (int i = 0; i <= 2 * pairs; i++) {
        canvas.drawRect(dash(i * step), paint);
      }
    }

    side(
      rect.width,
      (double at) => Rect.fromLTWH(rect.left + at, rect.top, _dash, weight),
    );
    side(
      rect.width,
      (double at) =>
          Rect.fromLTWH(rect.left + at, rect.bottom - weight, _dash, weight),
    );
    side(
      rect.height,
      (double at) => Rect.fromLTWH(rect.left, rect.top + at, weight, _dash),
    );
    side(
      rect.height,
      (double at) =>
          Rect.fromLTWH(rect.right - weight, rect.top + at, weight, _dash),
    );
  }

  static const double _dash = 5;
}

class CellFramePainter extends CustomPainter {
  const CellFramePainter(this.frame, {this.textDirection});
  final CellFrame frame;
  final TextDirection? textDirection;

  @override
  void paint(Canvas canvas, Size size) =>
      frame.paint(canvas, size, textDirection: textDirection);

  @override
  bool shouldRepaint(CellFramePainter old) =>
      old.frame != frame || old.textDirection != textDirection;
}

/// [frame] over [child], mirrored with the direction of the page.
class CellFramed extends StatelessWidget {
  const CellFramed({required this.frame, required this.child, super.key});
  final CellFrame frame;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: CellFramePainter(
      frame,
      textDirection: Directionality.of(context),
    ),
    child: child,
  );
}

/// [frame] as the outline of a floating surface.
class CellArt extends EdgeArt {
  const CellArt(this.frame);
  final CellFrame frame;

  @override
  EdgeInsets get insets =>
      const EdgeInsets.symmetric(vertical: cellHeight, horizontal: cellWidth);

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) =>
      frame.paint(canvas, size, textDirection: textDirection);

  @override
  bool operator ==(Object other) => other is CellArt && other.frame == frame;

  @override
  int get hashCode => frame.hashCode;
}

/// Bounds of the fill of a framed surface, which stops at its rules.
class CellField extends RoundedRectangleBorder {
  const CellField();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(const EdgeInsets.fromLTRB(5, 8, 5, 9).deflateRect(rect));
}

/// A rule through the middle of its box, solid or in dashes.
class CellRulePainter extends CustomPainter {
  const CellRulePainter(
    this.ink, {
    this.weight = 1.5,
    this.dash = 0,
    this.gap = 0,
  });
  final Color ink;
  final double weight, dash, gap;

  @override
  void paint(Canvas canvas, Size size) {
    final bool across = size.width >= size.height;
    final PixelGrid grid = PixelGrid(canvas);
    final Paint pen = Paint()..color = ink;
    final double length = across ? size.width : size.height;
    final double step = dash > 0 ? dash + gap : length;
    for (double at = 0; at < length; at += step) {
      final double end = dash > 0 ? math.min(length, at + dash) : length;
      canvas.drawRect(
        across
            ? grid.across(size.height / 2, at, end, weight)
            : grid.down(size.width / 2, at, end, weight),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(CellRulePainter old) =>
      old.ink != ink ||
      old.weight != weight ||
      old.dash != dash ||
      old.gap != gap;
}

/// A rail of dots along the middle of a scrollbar.
class DottedRail extends CustomPainter {
  const DottedRail(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final bool vertical = size.height > size.width;
    final double length = vertical ? size.height : size.width;
    final Paint paint = Paint()..color = ink;
    for (double at = 3; at < length; at += 6) {
      canvas.drawCircle(
        vertical ? Offset(size.width / 2, at) : Offset(at, size.height / 2),
        1.2,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(DottedRail old) => old.ink != ink;
}

/// Width of one character of ArcaneMono at [size].
double cellAdvance(double size) => size * .60205;

/// A rule under each digit of a code that is typed into one field.
class DigitRules extends CustomPainter {
  const DigitRules(this.count, this.start, this.size, this.ink);
  final int count;
  final double start, size;
  final Color ink;

  @override
  void paint(Canvas canvas, Size box) {
    final double cell = cellAdvance(size);
    final PixelGrid grid = PixelGrid(canvas);
    final Paint paint = Paint()..color = ink;
    for (int i = 0; i < count; i++) {
      final double left = start + 2 * i * cell;
      canvas.drawRect(
        grid.across(box.height / 2 + size * .68, left, left + cell, 1.5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(DigitRules old) =>
      old.count != count ||
      old.start != start ||
      old.size != size ||
      old.ink != ink;
}
