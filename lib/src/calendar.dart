import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show studioRing;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

Widget styledCalendarButton(
  BuildContext context,
  CalendarButton button,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  FocusNode? node,
  VoidCallback? press,
) {
  final CalendarFace face = button.face;
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final BorderRadius corners = BorderRadius.circular(face.corner);
  final Color fill = Color(button.fill);
  final String font =
      button.font ??
      (face.comic && !button.day ? theme.typefaces.controlOrSans : theme.font);
  // Days of the next month can be chosen too, so they are quiet, not faded.
  final bool outside = button.outside && !button.active;
  final Color ink = button.disabled || face.classic
      ? Color(button.ink)
      : legible(
          outside ? button.palette.mutedForeground : button.ink,
          theme.colors.ink,
          <int>[Color.alphaBlend(fill, Color(button.palette.card)).toARGB32()],
        );
  // The grid sets the size of a day. The arrows and Today have room for a
  // finger around a face that keeps its size. A slab fills that room, so its
  // edges line up.
  final double least = !button.day && coarsePointer(context) ? 44 : 0;
  final EdgeInsets apron = face.brutal
      ? EdgeInsets.zero
      : EdgeInsets.symmetric(
          horizontal: math.max(0, least - button.width) / 2,
          vertical: math.max(0, least - button.height) / 2,
        );
  // The days of a Win95 range touch, so they cannot move one by one.
  Widget settled(Widget layer) =>
      button.day && face.classic ? layer : anchored(theme, layer);
  final Widget target = SizedBox(
    width: math.max(least, button.width),
    height: math.max(least, button.height),
    child: settled(
      Opacity(
        opacity: button.disabled
            ? button.opacity
            : press == null
            ? .6
            : 1,
        child: TextButton(
          focusNode: node,
          clipBehavior: Clip.none,
          onPressed: press,
          style: TextButton.styleFrom(
            splashFactory: NoSplash.splashFactory,
            overlayColor: Colors.transparent,
            minimumSize: Size.zero,
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            foregroundColor: ink,
            disabledForegroundColor: ink,
            backgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: corners),
            textStyle: TextStyle(
              fontFamily: font,
              fontFamilyFallback: faceFallback(font),
              fontSize: button.sizePx,
              height: button.lineHeight,
              fontFeatures: face.book
                  ? const [
                      FontFeature.liningFigures(),
                      FontFeature.tabularFigures(),
                    ]
                  : null,
              leadingDistribution: TextLeadingDistribution.even,
              letterSpacing: 0,
              fontWeight: face.comic && outside
                  ? FontWeight.normal
                  : FontWeight.values[button.weight ~/ 100 - 1],
            ),
            foregroundBuilder: (_, Set<WidgetState> states, Widget? child) {
              // Shadcn changes the ground alone.
              final int? lit = face.shadcn
                  ? null
                  : _touched(button, states)?.ink;
              final Color? inked = print == null || button.active
                  ? (lit == null ? null : Color(lit))
                  : comicTint(print, states, bold: true)?.ink;
              return inked == null
                  ? child!
                  : DefaultTextStyle.merge(
                      style: TextStyle(color: inked),
                      child: child!,
                    );
            },
            backgroundBuilder: (context, states, child) {
              if (face.arcane || face.studio) {
                return Padding(
                  padding: apron,
                  child: _houseDay(button, states, child),
                );
              }
              if (print != null) {
                return Padding(
                  padding: apron,
                  child: _comicDay(button, theme, print, states, child!),
                );
              }
              if (face.neon) {
                return Padding(
                  padding: apron,
                  child: _neonDay(
                    button,
                    states,
                    child!,
                    touching: button.day && coarsePointer(context),
                  ),
                );
              }
              final down = states.contains(WidgetState.pressed);
              final hover = states.contains(WidgetState.hovered);
              final focus = states.ringed;
              final slab = face.brutal && button.shadow > 0;
              final framed =
                  !slab && !face.shadcn && (hover || down && !face.book);
              // A ring on the edge stands in for the outline.
              final outlined = !focus || !(face.ascii || face.minimal);
              final Widget surface = CustomPaint(
                foregroundPainter: focus ? _focusOn(button, theme, fill) : null,
                child: button.raised
                    ? ClassicButton(
                        palette: face.palette,
                        fill: fill,
                        down: down,
                        enabled: !button.disabled,
                        child: child!,
                      )
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(
                            _touched(button, states)?.fill ?? button.fill,
                          ),
                          borderRadius: corners,
                          border: !outlined
                              ? null
                              : framed
                              ? crisp(
                                  theme,
                                  Border.all(
                                    color: ink,
                                    width:
                                        (down ? 2 : 1) + (face.brutal ? 2 : 0),
                                  ),
                                )
                              : button.lineWidth == 0
                              ? null
                              : crisp(
                                  theme,
                                  Border.all(
                                    color: Color(button.lineColor),
                                    width: button.lineWidth,
                                  ),
                                ),
                          boxShadow: [
                            // Covers the seam between two days of a range.
                            if (button.tinted)
                              BoxShadow(
                                color: fill,
                                offset: const Offset(1, 0),
                              ),
                            if (button.shadow > 0 && !down && !slab)
                              BoxShadow(
                                color: Color(face.edge),
                                offset: Offset(button.shadow, button.shadow),
                              ),
                            if (button.band case final DayBand band
                                when face.brutal) ...[
                              BoxShadow(
                                color: fill,
                                offset: Offset(-band.reach, 0),
                              ),
                              BoxShadow(
                                color: fill,
                                offset: Offset(band.reach, 0),
                              ),
                            ],
                          ],
                        ),
                        child: !face.book
                            ? child
                            : CustomPaint(
                                painter: PressedBlock(held: down),
                                child: child,
                              ),
                      ),
              );
              return Padding(
                padding: apron,
                child: !slab
                    ? surface
                    : SlabFace(
                        theme: theme,
                        ink: Color(face.outlineInk),
                        depth: button.shadow,
                        hover: hover,
                        held: down,
                        child: surface,
                      ),
              );
            },
          ),
          child: button.icon != null
              ? Semantics(
                  label: button.accessibleName,
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: ink),
                    child: render(button.icon!),
                  ),
                )
              : button.bracketed
              ? Text.rich(
                  TextSpan(
                    style: TextStyle(color: Color(button.palette.primary)),
                    children: [
                      const TextSpan(text: '['),
                      TextSpan(
                        text: button.label,
                        style: TextStyle(color: ink),
                      ),
                      const TextSpan(text: ']'),
                    ],
                  ),
                  semanticsLabel: button.accessibleName,
                )
              : WholePixels.when(
                  face.classic,
                  child: Text(
                    button.caption,
                    semanticsLabel: button.accessibleName,
                    style: button.underline
                        ? TextStyle(
                            decoration: TextDecoration.underline,
                            decorationColor: ink,
                          )
                        : button.disabled && button.day
                        ? TextStyle(
                            decoration: TextDecoration.lineThrough,
                            decorationColor: ink,
                          )
                        : null,
                  ),
                ),
        ),
      ),
    ),
  );
  return button.band == null || !face.shadcn
      ? target
      : CustomPaint(
          painter: _DayBandPainter(
            button.band!,
            Color(button.palette.accent),
            face.corner,
            Directionality.of(context),
          ),
          child: target,
        );
}

