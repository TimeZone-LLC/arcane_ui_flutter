import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

Widget styledSidebarButton(
  SidebarButton w,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  FocusNode? node,
  VoidCallback? press,
  double height,
) {
  final SidebarFace face = w.face;
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final BorderRadius radius = BorderRadius.circular(w.radius);
  final Color ink = Color(w.ink);
  final Color held = Color(face.colors.success);
  final Color accent = Color(face.colors.primary);
  Widget glyph(a.ArcaneGlyph icon) => switch (w.iconSize) {
    final double size => SizedBox.square(
      dimension: size,
      child: FittedBox(child: render(icon)),
    ),
    null => fitGlyph(icon, face.listGlyph, render),
  };
  final bool trailing = w.iconPosition == a.ButtonIconPosition.trailing;
  final Widget button = TextButton(
    // The lines of a tree run on into the next row, the ribbon hangs from
    // above its own, and a slab or a ring stands around its face.
    clipBehavior:
        w.joined || face.neon || face.studio || FocusRing.outside(theme)
        ? Clip.none
        : null,
    focusNode: node,
    onPressed: press,
    style: TextButton.styleFrom(
      splashFactory: NoSplash.splashFactory,
      overlayColor: Colors.transparent,
      minimumSize: Size(0, height),
      padding: EdgeInsetsDirectional.only(
        start: w.joined ? w.lead : w.pad + w.border + w.indent,
        top: w.padY,
        bottom: w.padY,
        end: w.endPad + w.border,
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      foregroundColor: ink,
      disabledForegroundColor: ink,
      textStyle: TextStyle(
        fontFamily: w.font,
        fontFamilyFallback: faceFallback(w.font),
        leadingDistribution: faceLeading(w.font),
        fontSize: w.fontSize,
        height: w.line,
        letterSpacing: 0,
        fontWeight: FontWeight.values[(w.weight / 100).round().clamp(1, 9) - 1],
      ),
      shape: RoundedRectangleBorder(borderRadius: radius),
      backgroundBuilder: (context, states, child) {
        final hover = states.contains(WidgetState.hovered);
        final press = states.contains(WidgetState.pressed);
        final bool ringed = states.ringed;
        final lit =
            hover ||
            face.shadcn && press ||
            states.contains(WidgetState.focused) && face.brutal && w.menu;
        final Color fill = Color(
          press && (face.neon || face.studio)
              ? w.heldFill
              : lit
              ? w.hoverFill
              : w.fill,
        );
        if (face.classic) {
          return CustomPaint(
            foregroundPainter: ringed
                ? focusMark(theme, fill: fill, borderWidth: -3)
                : null,
            child: ColoredBox(
              color: fill,
              child: CustomPaint(
                painter: w.hangs
                    ? TreeLimb(
                        Color(face.edges.branch(face.palette)),
                        last: w.branch == SidebarBranch.end,
                        rtl: Directionality.of(context) == TextDirection.rtl,
                      )
                    : null,
                child: child,
              ),
            ),
          );
        }
        if (print != null) {
          final ComicTint? tint = comicTint(print, states, chosen: w.selected);
          final Color fill = tint?.fill ?? Color(w.fill);
          final double weight = w.selected || press ? 2 : 0;
          return CustomPaint(
            foregroundPainter: ringed
                ? focusMark(theme, fill: fill, radius: w.radius)
                : null,
            child: DecoratedBox(
              decoration: InkBox(
                fill: fill,
                line: Color(print.line),
                weight: weight,
                sides: EdgeInsets.all(weight),
                dots: tint?.dots ?? w.selected
                    ? ComicDots.rising
                    : ComicDots.none,
                dot: Color(print.dot),
                radius: w.radius,
              ),
              child: child,
            ),
          );
        }
        if (face.shadcn) {
          return CustomPaint(
            foregroundPainter: ringed
                ? FocusRing.around(theme, radius: w.radius)
                : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: press ? Color.alphaBlend(heldWash(theme), fill) : fill,
                borderRadius: radius,
              ),
              child: child,
            ),
          );
        }
        if (face.studio) {
          return CustomPaint(
            foregroundPainter: ringed
                ? studioRing(theme, fill: fill, radius: w.radius, joined: true)
                : null,
            child: DecoratedBox(
              decoration: FineBox(fill: fill, radius: w.radius),
              child: child,
            ),
          );
        }
        final border = lit && face.bold && w.shadow == 0
            ? Color(w.hoverEdge)
            : Color(w.edge);
        final surface = DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: w.rule > 0 ? null : radius,
            border: press && !face.book || w.border != 0
                ? Border.all(
                    color: !press
                        ? border
                        : face.ascii
                        ? held
                        : face.neon || face.arcane
                        ? Color(theme.colors.focusRing)
                        : ink,
                    width: face.ascii
                        ? 1
                        : w.border == 0
                        ? 2
                        : w.border,
                  )
                : w.rule > 0
                ? PixelBorder(
                    bottom: BorderSide(color: Color(w.ruleInk), width: w.rule),
                  )
                : null,
          ),
          child: w.joined
              ? CustomPaint(
                  foregroundPainter: _TreeLines(
                    w,
                    Color(face.colors.border),
                    press ? held : accent,
                    marked: w.selected || hover || ringed,
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  ),
                  child: child,
                )
              : face.book
              ? Stack(
                  clipBehavior: Clip.none,
                  alignment: AlignmentDirectional.centerStart,
                  children: [
                    child!,
                    Positioned.fill(
                      child: CustomPaint(painter: PressedBlock(held: press)),
                    ),
                    if (w.selected)
                      PositionedDirectional(
                        start: 2,
                        top: -2,
                        child: RibbonMark(
                          width: 6,
                          height: hover ? 23 : 17,
                          ink: Color(face.colors.primary),
                        ),
                      ),
                  ],
                )
              : child,
        );
        if (face.neon) {
          return neonFocus(face.colors, surface, on: ringed, radius: w.radius);
        }
        final Widget result = CustomPaint(
          foregroundPainter: !ringed
              ? null
              : face.brutal
              ? FocusRing(Color(lit ? w.hoverInk : w.ink), 0, 4, width: 2)
              : FocusRing.inside(
                  theme,
                  Color(theme.colors.focusRing),
                  radius: w.radius,
                ),
          child: surface,
        );
        return w.shadow == 0
            ? result
            : SlabFace(
                theme: theme,
                ink: Color(face.outlineInk),
                depth: w.shadow,
                lift: 0,
                held: press,
                child: result,
              );
      },
      foregroundBuilder: (context, states, child) {
        final hover = states.contains(WidgetState.hovered);
        final press = states.contains(WidgetState.pressed);
        final Color lit = press ? held : accent;
        final Widget row = Row(
          mainAxisSize: w.fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: w.compact
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          spacing: w.gap,
          children: [
            if (w.tree)
              ExcludeSemantics(
                child: Text(
                  hover ? w.activePrefix : w.prefix,
                  style: TextStyle(
                    color: w.selected || w.mark != null || hover
                        ? lit
                        : Color(face.colors.border),
                  ),
                ),
              ),
            if (w.open case final bool open when face.classic)
              ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 1),
                  child: TreeBox(
                    face.palette,
                    open: open,
                    fill: Color(face.background),
                  ),
                ),
              ),
            if (!w.compact && !trailing && w.icon != null) glyph(w.icon!),
            if (w.detail case final String detail when !w.compact)
              // A long detail moves below its label instead of crushing it.
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: w.gap,
                  children: [
                    child!,
                    WholePixels.when(
                      face.classic,
                      child: Text(
                        detail,
                        style: w.disabled && face.classic
                            ? null
                            : TextStyle(
                                fontSize: w.detailSize,
                                color: Color(
                                  !press
                                      ? w.detailInk
                                      : print?.captionInk ??
                                            (face.neon
                                                ? w.heldInk
                                                : w.detailInk),
                                ),
                                fontFamily: w.detailFont,
                                fontFamilyFallback: faceFallback(w.detailFont),
                                fontWeight: FontWeight
                                    .values[w.detailWeight ~/ 100 - 1],
                              ),
                      ),
                    ),
                  ],
                ),
              )
            else if (!w.compact && trailing && w.icon != null) ...[
              Expanded(child: child!),
              glyph(w.icon!),
            ] else if (!w.compact)
              Flexible(child: child!)
            else
              child!,
          ],
        );
        if (face.classic) {
          return !w.disabled && !hover
              ? row
              : DefaultTextStyle.merge(
                  style: w.disabled
                      ? engraved(face.palette)
                      : const TextStyle(decoration: TextDecoration.underline),
                  child: row,
                );
        }
        final Color? over = print != null
            ? null
            : face.ascii
            ? (hover || press ? lit : null)
            : face.neon && press
            ? Color(w.heldInk)
            : hover || w.menu && states.contains(WidgetState.focused)
            ? Color(w.hoverInk)
            : null;
        if (over == null) return row;
        return IconTheme.merge(
          data: IconThemeData(color: over),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: over),
            child: row,
          ),
        );
      },
    ).copyWith(foregroundColor: print == null ? null : comicInk(print, ink)),
    child: w.compact
        ? Semantics(label: w.semanticLabel, child: glyph(w.icon!))
        : w.note == null
        ? WholePixels.when(
            face.classic,
            child: Text(w.label!, semanticsLabel: w.semanticLabel),
          )
        : Padding(
            padding: EdgeInsets.symmetric(vertical: w.noteRoom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  w.label!,
                  semanticsLabel: w.semanticLabel,
                  style: TextStyle(
                    fontWeight: FontWeight.values[w.noteWeight ~/ 100 - 1],
                  ),
                ),
                Text(
                  w.note!,
                  style: TextStyle(
                    fontSize: w.noteSize,
                    height: w.noteLine / w.noteSize,
                    color: Color(w.detailInk),
                  ),
                ),
              ],
            ),
          ),
  );
  final Widget action = w.disabled && !face.classic
      ? Opacity(opacity: .45, child: button)
      : button;
  return w.fullWidth
      ? action
      : Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: action,
        );
}

