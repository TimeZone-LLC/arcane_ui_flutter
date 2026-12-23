import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

class KnowledgeBaseLook extends NativeLook {
  const KnowledgeBaseLook(super.theme);

  /// The leaf under a dialog, which shows on two sides.
  List<BoxShadow> get _leaf => <BoxShadow>[
    BoxShadow(
      color: Color(p.input),
      offset: const Offset(4, 4),
      spreadRadius: 1,
    ),
    BoxShadow(color: Color(p.muted), offset: const Offset(4, 4)),
  ];

  @override
  Paper paper(PaperKind kind) => switch (kind) {
    PaperKind.dialog || PaperKind.sheet => Paper(
      fill: Color(p.card),
      ink: Color(p.foreground),
      shape: PaperShape(
        side: BorderSide(color: Color(p.input)),
        shadows: kind == PaperKind.dialog ? _leaf : _shadows,
      ),
    ),
    _ => Paper(
      fill: Color(p.popover),
      ink: Color(p.popoverForeground),
      shape: PaperShape(
        art: RunningEdge(Color(p.input), Color(p.foreground)),
        shadows: _shadows,
      ),
      padding: switch (kind) {
        PaperKind.tooltip => const EdgeInsets.fromLTRB(11, 5, 11, 6),
        PaperKind.popover => const EdgeInsets.all(14),
        PaperKind.toast => const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        _ => const EdgeInsets.only(top: 5, bottom: 6),
      },
    ),
  };

  List<BoxShadow> get _shadows => <BoxShadow>[
    BoxShadow(
      color: Color(theme.shadowColor),
      offset: const Offset(0, 2),
      blurRadius: 6,
    ),
  ];

  TextStyle _smallCaps(double line) => type(
    fonts.sans,
    16,
    line: line,
    weight: 600,
    tracking: .48,
    color: Color(p.mutedForeground),
  ).copyWith(fontFeatures: const <FontFeature>[FontFeature.enable('smcp')]);

  @override
  PaletteLook get palette => PaletteLook(
    width: 640,
    focus: Color(p.accentForeground),
    icon: 20,
    gap: 12,
    foot: 40,
    touchFoot: 56,
    noteInset: 16,
    noteSize: 14,
    noteLine: 22.4,
    shortcut: 14,
    heading: _smallCaps(25.6),
    headInset: const EdgeInsets.fromLTRB(10, 8, 10, 4),
  );

