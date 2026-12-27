import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/notch.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

class NeubrutalismLook extends NativeLook {
  const NeubrutalismLook(super.theme);

  /// Outlines and slabs share one color: ink on paper, cream on black.
  Color get _line => Color(p.border);

  /// Ring of a bright fill, which stays black in both modes.
  Color _ring(int fill) => Color(p.slabLine(fill));

  PaperShape _slab(double width, double drop) => PaperShape(
    side: BorderSide(color: _line, width: width),
    shadows: <BoxShadow>[BoxShadow(color: _line, offset: Offset(drop, drop))],
    slab: true,
  );

  @override
  Paper paper(PaperKind kind) => switch (kind) {
    PaperKind.tooltip => Paper(
      fill: Color(p.primary),
      ink: Color(p.primaryForeground),
      shape: PaperShape(
        side: BorderSide(color: _ring(p.primary), width: 3),
        shadows: <BoxShadow>[
          BoxShadow(color: _line, offset: const Offset(3, 3)),
        ],
        slab: true,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    ),
    PaperKind.sheet => Paper(
      fill: Color(p.card),
      ink: Color(p.foreground),
      shape: PaperShape(side: BorderSide(color: _line, width: 3)),
    ),
    _ => Paper(
      fill: Color(p.card),
      ink: Color(p.foreground),
      shape: _slab(3, kind == PaperKind.dialog ? 8 : 5),
      padding: switch (kind) {
        PaperKind.popover => const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        PaperKind.toast => const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        PaperKind.dialog => EdgeInsets.zero,
        _ => const EdgeInsets.symmetric(vertical: 6),
      },
    ),
  };

  @override
  CustomPainter? tail(
    Paper paper,
    ValueGetter<Rect?> speaker, {
    required bool hint,
  }) => hint
      ? null
      : Notch(speaker, paper.fill, BorderSide(color: _line, width: 3));

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => _rows(bar: bar);

  @override
  MenuLook options({bool touch = false}) => _rows(markSize: 16);

  MenuLook _rows({bool bar = false, double markSize = 14}) => MenuLook(
    text: type(fonts.controlOrSans, 15, line: 22, weight: 700),
    padding: EdgeInsets.symmetric(horizontal: bar ? 10 : 12, vertical: 8),
    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    height: 42,
    markInset: 36,
    markSize: markSize,
    mark: Color(p.foreground),
    hover: Color(p.primary),
    hoverInk: Color(p.primaryForeground),
    hoverBorder: BorderSide(color: _ring(p.primary), width: 2),
    hoverShadow: BoxShadow(color: _line, offset: const Offset(2, 2)),
    picked: BoxDecoration(
      color: Color(p.muted),
      border: Border.all(color: _line, width: 2),
    ),
    danger: legible(p.destructive, p.foreground, <int>[p.card]),
    dangerFill: Color(p.destructive),
  );

  @override
  Widget menuMark(bool radio, double size, Color ink) => radio
      ? SizedBox.square(
          dimension: size,
          child: Center(
            child: SizedBox.square(
              dimension: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
              ),
            ),
          ),
        )
      : super.menuMark(radio, size, ink);

  @override
  Widget get menuRule => Container(
    height: 3,
    margin: const EdgeInsets.symmetric(vertical: 6),
    color: _line,
  );

  @override
  bool get optionMarkLast => true;

  @override
  double menuWidth({bool bar = false}) => bar ? 200 : 160;

  @override
  ({double least, double most}) get floatWidth => (least: 220, most: 360);

  /// Clears the slab and the focus ring of the trigger.
  @override
  double get menuGap => 8;

  @override
  TableLook get table {
    final BorderSide frame = BorderSide(color: _line, width: 3);
    return TableLook(
      paper: Paper(
        fill: Color(p.card),
        ink: Color(p.foreground),
        shape: _slab(3, 5),
      ),
      head: Color(p.primary),
      headInk: Color(p.primaryForeground),
      headFont: fonts.controlOrSans,
      keys: type(fonts.controlOrSans, 14, weight: 700),
      headLine: frame,
      line: BorderSide(color: _line, width: 2),
      hover: Color(p.muted),
      stripe: Color(p.muted),
      picked: mix(p.primary, p.card, .3),
      pickedInk: Color(p.foreground),
      tapLine: true,
    );
  }

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: Color(p.primary),
    active: Color(p.info),
    thickness: 18,
    shape: PaperShape(side: BorderSide(color: _line, width: 3)),
    track: Color(p.card),
    trackEdge: BorderSide(color: _line, width: 3),
    pinned: true,
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.foreground),
    selection: Color(p.primary).withValues(alpha: dark ? .38 : .75),
    handle: dark ? Color(p.primary) : _line,
    width: 3,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(
      fonts.headingOrSans,
      22,
      line: 27.5,
      weight: 700,
    ).copyWith(fontFeatures: const <FontFeature>[FontFeature.liningFigures()]),
    narrowPadding: const EdgeInsets.all(16),
    sheetPadding: const EdgeInsets.all(24),
    margin: 24,
    message: const a.TextStyle(fontSize: 15, height: 1.625),
    titleGap: 10,
    ownHeading: true,
    handle: const Size(56, 6),
    handleInk: Color(p.foreground),
  );

  /// The first line of a title is level with the close button.
  @override
  Widget panelHeader(Widget? title, Widget? close) => super.panelHeader(
    title == null
        ? null
        : Padding(
            padding: close == null
                ? const EdgeInsets.only(bottom: 6)
                : const EdgeInsets.only(top: 6),
            child: title,
          ),
    close,
  );

  @override
  PaletteLook get palette =>
      const PaletteLook(width: 640, margin: 12, foot: 58, touchFoot: 62);

  @override
  double get closeSize => 36;

  /// A slab that lands in its shadow when pressed.
  @override
  Widget closeMark(Set<WidgetState> states) {
    final bool held = states.contains(WidgetState.pressed);
    final bool lit = held || states.contains(WidgetState.hovered);
    return Transform.translate(
      offset: held ? const Offset(3, 3) : Offset.zero,
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Color(lit ? p.primary : p.card),
          border: Border.all(color: lit ? _ring(p.primary) : _line, width: 3),
          boxShadow: held
              ? null
              : <BoxShadow>[
                  BoxShadow(color: _line, offset: const Offset(3, 3)),
                ],
        ),
        child: IconTheme(
          data: IconThemeData(
            color: Color(lit ? p.primaryForeground : p.foreground),
          ),
          child: super.closeMark(states),
        ),
      ),
    );
  }

  /// The mark and the message share the reading edge of the title.
  @override
  Widget prompt(Widget? icon, Widget message) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14,
    children: <Widget>[?icon, message],
  );

  @override
  Color get barrier => const Color(0x8c000000);

  @override
  TextStyle get tooltip => type(
    fonts.controlOrSans,
    13,
    line: 18,
    weight: 700,
    color: Color(p.primaryForeground),
  );
}
