import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/pulse.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

Widget nativeSkeleton(
  BuildContext context,
  a.ArcaneSkeleton item,
  a.ArcaneTheme theme,
) {
  return ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, box) {
        final available = box.hasBoundedWidth
            ? box.maxWidth
            : MediaQuery.sizeOf(context).width;
        final width = math.min(
          available,
          item.fixedWidth ?? available * (item.widthFactor ?? 1),
        );
        final height = item.circle
            ? math.min(box.maxHeight, width)
            : item.extent;
        final style = theme.controls.buttonStyle;
        final ascii = style == a.ButtonStyleId.ascii;
        final classic = style == a.ButtonStyleId.win95;
        final color = Color(item.surface(theme));
        final brutal = style == a.ButtonStyleId.neubrutalism;
        final a.ComicPrint? print = a.ComicPrint.of(theme);
        final a.ThemePalette? palette = theme.colors.roles;
        final book = style == a.ButtonStyleId.knowledgeBase ? palette : null;
        final Widget shape = classic && palette != null
            ? CustomPaint(
                size: Size(item.circle ? height : width, height),
                painter: Dither(palette),
                foregroundPainter: ClassicBevel(palette, ClassicEdge.pane),
              )
            : Container(
                width: item.circle ? height : width,
                height: height,
                decoration: print != null
                    ? InkBox(
                        fill: color,
                        line: color,
                        edge: ComicEdge.none,
                        dots: ComicDots.even,
                        dot: Color(print.grain),
                        dotRadius: 1,
                        radius: item.radius(theme),
                      )
                    : style == a.ButtonStyleId.studio
                    ? FineBox(fill: color, radius: item.radius(theme))
                    : BoxDecoration(
                        color: ascii ? null : color,
                        border: brutal
                            ? Border.all(
                                width: 3,
                                color: Color(theme.borderColor),
                              )
                            : book == null
                            ? null
                            : item.circle
                            ? Border.all(color: Color(book.input))
                            : Border(
                                bottom: BorderSide(color: Color(book.input)),
                              ),
                        gradient: style == a.ButtonStyleId.minimalism
                            ? LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                tileMode: TileMode.repeated,
                                // The gaps keep a tint so that a circle stays round.
                                colors: [
                                  color,
                                  Color.lerp(
                                    Color(theme.colors.background),
                                    color,
                                    .45,
                                  )!,
                                ],
                                stops: const [.75, .75],
                                transform: const _StripePeriod(),
                              )
                            : null,
                        borderRadius: BorderRadius.circular(item.radius(theme)),
                      ),
                child: ascii
                    ? ClipRect(
                        child: Text(
                          '░░▒▒▓▓▒▒' * 9,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1,
                            fontFamily: 'ArcaneMono',
                            fontFamilyFallback: faceFallback('ArcaneMono'),
                            color: color,
                          ),
                        ),
                      )
                    : null,
              );
        final pulse = item.pulse(theme);
        final moving =
            pulse != null && !MediaQuery.disableAnimationsOf(context);
        return Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: moving
              ? motionPulse(
                  context,
                  theme,
                  true,
                  shape,
                  start: pulse.start,
                  end: pulse.end,
                  duration: Duration(milliseconds: pulse.milliseconds),
                  steps: pulse.steps,
                  curve: style == a.ButtonStyleId.shadcn
                      ? const Cubic(.4, 0, .6, 1)
                      : Curves.easeInOut,
                )
              : brutal
              ? Opacity(opacity: item.restingOpacity(theme), child: shape)
              : shape,
        );
      },
    ),
  );
}

class _StripePeriod extends GradientTransform {
  const _StripePeriod();
  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.diagonal3Values(8 / math.max(1, bounds.width), 1, 1);
}

