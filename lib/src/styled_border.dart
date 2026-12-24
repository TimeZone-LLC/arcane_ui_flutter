import 'dart:math' as math;
import 'dart:ui';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_shape.dart';
import 'package:flutter/rendering.dart' show Matrix4;

class _Side {
  const _Side(this.index, this.color, this.style, this.width);
  factory _Side.of(int index, a.BoxLine? line, double width, Look look) =>
      _Side(index, inkOf(line!.color, look.text.color), line.style, width);

  /// Clockwise from the top.
  final int index;
  final Color color;
  final a.LineStyle style;
  final double width;

  bool get isLevel => index.isEven;

  /// Sides that let more shine through come first, then broken ones. Later
  /// sides cover the corners of the earlier ones.
  int before(_Side other) {
    final int byInk = color.a.compareTo(other.color.a);
    if (byInk != 0) return byInk;
    final int byStyle = _styles.indexOf(style) - _styles.indexOf(other.style);
    if (byStyle != 0) return byStyle;
    return _turns[index] - _turns[other.index];
  }

  static const List<a.LineStyle> _styles = <a.LineStyle>[
    a.LineStyle.dotted,
    a.LineStyle.dashed,
    a.LineStyle.solid,
  ];
  static const List<int> _turns = <int>[0, 2, 1, 3];
}

/// Paints the lines around a box, each side in its own color and style.
void paintBorder(Canvas canvas, Look look, RRect outer, Sides widths) {
  final a.BoxLines? border = look.style.border;
  if (border == null) return;
  final List<_Side> all = <_Side>[
    if (widths.top > 0) _Side.of(0, border.top, widths.top, look),
    if (widths.right > 0) _Side.of(1, border.right, widths.right, look),
    if (widths.bottom > 0) _Side.of(2, border.bottom, widths.bottom, look),
    if (widths.left > 0) _Side.of(3, border.left, widths.left, look),
  ];
  final List<_Side> sides = <_Side>[
    for (final _Side side in all)
      if (side.color.a > 0) side,
  ];
  if (sides.isEmpty) return;
  final RRect inner = insideOf(outer, widths);
  final _Side first = sides.first;
  final bool round = isRound(outer);
  final bool alike = sides.every(
    (_Side side) => side.color == first.color && side.style == first.style,
  );
  final bool isWhole = alike && sides.length == all.length;
  if (isWhole && first.style == a.LineStyle.solid) {
    canvas.drawDRRect(outer, inner, Paint()..color = first.color);
    return;
  }
  final double ratio = look.around.pixelRatio;
  if (isWhole &&
      round &&
      sides.length == 4 &&
      sides.every((_Side side) => side.width == first.width)) {
    _paintRing(canvas, outer, inner, widths, first, ratio);
    return;
  }
  sides.sort((_Side one, _Side other) => one.before(other));
  final Set<int> done = <int>{
    for (final _Side side in all)
      if (side.color.a == 0) side.index,
  };
  int from = 0;
  while (from < sides.length) {
    int to = from + 1;
    while (to < sides.length && sides[to].color.a == sides[from].color.a) {
      to++;
    }
    final double alpha = sides[from].color.a;
    // Sides that overlap in a corner must not shine through each other.
    final bool isGroup = alpha < 1 && to - from > 1;
    if (isGroup) {
      canvas.saveLayer(
        outer.outerRect.inflate(1),
        Paint()..color = Color.from(alpha: alpha, red: 0, green: 0, blue: 0),
      );
    }
    for (final _Side side in sides.sublist(from, to)) {
      bool cuts(int next) {
        final int at = all.indexWhere((_Side other) => other.index == next);
        if (at < 0) return false;
        if (round) return true;
        final _Side other = all[at];
        final bool covers =
            !done.contains(next) &&
            other.style == a.LineStyle.solid &&
            (other.color.a == 1 || other.color.a == alpha);
        return !covers && other.color != side.color;
      }

      _paintSide(
        canvas,
        outer,
        inner,
        widths,
        isGroup
            ? _Side(
                side.index,
                side.color.withValues(alpha: 1),
                side.style,
                side.width,
              )
            : side,
        ratio,
        cutsFrom: cuts((side.index + 3) % 4),
        cutsTo: cuts((side.index + 1) % 4),
      );
      done.add(side.index);
    }
    if (isGroup) canvas.restore();
    from = to;
  }
}

