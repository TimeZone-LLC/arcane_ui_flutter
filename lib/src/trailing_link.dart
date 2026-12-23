import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:flutter/material.dart' show kMinInteractiveDimension;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A line of text and the link behind it. A link that moves below the text
/// lays its target for a finger over the text above, so the two stay as close
/// as they look.
class TrailingLink extends MultiChildRenderObjectWidget {
  TrailingLink({
    required this.face,
    required this.spacing,
    required this.runSpacing,
    required Widget text,
    required Widget link,
    super.key,
  }) : super(children: <Widget>[text, link]);

  /// Height of the painted link inside its target.
  final double face;
  final double spacing, runSpacing;

  /// The height of the link that ends [row] on a touch screen. Null for any
  /// other row.
  static double? faceOf(BuildContext context, a.Wrap row, a.ArcaneTheme theme) {
    if (!coarsePointer(context) ||
        row.children.length != 2 ||
        row.direction != a.Axis.horizontal ||
        row.alignment != a.WrapAlignment.start ||
        row.crossAxisAlignment != a.WrapCrossAlignment.center ||
        row.reverse) {
      return null;
    }
    final [a.Widget first, a.Widget last] = row.children;
    final a.Widget link = last is a.ButtonSource ? last.button : last;
    return first is a.Button ||
            first is a.ButtonSource ||
            link is! a.Button ||
            link.variant != a.ButtonVariant.link
        ? null
        : theme.buttonFace(link.variant, link.size)?.height;
  }

  @override
  RenderTrailingLink createRenderObject(BuildContext context) =>
      RenderTrailingLink(this, Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTrailingLink renderObject,
  ) => renderObject.update(this, Directionality.of(context));
}

class _Part extends ContainerBoxParentData<RenderBox> {}

class RenderTrailingLink extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Part>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Part> {
  RenderTrailingLink(this._row, this._direction);

  TrailingLink _row;
  TextDirection _direction;
  void update(TrailingLink row, TextDirection direction) {
    final bool same =
        row.face == _row.face &&
        row.spacing == _row.spacing &&
        row.runSpacing == _row.runSpacing &&
        direction == _direction;
    _row = row;
    _direction = direction;
    if (!same) markNeedsLayout();
  }

  /// Where the target of the link starts. All of it lies inside this box.
  double _reach = 0;

  RenderBox get _text => firstChild!;
  RenderBox get _link => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Part) child.parentData = _Part();
  }

  ({Size size, Offset text, Offset link}) _arrange(
    BoxConstraints constraints,
    ChildLayouter layout,
  ) {
    final BoxConstraints loose = BoxConstraints(maxWidth: constraints.maxWidth);
    final Size text = layout(_text, loose);
    final Size link = layout(_link, loose);
    final double line = text.width + _row.spacing + link.width;
    if (line <= constraints.maxWidth) {
      final double height = math.max(text.height, link.height);
      return (
        size: constraints.constrain(Size(line, height)),
        text: Offset(0, (height - text.height) / 2),
        link: Offset(text.width + _row.spacing, (height - link.height) / 2),
      );
    }
    // Enlarged words fill the target, which leaves nothing to lay over.
    final double room = link.height > kMinInteractiveDimension
        ? 0
        : math.max(0, link.height - _row.face);
    final double foot = text.height + _row.runSpacing;
    return (
      size: constraints.constrain(
        Size(math.max(text.width, link.width), foot + link.height - room),
      ),
      text: Offset.zero,
      link: Offset(0, foot - room / 2),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _arrange(constraints, ChildLayoutHelper.dryLayoutChild).size;

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _text.getMinIntrinsicWidth(height),
    _link.getMinIntrinsicWidth(height),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _text.getMaxIntrinsicWidth(height) +
      _row.spacing +
      _link.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  void performLayout() {
    final ({Size size, Offset text, Offset link}) places = _arrange(
      constraints,
      ChildLayoutHelper.layoutChild,
    );
    size = places.size;
    void place(RenderBox part, Offset offset) =>
        (part.parentData! as _Part).offset = _direction == TextDirection.ltr
        ? offset
        : Offset(size.width - offset.dx - part.size.width, offset.dy);
    place(_text, places.text);
    place(_link, places.link);
    _reach = math.max(
      0,
      math.min(places.link.dy, size.height - _link.size.height),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: Offset((_link.parentData! as _Part).offset.dx, _reach),
        position: position,
        hitTest: (BoxHitTestResult result, Offset local) =>
            _link.hitTest(result, position: local),
      ) ||
      defaultHitTestChildren(result, position: position);
}
