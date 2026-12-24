import 'dart:math' as math;
import 'dart:ui';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_look.dart';

/// The rounded frame of a box. Corners that would overlap shrink together.
RRect cornersOf(
  Look look,
  Rect rect, {
  bool isFirst = true,
  bool isLast = true,
}) {
  final a.BoxCorners? corners = look.style.corners;
  if (corners == null || rect.isEmpty)
    return RRect.fromRectAndRadius(rect, Radius.zero);
  Radius read(a.Length? length, {required bool shown}) =>
      !shown || length == null
      ? Radius.zero
      : Radius.elliptical(
          math.max(0, look.lengthOr(length, rect.width)),
          math.max(0, look.lengthOr(length, rect.height)),
        );
  return fitCorners(
    RRect.fromRectAndCorners(
      rect,
      topLeft: read(corners.topLeft, shown: isFirst),
      topRight: read(corners.topRight, shown: isLast),
      bottomRight: read(corners.bottomRight, shown: isLast),
      bottomLeft: read(corners.bottomLeft, shown: isFirst),
    ),
  );
}

RRect fitCorners(RRect box) {
  double share = 1;
  void fit(double room, double one, double other) {
    final double sum = one + other;
    if (sum > room && sum > 0) share = math.min(share, room / sum);
  }

  fit(box.width, box.tlRadiusX, box.trRadiusX);
  fit(box.width, box.blRadiusX, box.brRadiusX);
  fit(box.height, box.tlRadiusY, box.blRadiusY);
  fit(box.height, box.trRadiusY, box.brRadiusY);
  if (share == 1) return box;
  return RRect.fromRectAndCorners(
    box.outerRect,
    topLeft: box.tlRadius * share,
    topRight: box.trRadius * share,
    bottomRight: box.brRadius * share,
    bottomLeft: box.blRadius * share,
  );
}

bool isRound(RRect box) =>
    box.tlRadiusX > 0 ||
    box.trRadiusX > 0 ||
    box.brRadiusX > 0 ||
    box.blRadiusX > 0;

/// Moves the edges of [rect] to whole pixels of the screen, as browsers do
/// before they paint a box.
Rect snapRect(Rect rect, double ratio) {
  double snap(double value) => (value * ratio + .5).floorToDouble() / ratio;
  return Rect.fromLTRB(
    snap(rect.left),
    snap(rect.top),
    snap(rect.right),
    snap(rect.bottom),
  );
}

/// The edge on the inner side of lines or padding.
RRect insideOf(RRect box, Sides sides) {
  Radius cut(Radius radius, double x, double y) =>
      Radius.elliptical(math.max(0, radius.x - x), math.max(0, radius.y - y));
  final double left = math.min(box.left + sides.left, box.right);
  final double top = math.min(box.top + sides.top, box.bottom);
  return RRect.fromRectAndCorners(
    Rect.fromLTRB(
      left,
      top,
      math.max(left, box.right - sides.right),
      math.max(top, box.bottom - sides.bottom),
    ),
    topLeft: cut(box.tlRadius, sides.left, sides.top),
    topRight: cut(box.trRadius, sides.right, sides.top),
    bottomRight: cut(box.brRadius, sides.right, sides.bottom),
    bottomLeft: cut(box.blRadius, sides.left, sides.bottom),
  );
}

/// The edge that lies [by] pixels further out. Square corners stay square, and
/// slight ones grow by less.
RRect outsideOf(RRect box, double by) {
  double grow(double radius) {
    if (radius <= 0) return 0;
    if (by <= 0 || radius >= by) return math.max(0, radius + by);
    final double rest = radius / by - 1;
    return radius + by * (1 + rest * rest * rest);
  }

  Radius around(Radius radius) =>
      Radius.elliptical(grow(radius.x), grow(radius.y));
  final Rect rect = box.outerRect.inflate(by);
  return RRect.fromRectAndCorners(
    rect.width < 0 || rect.height < 0
        ? Rect.fromCenter(center: rect.center, width: 0, height: 0)
        : rect,
    topLeft: around(box.tlRadius),
    topRight: around(box.trRadius),
    bottomRight: around(box.brRadius),
    bottomLeft: around(box.blRadius),
  );
}

/// Shadows that fall outside of the box, never under it.
void paintShadows(Canvas canvas, Look look, RRect box) {
  final List<a.Shade>? shades = look.style.shadows;
  if (shades == null) return;
  // Under a solid color the shadow goes on for a pixel, or the edge of a round
  // corner would let what is behind the box shine through.
  final bool isSolid = (look.style.background?.value ?? 0) >>> 24 == 0xff;
  final RRect covered = isSolid && isRound(box) ? outsideOf(box, -1) : box;
  for (final a.Shade shade in shades.reversed) {
    if (shade.inset) continue;
    final Color color = inkOf(shade.color, look.text.color);
    if (color.a == 0) continue;
    final RRect cast = outsideOf(
      box,
      shade.spread,
    ).shift(Offset(shade.x, shade.y));
    if (cast.isEmpty) continue;
    final Rect reach = cast.outerRect
        .inflate(shade.blur * 2 + 2)
        .expandToInclude(box.outerRect.inflate(2));
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(reach)
          ..addRRect(covered),
      )
      ..drawRRect(cast, _blurred(color, shade.blur))
      ..restore();
  }
}

/// Shadows that the frame throws into the box.
void paintInnerShadows(Canvas canvas, Look look, RRect inner) {
  final List<a.Shade>? shades = look.style.shadows;
  if (shades == null || inner.isEmpty) return;
  for (final a.Shade shade in shades.reversed) {
    if (!shade.inset) continue;
    final Color color = inkOf(shade.color, look.text.color);
    if (color.a == 0) continue;
    final Rect hole = inner.outerRect.deflate(shade.spread);
    final Path path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(
        inner.outerRect.inflate(
          shade.blur * 2 +
              shade.x.abs() +
              shade.y.abs() +
              shade.spread.abs() +
              2,
        ),
      );
    if (hole.width > 0 && hole.height > 0) {
      path.addRRect(
        outsideOf(inner, -shade.spread).shift(Offset(shade.x, shade.y)),
      );
    }
    canvas
      ..save()
      ..clipRRect(inner)
      ..drawPath(path, _blurred(color, shade.blur))
      ..restore();
  }
}

Paint _blurred(Color color, double blur) {
  final Paint paint = Paint()..color = color;
  if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2);
  return paint;
}
