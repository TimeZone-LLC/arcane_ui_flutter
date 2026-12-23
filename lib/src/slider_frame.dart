import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/slider_face.dart';
import 'package:flutter/gestures.dart' show PointerHoverEvent;
import 'package:flutter/material.dart';

/// Draws [face] over an invisible native slider, which keeps dragging, keys
/// and assistive actions. The drawing follows the controlled value, including
/// rejected and snapped edits.
class SliderFrame extends StatefulWidget {
  const SliderFrame({
    required this.theme,
    required this.face,
    required this.control,
    required this.run,
    required this.enabled,
    this.range = false,
    this.invalid = false,
    this.focused = const <bool>[false, false],
    this.overlay,
    super.key,
  });
  final a.ArcaneTheme theme;
  final SliderFace face;
  final Widget control;
  final Run run;
  final bool enabled, range, invalid;

  /// Keyboard focus of the lower and upper thumb. A single slider reports
  /// its own through the focus of [control].
  final List<bool> focused;

  /// Semantics of the thumbs, given the center of each.
  final List<Widget> Function(double low, double high)? overlay;

  @override
  State<SliderFrame> createState() => _SliderFrameState();
}

class _SliderFrameState extends State<SliderFrame> {
  bool _focused = false;
  int? _hovered, _held;

  @override
  void didUpdateWidget(SliderFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _hovered = _held = null;
  }

  @override
  Widget build(BuildContext context) {
    final SliderFace face = widget.face;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final double height = coarsePointer(context)
        ? math.max(44, face.height)
        : face.height;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (bool value) => setState(() => _focused = value),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: face.inset),
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints bounds) {
              final double width = bounds.maxWidth;
              double center(double at) => width * (rtl ? 1 - at : at);
              final List<double> thumbs = <double>[
                if (widget.range) center(widget.run.from),
                center(widget.run.to),
              ];
              int nearest(double x) =>
                  thumbs.length == 2 &&
                      (thumbs[1] - x).abs() < (thumbs[0] - x).abs()
                  ? 1
                  : 0;
              return MouseRegion(
                onExit: (_) => setState(() => _hovered = null),
                child: Listener(
                  onPointerDown: !widget.enabled
                      ? null
                      : (PointerDownEvent event) => setState(
                          () => _held = nearest(event.localPosition.dx),
                        ),
                  onPointerUp: (_) => setState(() => _held = null),
                  onPointerCancel: (_) => setState(() => _held = null),
                  onPointerHover: !widget.enabled
                      ? null
                      : (PointerHoverEvent event) {
                          final double x = event.localPosition.dx;
                          final int i = nearest(x);
                          final int? over =
                              (thumbs[i] - x).abs() < face.grip.width / 2
                              ? i
                              : null;
                          if (over != _hovered) setState(() => _hovered = over);
                        },
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: <Widget>[
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0,
                          alwaysIncludeSemantics: true,
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              padding: EdgeInsets.zero,
                              thumbShape: SliderComponentShape.noThumb,
                              overlayShape: SliderComponentShape.noOverlay,
                              rangeThumbShape: const _NoThumb(),
                            ),
                            child: widget.control,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: ExcludeSemantics(
                          child: IgnorePointer(
                            child: anchored(
                              widget.theme,
                              Opacity(
                                opacity: widget.enabled || face.signs ? 1 : .5,
                                child: _drawing(thumbs, height),
                              ),
                            ),
                          ),
                        ),
                      ),
                      ...?widget.overlay?.call(thumbs.first, thumbs.last),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _drawing(List<double> thumbs, double height) {
    final SliderFace face = widget.face;
    final Size grip = face.grip;
    final double reach = face.focusGap + face.focusWidth;
    double left(double x) => face.pointed
        ? x.roundToDouble() - (grip.width / 2).floorToDouble()
        : x - grip.width / 2;
    final double top = face.pointed
        ? ((height - grip.height) / 2).floorToDouble()
        : (height - grip.height) / 2;
    bool focused(int index) =>
        widget.range ? widget.focused[index] : widget.enabled && _focused;
    Set<WidgetState> states(int index) => <WidgetState>{
      if (!widget.enabled) WidgetState.disabled,
      if (widget.invalid) WidgetState.error,
      if (_hovered == index) WidgetState.hovered,
      if (_held == index) WidgetState.pressed,
    };
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: <Widget>[
        Positioned(
          left: face.signs ? -face.inset : 0,
          right: face.signs ? -face.inset : 0,
          top:
              (height - face.trackHeight) / 2 -
              (face.pointed ? grip.width ~/ 4 : 0),
          height: face.trackHeight,
          child: face.track(widget.run, widget.enabled),
        ),
        if (widget.invalid && !face.signs)
          Positioned(
            left: -4,
            right: -4,
            height: face.trackHeight + 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: face.danger, width: 2),
              ),
            ),
          ),
        if (face.marks > 0)
          Positioned.fill(
            child: CustomPaint(
              painter: _StepMarks(
                face.mark,
                face.marks,
                face.markWidth,
                pointed: face.pointed,
              ),
            ),
          ),
        for (final (int i, double x) in thumbs.indexed) ...<Widget>[
          Positioned(
            left: left(x),
            top: top,
            width: grip.width,
            height: grip.height,
            child: face.thumb(states(i)),
          ),
          if (focused(i) && face.pointed)
            Positioned(
              left: left(x),
              top: top,
              width: grip.width,
              height: grip.height - grip.width ~/ 2,
              child: CustomPaint(painter: DottedFocus(face.focus, inset: 2)),
            )
          else if (focused(i))
            Positioned(
              left: left(x) - reach,
              top: top - reach,
              width: grip.width + reach * 2,
              height: grip.height + reach * 2,
              child: face.ring == null
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        shape: face.roundFocus
                            ? BoxShape.circle
                            : BoxShape.rectangle,
                        borderRadius: face.focusRadius > 0
                            ? BorderRadius.circular(face.focusRadius)
                            : null,
                        border: Border.all(
                          color: face.focus,
                          width: face.focusWidth,
                        ),
                      ),
                    )
                  : Padding(
                      padding: EdgeInsets.all(reach),
                      child: CustomPaint(painter: face.ring),
                    ),
            ),
        ],
      ],
    );
  }
}

class _StepMarks extends CustomPainter {
  const _StepMarks(this.color, this.steps, this.width, {required this.pointed});
  final Color color;
  final int steps;
  final double width;
  final bool pointed;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    final double height = pointed ? 4 : 5;
    for (int i = 0; i <= steps; i++) {
      // The point of a grip stands on the pixel of its tick.
      final double x = pointed
          ? (size.width * i / steps).roundToDouble()
          : (size.width - width) * i / steps;
      canvas.drawRect(
        Rect.fromLTWH(x, size.height - height, width, height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StepMarks old) =>
      color != old.color ||
      steps != old.steps ||
      width != old.width ||
      pointed != old.pointed;
}

class _NoThumb extends RangeSliderThumbShape {
  const _NoThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.zero;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required SliderThemeData sliderTheme,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool? isOnTop,
    TextDirection? textDirection,
    Thumb? thumb,
    bool? isPressed,
  }) {}
}
