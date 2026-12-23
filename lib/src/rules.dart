import 'dart:math' as math;

import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/material.dart';

/// How the foot of a ruled field is drawn: open to write on, out of use, or
/// locked.
enum RuleStroke { solid, dotted, double }

/// A rule to write on in place of a frame. Its uprights rise around the text
/// while the field is [open].
class RuledFrame extends StatelessWidget {
  const RuledFrame({
    required this.ink,
    required this.tick,
    required this.open,
    required this.duration,
    required this.child,
    this.weight = 1,
    this.stroke = RuleStroke.solid,
    super.key,
  });

  final Color ink;

  /// Height of the uprights at rest.
  final double tick, weight;
  final bool open;
  final RuleStroke stroke;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(end: open ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : duration,
    builder: (BuildContext context, double rise, Widget? child) => CustomPaint(
      foregroundPainter: _FieldRule(
        ink,
        tick,
        math.max(weight, 1 + rise),
        rise,
        stroke,
      ),
      child: child,
    ),
    child: child,
  );
}

class _FieldRule extends CustomPainter {
  const _FieldRule(this.ink, this.tick, this.weight, this.rise, this.stroke);
  final Color ink;
  final double tick, weight, rise;
  final RuleStroke stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint pen = Paint()..color = ink;
    final PixelGrid grid = PixelGrid(canvas);
    final Rect box = grid.frame(Offset.zero & size);
    final double line = grid.level(weight);
    final double foot = box.bottom - line;
    switch (stroke) {
      case RuleStroke.dotted:
        for (double x = box.left; x < box.right; x += 5) {
          canvas.drawRect(
            Rect.fromLTRB(x, foot, math.min(x + 2, box.right), box.bottom),
            pen,
          );
        }
      case RuleStroke.double:
        final double upper = foot - grid.level(3);
        canvas
          ..drawRect(Rect.fromLTWH(box.left, upper, box.width, line), pen)
          ..drawRect(Rect.fromLTWH(box.left, foot, box.width, line), pen);
      case RuleStroke.solid:
        final double top = grid.y(
          size.height - tick - (size.height - tick) * rise,
        );
        final double side = grid.upright(weight);
        canvas
          ..drawRect(Rect.fromLTRB(box.left, foot, box.right, box.bottom), pen)
          ..drawRect(Rect.fromLTRB(box.left, top, box.left + side, foot), pen)
          ..drawRect(
            Rect.fromLTRB(box.right - side, top, box.right, foot),
            pen,
          );
    }
  }

  @override
  bool shouldRepaint(_FieldRule old) =>
      old.ink != ink ||
      old.tick != tick ||
      old.weight != weight ||
      old.rise != rise ||
      old.stroke != stroke;
}

/// Progress on a ruler: a stroke every 8px on a baseline, and a block for each
/// interval between [from] and [to], or for one in [every].
class Ruler extends CustomPainter {
  const Ruler(
    this.face,
    this.from,
    this.to, {
    required this.rtl,
    this.every = 1,
  });
  final MeterFace face;
  final double from, to;
  final int every;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final Paint pen = Paint()..color = Color(face.barTrack);
    final PixelGrid grid = PixelGrid(canvas);
    final Rect box = grid.frame(Offset.zero & size);
    final double foot = box.bottom - grid.level(1);
    final double side = grid.upright(1);
    final double top = grid.y(size.height * .4);
    canvas
      ..clipRect(box)
      ..drawRect(Rect.fromLTRB(box.left, foot, box.right, box.bottom), pen);
    for (double x = 0; x < size.width; x += 8) {
      final double left = grid.x(x);
      canvas.drawRect(Rect.fromLTRB(left, top, left + side, foot), pen);
    }
    final double start = size.width * from, end = size.width * to;
    if (end <= start) return;
    canvas.clipRect(Rect.fromLTRB(start, 0, end, size.height));
    pen.color = Color(face.ink);
    for (double x = start; x < end; x += 8 * every) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 6, size.height), pen);
    }
  }

  @override
  bool shouldRepaint(Ruler old) =>
      old.face != face ||
      old.from != from ||
      old.to != to ||
      old.every != every ||
      old.rtl != rtl;
}

/// Progress on a dial: one block for each finished tick and a thin stroke for
/// each open one.
class Dial extends CustomPainter {
  const Dial({
    required this.value,
    required this.ticks,
    required this.stroke,
    required this.ink,
    required this.track,
  });
  final double value, stroke;
  final int ticks;
  final Color ink, track;

