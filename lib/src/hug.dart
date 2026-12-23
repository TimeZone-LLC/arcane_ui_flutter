import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Keeps a labelled control as wide as its label where a [ListTile] would
/// fill the row. [trailingGap] is the space before a trailing control, which
/// the tile leaves out of its own intrinsic width. The row stays wider than
/// [slot], the room the tile reserves for the control, under a one letter
/// label.
class HugLabel extends SingleChildRenderObjectWidget {
  const HugLabel({
    required this.trailingGap,
    required this.slot,
    required Widget super.child,
    super.key,
  });
  final double trailingGap;
  final double slot;

  @override
  RenderHugLabel createRenderObject(BuildContext context) =>
      RenderHugLabel(trailingGap, slot);

  @override
  void updateRenderObject(BuildContext context, RenderHugLabel renderObject) =>
      renderObject
        ..trailingGap = trailingGap
        ..slot = slot;
}

class RenderHugLabel extends RenderProxyBox {
  RenderHugLabel(this._trailingGap, this._slot);

  double _trailingGap;
  set trailingGap(double value) {
    if (value == _trailingGap) return;
    _trailingGap = value;
    markNeedsLayout();
  }

  double _slot;
  set slot(double value) {
    if (value == _slot) return;
    _slot = value;
    markNeedsLayout();
  }

  BoxConstraints _hug(BoxConstraints constraints) =>
      constraints.tighten(width: computeMaxIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) => math.max(
    super.computeMaxIntrinsicWidth(height) + _trailingGap,
    _slot + 1,
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      super.computeDryLayout(_hug(constraints));

  @override
  void performLayout() {
    child!.layout(_hug(constraints), parentUsesSize: true);
    size = child!.size;
  }
}
