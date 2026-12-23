import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A label and the content of its field, one above the other or side by side.
/// Both keep their state when the field changes from one to the other.
class FieldRow extends MultiChildRenderObjectWidget {
  FieldRow({
    required this.horizontal,
    required this.baseline,
    required this.gap,
    required this.least,
    required this.labelWidth,
    required Widget label,
    required Widget content,
    super.key,
  }) : super(children: <Widget>[label, content]);

  final bool horizontal;

  /// Sets the first lines of both on one baseline.
  final bool baseline;
  final double gap;

  /// Room the content keeps beside a long label.
  final double least;

  /// Null gives the label the width of its words, and the content half of the
  /// room that is left.
  final double? labelWidth;

  @override
  RenderFieldRow createRenderObject(BuildContext context) =>
      RenderFieldRow(this, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderFieldRow renderObject) =>
      renderObject.update(this, Directionality.of(context));
}

class _Part extends ContainerBoxParentData<RenderBox> {}

class RenderFieldRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Part>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Part> {
  RenderFieldRow(this._row, this._direction);

  FieldRow _row;
  TextDirection _direction;
  void update(FieldRow row, TextDirection direction) {
    final bool same =
        row.horizontal == _row.horizontal &&
        row.baseline == _row.baseline &&
        row.gap == _row.gap &&
        row.least == _row.least &&
        row.labelWidth == _row.labelWidth &&
        direction == _direction;
    _row = row;
    _direction = direction;
    if (!same) markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Part) child.parentData = _Part();
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  void performLayout() {
    final RenderBox label = firstChild!, content = lastChild!;
    final double width = constraints.maxWidth;
    double left = 0, top = 0, labelTop = 0;
    if (_row.horizontal) {
      final double least = math.min(_row.least, width - _row.gap);
      label.layout(switch (_row.labelWidth) {
        final double fixed => BoxConstraints.tightFor(width: fixed),
        null => BoxConstraints(
          maxWidth: math.max(
            0,
            math.min(width * .55, width - _row.gap - least),
          ),
        ),
      }, parentUsesSize: true);
      final double rest = math.max(0, width - _row.gap - label.size.width);
      final double room = _row.labelWidth == null
          ? math.max(least, rest / 2)
          : rest;
      content.layout(
        BoxConstraints.tightFor(width: room),
        parentUsesSize: true,
      );
      left = width - room;
      if (_row.baseline) {
        final double lead = _firstLine(content) - _firstLine(label);
        labelTop = math.max(0, lead);
        top = math.max(0, -lead);
      }
      size = constraints.constrain(
        Size(
          width,
          math.max(labelTop + label.size.height, top + content.size.height),
        ),
      );
    } else {
      final BoxConstraints box = BoxConstraints(maxWidth: width);
      label.layout(box, parentUsesSize: true);
      content.layout(box, parentUsesSize: true);
      top = label.size.height + _row.gap;
      size = constraints.constrain(
        Size(
          math.max(label.size.width, content.size.width),
          top + content.size.height,
        ),
      );
    }
    final bool ltr = _direction == TextDirection.ltr;
    double start(RenderBox child, double x) =>
        ltr ? x : size.width - x - child.size.width;
    _place(label, Offset(start(label, 0), labelTop));
    _place(content, Offset(start(content, left), top));
  }

  double _firstLine(RenderBox child) =>
      child.getDistanceToBaseline(TextBaseline.alphabetic) ?? 0;

  void _place(RenderBox child, Offset offset) =>
      (child.parentData! as _Part).offset = offset;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
