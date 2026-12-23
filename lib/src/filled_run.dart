import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays [children] out in rows that each fill the width. A child keeps the
/// width it asks for and gets an even part of what its row has left.
class FilledRun extends MultiChildRenderObjectWidget {
  const FilledRun({required this.gap, required super.children, super.key});

  final double gap;

  @override
  RenderFilledRun createRenderObject(BuildContext context) =>
      RenderFilledRun(gap: gap, direction: Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderFilledRun renderObject) =>
      renderObject
        ..gap = gap
        ..direction = Directionality.of(context);
}

class _Cell extends ContainerBoxParentData<RenderBox> {}

typedef _Row = ({List<RenderBox> cells, List<double> widths});

class RenderFilledRun extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Cell>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Cell> {
  RenderFilledRun({required this._gap, required this._direction});

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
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

  static double _need(RenderBox child) =>
      child.getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicWidth(double height) => getChildrenAsList()
      .map((RenderBox child) => child.getMinIntrinsicWidth(height))
      .fold(0.0, math.max);

  @override
  double computeMaxIntrinsicWidth(double height) {
    final List<RenderBox> cells = getChildrenAsList();
    return cells.map(_need).fold(0.0, (double sum, double need) => sum + need) +
        _gap * math.max(0, cells.length - 1);
  }

  @override
  double computeMinIntrinsicHeight(double width) => _heightAt(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightAt(width);

  double _heightAt(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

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

  List<_Row> _rows(double width) {
    final List<_Row> rows = <_Row>[];
    double used = 0;
    for (final RenderBox child in getChildrenAsList()) {
      final double need = math.min(_need(child), width);
      if (rows.isEmpty || used + _gap + need > width) {
        rows.add((cells: <RenderBox>[], widths: <double>[]));
        used = -_gap;
      }
      rows.last.cells.add(child);
      rows.last.widths.add(need);
      used += _gap + need;
    }
    return rows;
  }

  Size _arrange(
    BoxConstraints constraints,
    Size Function(RenderBox child, BoxConstraints box) measure, {
    bool place = false,
  }) {
    final double width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : computeMaxIntrinsicWidth(double.infinity);
    double top = 0;
    for (final (int index, _Row row) in _rows(width).indexed) {
      if (index > 0) top += _gap;
      final double taken = row.widths.fold(
        _gap * (row.cells.length - 1),
        (double sum, double need) => sum + need,
      );
      final double share = math.max(0, width - taken) / row.cells.length;
      final List<Size> sizes = <Size>[
        for (final (int i, RenderBox child) in row.cells.indexed)
          measure(child, BoxConstraints.tightFor(width: row.widths[i] + share)),
      ];
      final double height = sizes
          .map((Size size) => size.height)
          .reduce(math.max);
      if (place) {
        double left = 0;
        for (final (int i, RenderBox child) in row.cells.indexed) {
          (child.parentData! as _Cell).offset = Offset(
            _direction == TextDirection.ltr
                ? left
                : width - left - sizes[i].width,
            top + (height - sizes[i].height) / 2,
          );
          left += sizes[i].width + _gap;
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
