import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/widgets.dart';

/// Device pixels under a canvas, or under a render object. A hairline between
/// two of them would show as two grey rows.
class PixelGrid {
  factory PixelGrid(Canvas canvas) => PixelGrid._from(canvas.getTransform());

  factory PixelGrid.under(RenderObject part) =>
      PixelGrid._from(part.getTransformTo(null).storage);

  factory PixelGrid._from(List<double> at) {
    final double ratio =
        WidgetsBinding
            .instance
            .platformDispatcher
            .implicitView
            ?.devicePixelRatio ??
        1;
    // Anything turned or skewed has no pixel rows to follow.
    final bool level =
        at[1] == 0 && at[4] == 0 && at[0] != 0 && at[5] != 0 && at[15] == 1;
    return level
        ? PixelGrid._(
            at[0] * ratio,
            at[5] * ratio,
            at[12] * ratio,
            at[13] * ratio,
          )
        : const PixelGrid._(0, 0, 0, 0);
  }

  const PixelGrid._(this._scaleX, this._scaleY, this._left, this._top);
  final double _scaleX, _scaleY, _left, _top;

  double x(double value) => _scaleX == 0
      ? value
      : ((value * _scaleX + _left).roundToDouble() - _left) / _scaleX;

  double y(double value) => _scaleY == 0
      ? value
      : ((value * _scaleY + _top).roundToDouble() - _top) / _scaleY;

  Rect frame(Rect rect) =>
      Rect.fromLTRB(x(rect.left), y(rect.top), x(rect.right), y(rect.bottom));

  /// Width of an upright, and height of a level line, of [weight].
  double upright(double weight) => _whole(weight, _scaleX.abs());
  double level(double weight) => _whole(weight, _scaleY.abs());

  /// Half a pixel too many falls away, as in a browser.
  static double _whole(double weight, double scale) => scale == 0 || weight <= 0
      ? weight
      : math.max(1, (weight * scale - .5).ceil()) / scale;

  /// A level line of [weight] around the height [middle].
  Rect across(double middle, double from, double to, double weight) {
    final double line = level(weight), top = y(middle - line / 2);
    return Rect.fromLTRB(x(from), top, x(to), top + line);
  }

  /// An upright of [weight] around the place [middle].
  Rect down(double middle, double from, double to, double weight) {
    final double line = upright(weight), left = x(middle - line / 2);
    return Rect.fromLTRB(left, y(from), left + line, y(to));
  }
}

/// Whether the lines of the theme lie on whole device pixels.
bool hairlines(a.ArcaneTheme theme) =>
    theme.controls.buttonStyle == a.ButtonStyleId.ascii ||
    theme.controls.buttonStyle == a.ButtonStyleId.minimalism ||
    theme.controls.buttonStyle == a.ButtonStyleId.studio;

/// Fills a rectangle and draws [side] along its edge. All of its lines lie on
/// whole device pixels.
void paintFrame(
  Canvas canvas,
  Rect rect, {
  required BorderRadius corners,
  BorderSide side = BorderSide.none,
  Color? fill,
}) {
  final PixelGrid grid = PixelGrid(canvas);
  final RRect outer = corners.toRRect(grid.frame(rect)).scaleRadii();
  final double line = side.style == BorderStyle.none || side.color.a == 0
      ? 0
      : math.min(grid.level(side.width), outer.shortestSide / 2);
  // The fill ends under the line, so no fringe of it shows outside.
  if (fill != null && fill.a > 0) {
    canvas.drawRRect(outer.deflate(line / 2), Paint()..color = fill);
  }
  if (line > 0) {
    canvas.drawDRRect(outer, outer.deflate(line), Paint()..color = side.color);
  }
}

/// Two lines of one pixel that let the page through between them.
class TwinBorder extends Border {
  TwinBorder(Color ink)
    : super.fromBorderSide(BorderSide(color: ink, width: 3));

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    for (final double inset in const <double>[0, 2]) {
      paintFrame(
        canvas,
        rect.deflate(inset),
        corners: BorderRadius.zero,
        side: BorderSide(color: top.color),
      );
    }
  }
}

/// [border] on whole device pixels in the theme that is drawn in hairlines.
Border? crisp(a.ArcaneTheme theme, Border? border) =>
    border == null || !hairlines(theme) ? border : PixelBorder.of(border);

/// A block of [ink] that follows device pixels in the theme that is drawn in
/// hairlines.
Decoration crispFill(a.ArcaneTheme theme, Color ink) =>
    hairlines(theme) ? PixelBlock(ink) : BoxDecoration(color: ink);

/// Starts [layer] on a whole pixel in the themes that are drawn in hairlines
/// or bitmaps. A canvas knows its place in its own layer, not on the screen.
Widget anchored(a.ArcaneTheme theme, Widget layer) => hairlines(theme)
    ? PixelAnchor(child: layer)
    : theme.controls.buttonStyle == a.ButtonStyleId.win95
    ? WholePixels.layer(child: layer)
    : layer;

