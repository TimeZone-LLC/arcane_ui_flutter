import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Leaves [strip] free for the bar beside [child] once the child scrolls.
///
/// One layout measures both widths, so content about as long as its viewport
/// does not switch between them from frame to frame.
class BarStrip extends SingleChildRenderObjectWidget {
  const BarStrip({
    required this.controller,
    required this.axis,
    required this.strip,
    required this.overflows,
    required Widget super.child,
    super.key,
  });

  final ScrollController controller;
  final Axis axis;
  final double strip;

  /// Whether the child scrolled when it was last measured. Content can grow
  /// and shrink without a layout of this widget.
  final bool overflows;

  EdgeInsets _inset(BuildContext context) => axis == Axis.horizontal
      ? EdgeInsets.only(bottom: strip)
      : Directionality.of(context) == TextDirection.ltr
      ? EdgeInsets.only(right: strip)
      : EdgeInsets.only(left: strip);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBarStrip(controller, _inset(context));

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderBarStrip).update(
    controller,
    _inset(context),
    overflows,
  );
}

class _RenderBarStrip extends RenderShiftedBox {
  _RenderBarStrip(this._controller, this._strip) : super(null);

  ScrollController _controller;
  EdgeInsets _strip;
  bool _taken = false;

  void update(ScrollController controller, EdgeInsets strip, bool overflows) {
    if (controller == _controller && strip == _strip && overflows == _taken) {
      return;
    }
    _controller = controller;
    _strip = strip;
    markNeedsLayout();
  }

  EdgeInsets get _inset => _taken ? _strip : EdgeInsets.zero;

  /// Lays the content out and tells whether it is longer than its viewport.
  bool _overflows() {
    final BoxConstraints room = constraints.deflate(_inset);
    child!.layout(room, parentUsesSize: true);
    // A scroll view that was replaced leaves its controller after this layout,
    // and one without a viewport of its own has no length yet.
    final ScrollPosition? position = _controller.positions.lastOrNull;
    if (position == null || !position.hasContentDimensions) return false;
    final double rest = position.maxScrollExtent - position.minScrollExtent;
    if (rest >= 1) return true;
    // Less than a pixel is left over from rounding. The viewport takes it in.
    if (rest > 0) {
      child!.layout(
        position.axis == Axis.vertical
            ? room.copyWith(
                minHeight: room.hasTightHeight ? room.minHeight + 1 : null,
                maxHeight: room.maxHeight + 1,
              )
            : room.copyWith(
                minWidth: room.hasTightWidth ? room.minWidth + 1 : null,
                maxWidth: room.maxWidth + 1,
              ),
        parentUsesSize: true,
      );
    }
    return false;
  }

  @override
  void performLayout() {
    if (!_taken || !_overflows()) {
      _taken = false;
      if (_overflows()) {
        _taken = true;
        _overflows();
      }
    }
    (child!.parentData! as BoxParentData).offset = _inset.topLeft;
    size = constraints.constrain(_inset.inflateSize(child!.size));
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      super.computeMinIntrinsicWidth(_across(height)) + _inset.horizontal;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      super.computeMaxIntrinsicWidth(_across(height)) + _inset.horizontal;

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(_along(width)) + _inset.vertical;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(_along(width)) + _inset.vertical;

  double _across(double height) => math.max(0, height - _inset.vertical);
  double _along(double width) => math.max(0, width - _inset.horizontal);

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    _inset.inflateSize(child!.getDryLayout(constraints.deflate(_inset))),
  );

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(constraints.deflate(_inset), baseline);
}
