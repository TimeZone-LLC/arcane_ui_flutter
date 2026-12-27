import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart' show FocusRing;
import 'package:arcane_ui_flutter/src/fonts.dart' show LucideMark;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart' show paintFrame;
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

/// A dense workspace. Panels lie flat and one rule parts them, so a floating
/// surface is told from the page by its edge alone.
class StudioLook extends NativeLook {
  const StudioLook(super.theme);

  Skin get _skin => Skin(theme);
  Color get _rule => Color(p.border);
  BorderRadius get _corners => BorderRadius.circular(_skin.cornerSm);

  /// Corners of a row inside the edge of its menu.
  BorderRadius get _inner =>
      BorderRadius.circular(math.max(0, _skin.cornerSm - 2));

  PaperShape _frame(Color line, BorderRadius corners) => PaperShape(
    corners: corners,
    art: FineFrame(BorderSide(color: line), corners),
  );

  @override
  Paper paper(PaperKind kind) => Paper(
    fill: Color(p.popover),
    ink: Color(p.popoverForeground),
    shape: _frame(Color(p.input), _corners),
    padding: switch (kind) {
      PaperKind.dialog || PaperKind.sheet => EdgeInsets.zero,
      PaperKind.tooltip => EdgeInsets.symmetric(
        horizontal: _skin.densePad,
        vertical: 4,
      ),
      PaperKind.popover => EdgeInsets.all(_skin.denseInset),
      PaperKind.toast => EdgeInsets.symmetric(
        horizontal: _skin.denseInset,
        vertical: 9,
      ),
      _ => const EdgeInsets.all(4),
    },
  );

  @override
  Paper panelPaper(a.PanelPlacement placement, TextDirection direction) {
    final Paper panel = super.panelPaper(placement, direction);
    return Paper(
      fill: panel.fill,
      ink: panel.ink,
      shape: _frame(
        Color(p.input),
        dockedCorners(placement, _corners.topLeft, direction),
      ),
    );
  }

  @override
  Color get barrier => Color(p.overlay);

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => _rows();

  @override
  MenuLook options({bool touch = false}) => _rows(
    letters: touch ? fingerLetters : null,
    picked: BoxDecoration(
      color: Color(p.accentContainer),
      borderRadius: _inner,
    ),
  );

  /// The pointer leaves a grey fill. The row that has the keyboard takes the
  /// blue one of the primary action.
  MenuLook _rows({Decoration? picked, double? letters}) {
    final double height = theme.controls.heightMd;
    return MenuLook(
      text: type(
        fonts.controlOrSans,
        letters ?? _skin.denseText,
        line: math.max(_skin.denseLine, (letters ?? 0) * 1.25),
      ),
      height: height,
      padding: EdgeInsets.symmetric(
        horizontal: _skin.densePad,
        vertical: (height - _skin.denseLine) / 2,
      ),
      markInset: _skin.densePad + _skin.listGlyph! + _skin.denseGap,
      markSize: 14,
      noteSize: _skin.denseNote,
      noteLine: 16,
      iconSize: _skin.listGlyph,
      quietIcons: false,
      caption: type(
        fonts.controlOrSans,
        _skin.denseNote,
        line: 16,
        weight: 600,
        color: Color(p.mutedForeground),
      ),
      hover: Color(p.primary),
      hoverInk: Color(p.primaryForeground),
      pointed: (fill: Color(p.accent), ink: Color(p.accentForeground)),
      held: Color(_skin.denseHeld),
      corners: _inner,
      picked: picked,
      pickedInk: Color(p.foreground),
      danger: Color(p.destructive),
      dangerFill: Color(p.destructive),
    );
  }

  /// Keys are set in mono, like the values in a table.
  @override
  Widget shortcut(String keys, TextStyle style, {bool cap = false}) => Text(
    keys,
    style: style.merge(type(fonts.mono, _skin.denseTag, line: 16)),
  );

  @override
  double menuWidth({bool bar = false}) => _skin.menuWidth;

  /// A submenu stands clear of the edge of its parent. Without a shadow the two
  /// would run into each other.
  @override
  ({double gap, double width}) get branch {
    final double inset = paper(PaperKind.menu).insets.right;
    return (gap: inset + menuGap, width: menuWidth() - 2 * inset);
  }

  @override
  Widget submenuMark(Color ink) => LucideMark(
    a.ArcaneIcon.chevronRight(),
    size: _skin.listGlyph!,
    color: ink,
  );

  @override
  bool get alignsMenuLabels => true;

  @override
  bool get optionMarkLast => true;

  /// Marks stand in the middle of the column that they share with the icons.
  @override
  Widget menuMark(bool radio, double size, Color ink) => Builder(
    builder: (BuildContext context) {
      final TextScaler scaler = MediaQuery.textScalerOf(context);
      return SizedBox.square(
        dimension: scaler.scale(_skin.listGlyph!),
        child: Center(
          child: radio
              ? DecoratedBox(
                  decoration: FineBox(fill: ink, radius: scaler.scale(3)),
                  child: SizedBox.square(dimension: scaler.scale(6)),
                )
              : super.menuMark(radio, size, ink),
        ),
      );
    },
  );

  /// A title stands closer to its own rows than to the ones above it.
  EdgeInsets get _headInset =>
      EdgeInsets.fromLTRB(_skin.densePad, 6, _skin.densePad, 2);

  @override
  Widget menuHeading(String label, MenuLook rows, Color ink) => Padding(
    padding: _headInset,
    child: Text(label, style: rows.caption),
  );

