import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

class AsciiLook extends NativeLook {
  const AsciiLook(super.theme);

  Color get _rule => legible(
    mix(p.primary, p.background, .56).toARGB32(),
    p.primary,
    <int>[p.background],
    ratio: 3,
  );

  /// The frame around panels that leave the page, starred like a card.
  CellArt get _outline => CellArt(
    CellFrame(
      ink: Color(p.border),
      mark: CellMark.star,
      markInk: Color(p.warning),
    ),
  );

  @override
  Paper paper(PaperKind kind) => switch (kind) {
    // Reverse video, as a terminal marks a status line.
    PaperKind.tooltip => Paper(
      fill: Color(p.foreground),
      ink: Color(p.background),
      padding: const EdgeInsets.symmetric(horizontal: cellWidth, vertical: 4),
    ),
    PaperKind.dialog => Paper(
      fill: Color(p.background),
      ink: Color(p.foreground),
      shape: PaperShape(
        art: CellArt(
          CellFrame(
            ink: Color(p.secondaryForeground),
            corner: CellCorner.square,
            rule: CellRule.twin,
            mark: CellMark.caption,
            markInk: Color(p.warning),
          ),
        ),
      ),
    ),
    PaperKind.popover => Paper(
      fill: Color(p.background),
      ink: Color(p.foreground),
      shape: PaperShape(art: _outline),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    _ => Paper(
      fill: Color(p.background),
      ink: Color(p.foreground),
      shape: PaperShape(art: _outline),
    ),
  };

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => MenuLook(
    text: type(fonts.sans, contextual ? 16 : 14, line: 24),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    height: 34,
    markInset: 34,
    markSize: 14,
    caption: type(
      fonts.sans,
      contextual ? 16 : 14,
      line: 24,
      weight: 700,
      color: Color(p.secondaryForeground),
    ),
    hover: Color(p.foreground),
    hoverInk: Color(p.background),
    disabledOpacity: 1,
    disabledInk: Color(p.mutedForeground),
    danger: Color(p.destructive),
    dangerFill: Color(p.destructive),
  );

  Widget _cells(String text, double size, Color ink) => ExcludeSemantics(
    child: Text(
      text,
      style: type(fonts.sans, size, line: size, color: ink),
    ),
  );

  @override
  Widget get menuRule => SizedBox(
    width: double.infinity,
    height: 17,
    child: CustomPaint(
      painter: CellRulePainter(Color(p.border), weight: 1, dash: 3, gap: 3),
    ),
  );

  @override
  double menuWidth({bool bar = false}) => 200;

  @override
  ({double least, double most}) get floatWidth => (least: 0, most: 384);

  /// The frame already stands inside its cells.
  @override
  double get menuGap => -2;

  /// Text sits in the middle of its cell, as it does on the web.
  @override
  TextStyle type(
    String font,
    double size, {
    double? line,
    int weight = 400,
    double tracking = 0,
    Color? color,
  }) => super
      .type(
        font,
        size,
        line: line,
        weight: weight,
        tracking: tracking,
        color: color,
      )
      .copyWith(leadingDistribution: TextLeadingDistribution.even);

  /// A character fills the square of a drawing, so labels line up.
  @override
  Widget? drawn(a.ArcaneGlyph glyph, double size, Color? ink) =>
      switch (glyph.cell(theme)) {
        null => null,
        final String cell => SizedBox(
          width: size,
          child: Text(
            cell,
            textAlign: TextAlign.center,
            textScaler: TextScaler.noScaling,
            style: markStyle(cell).copyWith(fontSize: size, color: ink),
          ),
        ),
      };

  @override
  Widget menuMark(bool radio, double size, Color ink) =>
      _cells(radio ? '●' : '×', size, ink);

  @override
  Widget submenuMark(Color ink) => _cells('›', 14, ink);

  @override
  TableLook get table {
    final BorderSide rule = BorderSide(
      color: mix(p.primary, p.background, .56),
      width: 1.5,
    );
    return TableLook(
      dashed: true,
      fine: true,
      paper: Paper(fill: Color(p.background), ink: Color(p.foreground)),
      column: rule,
      head: Color(p.background),
      headInk: Color(p.primary),
      keys: TextStyle(color: Color(p.primary)),
      headLine: rule,
      line: BorderSide(color: mix(p.mutedForeground, p.background, .45)),
      hover: mix(p.primary, p.background, .08),
      stripe: mix(p.primary, p.background, .05),
      picked: mix(p.primary, p.background, .16),
      pickedInk: Color(p.foreground),
    );
  }

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: Color(p.primary),
    active: Color(p.secondaryForeground),
    thickness: 12,
    trackArt: DottedRail(Color(p.input)),
    pinned: true,
  );

  /// A block caret as wide as most of a cell.
  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.primary),
    selection: Color(p.primary).withValues(alpha: dark ? .34 : .24),
    handle: Color(p.primary),
    width: 4,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(fonts.sans, 20, line: 28, weight: 700, tracking: .4),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    narrowPadding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
    sheetSide: 14,
    handle: const Size(48, 2),
    handleInk: _rule,
  );

  /// The prompt of a palette is its title, so it takes the frame of a menu.
  @override
  PaletteLook get palette =>
      const PaletteLook(width: 576, paper: PaperKind.menu, shortcut: 14);

  @override
  AlignmentGeometry get closeAlignment => AlignmentDirectional.centerEnd;

  /// Fingers get a taller cross, and the title moves down to its middle. Most
  /// of the room between them lies inside the target of the cross.
  @override
  Widget panelHeader(Widget? title, Widget? close) => title == null
      ? super.panelHeader(title, close)
      : Builder(
          builder: (BuildContext context) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    top: close != null && coarsePointer(context) ? 8 : 0,
                  ),
                  child: DefaultTextStyle.merge(
                    style: panel.title,
                    child: title,
                  ),
                ),
              ),
              ?close,
            ],
          ),
        );

  /// An alert carries its sign in the title row.
  @override
  bool get titleSigns => true;

  @override
  Widget markedTitle(Widget title, String? sign) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      ExcludeSemantics(
        child: Text(
          sign == null ? '✦ ' : '[$sign] ',
          style: TextStyle(color: Color(p.warning)),
        ),
      ),
      Flexible(child: title),
    ],
  );

  @override
  Widget prompt(Widget? icon, Widget message) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: <Widget>[?icon, message],
  );

  @override
  Widget closeMark(Set<WidgetState> states) => Text(
    '[×]',
    style: type(fonts.sans, 16, line: 16, color: Color(p.destructive)),
  );

  @override
  Color get barrier => Color(p.background).withValues(alpha: .9);

  @override
  TextStyle get tooltip =>
      type(fonts.sans, 14, line: 20, color: Color(p.background));
}
