import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

class Win95Look extends NativeLook {
  const Win95Look(super.theme);

  a.ClassicEdges get _edges => a.ClassicEdges.of(p);
  Color get _selection => Color(p.primary);
  Color get _selectionInk => Color(p.primaryForeground);

  @override
  Paper paper(PaperKind kind) => switch (kind) {
    PaperKind.tooltip => const Paper(
      fill: Color(0xffffffe1),
      ink: Colors.black,
      shape: PaperShape(side: BorderSide()),
      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    ),
    PaperKind.options => Paper(
      fill: Color(p.input),
      ink: Color(p.foreground),
      shape: PaperShape(side: BorderSide(color: Color(_edges.dark))),
    ),
    _ => Paper(
      fill: Color(p.popover),
      ink: Color(p.popoverForeground),
      shape: PaperShape(art: ClassicArt(p, ClassicEdge.window)),
      padding: switch (kind) {
        PaperKind.popover => const EdgeInsets.all(8),
        PaperKind.toast => const EdgeInsets.all(10),
        _ => const EdgeInsets.all(1),
      },
    ),
  };

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) {
    final TextStyle off = engraved(p);
    return MenuLook(
      text: type(fonts.sans, 14, line: 16),
      padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 12, 2),
      height: 20,
      gutter: 20,
      noteInk: Color(p.popoverForeground),
      hover: _selection,
      hoverInk: _selectionInk,
      disabledOpacity: 1,
      disabledInk: off.color,
      disabledShadows: off.shadows,
    );
  }

  @override
  MenuLook options({bool touch = false}) => _list();

  @override
  MenuLook get commands => _list(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    note: Color(p.foreground),
  );

  MenuLook _list({
    EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    Color? note,
  }) => MenuLook(
    text: type(fonts.sans, 14, line: 16),
    padding: padding,
    height: 20,
    marked: false,
    lightsChosen: true,
    hover: _selection,
    hoverInk: _selectionInk,
    disabledOpacity: 1,
    disabledInk: disabledInk(p),
    quietIcons: false,
    noteInk: note,
  );

  @override
  Widget commandList(Widget rows) =>
      ClassicBox(palette: p, edge: ClassicEdge.well, child: rows);

  @override
  PaletteLook get palette => PaletteLook(
    width: 560,
    field: PaletteField.beside,
    fieldRoom: const EdgeInsets.fromLTRB(6, 4, 6, 6),
    gap: 6,
    icon: 20,
    results: const EdgeInsets.symmetric(horizontal: 6),
    foot: 28,
    touchFoot: 28,
    footRule: BorderSide.none,
    noteInset: 8,
    noteSize: 14,
    closesAbove: true,
    heading: TextStyle(fontWeight: FontWeight.w700, color: Color(p.foreground)),
    headInset: const EdgeInsets.fromLTRB(6, 6, 6, 2),
  );

  @override
  Widget paletteHead(Widget? title, Widget? close) => panelHeader(title, close);

  @override
  double menuWidth({bool bar = false}) => bar ? 180 : 160;

  @override
  ({double least, double most}) get floatWidth => (least: 160, most: 360);

  @override
  double get menuGap => 0;

  @override
  Widget get menuRule => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 3),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(height: 1, color: Color(_edges.shade)),
        Container(height: 1, color: Color(_edges.highlight)),
      ],
    ),
  );

  /// The drawings of the toolbars take the place of the line icons.
  @override
  Widget? drawn(a.ArcaneGlyph glyph, double size, Color? ink) =>
      switch (PixelIcon.of(theme, glyph.codepoint)) {
        final PixelIcon drawing => PixelIconMark(
          drawing,
          size: size,
          color: ink,
        ),
        null => null,
      };

  @override
  Widget menuMark(bool radio, double size, Color ink) =>
      PixelSignMark(radio ? PixelSign.bullet : PixelSign.check, ink);

  @override
  Widget submenuMark(Color ink) => Builder(
    builder: (BuildContext context) => alongLine(
      context,
      CustomPaint(size: const Size(4, 7), painter: _SubmenuArrow(ink)),
    ),
  );

  @override
  TableLook get table => TableLook(
    paper: Paper(
      fill: Color(p.input),
      ink: Color(p.foreground),
      shape: PaperShape(art: ClassicArt(p, ClassicEdge.well)),
    ),
    head: Color(p.card),
    headInk: Color(p.foreground),
    headArt: ClassicArt(p, ClassicEdge.raised),
    keys: const TextStyle(fontWeight: FontWeight.w400),
    headLine: BorderSide.none,
    line: BorderSide(color: Color(p.card)),
    stripe: mix(p.card, p.input, .3),
    picked: _selection,
    pickedInk: _selectionInk,
  );

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: Color(p.card),
    active: Color(p.card),
    thickness: 16,
    shape: PaperShape(art: ClassicArt(p, ClassicEdge.window)),
    trackArt: Dither(p),
    pinned: true,
    stepper: (AxisDirection direction, bool held) =>
        CustomPaint(painter: ArrowButton(p, direction, held: held)),
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.foreground),
    selection: Color(p.accent).withValues(alpha: .4),
    marked: _selection,
    markedInk: _selectionInk,
    handle: legible(p.primary, p.foreground, <int>[
      p.card,
      p.input,
      p.background,
    ], ratio: 3),
    width: 1,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(fonts.sans, 14, line: 16, weight: 700, color: _selectionInk),
    padding: const EdgeInsets.fromLTRB(11, 12, 11, 11),
    titleGap: 0,
    titleBar: true,
    margin: 6,
    actionGap: 12,
    spacing: 6,
    promptActions: a.WrapAlignment.center,
    symbolSize: 32,
    handle: null,
  );

  /// A message box: the sign stands left of the text.
  @override
  Widget prompt(Widget? icon, Widget message) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: <Widget>[
      icon ?? LucideMark(a.ArcaneIcon.info(), size: panel.symbolSize!),
      Expanded(
        child: DefaultTextStyle.merge(
          style: const TextStyle(height: 20 / 14),
          child: message,
        ),
      ),
    ],
  );

  @override
  double get closeSize => 20;

  @override
  CustomPainter? get closeRing => null;

  @override
  Widget panelHeader(Widget? title, Widget? close) => Container(
    color: _selection,
    constraints: const BoxConstraints(minHeight: 22),
    padding: EdgeInsetsDirectional.fromSTEB(4, 1, close == null ? 4 : 0, 1),
    child: Row(
      spacing: 4,
      children: <Widget>[
        Expanded(
          child: title == null
              ? const SizedBox.shrink()
              : DefaultTextStyle.merge(style: panel.title, child: title),
        ),
        ?close,
      ],
    ),
  );

  @override
  Widget closeMark(Set<WidgetState> states) {
    final bool held = states.contains(WidgetState.pressed);
    final Color ink = Color(p.foreground);
    final Widget sign = PixelSignMark(PixelSign.close, ink);
    return Builder(
      builder: (BuildContext context) => CustomPaint(
        foregroundPainter: ClassicBevel(
          p,
          held ? ClassicEdge.pressed : ClassicEdge.raised,
        ),
        child: Container(
          width: coarsePointer(context) ? 32 : 18,
          height: coarsePointer(context) ? 28 : 16,
          color: Color(p.card),
          padding: held
              ? const EdgeInsets.only(left: 1, top: 1)
              : const EdgeInsets.only(bottom: 1),
          alignment: Alignment.center,
          child: states.contains(WidgetState.focused)
              ? CustomPaint(
                  foregroundPainter: DottedFocus(ink, inset: -2),
                  child: sign,
                )
              : sign,
        ),
      ),
    );
  }

  @override
  Color get barrier => Colors.transparent;

  @override
  TextStyle get tooltip => type(fonts.sans, 14, line: 16, color: Colors.black);
}

class _SubmenuArrow extends CustomPainter {
  const _SubmenuArrow(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) =>
      paintClassicArrow(canvas, const Offset(2, 3), AxisDirection.right, ink);

  @override
  bool shouldRepaint(_SubmenuArrow old) => old.ink != ink;
}
