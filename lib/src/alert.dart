import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/shadcn.dart' show shadcnShadow;
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/selectable_text.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

Widget _mark(AlertFace f, Widget Function(a.Widget) render) {
  final symbol = f.symbol;
  Widget mark = symbol == null
      ? DefaultTextStyle.merge(
          style: TextStyle(color: Color(f.markInk)),
          child: render(f.glyph),
        )
      : Text(
          symbol,
          textScaler: f.ascii ? null : TextScaler.noScaling,
          style: TextStyle(
            fontFamily: f.titleFont,
            fontFamilyFallback: faceFallback(f.titleFont),
            fontSize: f.comic ? 18 : 16,
            color: Color(f.markInk),
            height: f.markLineHeight,
            fontWeight: f.comic ? FontWeight.w900 : FontWeight.w700,
          ),
        );
  if (f.comic) {
    mark = CustomPaint(
      painter: InkMark.burst(fill: Color(f.markFill), line: Color(f.border)),
      child: SizedBox.square(
        dimension: f.markSize,
        child: Center(child: mark),
      ),
    );
  } else if (!f.ascii && !f.studio) {
    mark = Container(
      width: f.markSize,
      height: f.markSize,
      alignment: Alignment.center,
      decoration: !f.brutal
          ? null
          : BoxDecoration(
              color: Color(f.markFill),
              border: Border.all(width: 3, color: Color(f.keyInk(f.markFill))),
            ),
      child: mark,
    );
  }
  return ExcludeSemantics(
    child: Padding(
      padding: EdgeInsets.only(top: f.markTop),
      child: mark,
    ),
  );
}

Border? _edge(AlertFace f) {
  if (f.raised || f.stroke == 0) return null;
  final BorderSide side = BorderSide(color: Color(f.border), width: f.stroke);
  return f.ruled
      ? PixelBorder(top: side, bottom: side)
      : f.minimal
      ? PixelBorder.all(side)
      : Border.fromBorderSide(side);
}

// Preserve the sheet's fractional line height when alert copy wraps.
Widget _alertText(String value, TextStyle style) => Builder(
  builder: (context) => fractionalBlock(
    context,
    a.TextStyle(fontSize: style.fontSize, height: style.height),
    WholePixels.words(
      Text(
        value,
        style: style.copyWith(
          leadingDistribution: TextLeadingDistribution.even,
        ),
      ),
    ),
  ),
);

Widget themedAlert(
  a.AlertBody body,
  AlertFace f,
  Widget Function(a.Widget) render,
) {
  final alert = body.alert;
  final messageStyle = TextStyle(
    color: Color(f.bodyInk),
    fontFamily: f.font,
    fontFamilyFallback: faceFallback(f.font),
    fontSize: f.bodySize,
    height: f.bodyHeight,
    fontWeight: FontWeight.values[f.bodyWeight ~/ 100 - 1],
    letterSpacing: 0,
  );
  // The mark has a column of its own beside the text.
  final bool noted = f.margin > 0 && alert.mark != null;
  final Widget announcement = Semantics(
    liveRegion: true,
    container: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: f.gap,
      children: [
        if (alert.mark != null && !noted) _mark(f, render),
        Expanded(
          child: DefaultTextStyle.merge(
            style: messageStyle,
            child: ConstrainedBox(
              // One line sits beside the middle of the burst.
              constraints: BoxConstraints(
                minHeight: f.comic && alert.mark != null ? f.markSize : 0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: f.titleGap,
                children: [
                  if (alert.title != null)
                    _alertText(
                      alert.title!,
                      TextStyle(
                        color: Color(f.titleInk),
                        fontFamily: f.titleFont,
                        fontFamilyFallback: faceFallback(f.titleFont),
                        fontSize: f.titleSize,
                        height: f.titleHeight,
                        letterSpacing: f.tracking,
                        fontWeight: FontWeight.values[f.titleWeight ~/ 100 - 1],
                      ),
                    ),
                  if (alert.message != null)
                    _alertText(alert.message!, messageStyle),
                  if (alert.child != null) render(alert.child!),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
  final Widget content = f.raisedLine
      ? LayoutBuilder(
          builder: (BuildContext context, BoxConstraints bounds) {
            final List<a.Widget> actions = body.inlineActions;
            final Widget? action = alert.action == null
                ? null
                : render(actions.removeAt(0));
            // On a phone the action needs the room of the message.
            final bool under =
                action != null &&
                bounds.maxWidth < MediaQuery.textScalerOf(context).scale(300);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Row(
                  spacing: 10,
                  children: [
                    Expanded(child: announcement),
                    if (action != null && !under)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: bounds.maxWidth * .42,
                        ),
                        child: action,
                      ),
                    ...actions.map(render),
                  ],
                ),
                if (under) action,
              ],
            );
          },
        )
      : Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            announcement,
            if (body.actions.isNotEmpty)
              Builder(
                builder: (BuildContext context) => Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: f.studio && alert.mark != null
                        ? MediaQuery.textScalerOf(context).scale(f.markSize) +
                              f.gap
                        : f.actionInset,
                  ),
                  child: render(
                    a.Wrap(spacing: 8, runSpacing: 8, children: body.actions),
                  ),
                ),
              ),
          ],
        );
  Widget panel = Padding(
    padding: EdgeInsets.symmetric(horizontal: f.x, vertical: f.y),
    child: content,
  );
  if (noted) {
    panel = Stack(
      children: [
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: f.margin,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(f.marginFill),
              border: BorderDirectional(
                end: BorderSide(color: Color(f.marginRule), width: f.stroke),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: (f.margin - f.markSize) / 2,
          top: f.y,
          child: _mark(f, render),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            f.margin + f.gap,
            f.y,
            f.x,
            f.y,
          ),
          child: content,
        ),
      ],
    );
  }
  if (f.raised) {
    panel = CustomPaint(
      foregroundPainter: ClassicBevel(f.palette, ClassicEdge.raised),
      child: panel,
    );
  }
  return Container(
    decoration: f.comic
        ? InkBox(
            fill: Color(f.fill),
            line: Color(f.border),
            weight: f.stroke,
            edge: ComicEdge.panel,
            radius: 0,
          )
        : f.studio
        ? FineBox(
            fill: Color(f.fill),
            // A toast lies over the page, as a menu does.
            side: BorderSide(
              color: Color(f.raisedLine ? f.palette.input : f.border),
              width: f.stroke,
            ),
            radius: f.radius,
          )
        : BoxDecoration(
            color: Color(f.fill),
            border: _edge(f),
            borderRadius: f.radius == 0
                ? null
                : BorderRadius.circular(f.radius),
            boxShadow: [
              if (f.raisedLine && f.shadcn) ...shadcnShadow(f.dark),
              if (f.shadow > 0)
                BoxShadow(
                  color: Color(f.outlineInk),
                  offset: Offset(f.shadow, f.shadow),
                ),
            ],
          ),
    child: f.ascii
        ? CellFramed(
            frame: CellFrame(
              ink: Color(f.border),
              corner: alert.variant == a.AlertStyle.subtle
                  ? CellCorner.round
                  : CellCorner.square,
              rule: f.accent ? CellRule.twin : CellRule.single,
            ),
            child: panel,
          )
        : panel,
  );
}