void _paintSide(
  Canvas canvas,
  RRect outer,
  RRect inner,
  Sides widths,
  _Side side,
  double ratio, {
  required bool cutsFrom,
  required bool cutsTo,
}) {
  final bool round = isRound(outer);
  final bool isSolid = side.style == a.LineStyle.solid;
  final Path part = _quad(
    side.index,
    outer.outerRect,
    inner.outerRect,
    cutsFrom: cutsFrom,
    cutsTo: cutsTo,
    reaches: round,
  );
  if (!round && isSolid) {
    canvas.drawPath(part, Paint()..color = side.color);
    return;
  }
  final bool clips = round || cutsFrom || cutsTo;
  if (clips) {
    canvas
      ..save()
      ..clipPath(part);
  }
  if (isSolid) {
    canvas.drawDRRect(outer, inner, Paint()..color = side.color);
  } else if (round) {
    _paintRing(canvas, outer, inner, widths, side, ratio);
  } else {
    final Rect rect = outer.outerRect;
    paintLine(
      canvas,
      switch (side.index) {
        0 => Rect.fromLTWH(rect.left, rect.top, rect.width, side.width),
        1 => Rect.fromLTWH(
          rect.right - side.width,
          rect.top,
          side.width,
          rect.height,
        ),
        2 => Rect.fromLTWH(
          rect.left,
          rect.bottom - side.width,
          rect.width,
          side.width,
        ),
        _ => Rect.fromLTWH(rect.left, rect.top, side.width, rect.height),
      },
      side.color,
      side.style,
      ratio,
      isLevel: side.isLevel,
    );
  }
  if (clips) canvas.restore();
}

/// The part of a frame that belongs to one side. At an end that cuts, it
/// leaves the other side its half of the corner.
Path _quad(
  int side,
  Rect outer,
  Rect inner, {
  required bool cutsFrom,
  required bool cutsTo,
  required bool reaches,
}) {
  final (Offset outerFrom, Offset outerTo) = switch (side) {
    0 => (outer.topLeft, outer.topRight),
    1 => (outer.topRight, outer.bottomRight),
    2 => (outer.bottomRight, outer.bottomLeft),
    _ => (outer.bottomLeft, outer.topLeft),
  };
  final (Offset innerFrom, Offset innerTo) = switch (side) {
    0 => (inner.topLeft, inner.topRight),
    1 => (inner.topRight, inner.bottomRight),
    2 => (inner.bottomRight, inner.bottomLeft),
    _ => (inner.bottomLeft, inner.topLeft),
  };
  final bool isLevel = side.isEven;
  Offset straight(Offset way) =>
      isLevel ? Offset(0, way.dy) : Offset(way.dx, 0);
  Offset one = innerFrom - outerFrom, other = innerTo - outerTo;
  if (!cutsFrom) one = straight(one);
  if (!cutsTo) other = straight(other);
  if (reaches) {
    // Inside of round corners the join runs on to the middle of the box.
    final double deep = isLevel ? outer.height / 2 : outer.width / 2;
    final double step = (isLevel ? one.dy : one.dx).abs();
    double stretch = step == 0 ? 1 : deep / step;
    final double across = isLevel
        ? one.dx.abs() + other.dx.abs()
        : one.dy.abs() + other.dy.abs();
    final double room = isLevel ? outer.width : outer.height;
    if (across > 0) stretch = math.min(stretch, room / across);
    stretch = math.max(1, stretch);
    one *= stretch;
    other *= stretch;
  }
  return Path()..addPolygon(<Offset>[
    outerFrom,
    outerFrom + one,
    outerTo + other,
    outerTo,
  ], true);
}