/// The lines of every level that passes a row. They overlap the gap below, so
/// rows join into one tree.
class _TreeLines extends CustomPainter {
  const _TreeLines(
    this.row,
    this.ink,
    this.accent, {
    required this.marked,
    required this.rtl,
  });
  final SidebarButton row;
  final Color ink, accent;
  final bool marked, rtl;

  static const double _gap = 6;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final PixelGrid grid = PixelGrid(canvas);
    final Paint paint = Paint()..color = ink;
    final double middle = size.height / 2;
    void stem(double x, double end) =>
        canvas.drawRect(grid.down(x + .75, 0, end, 1.5), paint);
    for (final (int level, bool on) in row.rails.indexed) {
      if (on) stem(12 + 16.0 * level, size.height + _gap);
    }
    stem(
      row.stem,
      row.branch == SidebarBranch.end ? middle : size.height + _gap,
    );
    canvas.drawRect(
      grid.across(middle, row.stem, row.stem + row.arm, 1.5),
      paint,
    );
    if (!marked) return;
    final double x = row.stem + 7.5;
    canvas.drawPath(
      Path()
        ..moveTo(x, middle - 3.5)
        ..lineTo(x + 6, middle)
        ..lineTo(x, middle + 3.5)
        ..close(),
      paint..color = accent,
    );
  }

  @override
  bool shouldRepaint(_TreeLines old) =>
      old.row != row ||
      old.ink != ink ||
      old.accent != accent ||
      old.marked != marked ||
      old.rtl != rtl;
}