Widget nativeSeparator(
  a.ArcaneSeparator item,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
) {
  final vertical = item.vertical;
  final style = item.labelStyle(theme);
  final id = theme.controls.buttonStyle;
  final terminal = id == a.ButtonStyleId.ascii;
  final classic = id == a.ButtonStyleId.win95;
  final palette = theme.colors.roles;
  final label = item.caption;
  final icon = item.icon;
  final captioned = !vertical && label != null && label.isNotEmpty;
  final color = Color(item.ruleColor(theme));
  final thickness = item.ruleWidth(theme);
  final margin = item.margin ?? 0;
  if (item is a.CardRule && terminal) {
    return ExcludeSemantics(
      child: SizedBox(
        width: double.infinity,
        height: thickness,
        child: CustomPaint(painter: _CardLine(color)),
      ),
    );
  }
  Widget line() {
    final bevel =
        classic && palette != null && item.color == null && !item.dashed;
    final paint = item.dashed
        ? CustomPaint(painter: _Dashes(vertical, color))
        : bevel
        ? CustomPaint(painter: _Groove(a.ClassicEdges.of(palette), vertical))
        : DecoratedBox(decoration: crispFill(theme, color));
    if (vertical) {
      return LayoutBuilder(
        builder: (_, box) => SizedBox(
          width: bevel ? 2 : thickness,
          height: item.height ?? (box.hasBoundedHeight ? box.maxHeight : 20),
          child: paint,
        ),
      );
    }
    return SizedBox(
      height: bevel ? 2 : thickness,
      width: double.infinity,
      child: paint,
    );
  }

  Widget content() {
    if (vertical || (!captioned && icon == null)) {
      final lozenge = item.ornament(theme);
      if (lozenge == 0) return line();
      return Row(
        spacing: 4 + lozenge / 2,
        children: [
          Expanded(child: line()),
          SizedBox.square(
            // The rule keeps its own height. The lozenge stands over it.
            dimension: thickness,
            child: OverflowBox(
              maxWidth: lozenge,
              maxHeight: lozenge,
              child: Transform.rotate(
                angle: math.pi / 4,
                child: ColoredBox(
                  color: color,
                  child: SizedBox.square(dimension: lozenge),
                ),
              ),
            ),
          ),
          Expanded(child: line()),
        ],
      );
    }
    return LayoutBuilder(
      builder: (_, bounds) => Row(
        spacing: item.labelGap(theme),
        children: [
          Expanded(child: line()),
          if (icon != null)
            DefaultTextStyle.merge(
              style: TextStyle(color: Color(theme.colors.muted)),
              child: render(icon),
            ),
          if (captioned)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: bounds.maxWidth * .6),
              child: WholePixels.when(
                classic,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(style?.color?.value ?? theme.colors.muted),
                    fontSize: style?.fontSize,
                    fontFamily: style?.fontFamily,
                    fontFamilyFallback: faceFallback(style?.fontFamily),
                    height: style?.height,
                    letterSpacing: style?.letterSpacing,
                    fontFeatures: style?.smallCaps ?? false
                        ? const [FontFeature.enable('smcp')]
                        : null,
                    fontWeight: style?.fontWeight == null
                        ? FontWeight.normal
                        : FontWeight.values[style!.fontWeight!.index],
                  ),
                ),
              ),
            ),
          Expanded(child: line()),
        ],
      ),
    );
  }

  final body = Padding(
    padding: vertical
        ? EdgeInsets.symmetric(horizontal: margin)
        : EdgeInsets.symmetric(vertical: margin),
    child: content(),
  );
  final name = item.semantics;
  return name == null
      ? ExcludeSemantics(child: body)
      : Semantics(
          container: true,
          label: name,
          excludeSemantics: true,
          child: body,
        );
}

/// Runs past the padding of a card, up to the rules of its frame.
class _CardLine extends CustomPainter {
  const _CardLine(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    PixelGrid(canvas)
        .across(size.height / 2, -4.5, size.width + 4.5, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_CardLine old) => old.color != color;
}

/// A shaded line next to a lit one, cut into the face.
class _Groove extends CustomPainter {
  const _Groove(this.edges, this.vertical);
  final a.ClassicEdges edges;
  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (int i, int color) in <int>[
      edges.shade,
      edges.highlight,
    ].indexed) {
      canvas.drawRect(
        vertical
            ? Rect.fromLTWH(i.toDouble(), 0, 1, size.height)
            : Rect.fromLTWH(0, i.toDouble(), size.width, 1),
        pixelPaint(color),
      );
    }
  }

  @override
  bool shouldRepaint(_Groove old) =>
      edges != old.edges || vertical != old.vertical;
}

class _Dashes extends CustomPainter {
  final bool vertical;
  final Color color;
  const _Dashes(this.vertical, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final PixelGrid grid = PixelGrid(canvas);
    final Paint brush = Paint()..color = color;
    final double extent = vertical ? size.height : size.width;
    for (double start = 0; start < extent; start += 8) {
      final double end = math.min(start + 4, extent);
      canvas.drawRect(
        vertical
            ? grid.down(size.width / 2, start, end, size.width)
            : grid.across(size.height / 2, start, end, size.height),
        brush,
      );
    }
  }

  @override
  bool shouldRepaint(_Dashes oldDelegate) =>
      vertical != oldDelegate.vertical || color != oldDelegate.color;
}