/// Paints a straight line that fills [rect]. Dashes and dots are counted in
/// the pixels of the screen.
void paintLine(
  Canvas canvas,
  Rect rect,
  Color color,
  a.LineStyle style,
  double ratio, {
  required bool isLevel,
}) {
  final Paint paint = Paint()..color = color;
  if (style == a.LineStyle.solid) {
    canvas.drawRect(rect, paint);
    return;
  }
  final double width = ((isLevel ? rect.height : rect.width) * ratio)
      .roundToDouble();
  final double length = ((isLevel ? rect.width : rect.height) * ratio)
      .roundToDouble();
  if (width < 1 || length < 1) return;
  void piece(double at, double size) => canvas.drawRect(
    isLevel
        ? Rect.fromLTWH(at, 0, size, width)
        : Rect.fromLTWH(0, at, width, size),
    paint,
  );
  canvas
    ..save()
    ..translate(rect.left, rect.top)
    ..scale(1 / ratio);
  if (style == a.LineStyle.dashed) {
    final (double dash, double gap) = _dashes(length, width, style);
    for (double at = 0; at < length - .01; at += dash + gap) {
      piece(at, math.min(dash, length - at));
    }
  } else if (width > 3) {
    final double step = length < width * 2
        ? length
        : _bestGap(length, width, width, closed: false) + width;
    for (double at = width / 2; at < length; at += step) {
      canvas.drawCircle(
        isLevel ? Offset(at, width / 2) : Offset(width / 2, at),
        width / 2,
        paint,
      );
    }
  } else if (length <= width * 2) {
    piece(0, length);
  } else {
    _smallDots(length.toInt(), width.toInt(), piece);
  }
  canvas.restore();
}

/// Small dots keep to whole pixels and end with a dot. The gaps next to the
/// ends take up what is left.
void _smallDots(
  int length,
  int width,
  void Function(double at, double size) piece,
) {
  final (int first, int firstGap, int lastGap, int last) = switch ((
    width,
    length % (width * 2),
  )) {
    (1, 0) => (2, 1, 1, 1),
    (2, 0) => (2, 1, 1, 2),
    (2, 1) => (2, 1, 2, 2),
    (2, 3) => (2, 3, 2, 2),
    (3, 0) => (4, 3, 4, 4),
    (3, 1) => (3, 2, 2, 3),
    (3, 2) => (3, 2, 3, 3),
    (3, 4) => (3, 4, 3, 3),
    (3, 5) => (3, 4, 4, 3),
    _ => (width, width, width, width),
  };
  piece(0, first.toDouble());
  final int end = length - last - lastGap;
  for (int at = first + firstGap; at < end; at += width * 2) {
    piece(at.toDouble(), width.toDouble());
  }
  piece((length - last).toDouble(), last.toDouble());
}

(double, double) _dashes(
  double length,
  double width,
  a.LineStyle style, {
  bool closed = false,
}) {
  final bool dots = style == a.LineStyle.dotted;
  final double dash = dots ? width : width * (width >= 3 ? 2 : 3);
  final double gap = dots ? width : width * (width >= 3 ? 1 : 2);
  if (length <= dash * 2) return (length, 0);
  final double two = dash * 2 + gap * (closed ? 2 : 1);
  if (length <= two) return (dash * length / two, gap * length / two);
  return (dash, dots ? gap : _bestGap(length, dash, gap, closed: closed));
}

double _bestGap(
  double length,
  double dash,
  double gap, {
  required bool closed,
}) {
  final double room = closed ? length : length + gap;
  final int few = (room / (dash + gap)).floor(), many = few + 1;
  final int fewGaps = closed ? few : few - 1;
  final int manyGaps = closed ? many : many - 1;
  final double wide = (length - few * dash) / math.max(1, fewGaps);
  final double narrow = (length - many * dash) / math.max(1, manyGaps);
  return narrow <= 0 || (wide - gap).abs() < (narrow - gap).abs()
      ? wide
      : narrow;
}

