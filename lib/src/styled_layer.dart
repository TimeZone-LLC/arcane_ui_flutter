import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Shows an [a.AreaLayer] over the page. It stays in the tree of the page, so
/// it takes the look of the text around it, and a press in it is one in the
/// boxes around it.
class LayerHost extends StatefulWidget {
  const LayerHost(this.layer, this.render, {super.key});
  final a.AreaLayer layer;
  final RenderWidget render;

  @override
  State<LayerHost> createState() => _LayerHostState();
}

typedef _Spot = ({
  double left,
  double top,
  double minWidth,
  double maxWidth,
  double maxHeight,
});

class _LayerHostState extends State<LayerHost> with TickerProviderStateMixin {
  RenderStyledBox? _box;
  _Spot? _spot;

  /// Whether the layer has looked for its place. Until then nobody sees it, but
  /// a page can already give the focus to something in it.
  bool _looked = false;

  @override
  void initState() {
    super.initState();
    _placeAfterFrame();
  }

  /// The place can move with every frame. Flutter lays the page out and paints
  /// it in one go, so the layer is one frame behind it.
  void _placeAfterFrame() =>
      SchedulerBinding.instance.addPostFrameCallback((Duration _) {
        if (!mounted) return;
        final _Spot? spot = _place();
        if (spot != _spot || !_looked) {
          setState(() {
            _spot = spot;
            _looked = true;
          });
        }
        _placeAfterFrame();
      }, debugLabel: 'AreaLayer');

  _Spot? _place() {
    final a.AreaLayer layer = widget.layer;
    final RenderStyledBox? box = _box;
    final a.BoxArea? area = layer.area();
    if (area == null || box == null || !box.hasSize) return null;
    final MediaQueryData window = MediaQuery.of(context);
    final double width = window.size.width;
    final double height = window.size.height - window.viewInsets.bottom;
    final bool beside =
        layer.position == a.FloatingPosition.left ||
        layer.position == a.FloatingPosition.right;
    // The larger side has the room, so nothing covers the place itself.
    final double room = beside
        ? height - 16
        : math.max(area.top, height - area.bottom) - layer.offset - 8;
    final ({double left, double top}) at = a.placeFloating(
      anchor: (
        left: area.left,
        top: area.top,
        width: area.width,
        height: area.height,
      ),
      width: box.size.width,
      height: box.size.height,
      viewportWidth: width,
      viewportHeight: height,
      position: layer.position,
      offset: layer.offset,
      rtl: Directionality.of(context) == TextDirection.rtl,
    );
    return (
      left: at.left,
      top: at.top,
      minWidth: layer.spans ? math.min(area.width, width - 16) : 0,
      maxWidth: math.max(0, width - 16),
      maxHeight: math.max(0, room),
    );
  }

  static const a.BoxStyle _plain = a.BoxStyle(
    display: a.BoxDisplay.flex,
    direction: a.FlexDirection.column,
    position: a.BoxPosition.fixed,
    textAlign: a.TextAlign.start,
    whiteSpace: a.WhiteSpace.normal,
    cursor: a.BoxCursor.normal,
  );
  static const a.BoxStyle _corner = a.BoxStyle(
    left: a.Length.zero,
    top: a.Length.zero,
    opacity: 0,
  );
  static const a.BoxStyle _hidden = a.BoxStyle(visible: false);
  static const a.BoxStyle _through = a.BoxStyle(catchesPointer: false);

  a.BoxStyle _at(_Spot spot) => a.BoxStyle(
    left: a.Length.px(spot.left),
    top: a.Length.px(spot.top),
    minWidth: a.Length.px(spot.minWidth),
    maxWidth: a.Length.px(spot.maxWidth),
    maxHeight: a.Length.px(spot.maxHeight),
    visible: true,
  );

  @override
  Widget build(BuildContext context) {
    final a.AreaLayer layer = widget.layer;
    final bool isInside = InsideStyled.of(context);
    final _Spot? spot = _spot;
    final Widget part = BoxRender(
      vsync: this,
      wire: (RenderStyledBox box) =>
          _box = box..onTouched = layer.keepsFocus ? BoxFocusNode.keep : null,
      setup: BoxSetup(
        floats: true,
        keepsFocus: layer.keepsFocus,
        styles: <a.BoxStyle>[
          _plain,
          if (layer.passThrough) _through,
          if (spot != null) _at(spot) else _corner,
          if (spot == null && _looked) _hidden,
        ],
        surroundings: isInside ? null : surroundingsOf(context),
      ),
      children: <Widget>[widget.render(layer.child)],
    );
    return isInside ? part : InsideStyled(child: part);
  }
}
