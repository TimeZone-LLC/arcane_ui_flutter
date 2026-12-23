import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/disclosure_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart' show PressedBlock;
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/menu.dart' show ActionContent;
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/selectable_text.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox;
import 'package:flutter/material.dart';

// Disclosure labels and bodies use inline Text even when they occupy
// several lines. Keep the original line advance on both sides of the fold.
Widget disclosureText(BuildContext context, a.Widget node, Widget content) =>
    node is a.Text &&
        node is! a.TextSpan &&
        node.role == a.TextRole.inline &&
        !node.heading
    ? fractionalBlock(context, node.style, content)
    : content;

Widget styledDisclosureTrigger(
  BuildContext context,
  a.DisclosureTrigger w,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  bool disabled,
) {
  final DisclosureFace face = w.face!;
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final String? mark = face.mark(w.expanded);
  final String markFont = face.minimal
      ? theme.typefaces.controlOrSans
      : theme.font;
  final corners = face.roundTopOnly(w.expanded)
      ? BorderRadius.vertical(top: Radius.circular(face.radius))
      : BorderRadius.circular(face.radius);
  final iconColor = Color(
    w.chevronColor == null ? face.iconInk : w.chevronInk(theme.colors),
  );
  // Characters grow with the text, and their cells with them.
  final double zoom = face.ascii
      ? MediaQuery.textScalerOf(context).scale(16) / 16
      : 1;
  final Color held = Color(face.colors.success);
  Widget marker(Color ink) => ExcludeSemantics(
    child: face.boxed
        ? TreeBox(face.colors, open: w.expanded, fill: Color(face.well))
        : AnimatedRotation(
            duration: Duration(milliseconds: theme.reducedMotion ? 0 : 180),
            // The arrow of Studio changes at once, like all of its rows.
            turns: face.studio ? 0 : face.turns(w.expanded),
            child: Container(
              width: face.iconWidth * zoom,
              height: face.iconHeight * zoom,
              alignment: Alignment.center,
              child: DefaultTextStyle(
                style: TextStyle(
                  fontFamily: markFont,
                  fontFamilyFallback: faceFallback(markFont),
                  fontSize: face.iconSize,
                  height: 1,
                  fontWeight: FontWeight.normal,
                  color: ink,
                ),
                child: face.studio
                    // The enlarged arrow stays in the middle of its column.
                    ? OverflowBox(
                        maxWidth: double.infinity,
                        maxHeight: double.infinity,
                        child: render(
                          w.expanded
                              ? a.ArcaneIcon.chevronDown(size: a.IconSize.sm)
                              : a.ArcaneIcon.chevronRight(size: a.IconSize.sm),
                        ),
                      )
                    : mark == null
                    ? render(a.ArcaneIcon.chevronDown(size: a.IconSize.sm))
                    : Text(
                        mark,
                        textScaler: face.ascii ? null : TextScaler.noScaling,
                      ),
              ),
            ),
          ),
  );
  // Rows of the other families meet inside a frame that would cut the ring.
  final bool around = face.book || face.shadcn || face.minimal;
  return MergeSemantics(
    child: Semantics(
      expanded: w.expanded,
      child: TextButton(
        onPressed: disabled ? null : w.onPressed,
        clipBehavior: face.ascii || face.comic || face.studio || around
            ? Clip.none
            : null,
        style:
            TextButton.styleFrom(
              splashFactory: NoSplash.splashFactory,
              overlayColor: Colors.transparent,
              padding: EdgeInsets.symmetric(
                horizontal: face.horizontal,
                vertical: face.vertical,
              ),
              minimumSize: Size(0, coarsePointer(context) ? 44 : 0),
              visualDensity: VisualDensity.standard,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: corners),
              foregroundColor: Color(face.colors.foreground),
              backgroundBuilder: (context, states, child) {
                final press = states.contains(WidgetState.pressed);
                final hover = states.contains(WidgetState.hovered);
                if (print != null) {
                  final Color fill =
                      comicTint(print, states)?.fill ?? Color(face.fill);
                  // The trigger fills its panel, so the ring goes inside unless
                  // the words start at the edge.
                  return CustomPaint(
                    foregroundPainter: states.ringed
                        ? focusMark(
                            theme,
                            fill: fill,
                            borderWidth: 2,
                            joined: face.horizontal > 0,
                          )
                        : null,
                    child: ColoredBox(
                      color: fill,
                      child: comicFade(states, child!),
                    ),
                  );
                }
                final Color fill = Color(
                  (face.ascii || face.neon || face.studio) && press
                      ? face.heldFill
                      : hover
                      ? face.hoverFill
                      : face.fill,
                );
                if (face.ascii) {
                  return CustomPaint(
                    foregroundPainter: states.ringed
                        ? focusMark(theme, fill: fill, outset: 3)
                        : null,
                    child: ColoredBox(color: fill, child: child),
                  );
                }
                if (face.classic) {
                  final Widget row = face.bevel
                      ? ClassicButton(
                          palette: face.colors,
                          fill: fill,
                          down: press,
                          enabled: !disabled,
                          child: child!,
                        )
                      : child!;
                  return CustomPaint(
                    foregroundPainter: states.ringed
                        ? focusMark(
                            theme,
                            fill: fill,
                            borderWidth: face.bevel ? 1 : -3,
                          )
                        : null,
                    child: row,
                  );
                }
                final double radius = corners.topLeft.x;
                final CustomPainter? ring = !states.ringed
                    ? null
                    : around
                    ? FocusRing.around(theme, radius: radius)
                    : FocusRing.inside(
                        theme,
                        Color(theme.colors.focusRing),
                        radius: radius,
                        open: corners.bottomLeft == Radius.zero,
                      );
                // A Shadcn heading without a frame fades instead of darkening.
                final flush = face.shadcn && face.horizontal == 0;
                return CustomPaint(
                  painter: face.book ? ring : null,
                  foregroundPainter: face.book
                      ? PressedBlock(held: press && !face.underline)
                      : ring,
                  child: DecoratedBox(
                    decoration: face.studio
                        ? FineBox(fill: fill, corners: corners)
                        : BoxDecoration(
                            color: face.shadcn && press && !flush
                                ? Color.alphaBlend(heldWash(theme), fill)
                                : fill,
                            borderRadius: corners,
                            border: press && (face.neon || face.arcane)
                                ? Border.all(
                                    color: Color(theme.colors.focusRing),
                                    width: face.neon ? 1 : 2,
                                  )
                                : null,
                          ),
                    child: Opacity(
                      opacity: flush && press ? .7 : 1,
                      child: child,
                    ),
                  ),
                );
              },
              foregroundBuilder: (context, states, child) {
                final press = states.contains(WidgetState.pressed);
                final hover = press || states.contains(WidgetState.hovered);
                final Color lit = press ? held : Color(face.colors.primary);
                final Color ink =
                    face.ascii && (press || hover && w.chevronColor == null)
                    ? lit
                    : iconColor;
                final a.Widget summary = w.summary;
                final Widget content =
                    hover &&
                        summary is a.Text &&
                        summary.style != null &&
                        (face.ascii || face.underline)
                    ? Text(
                        summary.displayed,
                        maxLines: summary.maxLines,
                        softWrap: summary.wrap,
                        style: TextStyle(
                          fontFamily: summary.style!.fontFamily ?? theme.font,
                          fontFamilyFallback: faceFallback(
                            summary.style!.fontFamily ?? theme.font,
                          ),
                          fontWeight:
                              FontWeight.values[(summary.style!.fontWeight ??
                                      a.FontWeight.normal)
                                  .index],
                          fontSize: summary.style!.fontSize,
                          height: summary.style!.height,
                          leadingDistribution: TextLeadingDistribution.even,
                          letterSpacing: summary.style!.letterSpacing,
                          color: face.ascii
                              ? lit
                              : Color(face.colors.foreground),
                          decoration: face.underline
                              ? TextDecoration.underline
                              : null,
                          decorationThickness: press && face.book ? 2 : null,
                        ),
                      )
                    : child!;
                return Row(
                  spacing: face.iconGap,
                  children: [
                    if (w.showChevron && face.leading) marker(ink),
                    Expanded(child: disclosureText(context, summary, content)),
                    if (w.showChevron && !face.leading) marker(ink),
                  ],
                );
              },
            ).copyWith(
              foregroundColor: print == null
                  ? null
                  : comicInk(print, Color(face.colors.foreground)),
            ),
        child: ActionContent(
          child: ExcludeFocus(child: IgnorePointer(child: render(w.summary))),
        ),
      ),
    ),
  );
}

/// Joins an open panel to the middle of the mark above it.
Widget disclosureBranch(BuildContext context, Widget child, Color ink) {
  final BorderSide line = BorderSide(color: ink, width: 1.5);
  final bool ltr = Directionality.of(context) == TextDirection.ltr;
  return Stack(
    fit: StackFit.passthrough,
    children: <Widget>[
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 38.5),
        child: child,
      ),
      PositionedDirectional(
        start: 14,
        top: 0,
        width: 16,
        height: 14,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: PixelBorder(
                left: ltr ? line : BorderSide.none,
                right: ltr ? BorderSide.none : line,
                bottom: line,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
