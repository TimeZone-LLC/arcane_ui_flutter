import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/box.dart' show OuterCardShadow;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/control_touch.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/widgets.dart';

/// Whether [theme] is drawn with the house family, Arcane.
bool isHouse(a.ArcaneTheme theme) =>
    theme.colors.roles != null &&
    theme.controls.buttonStyle == a.ButtonStyleId.arcane;

/// Ink of a link under the pointer. Null while it rests.
Color? houseLinkInk(BuildContext context, a.ArcaneTheme theme) {
  if (!isHouse(theme)) return null;
  final a.ThemePalette p = theme.colors.roles!;
  return switch (ControlTouch.of(context)) {
    ControlTouch(held: true) => Color(p.mutedForeground),
    ControlTouch(hover: true) => Color(p.foreground),
    _ => null,
  };
}

/// Pointer and keyboard feedback of a control without a face of its own.
/// A card gets a violet edge and lands on its [lip]. A [bare] control leaves
/// the answer to its child, which hears of it from [ControlTouch]. Anything
/// else is tinted.
Widget houseFeedback(
  BuildContext context,
  a.ArcaneTheme theme,
  Set<WidgetState> states,
  Widget child, {
  required double radius,
  Color? solid,
  bool card = false,
  bool bare = false,
  double lip = 0,
}) {
  final a.ThemePalette p = theme.colors.roles!;
  final bool enabled = !states.contains(WidgetState.disabled);
  final bool held = enabled && states.contains(WidgetState.pressed);
  final bool lit = enabled && states.contains(WidgetState.hovered) || held;
  final bool still =
      theme.reducedMotion || MediaQuery.disableAnimationsOf(context);
  final double drop = card && held && !still ? math.max(1, lip) : 0;
  final Widget content = card
      ? CustomPaint(
          foregroundPainter: lit
              ? FocusRing(
                  Color(p.mark),
                  radius,
                  0,
                  width: held && still ? 2 : 1,
                )
              : null,
          painter: lit && drop == 0 && lip > 0
              ? OuterCardShadow(
                  BorderRadius.circular(radius),
                  BoxShadow(color: Color(p.mark), offset: Offset(0, lip)),
                )
              : null,
          child: child,
        )
      : bare
      ? ControlTouch(hover: lit, held: held, child: child)
      : DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            color: !lit
                ? null
                : solid == null
                ? Color(held ? p.accentHover : p.accent)
                : Color.lerp(solid, Color(p.foreground), held ? .24 : .12),
          ),
          child: child,
        );
  return CustomPaint(
    foregroundPainter: enabled && states.ringed
        ? FocusRing.around(theme, radius: radius, lip: lip)
        : null,
    child: Transform.translate(
      offset: Offset(0, drop),
      transformHitTests: false,
      child: content,
    ),
  );
}

/// Sets [child] on the lip and shadow of the theme's floating surfaces.
Widget houseLift(a.ArcaneTheme theme, Widget child) {
  final PaperShape shape = NativeLook.of(theme).paper(PaperKind.toast).shape;
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: shape.corners,
      boxShadow: shape.shadows,
    ),
    child: child,
  );
}
