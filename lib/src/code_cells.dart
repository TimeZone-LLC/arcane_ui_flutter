import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:flutter/material.dart';

/// Win95 sinks a cell for each digit under the one editor of a code. Digits of
/// the mono face are equally wide, so the tracking alone sets their pitch.
class CodeCells extends StatefulWidget {
  const CodeCells({
    required this.skin,
    required this.length,
    required this.controller,
    required this.enabled,
    required this.readOnly,
    required this.invalid,
    required this.editor,
    super.key,
  });

  final FieldSkin skin;
  final int length;
  final TextEditingController controller;
  final bool enabled, readOnly, invalid;
  final Widget Function(TextStyle style, EdgeInsets padding) editor;

  @override
  State<CodeCells> createState() => _CodeCellsState();
}

class _CodeCellsState extends State<CodeCells> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final FieldSkin skin = widget.skin;
    final a.FieldFace face = skin.face!;
    final double gap = face.digitGap;
    final TextStyle digits = skin
        .value(enabled: widget.enabled)
        .copyWith(
          fontFamily: face.fonts.mono,
          fontFamilyFallback: faceFallback(face.fonts.mono),
          fontWeight: FontWeight.values[face.digitWeight ~/ 100 - 1],
        );
    final TextPainter digit = TextPainter(
      text: TextSpan(text: '0', style: digits),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final Size mark = digit.size;
    digit.dispose();
    final double least = skin.touch ? 44 : 0;
    final double height = math.max(
      math.max(least, face.digitHeight),
      mark.height + 8,
    );
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (bool value) => setState(() => _focused = value),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints bounds) {
          final double room =
              (bounds.maxWidth - gap * (widget.length - 1)) / widget.length;
          final double wanted = math.max(
            math.max(least, face.digitWidth),
            mark.width + 8,
          );
          final double cell = room < wanted
              ? (room / 2).floorToDouble() * 2
              : wanted;
          final double pitch = cell + gap;
          final double all = pitch * widget.length;
          return Align(
            alignment: AlignmentDirectional.topStart,
            heightFactor: 1,
            child: CustomPaint(
              painter: _Cells(
                skin,
                widget.controller,
                count: widget.length,
                cell: cell,
                fill: Color(
                  widget.enabled && !widget.readOnly
                      ? face.fill
                      : face.palette.card,
                ),
                focused: _focused && widget.enabled,
                invalid: widget.invalid,
              ),
              child: SizedBox(
                width: all - gap,
                height: height,
                // Half the tracking stands before a digit. Room for the caret
                // after the last one keeps the others in their cells.
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      left: -gap / 2,
                      top: 0,
                      width: all + mark.width * 2,
                      height: height,
                      child: widget.editor(
                        digits.copyWith(letterSpacing: pitch - mark.width),
                        EdgeInsets.symmetric(
                          vertical: (height - mark.height) / 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Cells extends CustomPainter {
  _Cells(
    this.skin,
    this.controller, {
    required this.count,
    required this.cell,
    required this.fill,
    required this.focused,
    required this.invalid,
  }) : super(repaint: controller);
  final FieldSkin skin;
  final TextEditingController controller;
  final int count;
  final double cell;
  final Color fill;
  final bool focused, invalid;

  @override
  void paint(Canvas canvas, Size size) {
    final a.ThemePalette palette = skin.face!.palette;
    final int at = controller.selection.start.clamp(0, count - 1);
    for (int i = 0; i < count; i++) {
      final Rect box = Rect.fromLTWH(
        i * (cell + skin.face!.digitGap),
        0,
        cell,
        size.height,
      );
      canvas.drawRect(box, pixelPaint(fill.toARGB32()));
      if (invalid) {
        canvas.drawRect(
          box.deflate(1),
          pixelPaint(skin.alert.toARGB32())
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      } else {
        paintClassicEdge(canvas, box, palette, ClassicEdge.well);
      }
      if (focused && i == at) {
        canvas
          ..save()
          ..translate(box.left, 0);
        DottedFocus(skin.ink, inset: 3).paint(canvas, box.size);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Cells old) =>
      old.skin.theme != skin.theme ||
      old.controller != controller ||
      old.count != count ||
      old.cell != cell ||
      old.fill != fill ||
      old.focused != focused ||
      old.invalid != invalid;
}
