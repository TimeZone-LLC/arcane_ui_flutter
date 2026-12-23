import 'package:arcane_ui_flutter/src/bar_strip.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Platform physics with the theme's own scrollbar and no overscroll glow.
class NativeScrollBehavior extends MaterialScrollBehavior {
  const NativeScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      axisDirectionToAxis(details.direction) == Axis.horizontal ||
          coarsePointer(context)
      ? anchored(NativeLook.from(context).theme, child)
      : LookScrollbar(controller: details.controller!, child: child);

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// Lets a wide table or month scroll, over a bar in the themes that draw one
/// there. A finger drags the content itself.
class SideScroll extends StatefulWidget {
  const SideScroll({required this.child, super.key});
  final Widget child;

  @override
  State<SideScroll> createState() => _SideScrollState();
}

class _SideScrollState extends State<SideScroll> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget view = SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      child: widget.child,
    );
    return NativeLook.from(context).scrollbar.sideways &&
            !coarsePointer(context)
        ? LookScrollbar(
            controller: _controller,
            axis: Axis.horizontal,
            child: view,
          )
        : view;
  }
}

class LookScrollbar extends StatefulWidget {
  const LookScrollbar({
    required this.controller,
    required this.child,
    this.axis = Axis.vertical,
    this.visible = false,
    this.look,
    this.thickness,
    this.thumb,
    this.track,
    this.predicate = defaultScrollNotificationPredicate,
    super.key,
  });

  final ScrollController controller;
  final Axis axis;

  /// Drawn all the time, not only while scrolling.
  final bool visible;

  /// Stands in for the scrollbar of the theme.
  final ScrollbarLook? look;
  final double? thickness;
  final Color? thumb, track;
  final ScrollNotificationPredicate predicate;
  final Widget child;

  @override
  State<LookScrollbar> createState() => _LookScrollbarState();
}

class _LookScrollbarState extends State<LookScrollbar> {
  static const double _step = 48;

  /// Holds only the position of the scroll view around this bar. The tabs of a
  /// [NestedScrollView] share a controller, and a bar follows one position.
  final ScrollController _own = ScrollController();
  late ScrollController _controller;
  bool overflows = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  // A scroll view builds its bar again whenever its position is replaced.
  @override
  void didUpdateWidget(LookScrollbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow();
  }

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  void _follow() {
    final ScrollPosition? around = context
        .findAncestorStateOfType<ScrollableState>()
        ?.position;
    final bool inside = widget.controller.positions.contains(around);
    _controller = inside ? _own : widget.controller;
    if (inside && _own.positions.contains(around)) return;
    _own.positions.toList().forEach(_own.detach);
    if (inside) _own.attach(around!);
  }

  bool measure(ScrollMetricsNotification notification) {
    if (widget.predicate(notification.asScrollUpdate()) &&
        notification.metrics.axis == widget.axis) {
      final bool next =
          notification.metrics.maxScrollExtent >
          notification.metrics.minScrollExtent;
      if (next != overflows) setState(() => overflows = next);
    }
    return false;
  }

