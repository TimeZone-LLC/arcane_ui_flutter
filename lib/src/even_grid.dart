import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays [children] out in columns of one width. The children of a row share
/// the height of the tallest one.
class EvenGrid extends MultiChildRenderObjectWidget {
  const EvenGrid({
    required this.gap,
    required this.columns,
    required super.children,
    super.key,
  });

  final double gap;

  /// The number of columns for a width.
  final int Function(double width) columns;

  @override
  RenderEvenGrid createRenderObject(BuildContext context) => RenderEvenGrid(
    gap: gap,
    columns: columns,
    window: MediaQuery.widthOf(context),
    direction: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderEvenGrid renderObject) =>
      renderObject
        ..gap = gap
        ..columns = columns
        ..window = MediaQuery.widthOf(context)
        ..direction = Directionality.of(context);
}

class _Cell extends ContainerBoxParentData<RenderBox> {}

class RenderEvenGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Cell>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Cell> {
  RenderEvenGrid({
    required this._gap,
    required this._columns,
    required this._window,
    required this._direction,
  });

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  int Function(double width) _columns;
  set columns(int Function(double width) value) {
    if (value == _columns) return;
    _columns = value;
    markNeedsLayout();
  }

  /// Stands in for the width where the grid is given none.
  double _window;
  set window(double value) {
    if (value == _window) return;
    _window = value;
    markNeedsLayout();
  }

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Cell) child.parentData = _Cell();
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _arrange(
    constraints,
    (RenderBox child, BoxConstraints box) => child.getDryLayout(box),
  );

  @override
  void performLayout() {
    size = _arrange(constraints, (RenderBox child, BoxConstraints box) {
      child.layout(box, parentUsesSize: true);
      return child.size;
    }, place: true);
  }

  Size _arrange(
    BoxConstraints constraints,
    Size Function(RenderBox child, BoxConstraints box) measure, {
    bool place = false,
  }) {
    final double width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : _window;
    final int count = _columns(width);
    final double column = math.max(0, (width - _gap * (count - 1)) / count);
    final BoxConstraints cell = BoxConstraints.tightFor(width: column);
    final List<RenderBox> cells = getChildrenAsList();
    double top = 0;
    for (int first = 0; first < cells.length; first += count) {
      final List<RenderBox> row = cells.sublist(
        first,
        math.min(first + count, cells.length),
      );
      final List<double> heights = <double>[
        for (final RenderBox child in row) measure(child, cell).height,
      ];
      final double height = heights.reduce(math.max);
      if (first > 0) top += _gap;
      if (place) {
        for (final (int i, RenderBox child) in row.indexed) {
          if (heights[i] < height) {
            measure(child, cell.copyWith(minHeight: height));
          }
          final double left = (column + _gap) * i;
          (child.parentData! as _Cell).offset = Offset(
            _direction == TextDirection.ltr ? left : width - column - left,
            top,
          );
        }
      }
      top += height;
    }
    return constraints.constrain(Size(width, top));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
