import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui_flutter/src/bars.dart';
import 'package:arcane_ui_flutter/src/meters.dart';
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/material.dart';

/// A bar whose end is not known. A run of 40% travels along the track, or
/// rests at its start when motion is reduced. On a ruler it would rest as a
/// value of 40%, so there every other interval is marked instead. Character
/// cells carry a run of their own from one bracket to the other and back. The
/// blocks of the Studio family never move.
class BusyBar extends StatefulWidget {
  const BusyBar({
    required this.bar,
    required this.theme,
    required this.paused,
    super.key,
  });
  final a.ProgressBar bar;
  final a.ArcaneTheme theme;
  final bool paused;

  @override
  State<BusyBar> createState() => _BusyBarState();
}

class _BusyBarState extends State<BusyBar>
    with SingleTickerProviderStateMixin, VisibleAnimation<BusyBar> {
  /// Microseconds of one pass, there and back for character cells.
  int get _period => switch (_face) {
    MeterFace(ascii: true) => 2800000,
    MeterFace(classic: true) => 1800000,
    _ => 1600000,
  };
  static const double _run = .4;
  final ValueNotifier<double> _head = ValueNotifier<double>(0);
  int _elapsed = 0;

  MeterFace? get _face => switch (widget.bar) {
    MeterBar(:final MeterFace face) => face,
    _ => null,
  };

  /// Character cells and Win95 blocks move one step at a time.
  int? get _steps => switch (_face) {
    MeterFace(ascii: true) => 36,
    final MeterFace face when face.classic => marchSteps(
      face,
      math.max(0, (context.size?.width ?? 0) - 4),
    ),
    _ => null,
  };

  @override
  void onTick(Duration now) {
    if (!moving) return;
    _elapsed = (_elapsed + (now - (last ?? now)).inMicroseconds) % _period;
    last = now;
    final int? steps = _steps;
    if (steps == null) {
      _head.value = _elapsed / _period;
      return;
    }
    final int step = _elapsed * steps ~/ _period;
    deferSample(
      Duration(microseconds: (step + 1) * _period ~/ steps - _elapsed),
    );
    _head.value = step / steps;
  }

  @override
  void dispose() {
    _head.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MeterFace? still = _face;
    if (still != null && still.studio) {
      return Semantics(
        label: widget.bar.label,
        value: 'In progress',
        excludeSemantics: true,
        child: blockedMeter(still),
      );
    }
    moving = !widget.paused;
    if (widget.paused) _head.value = _run / (1 + _run);
    return Semantics(
      label: widget.bar.label,
      value: 'In progress',
      excludeSemantics: true,
      child: watchVisibility(
        ValueListenableBuilder<double>(
          valueListenable: _head,
          // The run enters from one end and leaves through the other.
          builder: (BuildContext context, double head, _) {
            final MeterFace? face = _face;
            if (face != null && face.ascii) {
              return busyCells(
                face,
                widget.paused ? 0 : 1 - (1 - 2 * head).abs(),
              );
            }
            if (face != null && face.classic) {
              return marchingMeter(face, widget.paused ? null : head);
            }
            final double end = head * (1 + _run);
            return _drawing(
              context,
              (end - _run).clamp(0.0, 1.0),
              end.clamp(0.0, 1.0),
            );
          },
        ),
      ),
    );
  }

  Widget _drawing(BuildContext context, double from, double to) {
    final a.ProgressBar bar = widget.bar;
    if (bar is MeterBar) {
      return widget.paused && bar.face.minimal
          ? restingMeter(bar.face)
          : busyMeter(bar.face, from, to);
    }
    final a.Palette p = widget.theme.colors;
    final double height = bar.height ?? 8;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: LevelPaint(
          from,
          to,
          Color(bar.indicatorColor ?? p.progressInk(p.accent)),
          Color(bar.trackColor ?? p.progressTrack),
          math.min(widget.theme.radius, height / 2),
          Directionality.of(context) == TextDirection.rtl,
        ),
      ),
    );
  }
}
