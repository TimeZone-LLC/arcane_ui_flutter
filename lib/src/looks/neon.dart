import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

class NeonLook extends NativeLook {
  const NeonLook(super.theme);

  static const BorderRadius _corners = BorderRadius.all(Radius.circular(4));

  Color get _muted => Color(p.mutedForeground);

  /// Small engraved labels over groups, columns and values.
  TextStyle get _caption =>
      type(fonts.mono, 11, line: 16.5, weight: 700, tracking: .55);

  /// The accent behind a row under the pointer.
  Color _wash(int panel, [double amount = .12]) => mix(p.ring, panel, amount);

  @override
  Paper paper(PaperKind kind) => Paper(
    fill: Color(p.popover),
    ink: Color(p.popoverForeground),
    shape: PaperShape(
      side: BorderSide(color: Color(p.controlLine)),
      corners: switch (kind) {
        PaperKind.sheet => BorderRadius.zero,
        PaperKind.tooltip => const BorderRadius.all(Radius.circular(3)),
        _ => _corners,
      },
      shadows: <BoxShadow>[
        // A panel over a dimmed page needs no shadow.
        if (kind != PaperKind.tooltip &&
            kind != PaperKind.dialog &&
            kind != PaperKind.sheet)
          BoxShadow(
            color: dark ? const Color(0x99000000) : const Color(0x2e07130f),
            offset: const Offset(0, 14),
            blurRadius: 32,
          ),
      ],
    ),
    padding: switch (kind) {
      PaperKind.tooltip => const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      PaperKind.dialog || PaperKind.sheet => EdgeInsets.zero,
      PaperKind.popover => const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      PaperKind.toast => const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      _ => const EdgeInsets.all(4),
    },
  );

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => MenuLook(
    text: type(fonts.controlOrSans, 14, line: 20, weight: 500),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    height: 34,
    markInset: 32,
    markSize: 14,
    mark: Color(p.glow),
    hover: _wash(p.popover),
    hoverInk: Color(p.glow),
    corners: const BorderRadius.all(Radius.circular(2)),
    danger: legible(p.destructive, p.foreground, <int>[p.popover]),
    dangerFill: mix(p.destructive, p.popover, dark ? .18 : .1),
  );

  @override
  Widget menuHeading(String label, MenuLook rows, Color ink) => Padding(
    padding: rows.padding,
    child: Text(
      label.toUpperCase(),
      semanticsLabel: label,
      style: _caption.copyWith(color: _muted),
    ),
  );

  @override
  Widget shortcut(String keys, TextStyle style, {bool cap = false}) {
    final Widget text = Text(
      keys,
      style: type(
        fonts.mono,
        12,
        line: 20,
        color: cap ? Color(p.foreground) : style.color,
      ),
    );
    if (!cap) return text;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color(p.secondary),
        borderRadius: const BorderRadius.all(Radius.circular(2)),
        border: Border.all(color: Color(p.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
        child: text,
      ),
    );
  }

  @override
  Widget get menuRule => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: CustomPaint(
      size: const Size(double.infinity, 1),
      painter: _Rule(Color(p.border)),
    ),
  );

  @override
  Widget menuMark(bool radio, double size, Color ink) => !radio
      ? super.menuMark(radio, size, ink)
      : SizedBox.square(
          dimension: size,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 6),
            ),
          ),
        );

  @override
  Color get barrier => Color(p.isDark ? 0xb8020605 : 0x80081c14);

  @override
  TableLook get table {
    final BorderSide line = BorderSide(color: Color(p.border));
    return TableLook(
      paper: Paper(
        fill: Color(p.card),
        ink: Color(p.foreground),
        shape: PaperShape(side: line, corners: _corners),
      ),
      head: Color(p.secondary),
      headInk: _muted,
      sortInk: Color(p.glow),
      ring: Color(p.glow),
      headLine: line,
      line: line,
      hover: _wash(p.card, .07),
      stripe: mix(p.secondary, p.card, .55),
      picked: Color(p.latched(p.card)),
      pickedInk: Color(p.foreground),
      caption: _caption,
    );
  }

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: mix(p.ring, p.bed, .75),
    active: Color(p.ring),
    track: Color(p.bed),
    thickness: 4,
    margin: 4,
    radius: const Radius.circular(2),
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.ring),
    selection: Color(p.ring).withValues(alpha: .35),
    handle: Color(p.ring),
    roundHandle: true,
  );

  @override
  ({double least, double most}) get floatWidth => (least: 0, most: 360);

  @override
  PaletteLook get palette => PaletteLook(
    width: 672,
    focus: Color(p.glow),
    search: 69,
    icon: 20,
    gap: 12,
    gutter: 16,
    foot: 41,
    touchFoot: 53,
    noteInset: 14,
    noteLine: 19.2,
  );

  /// A panel along the top or bottom rounds the corners that face the page.
  @override
  Paper panelPaper(a.PanelPlacement placement, TextDirection direction) {
    final Paper sheet = super.panelPaper(placement, direction);
    final BorderRadius? corners = switch (placement) {
      a.PanelPlacement.top => BorderRadius.vertical(bottom: _corners.topLeft),
      a.PanelPlacement.bottom => BorderRadius.vertical(top: _corners.topLeft),
      _ => null,
    };
    return corners == null ? sheet : sheet.withCorners(corners);
  }

  @override
  Widget panelHeader(Widget? title, Widget? close) => Row(
    spacing: 16,
    children: <Widget>[
      Expanded(
        child: title == null
            ? const SizedBox.shrink()
            : DefaultTextStyle.merge(style: panel.title, child: title),
      ),
      ?close,
    ],
  );

  @override
  Widget promptSign(Widget icon, {required bool danger}) =>
      DefaultTextStyle.merge(
        style: TextStyle(color: Color(danger ? p.destructive : p.glow)),
        child: icon,
      );

  /// The sign stands on the first line of the message.
  @override
  Widget prompt(Widget? icon, Widget message) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: <Widget>[
      if (icon != null)
        Padding(padding: const EdgeInsets.only(top: 3), child: icon),
      Expanded(child: message),
    ],
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(fonts.headingOrSans, 20, line: 28, weight: 600),
    dockWidth: 640,
    handle: const Size(40, 3),
    handleInk: Color(p.ring),
  );

  @override
  TextStyle get tooltip =>
      type(fonts.sans, 13, line: 18, color: Color(p.foreground));
}

/// Hairline that crosses the inset of a menu to its outline.
class _Rule extends CustomPainter {
  const _Rule(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTRB(-4, 0, size.width + 4, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_Rule old) => color != old.color;
}
