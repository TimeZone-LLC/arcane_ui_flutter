import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/rendering.dart';

/// The mark of an item, or none for every other box. A display of its own
/// makes an item a plain box.
a.BoxMarker markerOf(RenderStyledBox box) =>
    box.tag == a.BoxTag.li && box.look.style.display == null
    ? box.look.text.marker
    : a.BoxMarker.none;

/// The baseline in a line of the text of [look], from its upper edge.
double lineBase(TextLook look) {
  final FaceMeasures face = look.face.measures;
  return ((look.lineHeight - face.height) / 2).floorToDouble() + face.ascent;
}

/// The number of every item among [children]. An item without one of its own
/// counts on from the one before.
void numberItems(List<RenderBox> children) {
  int count = 0;
  for (final RenderBox child in children) {
    if (child is! RenderStyledBox ||
        child.tag != a.BoxTag.li ||
        child.look.flow == Flow.none) {
      continue;
    }
    count = child.setup.number ?? count + 1;
    child.itemNumber = count;
  }
}

/// Draws the mark in the margin before [item], whose corner lies at [at].
void paintMarker(Canvas canvas, RenderStyledBox box, Fragment item, Offset at) {
  final double? base = item.markBase;
  if (base == null || !box.look.text.visible) return;
  final TextLook text = box.look.text;
  final Color ink = switch (text.markerColor) {
    null => text.color,
    final a.Color own => inkOf(own, text.color),
  };
  final Offset seat = at + Offset(item.contentLeft, base);
  final a.BoxMarker marker = markerOf(box);
  if (marker == a.BoxMarker.number) {
    _paintNumber(canvas, box.itemNumber, text.face, ink, seat);
    return;
  }
  final int ascent = text.face.measures.ascent.round();
  final int gap = ascent * 2 ~/ 3;
  final double side = ((gap + 1) ~/ 2).toDouble();
  final double drop = (3 * (ascent - gap) ~/ 2).toDouble();
  final Offset corner = seat - Offset(gap + 7, ascent - drop);
  final Rect mark =
      Offset(corner.dx.roundToDouble(), corner.dy.roundToDouble()) &
      Size.square(side);
  final Paint paint = Paint()..color = ink;
  switch (marker) {
    case a.BoxMarker.disc:
      canvas.drawOval(mark, paint);
    case a.BoxMarker.square:
      canvas.drawRect(mark, paint);
    case a.BoxMarker.circle:
      canvas.drawOval(
        mark,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    case a.BoxMarker.none || a.BoxMarker.number:
  }
}

void _paintNumber(
  Canvas canvas,
  int number,
  TypeFace face,
  Color ink,
  Offset seat,
) {
  final TextPainter painter = TextPainter(
    text: TextSpan(
      text: '$number. ',
      style: face.painting(
        ink,
        features: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter
    ..paint(
      canvas,
      seat -
          Offset(
            painter.width + face.tracking / 2,
            painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
          ),
    )
    ..dispose();
}
