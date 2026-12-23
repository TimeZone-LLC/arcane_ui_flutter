import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A [Wrap] that paints the child with the focus last. A ring outside of its
/// control would otherwise run under the next one.
class RingWrap extends Wrap {
  const RingWrap({
    super.direction,
    super.alignment,
    super.spacing,
    super.runAlignment,
    super.runSpacing,
    super.crossAxisAlignment,
    super.textDirection,
    super.verticalDirection,
    super.children,
    super.key,
  });

  @override
  RenderWrap createRenderObject(BuildContext context) => _RenderRingWrap(
    direction: direction,
    alignment: alignment,
    spacing: spacing,
    runAlignment: runAlignment,
    runSpacing: runSpacing,
    crossAxisAlignment: crossAxisAlignment,
    textDirection: textDirection ?? Directionality.maybeOf(context),
    verticalDirection: verticalDirection,
  );
}

class _RenderRingWrap extends RenderWrap {
  _RenderRingWrap({
    super.direction,
    super.alignment,
    super.spacing,
    super.runAlignment,
    super.runSpacing,
    super.crossAxisAlignment,
    super.textDirection,
    super.verticalDirection,
  });

  RenderObject? _front;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    FocusManager.instance.addListener(_changed);
  }

  @override
  void detach() {
    FocusManager.instance.removeListener(_changed);
    super.detach();
  }

  void _changed() {
    final BuildContext? focus = FocusManager.instance.primaryFocus?.context;
    RenderObject? part = focus?.mounted == true
        ? focus!.findRenderObject()
        : null;
    while (part != null && part.parent != this) {
      part = part.parent;
    }
    if (part == _front) return;
    _front = part;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    void draw(RenderBox child) => context.paintChild(
      child,
      (child.parentData! as WrapParentData).offset + offset,
    );
    RenderBox? front;
    for (final RenderBox child in getChildrenAsList()) {
      child == _front ? front = child : draw(child);
    }
    if (front != null) draw(front);
  }
}