  @override
  Widget paletteHead(Widget? title, Widget? close) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      if (title != null) ...<Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: DefaultTextStyle.merge(style: panel.title, child: title),
        ),
        DoubleRule(Color(p.foreground)),
      ],
    ],
  );

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => _rows(
    height: 34,
    line: 22,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    hoverBorder: bar
        ? BorderSide.none
        : BorderSide(color: Color(p.primary), width: 2),
  );

  @override
  MenuLook get commands => _rows(
    height: 40,
    line: 25.6,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7.2),
    quietIcons: false,
    hoverBorder: BorderSide(color: Color(p.primary), width: 2),
  );

  MenuLook _rows({
    required double height,
    required double line,
    required EdgeInsets padding,
    required BorderSide hoverBorder,
    bool quietIcons = true,
  }) => MenuLook(
    text: type(fonts.sans, 16, line: line),
    padding: padding,
    height: height,
    quietIcons: quietIcons,
    markInset: 36,
    markSize: 18,
    mark: Color(p.primary),
    caption: _smallCaps(22),
    hover: Color(p.accent),
    hoverInk: Color(p.accentForeground),
    hoverBorder: hoverBorder,
    danger: Color(p.destructive),
    dangerFill: mix(p.destructive, p.popover, dark ? .2 : .1),
  );

  @override
  Widget? drawn(a.ArcaneGlyph glyph, double size, Color? ink) =>
      glyph.name != 'check'
      ? null
      : Builder(
          builder: (BuildContext context) => PenTick(
            size,
            ink ??
                DefaultTextStyle.of(context).style.color ??
                Color(p.foreground),
          ),
        );

  @override
  bool get alignsMenuLabels => true;

  @override
  ({double least, double most}) get floatWidth => (least: 200, most: 360);

  @override
  Widget menuMark(bool radio, double size, Color ink) => SizedBox.square(
    dimension: size,
    child: radio
        ? Center(
            child: DecoratedBox(
              decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 7),
            ),
          )
        : PenTick(size, ink),
  );

  @override
  List<FontFeature> get figures => const <FontFeature>[
    FontFeature.oldstyleFigures(),
  ];

  @override
  Widget get menuRule => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    color: Color(p.border),
  );

  @override
  TableLook get table => TableLook(
    paper: Paper(
      fill: Colors.transparent,
      ink: Color(p.foreground),
      shape: PaperShape(art: LedgerEdge(Color(p.foreground))),
    ),
    ground: Color(p.background),
    head: Colors.transparent,
    headInk: Color(p.foreground),
    headLine: BorderSide(color: Color(p.foreground)),
    printed: true,
    wrapInset: 8.5,
    figures: const <FontFeature>[
      FontFeature.liningFigures(),
      FontFeature.tabularFigures(),
    ],
    line: BorderSide(color: Color(p.border)),
    hover: Color(p.muted),
    stripe: Color(p.muted).withValues(alpha: .6),
    picked: Color(p.accent),
    pickedInk: Color(p.accentForeground),
  );

  /// A ruled gutter with a slug of type in it.
  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: Color(p.input),
    active: Color(p.primary),
    thickness: 7,
    margin: 3,
    track: Color(p.muted),
    trackLine: Color(p.border),
    pinned: true,
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.primary),
    selection: Color(p.primary).withValues(alpha: dark ? .32 : .2),
    handle: Color(p.primary),
    width: 1.5,
    roundHandle: true,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(fonts.headingOrSans, 24, line: 30),
    padding: const EdgeInsets.all(32),
    sheetPadding: const EdgeInsets.all(24),
    message: const a.TextStyle(fontSize: 16, height: 1.625),
    symbolSize: 16,
    titleGap: 16,
    actionGap: 20,
    spacing: 8,
    handle: const Size(48, 2),
    handleInk: Color(p.input),
  );

  /// The title stands over the rules of a running head.
  @override
  Widget panelHeader(Widget? title, Widget? close) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: <Widget>[
      super.panelHeader(
        title == null || close == null
            ? title
            : Builder(
                builder: (BuildContext context) {
                  // The first line stands level with the close mark.
                  final double target = coarsePointer(context) ? 44 : closeSize;
                  final TextStyle type = panel.title;
                  final double line = MediaQuery.textScalerOf(context)
                      .scale(type.fontSize! * type.height!);
                  return Padding(
                    padding: EdgeInsets.only(
                      top: math.max(0, (target - line) / 2),
                    ),
                    child: title,
                  );
                },
              ),
        close,
      ),
      if (title != null) DoubleRule(Color(p.foreground)),
    ],
  );

  @override
  Widget headerBand(Widget header, Widget? close) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      headerRow(
        header,
        close,
        room: EdgeInsetsDirectional.fromSTEB(
          24,
          16,
          close == null ? 24 : 16,
          12,
        ),
      ),
      DoubleRule(Color(p.foreground)),
    ],
  );

  @override
  Widget prompt(Widget? icon, Widget message) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: <Widget>[
      if (icon != null)
        SizedBox(
          height: 26,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: icon,
          ),
        ),
      message,
    ],
  );

  @override
  Color get barrier => Color(dark ? 0xa8080b12 : 0x6b141a26);

  @override
  TextStyle get tooltip => type(
    fonts.sans,
    14,
    line: 19.6,
    color: Color(p.popoverForeground),
  ).copyWith(fontStyle: FontStyle.italic);
}
