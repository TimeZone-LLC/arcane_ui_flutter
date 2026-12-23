import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

class NeuComicLook extends NativeLook {
  const NeuComicLook(super.theme);

  a.ComicPrint get print => a.ComicPrint(p);
  Color get _line => Color(print.line);
  Color get _caption => Color(print.caption);
  Color get _captionInk => Color(print.captionInk);

  Paper _sheet(InkBox box, EdgeInsets padding) => Paper(
    fill: box.fill,
    ink: Color(p.popoverForeground),
    shape: PaperShape(
      corners: BorderRadius.all(Radius.circular(box.radius)),
      art: InkArt(box),
    ),
    padding: padding,
  );

  Paper _balloon(double radius, EdgeInsets padding) => _sheet(
    InkBox(fill: Color(p.popover), line: _line, radius: radius),
    padding,
  );

  @override
  Paper paper(PaperKind kind) => switch (kind) {
    PaperKind.tooltip => _balloon(
      16,
      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    ),
    PaperKind.popover => _balloon(
      18,
      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    ),
    _ => _sheet(InkBox.of(ComicDecoration.panel(print)), switch (kind) {
      PaperKind.dialog || PaperKind.sheet => EdgeInsets.zero,
      PaperKind.toast => const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      _ => const EdgeInsets.all(6),
    }),
  };

  @override
  CustomPainter tail(
    Paper paper,
    ValueGetter<Rect?> speaker, {
    required bool hint,
  }) => BalloonTail(speaker, paper.fill, _line);

  @override
  double get tailGap => BalloonTail.gap;

  @override
  double menuWidth({bool bar = false}) => bar ? 200 : 160;

  @override
  ({double least, double most}) get floatWidth => (least: 220, most: 360);

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => _rows();

  @override
  MenuLook get commands => _rows(
    vertical: 11,
    margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
  );

  @override
  PaletteLook get palette => PaletteLook(
    width: 640,
    margin: 12,
    field: PaletteField.framed,
    fieldRoom: const EdgeInsets.fromLTRB(24, 18, 24, 0),
    icon: 20,
    results: const EdgeInsets.fromLTRB(20, 10, 20, 14),
    foot: 41,
    touchFoot: 54,
    footRule: BorderSide(color: _line, width: 2),
    noteInset: 24,
    noteLine: 19.2,
    noteWeight: FontWeight.w600,
    closesAbove: true,
  );

