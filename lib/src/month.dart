import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';

/// Space between a popup with a month and the edges of a phone. [frame] is
/// the outline of the popup, [most] what other popups keep.
double monthMargin(double window, double frame, double most) =>
    ((window - CalendarPopup.phoneWidth - 2 * frame - 8) / 2).clamp(1, most);

/// Cells at the sides of a frame give way to the days of a narrow phone.
Paper monthPaper(NativeLook look, PaperKind kind, double width) {
  final Paper paper = look.paper(kind);
  return width - paper.shape.dimensions.horizontal < CalendarPopup.phoneWidth
      ? look.paper(PaperKind.sheet)
      : paper;
}

/// [part] with [inset] on both sides. A month takes the inset where a finger
/// needs it, and what stands beside it in the same list keeps it.
a.Widget insetMonth(a.Widget part, double inset) => switch (part) {
  CalendarPopup() => a.LayoutBuilder(
    builder: (_, a.BoxConstraints bounds) => _beside(
      part,
      bounds.touch
          ? ((bounds.maxWidth - CalendarPopup.phoneWidth) / 2)
                .clamp(0, inset)
                .toDouble()
          : inset,
    ),
  ),
  a.Collection() when CalendarPopup.within(part) => a.Collection(
    key: part.key,
    gap: part.gap,
    fillWidth: part.fillWidth,
    children: <a.Widget>[
      for (final a.Widget child in part.children) insetMonth(child, inset),
    ],
  ),
  _ => _beside(part, inset),
};

a.Widget _beside(a.Widget part, double inset) => a.Padding(
  padding: a.EdgeInsets.symmetric(horizontal: inset),
  child: part,
);
