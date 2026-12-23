import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

enum _Part { letters, surface, layer }

/// Moves its child to the nearest whole pixel. Bitmap type, bevels and
/// drawings smear where centering leaves them between two.
class WholePixels extends SingleChildRenderObjectWidget {
  const WholePixels({required super.child, super.key}) : _part = _Part.letters;

  /// For a surface, whose own corner has to land on the grid.
  const WholePixels.surface({required super.child, super.key})
    : _part = _Part.surface;

  /// For a layer. It moves with the page without painting its content again,
  /// so parts inside it count from here instead of from the page.
  const WholePixels.layer({required super.child, super.key})
    : _part = _Part.layer;

  final _Part _part;

  static Widget when(bool bitmap, {required Widget child}) =>
      bitmap ? WholePixels(child: child) : child;

  /// Moves [text] only where its own face is drawn in pixels.
  static Widget words(Text text) =>
      when(a.isBitmapFace(text.style?.fontFamily ?? ''), child: text);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWholePixels(_part);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderWholePixels).part = _part;
}

class _RenderWholePixels extends RenderProxyBox {
  _RenderWholePixels(this._part);

  _Part _part;
  set part(_Part value) {
    if (value == _part) return;
    _part = value;
    markNeedsLayout();
  }

  bool get _letters => _part == _Part.letters;
  bool get _surface => _part == _Part.surface;

  double _baseline = 0;
  Offset _shift = Offset.zero;

  // The edges of a surface have to end on the grid as well.
  static Size _whole(
    BoxConstraints constraints,
    Size Function(BoxConstraints) lay,
  ) {
    double least(double min, double max) => math.min(min.ceilToDouble(), max);
    final double width = constraints.maxWidth.isFinite
        ? constraints.maxWidth.floorToDouble()
        : double.infinity;
    final double height = constraints.maxHeight.isFinite
        ? constraints.maxHeight.floorToDouble()
        : double.infinity;
    // Not a tight box, which would hide later changes of the child from here.
    Size atLeast(double minWidth, double minHeight) => lay(
      BoxConstraints(
        minWidth: minWidth,
        maxWidth: width,
        minHeight: minHeight,
        maxHeight: height,
      ),
    );
    final Size size = atLeast(
      least(constraints.minWidth, width),
      least(constraints.minHeight, height),
    );
    final Size whole = Size(
      size.width.ceilToDouble(),
      size.height.ceilToDouble(),
    );
    return constraints.constrain(
      whole == size ? size : atLeast(whole.width, whole.height),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _rounded(super.computeMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _rounded(super.computeMaxIntrinsicWidth(height));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _rounded(super.computeMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _rounded(super.computeMaxIntrinsicHeight(width));

  double _rounded(double size) => _surface ? size.ceilToDouble() : size;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final RenderBox? child = this.child;
    return _surface && child != null
        ? _whole(constraints, child.getDryLayout)
        : super.computeDryLayout(constraints);
  }

  @override
  void performLayout() {
    final RenderBox? child = this.child;
    if (_surface && child != null) {
      size = _whole(constraints, (BoxConstraints box) {
        child.layout(box, parentUsesSize: true);
        return child.size;
      });
    } else {
      super.performLayout();
    }
    _baseline = _letters
        ? child?.getDistanceToBaseline(
                TextBaseline.alphabetic,
                onlyReal: true,
              ) ??
              0
        : 0;
  }

  // Glyphs are placed on the quarter pixel below, so a sum that falls short of
  // a whole pixel by a rounding error would cost them a quarter.
  static const double _nudge = 1 / 128;

  /// The nearest part around this one that is on the grid already.
  _RenderWholePixels? get _outer {
    RenderObject? node = parent;
    while (node != null && node is! _RenderWholePixels) {
      node = node.parent;
    }
    return node as _RenderWholePixels?;
  }

  // The offset counts from the nearest layer, which can stand between two
  // pixels itself. Letters stand on their baseline. Layers are painted from the
  // innermost, so this must not ask an outer part how far it has moved.
  @override
  void paint(PaintingContext context, Offset offset) {
    final _RenderWholePixels? outer = _outer;
    final Offset at =
        localToGlobal(Offset(0, _baseline), ancestor: outer?.child) -
        Offset(0, outer?._baseline ?? 0);
    _shift = Offset(at.dx.roundToDouble(), at.dy.roundToDouble()) - at;
    super.paint(
      context,
      offset + _shift + (_letters ? const Offset(_nudge, _nudge) : Offset.zero),
    );
  }

  // A part inside a part that has moved already starts from its new place.
  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(_shift.dx, _shift.dy, 0, 1);
}
