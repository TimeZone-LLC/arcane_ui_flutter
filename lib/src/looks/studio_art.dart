import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/choice_face.dart';
import 'package:arcane_ui_flutter/src/choice_marks.dart' show ChoiceState;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/control_touch.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:flutter/material.dart';

/// Box or ring of a choice. One that is on is filled in the color of its
/// control, and an empty one answers the pointer with its ground.
Widget studioMark(ChoiceFace f, ChoiceState s, ControlTouch? touch) {
  final a.ThemePalette p = f.palette;
  final a.ButtonVariant role = a.ButtonVariant.values.byName(f.tone.name);
  final a.ButtonFace solid = f.theme.buttonFace(role, a.ButtonSize.sm)!;
  final bool on = s.selected ?? true;
  final bool held = touch?.held ?? false;
  final bool lit = touch?.hover ?? false;
  final Color ink = Color(solid.ink);
  final int fill = on
      ? held
            ? solid.heldFill
            : lit
            ? solid.hoverFill
            : solid.fill
      : held
      ? p.accentContainer
      : p.background;
  final double radius = f.radio ? f.width / 2 : Skin(f.theme).cornerSm;
  return CustomPaint(
    foregroundPainter: touch?.focused ?? false
        ? FocusRing.around(f.theme, radius: radius)
        : null,
    child: Container(
      width: f.width,
      height: f.width,
      alignment: Alignment.center,
      decoration: FineBox(
        fill: Color(fill),
        side: BorderSide(
          color: s.invalid
              ? f.danger
              : Color(
                  on
                      ? fill
                      : lit
                      ? p.ring
                      : p.input,
                ),
          width: s.invalid ? 2 : 1,
        ),
        radius: radius,
      ),
      child: switch (s.selected) {
        true when f.radio => Container(
          width: f.width / 2 - 2,
          height: f.width / 2 - 2,
          decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
        ),
        true => CustomPaint(
          size: Size.square(f.width - 2),
          painter: _Tick(ink),
        ),
        null => ColoredBox(
          color: ink,
          child: SizedBox(width: f.width / 2, height: 2),
        ),
        false => null,
      },
    ),
  );
}

class _Tick extends CustomPainter {
  const _Tick(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(size.width * 4 / 24, size.height * 12 / 24)
      ..lineTo(size.width * 9 / 24, size.height * 17 / 24)
      ..lineTo(size.width * 20 / 24, size.height * 6 / 24),
    Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 3.2 / 24,
  );

  @override
  bool shouldRepaint(_Tick old) => old.ink != ink;
}

/// Frame of a radio card. The chosen one takes the fill of a selected row.
Paper studioCardFrame(
  ChoiceFace f, {
  required bool enabled,
  required bool selected,
  required bool invalid,
  required bool hover,
  required bool held,
}) {
  final a.ThemePalette p = f.palette;
  final Skin skin = Skin(f.theme);
  final BorderRadius corners = BorderRadius.circular(skin.cornerSm);
  final int line = selected ? p.ring : p.input;
  final BorderSide side = BorderSide(
    color: invalid
        ? f.danger
        : enabled
        ? Color(line)
        : mix(line, p.background, .5),
    width: invalid ? 2 : 1,
  );
  return Paper(
    fill: Color(
      selected
          ? p.accentContainer
          : held
          ? skin.denseHeld
          : hover
          ? p.accent
          : p.background,
    ),
    ink: Color(p.foreground),
    shape: PaperShape(corners: corners, art: FineFrame(side, corners)),
  );
}

/// A switch that names both of its states. A tap on a half asks for that
/// state, and the keyboard and a tap on the label turn it over.
class StudioSwitch extends StatefulWidget {
  const StudioSwitch({
    required this.face,
    required this.onChanged,
    this.label,
    this.name,
    this.focusNode,
    super.key,
  });

  final SegmentFace face;
  final ValueChanged<bool>? onChanged;
  final Widget? label;

  /// What a reader hears where no label is shown.
  final String? name;
  final FocusNode? focusNode;

  @override
  State<StudioSwitch> createState() => _StudioSwitchState();
}

class _StudioSwitchState extends State<StudioSwitch> {
  final WidgetStatesController _states = WidgetStatesController();
  final GlobalKey _on = GlobalKey(), _off = GlobalKey();

  /// The half under the pointer, and the one that a tap began on.
  bool? _pointed, _asked;

