import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

Widget styledPageButton(
  BuildContext context,
  a.PageButton button,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  FocusNode? node,
  VoidCallback? press,
) {
  final face = button.face!;
  final current = button.current;
  final edge = Color(face.edge(current));
  final icon = face.glyph(button.label!);
  final label = face.caption(button);
  final words = face.words(label);
  final radius = BorderRadius.circular(face.radius);
  // Fingers get 44 px around a face that keeps its size. Studio paints them.
  final least = coarsePointer(context) ? 44.0 : 0.0;
  final width = face.width(button.label!);
  final double line = face.borderWidth(current);
  final double rule = face.rule(current);
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final bool neon = isNeon(theme);
  final bool linked = button.variant == a.ButtonVariant.link;
  final bool worded =
      button.label!.length > 2 && int.tryParse(button.label!) == null;
  final apron = face.studio
      ? EdgeInsets.zero
      : EdgeInsets.symmetric(
          // Pages on a rule grow with it, so it runs on without a break. A
          // worded step is wide enough by itself.
          horizontal: face.minimal && rule > 0 || worded
              ? 0
              : math.max(0, least - width) / 2,
          vertical: math.max(0, least - face.height) / 2,
        );
  bool hover(Set<WidgetState> states) =>
      states.contains(WidgetState.pressed) ||
      states.contains(WidgetState.hovered);
  BoxDecoration page(Color fill, bool held) => BoxDecoration(
    color: fill,
    borderRadius: face.minimal && rule > 0 ? null : radius,
    border: face.minimal && rule > 0
        ? PixelBorder(
            bottom: BorderSide(
              color: Color(face.ruleInk(current)),
              width: rule,
            ),
          )
        : Border.all(
            color: neon && held ? Color(theme.colors.focusRing) : edge,
            width: line,
          ),
    boxShadow: <BoxShadow>[
      // Covers the seam between joined pages.
      if (face.gap == 0 && fill.a == 1)
        BoxShadow(color: fill, offset: const Offset(1, 0)),
    ],
  );

  Widget surface(Set<WidgetState> states, Color fill, Widget? child) {
    final bool held = states.contains(WidgetState.pressed);
    if (face.raised(current)) {
      return ClassicButton(
        palette: face.palette,
        fill: fill,
        down: current || held,
        dithered: current,
        enabled: current || press != null,
        child: child!,
      );
    }
    if (face.book) {
      child = CustomPaint(
        foregroundPainter: PressedBlock(held: held),
        child: rule == 0
            ? child
            : DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Color(face.ruleInk(current)),
                      width: rule,
                    ),
                  ),
                ),
                child: child,
              ),
      );
    }
    return DecoratedBox(
      decoration: face.studio
          ? FineBox(
              fill: fill,
              side: BorderSide(color: edge, width: line),
              radius: face.radius,
            )
          : face.comic
          ? InkBox(
              fill: fill,
              line: edge,
              weight: line > 0 && held ? line + 1 : line,
            )
          : page(fill, held),
      child: child,
    );
  }

  return anchored(
    theme,
    Opacity(
      opacity: press == null && !current && !face.classic ? .5 : 1,
      child: TextButton(
        // A background is clipped unless told otherwise.
        clipBehavior: FocusRing.outside(theme) || neon || face.studio
            ? Clip.none
            : null,
        focusNode: node,
        onPressed: press,
        style:
            TextButton.styleFrom(
              splashFactory: NoSplash.splashFactory,
              overlayColor: Colors.transparent,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.standard,
              minimumSize: Size(
                math.max(least, width),
                math.max(least, face.height),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: icon != null
                    ? 0
                    : face.classic
                    ? 8
                    : face.studio
                    ? face.controls.paddingX + line
                    : 12 + line,
              ),
              backgroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: radius),
              textStyle: TextStyle(
                fontFamily: face.font,
                fontFamilyFallback: faceFallback(face.font),
                decoration:
                    linked &&
                        !face.ascii &&
                        !face.classic &&
                        !face.shadcn &&
                        !face.studio
                    ? TextDecoration.underline
                    : null,
                decorationThickness: face.brutal ? 2 : null,
                fontSize: face.fontSize,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                fontWeight: FontWeight.values[face.weight(current) ~/ 100 - 1],
                letterSpacing: 0,
                height: face.classic
                    ? 16 / 14
                    : face.studio
                    ? face.denseLeading
                    : 1.4,
                leadingDistribution: face.ascii
                    ? TextLeadingDistribution.even
                    : faceLeading(face.font),
              ),
              backgroundBuilder: (context, states, child) {
                final bool held = states.contains(WidgetState.pressed);
                final Color fill = print != null && held
                    ? comicHeld(print)
                    : Color(
                        face.fill(current, hover: hover(states), held: held),
                      );
                final Widget box = surface(states, fill, child);
                final Widget result = neon
                    ? neonFocus(
                        face.palette,
                        box,
                        on: states.ringed,
                        radius: face.radius,
                      )
                    : !states.ringed
                    ? box
                    : CustomPaint(
                        foregroundPainter: face.studio
                            ? FocusRing.around(theme, radius: face.radius)
                            : focusMark(
                                theme,
                                fill: fill,
                                border: edge,
                                borderWidth: line,
                                radius: radius.topLeft.x,
                                width: 2,
                                joined: face.gap == 0,
                              ),
                        child: box,
                      );
                return Padding(
                  padding: apron,
                  child: face.shadow == 0
                      ? result
                      : SlabFace(
                          theme: theme,
                          ink: Color(face.outlineInk),
                          depth: face.shadow,
                          hover: states.contains(WidgetState.hovered),
                          held: held,
                          sunk: face.sunk(current),
                          child: result,
                        ),
                );
              },
            ).copyWith(
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) => press == null && !current && face.classic
                    ? disabledInk(face.palette)
                    : Color(
                        print != null && states.contains(WidgetState.pressed)
                            ? print.captionInk
                            : face.ink(
                                current,
                                hover: hover(states),
                                held: states.contains(WidgetState.pressed),
                              ),
                      ),
              ),
            ),
        child: Semantics(
          label: button.accessibleName,
          excludeSemantics: true,
          child: icon != null
              ? render(icon)
              : words.lead == null && words.tail == null
              ? WholePixels.when(
                  face.classic,
                  child: Text(labelAlongLine(context, label)),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: <Widget>[
                    if (words.lead case final a.ArcaneGlyph lead) render(lead),
                    Flexible(child: Text(words.text)),
                    if (words.tail case final a.ArcaneGlyph tail) render(tail),
                  ],
                ),
        ),
      ),
    ),
  );
}
