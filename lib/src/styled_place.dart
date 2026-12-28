import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_shape.dart';
import 'package:flutter/rendering.dart';

/// Turns, zooms and shifts of a box, against the corner of its border box.
Matrix4? matrixOf(RenderStyledBox box) {
  final Look look = box.look;
  final Place? place = box.place;
  if (place == null || !look.transforms) return null;
  final Size size = place.size;
  final Matrix4 matrix = Matrix4.identity();
  void shift(a.Shift by) => matrix.translateByDouble(
    look.lengthOr(by.x, size.width),
    look.lengthOr(by.y, size.height),
    0,
    1,
  );

  if (look.style.shift case final a.Shift own) shift(own);
  final List<a.BoxTransform> steps =
      look.style.transform ?? const <a.BoxTransform>[];
  if (steps.isNotEmpty) {
    final a.Alignment pivot = look.style.pivot ?? a.Alignment.center;
    final double x = pivot.index % 3 / 2 * size.width;
    final double y = pivot.index ~/ 3 / 2 * size.height;
    matrix.translateByDouble(x, y, 0, 1);
    for (final a.BoxTransform step in steps) {
      switch (step) {
        case a.Shift():
          shift(step);
        case a.Turn(:final double degrees):
          matrix.rotateZ(degrees * math.pi / 180);
        case a.Zoom(:final double x, :final double y):
          matrix.scaleByDouble(x, y, 1, 1);
      }
    }
    matrix.translateByDouble(-x, -y, 0, 1);
  }
  return matrix.isIdentity() ? null : matrix;
}

/// The shape that a box shows in, against its corner, or null for all of it.
Path? clipPathOf(RenderStyledBox box) {
  final Look look = box.look;
  final Size size = box.place!.size;
  switch (look.clip) {
    case a.InsetClip(:final a.Insets edges):
      final double left = look.lengthOr(edges.left, size.width);
      final double top = look.lengthOr(edges.top, size.height);
      final double right = size.width - look.lengthOr(edges.right, size.width);
      final double bottom =
          size.height - look.lengthOr(edges.bottom, size.height);
      final Path path = Path();
      if (left < right && top < bottom) {
        path.addRect(Rect.fromLTRB(left, top, right, bottom));
      }
      return path;
    case a.PolygonClip(:final List<a.Shift> points):
      return Path()..addPolygon(<Offset>[
        for (final a.Shift point in points)
          Offset(
            look.lengthOr(point.x, size.width),
            look.lengthOr(point.y, size.height),
          ),
      ], true);
    case a.NoClip() || null:
      return null;
  }
}

/// The part of a box that shows its content, against its corner. An axis that
/// lets content out reaches without an end.
RRect clipOf(RenderStyledBox box) {
  final Look look = box.look;
  final Size size = box.place!.size;
  final RRect inner = insideOf(
    cornersOf(look, Offset.zero & size),
    box.sharedBorder ?? look.border,
  );
  final bool openX = look.overflowX == a.BoxOverflow.visible;
  final bool openY = look.overflowY == a.BoxOverflow.visible;
  if (!openX && !openY) return inner;
  const double far = 1e6;
  return RRect.fromLTRBR(
    openX ? -far : inner.left,
    openY ? -far : inner.top,
    openX ? far : inner.right,
    openY ? far : inner.bottom,
    Radius.zero,
  );
}

/// How far a sticky box has moved off its place to stay in sight.
Offset stickyShift(RenderStyledBox box) {
  final Look look = box.look;
  if (look.position != a.BoxPosition.sticky) return Offset.zero;
  final Place place = box.place!;
  RenderStyledBox? scroller = place.holder;
  while (scroller != null && !scroller.isScroller && !scroller.look.scrolls) {
    scroller = scroller.place?.holder;
  }
  if (scroller == null) return Offset.zero;
  final RenderStyledBox holder = place.holder!;
  final Fragment? around = holder.fragment;
  final Fragment? seen = scroller.fragment;
  if (around == null || seen == null) return Offset.zero;
  final Offset inHolder = place.origin - holder.place!.origin;
  final Offset toScroller = holder == scroller
      ? Offset.zero
      : scroller.paintedOffset(holder);
  final Offset at = toScroller + inHolder - holder.scrollFor(box);
  // Everything that a box scrolls is room for what sticks in it.
  final double tall = holder == scroller
      ? math.max(around.height, around.reachY + around.border.along)
      : around.height;
  final Rect room = Rect.fromLTWH(
    around.contentLeft,
    around.contentTop,
    around.innerWidth,
    math.max(0, tall - around.frame.along),
  ).shift(toScroller - holder.scrollFor(box));
  final Sides margin = marginOf(look, room.width);
  final Rect frame = Rect.fromLTWH(
    seen.contentLeft,
    seen.contentTop,
    math.max(0, seen.width - seen.frame.across),
    math.max(0, seen.height - seen.frame.along),
  );
  double x = 0, y = 0;
  final double? left = look.length(look.style.left, frame.width);
  final double? right = look.length(look.style.right, frame.width);
  final double? top = look.length(look.style.top, frame.height);
  final double? bottom = look.length(look.style.bottom, frame.height);
  final double freeRight = math.max(
    0,
    room.right - margin.right - at.dx - place.size.width,
  );
  final double freeBottom = math.max(
    0,
    room.bottom - margin.bottom - at.dy - place.size.height,
  );
  final double freeLeft = math.max(0, at.dx - room.left - margin.left);
  final double freeTop = math.max(0, at.dy - room.top - margin.top);
  if (right != null) {
    final double over = at.dx + place.size.width - (frame.right - right);
    if (over > 0) x = -math.min(over, freeLeft);
  }
  if (left != null) {
    final double under = frame.left + left - at.dx;
    if (under > 0) x = math.min(under, freeRight);
  }
  if (bottom != null) {
    final double over = at.dy + place.size.height - (frame.bottom - bottom);
    if (over > 0) y = -math.min(over, freeTop);
  }
  if (top != null) {
    final double under = frame.top + top - at.dy;
    if (under > 0) y = math.min(under, freeBottom);
  }
  return Offset(x, y);
}