/// Broken lines around a box with round corners, from the end of the first
/// corner on.
void _paintRing(
  Canvas canvas,
  RRect outer,
  RRect inner,
  Sides widths,
  _Side side,
  double ratio, {
  bool isOutline = false,
}) {
  // A browser counts the gaps on a path of a few chords for each corner, and
  // then walks along the real curve.
  const double fine = 8;
  final double width = side.width * ratio;
  double half(double width) =>
      isOutline ? width / 2 : (width * ratio / 2).floorToDouble() / ratio;
  final RRect center = insideOf(
    outer,
    Sides(
      half(widths.top),
      half(widths.right),
      half(widths.bottom),
      half(widths.left),
    ),
  );
  double lengthOf(PathMetrics metrics) =>
      metrics.fold(0, (double sum, PathMetric part) => sum + part.length);
  Path scaled(double by) =>
      _around(center).transform(Matrix4.diagonal3Values(by, by, 1).storage);
  final double rough = lengthOf(scaled(ratio).computeMetrics());
  final PathMetric line = scaled(ratio * fine).computeMetrics().first;
  final double length = line.length / fine;
  canvas
    ..save()
    ..clipRRect(outer)
    ..clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(outer.outerRect.inflate(1))
        ..addRRect(inner),
    )
    ..scale(1 / (ratio * fine));
  if (side.style == a.LineStyle.dotted && width > 3) {
    final double step =
        _bestGap(rough, width, width, closed: true) + width - .01;
    final Paint paint = Paint()..color = side.color;
    for (double at = 0; at < length; at += step) {
      if (line.getTangentForOffset(at * fine) case final Tangent spot) {
        canvas.drawCircle(spot.position, width / 2 * fine, paint);
      }
    }
  } else {
    final (double dash, double gap) = _dashes(
      rough,
      width,
      side.style,
      closed: true,
    );
    final Path pieces = Path();
    for (double at = 0; at < length; at += dash + gap) {
      pieces.addPath(
        line.extractPath(at * fine, math.min(length, at + dash) * fine),
        Offset.zero,
      );
    }
    final double widest = <double>[
      widths.top,
      widths.right,
      widths.bottom,
      widths.left,
    ].reduce(math.max);
    canvas.drawPath(
      pieces,
      Paint()
        ..color = side.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = widest * ratio * fine * 2,
    );
  }
  canvas.restore();
}

Path _around(RRect box) => Path()
  ..moveTo(box.left + box.tlRadiusX, box.top)
  ..lineTo(box.right - box.trRadiusX, box.top)
  ..arcToPoint(Offset(box.right, box.top + box.trRadiusY), radius: box.trRadius)
  ..lineTo(box.right, box.bottom - box.brRadiusY)
  ..arcToPoint(
    Offset(box.right - box.brRadiusX, box.bottom),
    radius: box.brRadius,
  )
  ..lineTo(box.left + box.blRadiusX, box.bottom)
  ..arcToPoint(
    Offset(box.left, box.bottom - box.blRadiusY),
    radius: box.blRadius,
  )
  ..lineTo(box.left, box.top + box.tlRadiusY)
  ..arcToPoint(Offset(box.left + box.tlRadiusX, box.top), radius: box.tlRadius)
  ..close();

/// The line around the outside of a box, which takes no room.
void paintOutline(Canvas canvas, Look look, RRect box) {
  final a.BoxLine? line = look.style.outline;
  final double width = look.lineWidth(line);
  if (width == 0) return;
  final Color color = inkOf(line!.color, look.text.color);
  final double gap = look.style.outlineGap ?? 0;
  final RRect inner = outsideOf(box, gap), outer = outsideOf(box, gap + width);
  if (line.style == a.LineStyle.solid) {
    canvas.drawDRRect(outer, inner, Paint()..color = color);
    return;
  }
  final double ratio = look.around.pixelRatio;
  final Sides widths = Sides(width, width, width, width);
  if (isRound(outer)) {
    _paintRing(
      canvas,
      outer,
      inner,
      widths,
      _Side(0, color, line.style, width),
      ratio,
      isOutline: true,
    );
    return;
  }
  for (int side = 0; side < 4; side++) {
    _paintSide(
      canvas,
      outer,
      inner,
      widths,
      _Side(side, color, line.style, width),
      ratio,
      cutsFrom: false,
      cutsTo: false,
    );
  }
}
