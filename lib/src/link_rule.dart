import 'dart:math' as math;

import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Leaves the underline of a text to the [LinkRule] around it. The engine takes
/// a line without any opacity for one in the color of the text.
const Color ruledOff = Color(0x01000000);

/// Underlines its text in whole device pixels. The engine puts the line at a
/// fraction of the type size, which spreads it over two grey rows.
class LinkRule extends SingleChildRenderObjectWidget {
  const LinkRule({required super.child, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLinkRule();
}

class _RenderLinkRule extends RenderProxyBox {
  double _baseline = 0;

  @override
  void performLayout() {
    super.performLayout();
    _baseline = child!.getDistanceToBaseline(TextBaseline.alphabetic)!;
  }

  RenderParagraph? get _words {
    RenderObject? part = child;
    while (part != null && part is! RenderParagraph) {
      RenderObject? next;
      part.visitChildren((RenderObject child) => next = child);
      part = next;
    }
    return part as RenderParagraph?;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final RenderParagraph? words = _words;
    final TextStyle? style = words?.text.style;
    if (style?.decoration != TextDecoration.underline ||
        style?.decorationColor != ruledOff) {
      return;
    }
    final List<TextBox> lines = words!.getBoxesForSelection(
      TextSelection(
        baseOffset: 0,
        extentOffset: words.text.toPlainText().length,
      ),
    );
    if (lines.isEmpty) return;
    // Selectable text paints in a layer of its own, whose canvas starts at zero.
    final PixelGrid grid = PixelGrid.under(this);
    final Paint pen = Paint()..color = style!.color!;
    final double drop = _baseline - lines.first.bottom;
    final double below = words.textScaler.scale(style.fontSize!) * .11;
    final bool dashed = style.decorationStyle == TextDecorationStyle.dashed;
    for (final TextBox line in lines) {
      final double top = offset.dy + grid.y(line.bottom + drop + below);
      final double left = offset.dx + line.left;
      final double width = line.right - line.left;
      final (double dash, double step) = dashed ? (3, 5) : (width, width);
      for (double at = 0; at < width; at += step) {
        context.canvas.drawRect(
          Rect.fromLTWH(
            left + at,
            top,
            math.min(dash, width - at),
            grid.level(1),
          ),
          pen,
        );
      }
    }
  }
}
