import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:flutter/material.dart';

/// Tap, hover, focus and semantics for a mark that the theme draws itself.
/// The target may be larger than the mark inside it.
class PressTarget extends StatefulWidget {
  const PressTarget({
    required this.label,
    required this.onTap,
    required this.builder,
    required this.ring,
    this.size = Size.zero,
    this.alignment = Alignment.center,
    this.focusNode,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final Widget Function(Set<WidgetState> states) builder;

  /// Null where [builder] marks focus itself.
  final CustomPainter? ring;
  final Size size;
  final AlignmentGeometry alignment;
  final FocusNode? focusNode;

  @override
  State<PressTarget> createState() => _PressTargetState();
}

class _PressTargetState extends State<PressTarget> {
  final WidgetStatesController states = WidgetStatesController();

  @override
  void dispose() {
    states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    button: true,
    enabled: widget.onTap != null,
    onTap: widget.onTap,
    excludeSemantics: true,
    child: InkWell(
      onTap: widget.onTap,
      focusNode: widget.focusNode,
      statesController: states,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      overlayColor: noOverlay,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.size.width,
          minHeight: widget.size.height,
        ),
        child: Align(
          alignment: widget.alignment,
          widthFactor: 1,
          heightFactor: 1,
          child: ValueListenableBuilder<Set<WidgetState>>(
            valueListenable: states,
            builder: (_, Set<WidgetState> value, _) => CustomPaint(
              foregroundPainter: value.ringed ? widget.ring : null,
              child: widget.builder(value),
            ),
          ),
        ),
      ),
    ),
  );
}