  void step(int direction) {
    final ScrollPosition position = _controller.position;
    position.jumpTo(
      (position.pixels + direction * _step).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final NativeLook family = NativeLook.from(context);
    final ScrollbarLook look = widget.look ?? family.scrollbar;
    final double thickness = widget.thickness ?? look.thickness;
    final double strip = thickness + 2 * look.margin;
    final bool vertical = widget.axis == Axis.vertical;
    final bool visible = widget.visible || look.pinned;
    final double steppers = look.stepper == null ? 0 : thickness;
    final Color? track = widget.track ?? look.track;
    final CustomPainter? art = track == null ? look.trackArt : null;
    final bool framed = look.trackEdge != BorderSide.none;
    // A frame leaves no room for the thumb of a thinner bar.
    final bool slim = framed && widget.thickness != null;
    final Widget? ground = !overflows
        ? null
        : framed && !slim
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: track,
              border: Border.fromBorderSide(look.trackEdge),
            ),
          )
        : art == null
        ? null
        : RepaintBoundary(child: CustomPaint(painter: art));
    final Widget content = look.pinned
        ? BarStrip(
            controller: _controller,
            axis: widget.axis,
            strip: strip,
            overflows: overflows,
            child: widget.child,
          )
        : widget.child;
    final Widget bar = anchored(
      family.theme,
      _Bar(
        active: widget.thumb ?? look.active,
        controller: _controller,
        notificationPredicate: widget.predicate,
        thumbVisibility: visible,
        trackVisibility: visible && track != null,
        thickness: thickness,
        thumbColor: widget.thumb ?? look.thumb,
        trackColor: framed && !slim ? Colors.transparent : track,
        trackBorderColor: look.pinned
            ? look.trackLine ?? Colors.transparent
            : Colors.transparent,
        // The painter outlives a change of theme and refuses a shape while it
        // still holds a radius, so it never gets one.
        shape: slim || look.shape == null
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.all(look.radius),
              )
            : look.shape,
        crossAxisMargin: look.margin,
        minThumbLength: 28,
        padding: look.pinned
            ? EdgeInsets.symmetric(
                vertical: vertical ? steppers : 0,
                horizontal: vertical ? 0 : steppers,
              )
            : null,
        child: !look.pinned
            ? content
            : Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  content,
                  if (ground != null)
                    PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      top: vertical ? 0 : null,
                      start: vertical ? null : 0,
                      width: vertical ? strip : null,
                      height: vertical ? null : strip,
                      child: IgnorePointer(child: ground),
                    ),
                ],
              ),
      ),
    );
    if (!look.pinned) {
      final Color? line = visible ? look.trackLine : null;
      return line == null
          ? bar
          : Stack(
              fit: StackFit.passthrough,
              children: <Widget>[
                bar,
                PositionedDirectional(
                  end: vertical ? thickness + look.margin * 2 : 0,
                  start: vertical ? null : 0,
                  top: vertical ? 0 : null,
                  bottom: vertical ? 0 : thickness + look.margin * 2,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: PixelBlock(line),
                      child: const SizedBox.square(dimension: 1),
                    ),
                  ),
                ),
              ],
            );
    }
    Widget stepper(int direction) => PositionedDirectional(
      end: vertical || direction > 0 ? 0 : null,
      start: !vertical && direction < 0 ? 0 : null,
      top: vertical && direction < 0 ? 0 : null,
      bottom: !vertical || direction > 0 ? 0 : null,
      width: thickness,
      height: thickness,
      child: _Stepper(
        look: look,
        direction: vertical
            ? (direction < 0 ? AxisDirection.up : AxisDirection.down)
            : (direction < 0) ==
                  (Directionality.of(context) == TextDirection.ltr)
            ? AxisDirection.left
            : AxisDirection.right,
        onStep: () => step(direction),
      ),
    );
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: measure,
      child: Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          bar,
          if (overflows && look.stepper != null) ...<Widget>[
            stepper(-1),
            stepper(1),
          ],
        ],
      ),
    );
  }
}

class _Stepper extends StatefulWidget {
  const _Stepper({
    required this.look,
    required this.direction,
    required this.onStep,
  });

  final ScrollbarLook look;
  final AxisDirection direction;
  final VoidCallback onStep;

  @override
  State<_Stepper> createState() => _StepperState();
}

class _StepperState extends State<_Stepper> {
  bool held = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    excludeFromSemantics: true,
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) {
      setState(() => held = true);
      widget.onStep();
    },
    onTapUp: (_) => setState(() => held = false),
    onTapCancel: () => setState(() => held = false),
    child: widget.look.stepper!(widget.direction, held),
  );
}

class _Bar extends RawScrollbar {
  const _Bar({
    required this.active,
    required super.child,
    super.controller,
    super.notificationPredicate,
    super.thumbVisibility,
    super.trackVisibility,
    super.thickness,
    super.thumbColor,
    super.trackColor,
    super.trackBorderColor,
    super.shape,
    super.crossAxisMargin,
    super.minThumbLength,
    super.padding,
  });

  final Color active;

  @override
  _BarState createState() => _BarState();
}

class _BarState extends RawScrollbarState<_Bar> {
  bool hovered = false, dragged = false;

  @override
  void updateScrollbarPainter() {
    super.updateScrollbarPainter();
    if (hovered || dragged) scrollbarPainter.color = widget.active;
  }

  void mark({bool? hover, bool? drag}) {
    if ((hover ?? hovered) == hovered && (drag ?? dragged) == dragged) return;
    hovered = hover ?? hovered;
    dragged = drag ?? dragged;
    updateScrollbarPainter();
  }

  @override
  void handleThumbPressStart(Offset localPosition) {
    super.handleThumbPressStart(localPosition);
    mark(drag: true);
  }

  @override
  void handleThumbPressEnd(Offset localPosition, Velocity velocity) {
    super.handleThumbPressEnd(localPosition, velocity);
    mark(drag: false);
  }

  @override
  void handleHover(PointerHoverEvent event) {
    super.handleHover(event);
    mark(
      hover: isPointerOverScrollbar(event.position, event.kind, forHover: true),
    );
  }

  @override
  void handleHoverExit(PointerExitEvent event) {
    super.handleHoverExit(event);
    mark(hover: false);
  }
}
