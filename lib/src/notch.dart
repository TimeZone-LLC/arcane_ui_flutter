import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

/// A corner that rises from the edge of a popover toward its [speaker].
class Notch extends CustomPainter {
  const Notch(this.speaker, this.fill, this.line);

  /// Place of the speaker relative to the popover, once both are laid out.
  final ValueGetter<Rect?> speaker;
  final Color fill;
  final BorderSide line;

  /// How far the tip stands out.
  static const double _depth = 7.5;

  /// Least room between the notch and a corner of the popover.
  static const double _corner = 14;

  static double _along(double at, double length) =>
      length < _corner * 2 ? length / 2 : at.clamp(_corner, length - _corner);

  @override
  void paint(Canvas canvas, Size size) {
    final Rect? from = speaker();
    if (from == null) return;
    final double across = _along(from.center.dx, size.width);
    final double down = _along(from.center.dy, size.height);
    final (Offset edge, double turn)? place = from.bottom <= 0
        ? (Offset(across, 0), 0)
        : from.top >= size.height
        ? (Offset(across, size.height), math.pi)
        : from.right <= 0
        ? (Offset(0, down), -math.pi / 2)
        : from.left >= size.width
        ? (Offset(size.width, down), math.pi / 2)
        : null;
    if (place == null) return;
    // Both sides fall at 45 degrees to the inner side of the border.
    Path corner(double tip) => Path()
      ..moveTo(0, tip)
      ..lineTo(line.width - tip, line.width)
      ..lineTo(tip - line.width, line.width)
      ..close();
    canvas
      ..save()
      ..translate(place.$1.dx, place.$1.dy)
      ..rotate(place.$2)
      ..drawPath(corner(-_depth), Paint()..color = line.color)
      ..drawPath(
        corner(line.width * math.sqrt2 - _depth),
        Paint()..color = fill,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(Notch old) =>
      speaker != old.speaker || fill != old.fill || line != old.line;
}