  a.ToggleSwitch get _toggle => widget.face.toggle;

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  /// The state named by the half at [position], or null beside them.
  bool? _half(Offset position) {
    for (final (GlobalKey key, bool state) in <(GlobalKey, bool)>[
      (_on, true),
      (_off, false),
    ]) {
      final RenderBox half =
          key.currentContext!.findRenderObject()! as RenderBox;
      final Offset at = half.globalToLocal(position);
      // A finger may miss the height of the paint, though not its width.
      if (at.dx >= 0 && at.dx < half.size.width) return state;
    }
    return null;
  }

  void _point(bool? half) {
    if (half != _pointed) setState(() => _pointed = half);
  }

  @override
  Widget build(BuildContext context) {
    final SegmentFace f = widget.face;
    final ValueChanged<bool>? change = widget.onChanged;
    final bool enabled = change != null;
    final Widget halves = ValueListenableBuilder<Set<WidgetState>>(
      valueListenable: _states,
      builder: (_, Set<WidgetState> states, _) => CustomPaint(
        // The second line of an error lies outside, so the switch stays put.
        painter: f.invalid
            ? FocusRing(Color(f.edge), f.radius, -1, width: 1, hairline: true)
            : null,
        foregroundPainter: states.ringed
            ? FocusRing.around(
                f.theme,
                radius: f.radius,
                clear: f.invalid ? 1 : 0,
              )
            : null,
        child: _frame(f, states),
      ),
    );
    final Widget? label = widget.label;
    final Widget row = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: f.theme.gap,
      children: <Widget>[
        if (label != null && _toggle.labelLeft) Flexible(child: label),
        enabled
            ? halves
            : PixelAnchor(child: Opacity(opacity: .5, child: halves)),
        if (label != null && !_toggle.labelLeft) Flexible(child: label),
      ],
    );
    return MergeSemantics(
      child: Semantics(
        toggled: _toggle.value,
        enabled: enabled,
        label: widget.name,
        child: MouseRegion(
          onHover: enabled ? (event) => _point(_half(event.position)) : null,
          onExit: (_) => _point(null),
          child: InkWell(
            focusNode: widget.focusNode,
            statesController: _states,
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            overlayColor: noOverlay,
            onTapDown: enabled
                ? (TapDownDetails tap) {
                    _asked = _half(tap.globalPosition);
                    _point(_asked);
                  }
                : null,
            onTapCancel: () => _asked = null,
            onTap: enabled
                ? () {
                    final bool? asked = _asked;
                    _asked = null;
                    if (asked != _toggle.value) change(!_toggle.value);
                  }
                : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: coarsePointer(context) ? 44 : 0,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 1,
                heightFactor: 1,
                child: row,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame(SegmentFace f, Set<WidgetState> states) => Container(
    padding: EdgeInsets.all(f.inset),
    decoration: FineBox(
      fill: Color(f.ground),
      side: BorderSide(
        color: Color(
          widget.onChanged != null && states.contains(WidgetState.hovered)
              ? f.hoverEdge
              : f.edge,
        ),
        width: f.stroke,
      ),
      radius: f.radius,
    ),
    child: ExcludeSemantics(
      child: IntrinsicWidth(
        child: Row(
          children: <Widget>[
            Expanded(child: _side(f, true, states)),
            Expanded(child: _side(f, false, states)),
          ],
        ),
      ),
    ),
  );

  Widget _side(SegmentFace f, bool state, Set<WidgetState> states) {
    final double letters = controlLetters(context, f.theme, f.fontSize);
    final bool chosen = _toggle.value == state;
    // Beside the halves, the press turns the switch over.
    final bool lit =
        widget.onChanged != null && (_pointed ?? !_toggle.value) == state;
    return Container(
      key: state ? _on : _off,
      constraints: BoxConstraints(
        minWidth: f.halfWidth,
        minHeight:
            (coarsePointer(context) ? math.max(36, f.height) : f.height) -
            2 * (f.stroke + f.inset),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: FineBox(
        fill: Color(
          f.fill(
            chosen,
            hover: lit && states.contains(WidgetState.hovered),
            held: lit && states.contains(WidgetState.pressed),
          ),
        ),
        radius: f.halfRadius,
      ),
      child: Center(
        heightFactor: 1,
        child: Text(
          state ? _toggle.states.$1 : _toggle.states.$2,
          style: TextStyle(
            color: Color(f.ink(chosen)),
            fontFamily: f.font,
            fontFamilyFallback: faceFallback(f.font),
            leadingDistribution: faceLeading(f.font),
            fontSize: letters,
            height: (letters > f.fontSize ? 20 : 16) / letters,
            fontWeight: FontWeight.values[f.weight(chosen) ~/ 100 - 1],
          ),
        ),
      ),
    );
  }
}
