import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/label_face.dart';
import 'package:arcane_ui/meter_face.dart' show PixelArt;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox, isStudio;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

Widget _label(
  a.ArcaneTheme theme,
  LabelFace f,
  String value, {
  Widget? leading,
}) {
  final TextStyle style = TextStyle(
    fontFamily: f.font,
    fontFamilyFallback: faceFallback(f.font),
    leadingDistribution: faceLeading(f.font),
    fontSize: f.size,
    height: f.lineHeight,
    letterSpacing: f.tracking,
    fontWeight: FontWeight.values[f.weight ~/ 100 - 1],
    color: Color(f.ink),
  );
  final Widget label = Text(
    f.uppercase ? value.toUpperCase() : value,
    semanticsLabel: value,
    style: style,
  );
  final bool bracket = f.bracketed;
  Widget mark(String text) => ExcludeSemantics(
    child: Text(text, style: style.copyWith(color: Color(f.mark))),
  );
  final Widget face = Container(
    constraints: BoxConstraints(minWidth: f.minWidth, minHeight: f.minHeight),
    padding: EdgeInsets.symmetric(horizontal: f.x, vertical: f.y),
    decoration: f.stamp
        ? InkBox(
            fill: Color(f.fill),
            line: Color(f.border),
            weight: f.stroke,
            edge: ComicEdge.stamp,
          )
        : f.base > 1
        // A keycap has a deep lower edge.
        ? InkBox(
            fill: Color(f.fill),
            line: Color(f.border),
            weight: f.stroke,
            radius: f.radius,
            sides: EdgeInsets.all(f.stroke) + EdgeInsets.only(bottom: f.base),
          )
        : isStudio(theme)
        ? FineBox(
            fill: Color(f.fill),
            side: f.stroke == 0
                ? BorderSide.none
                : BorderSide(color: Color(f.border), width: f.stroke),
            radius: f.radius,
          )
        : BoxDecoration(
            color: Color(f.fill),
            borderRadius: f.radius == 0
                ? null
                : BorderRadius.circular(f.radius),
            border: f.stroke == 0
                ? null
                : crisp(
                    theme,
                    Border.all(color: Color(f.border), width: f.stroke),
                  ),
            boxShadow: [
              if (f.shadow > 0)
                BoxShadow(
                  color: Color(f.shadowInk),
                  offset: Offset(f.shadow, f.shadow),
                ),
            ],
          ),
    foregroundDecoration: f.base != 1
        ? null
        : BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: Color(f.border),
                width: f.stroke + f.base,
              ),
            ),
          ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: bracket ? 4.21436 : f.gap,
      children: [
        ?leading,
        if (bracket) mark('['),
        Flexible(child: WholePixels.when(a.isBitmapFace(f.font), child: label)),
        if (bracket) mark(']'),
      ],
    ),
  );
  return switch (f.bevel) {
    final Bevel bevel => CustomPaint(
      foregroundPainter: ClassicBevel(
        f.palette,
        ClassicEdge.values.byName(bevel.name),
      ),
      child: face,
    ),
    null => face,
  };
}

Widget themedBadge(
  a.ArcaneStatusBadge badge,
  LabelFace f,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
) {
  Widget? leading;
  if (badge.icon case final a.Widget icon) {
    leading = DefaultTextStyle.merge(
      style: TextStyle(color: Color(f.ink)),
      // Shadcn and Studio set the size of the icon, whatever the caller picked.
      child:
          icon is a.ArcaneGlyph &&
              (theme.controls.buttonStyle == a.ButtonStyleId.shadcn ||
                  isStudio(theme))
          ? LucideMark(icon, size: f.glyph!)
          : fitGlyph(icon, f.glyph, render),
    );
  } else if (badge.hasDot) {
    leading = f.symbol != null
        ? ExcludeSemantics(
            child: Text(
              f.symbol!,
              style: TextStyle(
                fontFamily: f.font,
                fontFamilyFallback: faceFallback(f.font),
                fontSize: f.size,
                height: f.lineHeight,
                color: Color(f.mark),
              ),
            ),
          )
        : f.shape == LabelMark.pixels
        ? PixelMark(
            PixelArt.dot,
            ink: Color(f.mark),
            cell: f.diameter / PixelArt.dot.columns,
          )
        : Transform.rotate(
            angle: f.shape == LabelMark.diamond ? math.pi / 4 : 0,
            child: Container(
              width: f.diameter,
              height: f.diameter,
              decoration: BoxDecoration(
                color: Color(f.mark),
                shape: f.shape == LabelMark.dot
                    ? BoxShape.circle
                    : BoxShape.rectangle,
                border: f.dotStroke == 0
                    ? null
                    : Border.all(color: Color(f.border), width: f.dotStroke),
              ),
            ),
          );
  }
  return Align(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: 1,
    heightFactor: 1,
    child: _label(theme, f, badge.label, leading: leading),
  );
}

Widget themedShortcut(a.ArcaneKbd shortcut, LabelFace f, a.ArcaneTheme theme) =>
    Semantics(
      label: shortcut.label,
      excludeSemantics: true,
      child: Wrap(
        spacing: f.gap,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (i, key) in shortcut.parts.indexed) ...[
            if (i > 0 && shortcut.separator.isNotEmpty)
              Text(
                shortcut.separator,
                style: TextStyle(
                  fontSize: f.separatorSize,
                  height: f.separatorHeight,
                  fontWeight: FontWeight.w400,
                  color: Color(f.palette.mutedForeground),
                ),
              ),
            _label(theme, f, key),
          ],
        ],
      ),
    );
