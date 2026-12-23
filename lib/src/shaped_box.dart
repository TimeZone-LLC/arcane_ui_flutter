import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Paper of a card or a panel: [color] inside [shape], the child on it and the
/// outline on top. It takes every tap inside the shape, like a sheet in front
/// of the page.
class ShapedBox extends SingleChildRenderObjectWidget {
  const ShapedBox({
    required this.color,
    required this.shape,
    this.clip = Clip.none,
    super.child,
    super.key,
  });

  final Color color;
  final ShapeBorder shape;

  /// Cuts the child and the outline along the shape.
  final Clip clip;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderShapedBox(color, shape, clip, Directionality.maybeOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderShapedBox)
        ..color = color
        ..shape = shape
        ..clip = clip
        ..direction = Directionality.maybeOf(context);
}

class _RenderShapedBox extends RenderProxyBox {
  _RenderShapedBox(this._color, this._shape, this._clip, this._direction);

  Color _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  ShapeBorder _shape;
  set shape(ShapeBorder value) {
    if (value == _shape) return;
    _shape = value;
    _outline = null;
    markNeedsPaint();
  }

  Clip _clip;
  set clip(Clip value) {
    if (value == _clip) return;
    _clip = value;
    markNeedsPaint();
  }

  TextDirection? _direction;
  set direction(TextDirection? value) {
    if (value == _direction) return;
    _direction = value;
    _outline = null;
    markNeedsPaint();
  }

  // Drawn shapes measure a wavy path, so it is kept until the size changes.
  Path? _outline;
  Size? _outlined;
  Path get _path {
    if (_outlined != size) _outline = null;
    _outlined = size;
    return _outline ??= _shape.getOuterPath(
      Offset.zero & size,
      textDirection: _direction,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      _path.contains(position) && super.hitTest(result, position: position);

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      _clip == Clip.none ? null : Offset.zero & size;

  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas.drawPath(_path.shift(offset), Paint()..color = _color);
    layer = context.pushClipPath(
      needsCompositing,
      offset,
      Offset.zero & size,
      _path,
      _paintSheet,
      clipBehavior: _clip,
      oldLayer: layer as ClipPathLayer?,
    );
  }

  void _paintSheet(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    // A shape may count its device pixels from the canvas, so the canvas moves
    // instead of the rectangle.
    final Canvas canvas = context.canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    _shape.paint(canvas, Offset.zero & size, textDirection: _direction);
    canvas.restore();
  }
}
