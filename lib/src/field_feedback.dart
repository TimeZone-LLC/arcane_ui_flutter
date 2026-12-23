import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/control_touch.dart';
import 'package:arcane_ui_flutter/src/house.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:flutter/gestures.dart' show computeHitSlop, kPrimaryButton;
import 'package:flutter/material.dart';

/// Whether the keyboard ring of a choice goes around its row or its words. The
/// other themes draw it around the mark.
bool ringsRow(a.ArcaneTheme theme) =>
    theme.colors.roles == null ||
    theme.controls.buttonStyle == a.ButtonStyleId.win95;

/// Observe the existing control instead of competing for taps, drags or focus.
class FieldFeedback extends StatefulWidget {
  const FieldFeedback({
    required this.theme,
    required this.child,
    required this.enabled,
    this.focused,
    this.ringOutset = 0,
    this.fill,
    this.onMark = false,
    super.key,
  });

  final a.ArcaneTheme theme;
  final Widget child;
  final bool enabled;
  final bool? focused;

  /// The mark answers the pointer through [ControlTouch], and the row stays
  /// quiet. The mark carries the keyboard ring in every theme but Win95 and
  /// high contrast.
  final bool onMark;

  /// Room between the row and its focus ring. A mark at the edge of the row
  /// would sit under a ring drawn inside it.
  final double ringOutset;

  /// What the ring has to stand out from. Defaults to the page.
  final Color? fill;

  @override
  State<FieldFeedback> createState() => _FieldFeedbackState();
}

class _FieldFeedbackState extends State<FieldFeedback> {
  bool hover = false, focus = false;
  PointerDownEvent? down;

  @override
  void didUpdateWidget(FieldFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) down = null;
  }

  void start(PointerDownEvent event) {
    if (event.buttons == kPrimaryButton && down == null) {
      setState(() => down = event);
    }
  }

  void move(PointerMoveEvent event) {
    final start = down;
    if (start == null || start.pointer != event.pointer) return;
    // A scrollable can win the gesture without sending a pointer cancel.
    // Match Flutter's tap threshold without competing for the gesture.
    final slop = computeHitSlop(
      start.kind,
      MediaQuery.gestureSettingsOf(context),
    );
    if ((event.position - start.position).distance > slop) stop(event);
  }

  void stop(PointerEvent event) {
    if (down?.pointer == event.pointer) setState(() => down = null);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    final states = <WidgetState>{
      if (!enabled) WidgetState.disabled,
      if (enabled && hover) WidgetState.hovered,
      if (down != null) WidgetState.pressed,
      if (widget.focused ?? focus) WidgetState.focused,
    };
    // These answer in the mark or the words, without a box around the row.
    final bool quiet =
        widget.onMark ||
        widget.theme.controls.buttonStyle == a.ButtonStyleId.minimalism ||
        inkFeedback(widget.theme) ||
        isHouse(widget.theme) ||
        isStudio(widget.theme);
    final Widget row = ControlTouch(
      hover: quiet && enabled && hover,
      held: quiet && down != null,
      focused: enabled && states.ringed,
      ground: widget.fill,
      child: widget.child,
    );
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (value) => setState(() => focus = value),
      child: MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() {
          hover = false;
          down = null;
        }),
        child: Listener(
          onPointerDown: enabled ? start : null,
          onPointerMove: move,
          onPointerUp: stop,
          onPointerCancel: stop,
          child: quiet
              ? row
              : buttonFeedback(
                  widget.theme,
                  a.ButtonVariant.ghost,
                  field: true,
                  fill: widget.fill,
                  ringOutset: widget.ringOutset,
                  ring: ringsRow(widget.theme),
                )(context, states, row),
        ),
      ),
    );
  }
}
