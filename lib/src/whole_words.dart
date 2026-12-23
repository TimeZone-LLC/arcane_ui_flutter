import 'dart:math' as math;

import 'package:arcane_ui/display_face.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Font size of a heading. A fixed one only gives way to a word that breaks.
typedef HeadingSize = ({double size, bool fixed});

/// Lays a text out so that its longest word stays in one piece, as a browser
/// does. A word that is a little too wide runs into the padding around it.
/// A [heading] steps down to the size its column has room for instead.
class WholeWords extends SingleChildRenderObjectWidget {
  const WholeWords({
    required Widget super.child,
    this.heading,
    this.font,
    this.align = 0,
    super.key,
  });

  final HeadingSize? heading;

  /// Face of the [heading]. A bitmap one only steps by its strike.
  final String? font;

  /// Share of a missing or spare pixel that goes to the left side.
  final double align;

  /// The text scale, whose larger letters leave less of the column.
  double _zoom(BuildContext context) =>
      heading == null ? 1 : MediaQuery.textScalerOf(context).scale(16) / 16;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWholeWords(heading, font, align, _zoom(context));

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderWholeWords).update(
    heading,
    font,
    align,
    _zoom(context),
  );
}

/// Side of [text] that keeps its place, from 0 at the left to 1.
double wordAnchor(TextAlign? text, TextDirection direction) => switch (text) {
  TextAlign.center => .5,
  TextAlign.right => 1,
  TextAlign.left => 0,
  TextAlign.end => direction == TextDirection.ltr ? 1 : 0,
  _ => direction == TextDirection.ltr ? 0 : 1,
};

class _RenderWholeWords extends RenderShiftedBox {
  _RenderWholeWords(this._heading, this._font, this._align, this._zoom)
    : super(null);

  /// Widest part of a word that may leave its box.
  static const double _spill = 16;

  /// The engine adds up letters in single precision, so a word can break in
  /// a box of exactly its own width.
  static const double _slack = .01;

  HeadingSize? _heading;
  String? _font;
  double _align, _zoom;
  double _scale = 1;

  void update(HeadingSize? heading, String? font, double align, double zoom) {
    if (heading == _heading &&
        font == _font &&
        align == _align &&
        zoom == _zoom) {
      return;
    }
    _heading = heading;
    _font = font;
    _align = align;
    _zoom = zoom;
    markNeedsLayout();
  }

  (BoxConstraints, double) _room(BoxConstraints bounds) {
    final double limit = bounds.maxWidth;
    if (!limit.isFinite || limit <= 0) return (bounds, 1);
    final double word = child!.getMinIntrinsicWidth(double.infinity);
    if (_heading case (:final double size, :final bool fixed)) {
      final double step = displaySize(
        size,
        column: limit / _zoom,
        word: word / _zoom,
        fixed: fixed,
        font: _font,
      );
      if (step < size) {
        final double scale = step / size;
        final double column = limit / scale;
        return (
          BoxConstraints(
            maxWidth: (word - column) * scale > _spill
                ? column
                : math.max(column, word + _slack),
          ),
          scale,
        );
      }
    }
    if (word <= limit - _slack || word - limit > _spill) return (bounds, 1);
    return (BoxConstraints(maxWidth: word + _slack), 1);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final (BoxConstraints room, double scale) = _room(constraints);
    return constraints.constrain(child!.getDryLayout(room) * scale);
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final (BoxConstraints room, double scale) = _room(constraints);
    final double? line = child!.getDryBaseline(room, baseline);
    return line == null ? null : line * scale;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final double? line = child!.getDistanceToActualBaseline(baseline);
    return line == null ? null : line * _scale;
  }

  @override
  void performLayout() {
    final (BoxConstraints room, double scale) = _room(constraints);
    final RenderBox text = child!..layout(room, parentUsesSize: true);
    _scale = scale;
    size = constraints.constrain(text.size * scale);
    (text.parentData! as BoxParentData).offset = Offset(
      (size.width - text.size.width * scale) * _align,
      0,
    );
  }

  Matrix4 get _transform {
    final Offset at = (child!.parentData! as BoxParentData).offset;
    return Matrix4.translationValues(at.dx, at.dy, 0)
      ..multiply(Matrix4.diagonal3Values(_scale, _scale, 1));
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.multiply(_transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (BoxHitTestResult result, Offset at) =>
            child!.hitTest(result, position: at),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) {
      super.paint(context, offset);
      return;
    }
    context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (PaintingContext context, Offset offset) =>
          context.paintChild(child!, offset),
    );
  }
}