/// What carries [point] of [box] to a whole device pixel. An open menu fades on
/// a layer of its own, where its lines cannot find the grid.
Offset pixelRest(BuildContext context, RenderBox box, Offset point) {
  final double ratio = MediaQuery.devicePixelRatioOf(context);
  final Offset at = box.localToGlobal(point) * ratio;
  return Offset(at.dx.round() - at.dx, at.dy.round() - at.dy) / ratio;
}

/// Starts its child on a whole device pixel of the screen.
class PixelAnchor extends SingleChildRenderObjectWidget {
  const PixelAnchor({super.child, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPixelAnchor();
}

class _RenderPixelAnchor extends RenderProxyBox {
  Offset _shift = Offset.zero;

  // An anchor further down starts from where this one has moved it.
  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.translateByDouble(_shift.dx, _shift.dy, 0, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final PixelGrid grid = PixelGrid.under(this);
    _shift = Offset(grid.x(0), grid.y(0));
    super.paint(context, offset + _shift);
  }
}

/// Sides on whole device pixels, unless they are round and differ.
class PixelBorder extends Border {
  const PixelBorder({super.top, super.right, super.bottom, super.left})
    : dashed = false;

  const PixelBorder.all(super.side) : dashed = false, super.fromBorderSide();

  PixelBorder.of(Border border)
    : dashed = border is DashedBorder,
      super(
        top: border.top,
        right: border.right,
        bottom: border.bottom,
        left: border.left,
      );

  final bool dashed;

  static const double _dash = 3;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    final bool rounded =
        borderRadius != null && borderRadius != BorderRadius.zero;
    if (rounded && isUniform && !dashed && shape == BoxShape.rectangle) {
      return paintFrame(canvas, rect, corners: borderRadius, side: top);
    }
    if (shape == BoxShape.circle || rounded) {
      super.paint(
        canvas,
        rect,
        textDirection: textDirection,
        shape: shape,
        borderRadius: borderRadius,
      );
      return;
    }
    final PixelGrid grid = PixelGrid(canvas);
    final Rect edge = grid.frame(rect);
    double level(BorderSide side) =>
        side.style == BorderStyle.none ? 0 : grid.level(side.width);
    double upright(BorderSide side) =>
        side.style == BorderStyle.none ? 0 : grid.upright(side.width);
    final double head = edge.top + level(top);
    final double foot = edge.bottom - level(bottom);
    _side(canvas, top, Rect.fromLTRB(edge.left, edge.top, edge.right, head));
    _side(
      canvas,
      bottom,
      Rect.fromLTRB(edge.left, foot, edge.right, edge.bottom),
    );
    _side(
      canvas,
      left,
      Rect.fromLTRB(edge.left, head, edge.left + upright(left), foot),
    );
    _side(
      canvas,
      right,
      Rect.fromLTRB(edge.right - upright(right), head, edge.right, foot),
    );
  }

  void _side(Canvas canvas, BorderSide side, Rect line) {
    if (line.isEmpty) return;
    final Paint pen = Paint()..color = side.color;
    if (!dashed) {
      canvas.drawRect(line, pen);
      return;
    }
    // A dash and a gap in turn, with a dash at both ends to close the corners.
    final bool across = line.width >= line.height;
    final double length = across ? line.width : line.height;
    final int parts = math.max(1, (length / (_dash * side.width)).round()) | 1;
    final double step = length / parts;
    for (int i = 0; i < parts; i += 2) {
      canvas.drawRect(
        across
            ? Rect.fromLTWH(line.left + i * step, line.top, step, line.height)
            : Rect.fromLTWH(line.left, line.top + i * step, line.width, step),
        pen,
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      super == other && other is PixelBorder && other.dashed == dashed;

  @override
  int get hashCode => Object.hash(super.hashCode, dashed);
}

/// A plain fill with its edges on whole device pixels. It covers at least one,
/// and a line keeps its weight wherever it stands.
class PixelBlock extends Decoration {
  const PixelBlock(this.ink, {this.foot = BorderSide.none});
  final Color ink;

  /// A line along the lower edge.
  final BorderSide foot;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _BlockPainter(this);

  @override
  bool operator ==(Object other) =>
      other is PixelBlock && other.ink == ink && other.foot == foot;

  @override
  int get hashCode => Object.hash(ink, foot);
}

class _BlockPainter extends BoxPainter {
  const _BlockPainter(this.block);
  final PixelBlock block;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final PixelGrid grid = PixelGrid(canvas);
    final Rect rect = offset & (configuration.size ?? Size.zero);
    final Rect edge = grid.frame(rect);
    canvas.drawRect(
      Rect.fromLTWH(
        edge.left,
        edge.top,
        rect.width < 2 ? grid.upright(rect.width) : edge.width,
        rect.height < 2 ? grid.level(rect.height) : edge.height,
      ),
      Paint()..color = block.ink,
    );
    final BorderSide foot = block.foot;
    if (foot.style == BorderStyle.none) return;
    canvas.drawRect(
      Rect.fromLTRB(
        edge.left,
        edge.bottom - grid.level(foot.width),
        edge.right,
        edge.bottom,
      ),
      Paint()..color = foot.color,
    );
  }
}