  @override
  Widget paletteHead(Widget? title, Widget? close) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
    child: panelHeader(title, close),
  );

  MenuLook _rows({double vertical = 7, EdgeInsets margin = EdgeInsets.zero}) =>
      MenuLook(
        text: type(fonts.sans, 15, line: 21, weight: 600),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: vertical),
        margin: margin,
        height: 25 + 2 * vertical,
        markInset: 38,
        chosen: FontWeight.w700,
        hover: _caption,
        hoverInk: _captionInk,
        hoverBorder: BorderSide(color: _line, width: 2),
        corners: const BorderRadius.all(Radius.circular(2)),
        danger: Color(print.alarm),
        picked: InkBox(
          fill: Color(print.tone),
          line: _line,
          sides: const EdgeInsets.all(2),
          dots: ComicDots.rising,
          dot: Color(print.dot),
          radius: 2,
        ),
      );

  @override
  Widget menuMark(bool radio, double size, Color ink) => radio
      ? Container(
          width: 8,
          height: 8,
          margin: const EdgeInsetsDirectional.only(start: 4),
          decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
        )
      : super.menuMark(radio, size, ink);

  @override
  Widget shortcut(String keys, TextStyle style, {bool cap = false}) {
    final Widget text = Text(
      keys,
      style: type(
        fonts.controlOrSans,
        12,
        line: 16.8,
        weight: 700,
        color: cap ? Color(p.foreground) : style.color,
      ),
    );
    if (!cap) return text;
    const EdgeInsets sides = EdgeInsets.fromLTRB(1.5, 1.5, 1.5, 4);
    return DecoratedBox(
      decoration: InkBox(
        fill: Color(p.card),
        line: _line,
        radius: 3,
        sides: sides,
      ),
      child: Padding(
        padding: sides + const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        child: text,
      ),
    );
  }

  @override
  Widget get menuRule => Container(
    margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    child: CustomPaint(
      size: const Size.fromHeight(3),
      painter: TaperedRule(_line),
    ),
  );

  @override
  Widget menuHeading(String label, MenuLook rows, Color ink) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: CaptionTag(
        print: print,
        child: Text(
          label,
          style: type(fonts.controlOrSans, 13, line: 18.2, weight: 700),
        ),
      ),
    ),
  );

  @override
  TableLook get table => TableLook(
    paper: _sheet(InkBox.of(ComicDecoration.panel(print)), EdgeInsets.zero),
    head: _line,
    headInk: Color(p.card),
    headFont: fonts.controlOrSans,
    headLine: BorderSide.none,
    line: BorderSide(color: Color(print.rule)),
    hover: Color(print.hover),
    stripe: mix(p.muted, p.card, .3),
    picked: Color(print.tone),
    pickedInk: Color(p.foreground),
    pickedDots: Color(print.dot),
  );

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: Color(p.primary),
    active: _caption,
    thickness: 12,
    margin: 2,
    shape: PaperShape(
      side: BorderSide(color: _line, width: 2),
      corners: const BorderRadius.all(Radius.circular(2)),
    ),
    pinned: true,
    trackArt: DottedStrip(
      paper: Color(p.card),
      dot: Color(print.grain),
      line: Color(print.rule),
    ),
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.foreground),
    selection: _caption.withValues(alpha: dark ? .35 : .7),
    handle: Color(p.primary),
    roundHandle: true,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(
      fonts.headingOrSans,
      32,
      line: 35.2,
      tracking: .48,
      color: _captionInk,
    ),
    padding: const EdgeInsets.all(36),
    narrowPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    sheetPadding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
    margin: 24,
    message: const a.TextStyle(fontSize: 15, height: 1.625),
    titleGap: 26,
    actionGap: 34,
    footGap: 28,
    handle: const Size(48, 5),
    handleCorners: const BorderRadius.all(Radius.circular(1)),
    handleInk: Color(p.foreground),
  );

  @override
  bool fillsActions(BuildContext context) => MediaQuery.widthOf(context) <= 600;

  /// The title sits in a narration box.
  @override
  Widget panelHeader(Widget? title, Widget? close) => super.panelHeader(
    title == null
        ? null
        : Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: Builder(
              builder: (BuildContext context) => CaptionTag(
                print: print,
                weight: 2,
                padding: const EdgeInsets.fromLTRB(14, 5, 14, 4),
                child: DefaultTextStyle.merge(
                  style: panel.title.copyWith(
                    fontSize: (MediaQuery.sizeOf(context).width * .04).clamp(
                      25.6,
                      32,
                    ),
                  ),
                  child: title,
                ),
              ),
            ),
          ),
    close,
  );

  /// The symbol of a question shouts from a burst beside the words.
  @override
  Widget prompt(Widget? icon, Widget message) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14,
    children: <Widget>[
      if (icon != null)
        CustomPaint(
          painter: InkMark.burst(fill: _caption, line: _line),
          child: SizedBox.square(
            dimension: 52,
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(color: _captionInk),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: _captionInk),
                  child: icon,
                ),
              ),
            ),
          ),
        ),
      Expanded(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: icon == null ? 0 : 52),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: message,
          ),
        ),
      ),
    ],
  );

  @override
  double get closeSize => 40;

  @override
  CustomPainter? get closeRing => null;

  @override
  Widget closeMark(Set<WidgetState> states) {
    final ComicTint? tint = comicTint(print, states, bold: true);
    final Color fill = tint?.fill ?? Color(p.card);
    final Widget mark = DecoratedBox(
      decoration: InkBox(
        fill: fill,
        line: _line,
        weight: states.contains(WidgetState.pressed) ? 3 : 2,
      ),
      child: SizedBox.square(
        dimension: 36,
        child: Center(
          child: LucideMark(
            a.ArcaneIcon.x(),
            size: 18,
            color: tint?.ink ?? Color(p.foreground),
          ),
        ),
      ),
    );
    return states.ringed
        ? CustomPaint(
            foregroundPainter: focusMark(theme, fill: fill, radius: 2),
            child: mark,
          )
        : mark;
  }

  @override
  TextStyle get tooltip => type(
    fonts.controlOrSans,
    15,
    line: 20.25,
    weight: 700,
    tracking: .3,
    color: Color(p.popoverForeground),
  );

  @override
  Color get barrier => const Color(0x8c000000);
}
