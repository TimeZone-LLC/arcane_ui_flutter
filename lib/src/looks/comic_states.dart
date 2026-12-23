import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/panel.dart' show motionCurve;
import 'package:flutter/material.dart';

typedef ComicTint = ({Color fill, Color ink, bool dots});

/// Paper of a part that the pointer is over. It turns yellow and stronger
/// while it is held. A [chosen] part keeps its dots until then, and a [bold]
/// one takes the yellow of a narration box right away.
ComicTint? comicTint(
  a.ComicPrint print,
  Set<WidgetState> states, {
  bool chosen = false,
  bool bold = false,
}) {
  if (states.contains(WidgetState.disabled)) return null;
  final Color yellowInk = Color(print.captionInk);
  if (states.contains(WidgetState.pressed)) {
    return (fill: comicHeld(print), ink: yellowInk, dots: false);
  }
  if (!states.contains(WidgetState.hovered)) return null;
  return bold
      ? (fill: Color(print.caption), ink: yellowInk, dots: false)
      : (
          fill: Color(print.hover),
          ink: Color(print.palette.foreground),
          dots: chosen,
        );
}

Color comicHeld(a.ComicPrint print) => Color(print.palette.accentHover);

/// Ink of a label on [comicTint], or [rest] while the pointer is away.
WidgetStateProperty<Color> comicInk(
  a.ComicPrint print,
  Color rest, {
  bool bold = false,
}) => WidgetStateProperty.resolveWith(
  (Set<WidgetState> states) =>
      comicTint(print, states, bold: bold)?.ink ?? rest,
);

/// A disabled part fades as a whole: label, frame and dots.
Widget comicFade(Set<WidgetState> states, Widget part) =>
    states.contains(WidgetState.disabled)
    ? Opacity(opacity: .6, child: part)
    : part;

/// Second line inside the frame of a held button.
class HeldLine extends CustomPainter {
  const HeldLine(this.ink, this.weight);
  final Color ink;
  final double weight;

  @override
  void paint(Canvas canvas, Size size) {
    final double heavy = weight + a.ComicPrint.lean;
    final Rect inside = Rect.fromLTRB(
      weight,
      weight,
      size.width - heavy,
      size.height - heavy,
    );
    canvas.drawRect(
      inside.deflate(.5),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(HeldLine old) => ink != old.ink || weight != old.weight;
}

/// A panel jumps off the page under the pointer and lands when pressed.
Widget comicCard(
  BuildContext context,
  a.ArcaneTheme theme,
  Set<WidgetState> states, {
  required Widget Function(Color? tint) face,
}) {
  final a.ComicPrint print = a.ComicPrint.of(theme)!;
  final bool held = states.contains(WidgetState.pressed);
  final bool lit = held || states.contains(WidgetState.hovered);
  final bool still =
      theme.reducedMotion || MediaQuery.disableAnimationsOf(context);
  final Offset jump = still || !lit
      ? Offset.zero
      : held
      ? const Offset(2, 2)
      : const Offset(-1, -1);
  final a.MotionTiming timing = held
      ? theme.transitions.fast
      : theme.transitions.base;
  return TweenAnimationBuilder<Offset>(
    tween: Tween<Offset>(end: jump),
    duration: still ? Duration.zero : timing.duration,
    curve: motionCurve(timing.easing),
    builder: (_, Offset offset, Widget? child) => Transform.translate(
      offset: offset,
      transformHitTests: false,
      child: child,
    ),
    child: CustomPaint(
      foregroundPainter: states.ringed
          ? focusMark(theme, fill: Colors.transparent)
          : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: <BoxShadow>[
            if (lit && !held)
              BoxShadow(color: Color(print.line), offset: const Offset(4, 4)),
          ],
        ),
        child: face(lit ? Color(print.hover) : null),
      ),
    ),
  );
}