({int fill, int ink})? _touched(
  CalendarButton button,
  Set<WidgetState> states,
) {
  final bool held = states.contains(WidgetState.pressed);
  return !button.disabled && (held || states.contains(WidgetState.hovered))
      ? button.touched(held: held)
      : null;
}

/// The chosen day has the color of the focus ring, which stands outside it.
Widget _houseDay(
  CalendarButton button,
  Set<WidgetState> states,
  Widget? child,
) {
  final double corner = button.face.corner;
  final bool chosen = button.active && !button.tinted;
  return CustomPaint(
    foregroundPainter: !states.ringed
        ? null
        : button.face.studio && !chosen
        ? studioRing(
            button.face.theme,
            fill: Color(button.fill),
            radius: corner,
          )
        : FocusRing.around(button.face.theme, radius: corner),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Color(_touched(button, states)?.fill ?? button.fill),
        borderRadius: BorderRadius.circular(corner),
        border: button.lineWidth == 0
            ? null
            : Border.all(
                color: Color(button.lineColor),
                width: button.lineWidth,
              ),
      ),
      child: child,
    ),
  );
}

/// A day under the pointer is yellow. A chosen one keeps its red and gets a
/// heavier line.
Widget _comicDay(
  CalendarButton button,
  a.ArcaneTheme theme,
  a.ComicPrint print,
  Set<WidgetState> states,
  Widget label,
) {
  final bool held = states.contains(WidgetState.pressed);
  final bool lit = held || states.contains(WidgetState.hovered);
  final ComicTint? tint = button.active
      ? null
      : comicTint(print, states, bold: true);
  final double weight = !button.active || !lit
      ? button.lineWidth
      : math.max(2, button.lineWidth) + (held ? 2 : 1);
  final Color fill = tint?.fill ?? Color(button.fill);
  final Widget day = DecoratedBox(
    decoration: InkBox(
      fill: fill,
      line: Color(button.active ? print.line : button.lineColor),
      weight: weight,
      sides: EdgeInsets.all(weight),
      dots: button.dotted ? ComicDots.rising : ComicDots.none,
      dot: Color(print.dot),
      radius: button.face.corner,
    ),
    child: label,
  );
  return states.ringed
      ? CustomPaint(
          foregroundPainter: focusMark(
            theme,
            fill: fill,
            radius: button.face.corner,
          ),
          child: day,
        )
      : day;
}

