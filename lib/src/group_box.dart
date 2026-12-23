import 'dart:math' as math;
import 'dart:ui' show ClipOp;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Whether named groups of controls stand in a [GroupBox].
bool classicGroups(a.ArcaneTheme theme) =>
    theme.surfaceStyle == a.SurfaceStyle.classic && theme.colors.roles != null;

/// Controls inside an etched groove that makes way for their title.
class GroupBox extends MultiChildRenderObjectWidget {
  GroupBox({
    required this.palette,
    required Widget title,
    required Widget child,
    this.alert,
    super.key,
  }) : super(children: <Widget>[title, child]);
  final a.ThemePalette palette;

  /// Frames a group with an error instead of the groove.
  final Color? alert;

  @override
  RenderGroupBox createRenderObject(BuildContext context) =>
      RenderGroupBox(palette, alert, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderGroupBox renderObject) =>
      renderObject
        ..palette = palette
        ..alert = alert
        ..direction = Directionality.of(context);
}

class _Part extends ContainerBoxParentData<RenderBox> {}

class RenderGroupBox extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Part>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Part> {
  RenderGroupBox(this._palette, this._alert, this._direction);

  static const double _side = 12, _titleStart = 14, _under = 10, _clear = 4;

  a.ThemePalette _palette;
  set palette(a.ThemePalette value) {
    if (value == _palette) return;
    _palette = value;
    markNeedsPaint();
  }

  Color? _alert;
  set alert(Color? value) {
    if (value == _alert) return;
    _alert = value;
    markNeedsPaint();
  }

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  RenderBox get _title => firstChild!;
  RenderBox get _body => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Part) child.parentData = _Part();
  }

  double _width(double title, double body) =>
      math.max(title + _titleStart * 2, body + _side * 2);

  @override
  double computeMinIntrinsicWidth(double height) => _width(
    _title.getMinIntrinsicWidth(double.infinity),
    _body.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) => _width(
    _title.getMaxIntrinsicWidth(double.infinity),
    _body.getMaxIntrinsicWidth(double.infinity),
  );

  double _height(double width) =>
      _title.getMaxIntrinsicHeight(math.max(0, width - _titleStart * 2)) +
      _under +
      _body.getMaxIntrinsicHeight(math.max(0, width - _side * 2)) +
      _side;

  @override
  double computeMinIntrinsicHeight(double width) => _height(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _height(width);

  Size _arrange(BoxConstraints constraints, ChildLayouter layout) {
    final Size title = layout(
      _title,
      BoxConstraints(
        maxWidth: math.max(0, constraints.maxWidth - _titleStart * 2),
      ),
    );
    final Size body = layout(
      _body,
      BoxConstraints(
        minWidth: math.max(0, constraints.minWidth - _side * 2),
        maxWidth: math.max(0, constraints.maxWidth - _side * 2),
      ),
    );
    return constraints.constrain(
      Size(
        _width(title.width, body.width),
        title.height + _under + body.height + _side,
      ),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _arrange(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  void performLayout() {
    size = _arrange(constraints, ChildLayoutHelper.layoutChild);
    final bool rtl = _direction == TextDirection.rtl;
    double start(RenderBox child, double inset) =>
        rtl ? size.width - inset - child.size.width : inset;
    (_title.parentData! as _Part).offset = Offset(
      start(_title, _titleStart),
      0,
    );
    (_body.parentData! as _Part).offset = Offset(
      start(_body, _side),
      _title.size.height + _under,
    );
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) {
    final Rect title =
        (_title.parentData! as _Part).offset + offset & _title.size;
    final double top = (_title.size.height / 2).floorToDouble() - 1;
    context.canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          title.left - _clear,
          title.top,
          title.right + _clear,
          title.bottom,
        ),
        clipOp: ClipOp.difference,
        doAntiAlias: false,
      );
    final Rect frame = Rect.fromLTRB(
      offset.dx,
      offset.dy + top,
      offset.dx + size.width,
      offset.dy + size.height,
    );
    if (_alert case final Color alert?) {
      context.canvas.drawRect(
        frame.deflate(1),
        pixelPaint(alert.toARGB32())
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    } else {
      paintClassicEdge(context.canvas, frame, _palette, ClassicEdge.etched);
    }
    context.canvas.restore();
    defaultPaint(context, offset);
  }
}