  @override
  void paint(Canvas canvas, Size size) {
    final double step = 2 * math.pi / ticks;
    final Paint pen = Paint()..style = PaintingStyle.stroke;
    void arc(int tick, double share, double depth, Color color) =>
        canvas.drawArc(
          Rect.fromCircle(
            center: size.center(Offset.zero),
            radius: (size.shortestSide - depth) / 2,
          ),
          step * tick - math.pi / 2,
          step * share,
          false,
          pen
            ..strokeWidth = depth
            ..color = color,
        );
    for (int i = 0; i < ticks; i++) {
      arc(i, .18, stroke * .6, track);
    }
    final double done = value.clamp(0.0, 1.0) * ticks;
    for (int i = 0; i < done; i++) {
      arc(i, math.min(done - i, MeterFace.block), stroke, ink);
    }
  }

  @override
  bool shouldRepaint(Dial old) =>
      old.value != value ||
      old.ticks != ticks ||
      old.stroke != stroke ||
      old.ink != ink ||
      old.track != track;
}

/// The scale of a slider. One line carries the marks, and the chosen part of
/// it is heavier.
class Graduation extends CustomPainter {
  const Graduation({
    required this.from,
    required this.to,
    required this.steps,
    required this.ink,
    required this.track,
    required this.rtl,
  });
  final double from, to;
  final int steps;
  final Color ink, track;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final Paint pen = Paint()..color = track;
    final PixelGrid grid = PixelGrid(canvas);
    final Rect box = grid.frame(Offset.zero & size);
    final double line = grid.level(1);
    final double middle = grid.y(size.height / 2 - .5);
    canvas.drawRect(Rect.fromLTWH(box.left, middle, box.width, line), pen);
    for (int i = 0; i <= steps; i++) {
      final double at = i / steps;
      canvas.drawRect(
        Rect.fromLTWH(
          grid.x((size.width - 1) * at),
          box.top,
          grid.upright(1),
          box.height,
        ),
        pen..color = at >= from && at <= to ? ink : track,
      );
    }
    canvas.drawRect(
      Rect.fromLTRB(
        size.width * from,
        middle - line,
        size.width * to,
        middle + 2 * line,
      ),
      pen..color = ink,
    );
  }

  @override
  bool shouldRepaint(Graduation old) =>
      old.from != from ||
      old.to != to ||
      old.steps != steps ||
      old.ink != ink ||
      old.track != track ||
      old.rtl != rtl;
}

/// Three strokes of a scale, 6px apart, that mark a place to hold.
class TickGrip extends StatelessWidget {
  const TickGrip(
    this.ink, {
    required this.depth,
    required this.axis,
    super.key,
  });
  final Color ink;

  /// Length of one stroke.
  final double depth;

  /// Direction in which the strokes follow each other.
  final Axis axis;

  static const double extent = 13;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: axis == Axis.horizontal ? Size(extent, depth) : Size(depth, extent),
      painter: _Strokes(ink, axis),
    ),
  );
}

class _Strokes extends CustomPainter {
  const _Strokes(this.ink, this.axis);
  final Color ink;
  final Axis axis;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint pen = Paint()..color = ink;
    final PixelGrid grid = PixelGrid(canvas);
    final Rect box = grid.frame(Offset.zero & size);
    for (double at = 0; at < TickGrip.extent; at += 6) {
      canvas.drawRect(
        axis == Axis.horizontal
            ? Rect.fromLTWH(grid.x(at), box.top, grid.upright(1), box.height)
            : Rect.fromLTWH(box.left, grid.y(at), box.width, grid.level(1)),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Strokes old) => old.ink != ink || old.axis != axis;
}

/// Strokes that close both ends of a cell at the foot of it.
class Uprights extends CustomPainter {
  const Uprights(this.ink, this.height);
  final Color ink;
  final double height;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint pen = Paint()..color = ink;
    final PixelGrid grid = PixelGrid(canvas);
    final Rect box = grid.frame(Offset.zero & size);
    final double top = grid.y(size.height - height), side = grid.upright(1);
    canvas
      ..drawRect(Rect.fromLTRB(box.left, top, box.left + side, box.bottom), pen)
      ..drawRect(
        Rect.fromLTRB(box.right - side, top, box.right, box.bottom),
        pen,
      );
  }

  @override
  bool shouldRepaint(Uprights old) => old.ink != ink || old.height != height;
}

/// Dots that lead the eye from a label to its value.
class Leader extends CustomPainter {
  const Leader(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint pen = Paint()..color = ink;
    final PixelGrid grid = PixelGrid(canvas);
    final Rect box = grid.frame(Offset.zero & size);
    final double dot = grid.upright(1), line = grid.level(1);
    for (double x = box.left; x < box.right; x += dot * 2) {
      canvas.drawRect(Rect.fromLTWH(x, box.top, dot, line), pen);
    }
  }

  @override
  bool shouldRepaint(Leader old) => old.ink != ink;
}