  /// The rule runs through the inset of the menu to its edges.
  Widget get edgeRule => CustomPaint(
    size: const Size.fromHeight(1),
    painter: _FullRule(_rule, reach: 4),
  );

  @override
  Widget get menuRule => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: edgeRule,
  );

  @override
  PaletteLook get palette => PaletteLook(
    width: _skin.paletteWidth,
    search: _skin.paletteSearch,
    gap: _skin.denseGap,
    gutter: _skin.denseInset,
    foot: _skin.paletteFoot,
    focus: Color(p.ring),
    focusWeight: 2,
    noteInset: _skin.denseInset,
    shortcut: _skin.denseNote,
    heading: const TextStyle(fontWeight: FontWeight.w600),
    headInset: _headInset,
    quietClose: true,
  );

  @override
  TableLook get table => TableLook(
    paper: Paper(
      fill: Color(p.background),
      ink: Color(p.foreground),
      shape: _frame(_rule, _corners),
    ),
    size: _skin.denseText,
    figures: const <FontFeature>[FontFeature.tabularFigures()],
    columnWidth: 72,
    wrapInset: 3,
    head: Color(p.card),
    headInk: Color(p.mutedForeground),
    headLine: BorderSide(color: _rule),
    // The stripes part the rows.
    line: BorderSide.none,
    hover: Color(p.accent),
    stripe: Color(p.backgroundTertiary),
    picked: Color(p.accentContainer),
    pickedInk: Color(p.foreground),
    sortInk: Color(p.foreground),
    ring: Color(p.ring),
    fine: true,
  );

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: mix(p.foreground, p.background, .42),
    active: Color(p.mutedForeground),
    thickness: 8,
    margin: 2,
    radius: _corners.topLeft,
    pinned: true,
    sideways: true,
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.foreground),
    selection: Color(p.ring).withValues(alpha: dark ? .4 : .25),
    marked: Color(p.primary),
    markedInk: Color(p.primaryForeground),
    handle: Color(p.ring),
    width: 1,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(
      fonts.headingOrSans,
      theme.bodySize + 1,
      line: 20,
      weight: 600,
      color: Color(p.popoverForeground),
    ),
    padding: EdgeInsets.all(_skin.denseInset),
    titleBar: true,
    titleGap: 0,
    // Room under the content, a rule, and room above the buttons.
    actionGap: _skin.denseInset + 1 + theme.gap,
    actionFoot: theme.gap,
    stack: _skin.denseInset,
    spacing: 6,
    promptWidth: 420,
    ownHeading: true,
    symbolSize: 20,
    handle: const Size(32, 3),
    handleInk: Color(p.input),
    handleCorners: _corners,
  );

  @override
  double get closeSize => theme.controls.heightSm;
  @override
  double get closeInset => 0;
  @override
  CustomPainter get closeRing =>
      FocusRing.inside(theme, Color(p.ring), radius: _skin.cornerSm);

  @override
  Widget closeMark(Set<WidgetState> states) {
    final Color? wash = studioWash(theme, states);
    return Container(
      width: closeSize,
      height: closeSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: wash, borderRadius: _corners),
      child: LucideMark(
        a.ArcaneIcon.x(),
        size: _skin.listGlyph!,
        color: Color(wash == null ? p.mutedForeground : p.foreground),
      ),
    );
  }

  /// A bar across the frame, ruled off like the header of any other panel.
  @override
  Widget panelHeader(Widget? title, Widget? close) => Builder(
    builder: (BuildContext context) {
      // The target of a finger brings its own room along.
      final bool touch = coarsePointer(context);
      return Container(
        constraints: BoxConstraints(
          minHeight: (touch ? 44 : _skin.denseBar) + 1,
        ),
        padding: EdgeInsetsDirectional.only(
          start: _skin.denseInset,
          end: close == null
              ? _skin.denseInset
              : touch
              ? 0
              : 5,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: _rule)),
        ),
        child: Row(
          spacing: theme.gap,
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: title == null
                    ? const SizedBox.shrink()
                    : DefaultTextStyle.merge(style: panel.title, child: title),
              ),
            ),
            ?close,
          ],
        ),
      );
    },
  );

  /// The buttons stand in a bar of their own, ruled off like the title.
  @override
  Widget panelActions(Widget actions) => CustomPaint(
    painter: _FullRule(_rule, reach: _skin.denseInset, rise: 1 + theme.gap),
    child: actions,
  );

  @override
  Widget panelFooter(Widget footer) => panelActions(footer);

  /// The sign stands left of the first line.
  @override
  Widget prompt(Widget? icon, Widget message) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: <Widget>[
      ?icon,
      Expanded(child: message),
    ],
  );

  @override
  Widget promptSign(Widget icon, {required bool danger}) =>
      DefaultTextStyle.merge(
        style: TextStyle(color: Color(danger ? p.destructive : p.info)),
        child: icon,
      );

  @override
  TextStyle get tooltip => type(
    fonts.sans,
    _skin.denseNote,
    line: 16,
    color: Color(p.popoverForeground),
  );
}

/// A rule of one pixel, [rise] above the box, that runs past its sides by
/// [reach].
class _FullRule extends CustomPainter {
  const _FullRule(this.color, {required this.reach, this.rise = 0});
  final Color color;
  final double reach, rise;

  @override
  void paint(Canvas canvas, Size size) => paintFrame(
    canvas,
    Rect.fromLTWH(-reach, -rise, size.width + 2 * reach, 1),
    corners: BorderRadius.zero,
    fill: color,
  );

  @override
  bool shouldRepaint(_FullRule old) =>
      old.color != color || old.reach != reach || old.rise != rise;
}
