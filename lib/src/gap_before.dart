import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A child of a column with the gap above it. One without a height, such as a
/// closed dialog, takes no gap either, as on the web.
class GapBefore extends SingleChildRenderObjectWidget {
  const GapBefore(this.gap, {required super.child, super.key});
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGapBefore(gap);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderGapBefore).gap = gap;
}

class _RenderGapBefore extends RenderShiftedBox {
  _RenderGapBefore(this._gap) : super(null);
  double _gap;

  set gap(double value) {
    if (_gap == value) return;
    _gap = value;
    markNeedsLayout();
  }

  double _tall(double height) => height == 0 ? 0 : height + _gap;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _tall(super.computeMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _tall(super.computeMaxIntrinsicHeight(width));

  BoxConstraints _inner(BoxConstraints bounds) =>
      bounds.deflate(EdgeInsets.only(top: _gap));

  Size _size(BoxConstraints bounds, Size inner) =>
      bounds.constrain(Size(inner.width, _tall(inner.height)));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _size(constraints, child!.getDryLayout(_inner(constraints)));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final double? value = child!.getDryBaseline(_inner(constraints), baseline);
    return value == null ? null : value + _gap;
  }

  @override
  void performLayout() {
    final RenderBox content = child!
      ..layout(_inner(constraints), parentUsesSize: true);
    size = _size(constraints, content.size);
    (content.parentData! as BoxParentData).offset = Offset(
      0,
      size.height - content.size.height,
    );
  }
}
