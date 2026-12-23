import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:flutter/material.dart';

/// A number field with the two stacked arrows of an up-down control, which
/// fill the end of its well.
class SpinField extends StatelessWidget {
  const SpinField({
    required this.palette,
    required this.onStep,
    required this.child,
    super.key,
  });
  final a.ThemePalette palette;
  final ValueChanged<int>? onStep;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: <Widget>[
      Padding(padding: const EdgeInsetsDirectional.only(end: 18), child: child),
      PositionedDirectional(
        top: 2,
        bottom: 2,
        end: 2,
        width: 16,
        // The editor already offers the value to a screen reader.
        child: ExcludeSemantics(
          child: Column(
            children: <Widget>[
              for (final (AxisDirection direction, int by)
                  in const <(AxisDirection, int)>[
                    (AxisDirection.up, 1),
                    (AxisDirection.down, -1),
                  ])
                Expanded(
                  child: _SpinButton(
                    palette: palette,
                    direction: direction,
                    onStep: onStep == null ? null : () => onStep!(by),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _SpinButton extends StatefulWidget {
  const _SpinButton({
    required this.palette,
    required this.direction,
    required this.onStep,
  });
  final a.ThemePalette palette;
  final AxisDirection direction;
  final VoidCallback? onStep;

  @override
  State<_SpinButton> createState() => _SpinButtonState();
}

class _SpinButtonState extends State<_SpinButton> {
  Timer? _repeat;
  bool _held = false;

  void _press() {
    widget.onStep!();
    setState(() => _held = true);
    _repeat = Timer(const Duration(milliseconds: 500), () {
      _repeat = Timer.periodic(
        const Duration(milliseconds: 60),
        (_) => widget.onStep?.call(),
      );
    });
  }

  void _release() {
    _repeat?.cancel();
    if (mounted) setState(() => _held = false);
  }

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onStep != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _press() : null,
        onTapUp: enabled ? (_) => _release() : null,
        onTapCancel: enabled ? _release : null,
        child: CustomPaint(
          size: Size.infinite,
          painter: ArrowButton(
            widget.palette,
            widget.direction,
            held: _held,
            enabled: enabled,
            steps: 3,
          ),
        ),
      ),
    );
  }
}