/// A key of glass. The pointer lights its line and its fill. Days as large as
/// a finger are [touching] each other, so they keep the ring inside.
Widget _neonDay(
  CalendarButton button,
  Set<WidgetState> states,
  Widget label, {
  required bool touching,
}) {
  final CalendarFace face = button.face;
  final bool held = states.contains(WidgetState.pressed);
  final bool lit = held || states.contains(WidgetState.hovered);
  final bool chosen = touching && button.active;
  return CustomPaint(
    foregroundPainter: !states.ringed
        ? null
        : NeonRing(
            Color(chosen ? button.ink : button.palette.ring),
            radius: face.corner,
            gap: !touching
                ? 2
                : chosen
                ? -4
                : -2,
          ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Color(
          lit ? button.palette.touched(button.fill, held: held) : button.fill,
        ),
        borderRadius: BorderRadius.circular(face.corner),
        border: lit
            ? Border.all(color: Color(face.theme.colors.focusRing))
            : button.lineWidth == 0
            ? null
            : Border.all(
                color: Color(button.lineColor),
                width: button.lineWidth,
              ),
      ),
      child: held ? neonLabel(label, button.heldInk) : label,
    ),
  );
}

CustomPainter _focusOn(CalendarButton button, a.ArcaneTheme theme, Color fill) {
  final CalendarFace face = button.face;
  if (face.ascii) {
    // On reverse video the dashes run inside, in the ink of the number.
    return button.active
        ? FocusRing(Color(button.ink), 0, 2, width: 2, dashed: true)
        : FocusRing.inside(theme, Color(theme.colors.focusRing));
  }
  return focusMark(
    theme,
    fill: fill,
    borderWidth: !face.classic
        ? 0
        : button.raised
        ? 1
        : -3,
    radius: face.corner,
    width: 2,
    joined: face.minimal && button.day,
  );
}

class _DayBandPainter extends CustomPainter {
  const _DayBandPainter(this.band, this.color, this.corner, this.direction);
  final DayBand band;
  final Color color;
  final double corner;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final bool flip = direction == TextDirection.rtl;
    final DayBandEdge left = flip ? band.end : band.start;
    final DayBandEdge right = flip ? band.start : band.end;
    double inset(DayBandEdge edge) => switch (edge) {
      // Neighbors overlap by half a pixel, so no seam shows between them.
      DayBandEdge.open => -band.reach - .5,
      DayBandEdge.closed => 0,
      DayBandEdge.middle => size.width / 2,
    };
    Radius round(DayBandEdge edge) =>
        edge == DayBandEdge.closed ? Radius.circular(corner) : Radius.zero;
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        inset(left),
        0,
        size.width - inset(right),
        size.height,
        topLeft: round(left),
        bottomLeft: round(left),
        topRight: round(right),
        bottomRight: round(right),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_DayBandPainter old) =>
      band != old.band ||
      color != old.color ||
      corner != old.corner ||
      direction != old.direction;
}
