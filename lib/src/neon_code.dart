import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:flutter/material.dart';

/// Windows for the digits of a code, behind the one editor that takes them.
class NeonCode {
  const NeonCode(this.face, this.length, this.input);
  final a.FieldFace face;
  final int length;
  final TextEditingController input;

  double get _step => face.size.pick(-4, 0, 8);
  double get _gaps => face.digitGap * (length - 1);
  double get width => (face.digitWidth + _step) * length + _gaps;
  double get height => face.digitHeight + _step;
  int get next => math.min(input.text.length, length - 1);

  double cell(double width) => (width - _gaps) / length;

  /// Tracks the digits so that each one stands in the middle of its window.
  Widget editor(
    Widget Function(TextStyle style, InputDecoration decoration) build,
  ) => Directionality(
    textDirection: TextDirection.ltr,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final TextStyle style = TextStyle(
          fontFamily: face.digitFont,
          fontFamilyFallback: faceFallback(face.digitFont),
          fontSize: face.digitSize,
          fontWeight: FontWeight.values[face.digitWeight ~/ 100 - 1],
          color: Color(face.ink),
          height: 1.25,
        );
        final TextPainter digit = TextPainter(
          text: TextSpan(text: '0', style: style),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final double advance = digit.width;
        final double above = math.max(0, (box.maxHeight - digit.height) / 2);
        digit.dispose();
        final double window = cell(box.maxWidth);
        // Half of the tracking stands in front of a digit, so the row starts
        // half a gap early. The caret after the last digit has room, so it
        // never scrolls the row.
        return ClipRect(
          child: Transform.translate(
            offset: Offset(-face.digitGap / 2, 0),
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              maxWidth: box.maxWidth + advance * 6,
              minWidth: box.maxWidth + advance * 6,
              child: TextSelectionTheme(
                data: TextSelectionTheme.of(context)
                    .copyWith(selectionColor: Colors.transparent),
                child: build(
                  style.copyWith(
                    letterSpacing: window + face.digitGap - advance,
                  ),
                  bareInput.copyWith(
                    contentPadding: EdgeInsets.symmetric(vertical: above),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class CodeWindows extends CustomPainter {
  CodeWindows(
    this.cells, {
    required this.fill,
    required this.picked,
    required this.edge,
    required this.invalid,
    required this.focused,
  }) : super(repaint: cells.input);
  final NeonCode cells;
  final Color fill, picked, edge;
  final bool invalid, focused;

  @override
  void paint(Canvas canvas, Size size) {
    final a.FieldFace face = cells.face;
    final double width = cells.cell(size.width);
    final BorderRadius corners = BorderRadius.circular(face.radius);
    for (int i = 0; i < cells.length; i++) {
      final double x = i * (width + face.digitGap);
      final RRect shape = corners.toRRect(
        Rect.fromLTWH(x, 0, width, size.height),
      );
      final TextSelection pick = cells.input.selection;
      canvas.drawRRect(shape, Paint()..color = fill);
      if (focused && i >= pick.start && i < pick.end) {
        canvas.drawRRect(shape, Paint()..color = picked);
      }
      final bool lit = focused && i == cells.next;
      canvas.drawDRRect(
        shape,
        shape.deflate(invalid ? 2 : face.borderWidth),
        Paint()
          ..color = focused && !lit && !invalid ? Color(face.border) : edge,
      );
      if (lit) {
        canvas.save();
        canvas.translate(x, 0);
        NeonRing(
          edge,
          radius: face.radius,
          gap: 0,
        ).paint(canvas, Size(width, size.height));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(CodeWindows old) =>
      cells.input != old.cells.input ||
      cells.length != old.cells.length ||
      cells.face.palette != old.cells.face.palette ||
      fill != old.fill ||
      picked != old.picked ||
      edge != old.edge ||
      invalid != old.invalid ||
      focused != old.focused;
}
