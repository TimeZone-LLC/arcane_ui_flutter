import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/notch.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/rules.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

class MinimalismLook extends NativeLook {
  const MinimalismLook(super.theme);

  @override
  Paper paper(PaperKind kind) => switch (kind) {
    PaperKind.tooltip => Paper(
      fill: Color(p.foreground),
      ink: Color(p.background),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    PaperKind.dialog || PaperKind.sheet => Paper(
      fill: Color(p.background),
      ink: Color(p.foreground),
      shape: _outline,
    ),
    _ => Paper(
      fill: Color(p.popover),
      ink: Color(p.popoverForeground),
      shape: _outline,
      padding: switch (kind) {
        PaperKind.popover => const EdgeInsets.all(16),
        PaperKind.toast => const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        _ => EdgeInsets.zero,
      },
    ),
  };

  PaperShape get _outline =>
      PaperShape(art: FrameArt(BorderSide(color: Color(p.foreground))));

  /// The page fades behind a dialog instead of going dark.
  @override
  Color get barrier => Color(p.background).withValues(alpha: .82);

  /// A menu hangs from the rule of its trigger.
  @override
  double get menuGap => 0;

  @override
  CustomPainter? tail(
    Paper paper,
    ValueGetter<Rect?> speaker, {
    required bool hint,
  }) => hint
      ? null
      : Notch(speaker, paper.fill, BorderSide(color: Color(p.foreground)));

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => MenuLook(
    text: type(fonts.controlOrSans, 13, line: 20),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    height: 36,
    markInset: 36,
    markSize: 14,
    noteSize: 12,
    chosen: FontWeight.w700,
    hover: Color(p.foreground),
    hoverInk: Color(p.background),
    danger: Color(p.destructive),
    dangerFill: Color(p.destructive),
  );

  @override
  MenuLook get commands => MenuLook(
    text: type(fonts.controlOrSans, 14, line: 20),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    height: 36,
    quietIcons: false,
    hover: Color(p.foreground),
    hoverInk: Color(p.background),
  );

  @override
  Widget shortcut(String keys, TextStyle style, {bool cap = false}) =>
      Text(keys, style: cap ? style.copyWith(letterSpacing: 1.2) : style);

  @override
  PaletteLook get palette => PaletteLook(
    width: 640,
    paper: PaperKind.menu,
    footRule: BorderSide(color: Color(p.input)),
    focus: Color(p.foreground),
    focusWeight: 2,
    icon: 20,
    gap: 12,
    results: EdgeInsets.zero,
    foot: 40,
    touchFoot: 53,
    noteLine: 19.2,
    shortcut: 12,
    heading: TextStyle(
      height: 16 / 12,
      fontWeight: FontWeight.w700,
      color: Color(p.foreground),
    ),
    headInset: const EdgeInsets.fromLTRB(12, 14, 12, 6),
    quietClose: true,
  );

  @override
  Widget get menuRule =>
      Container(height: 1, decoration: PixelBlock(Color(p.input)));

  @override
  Widget menuMark(bool radio, double size, Color ink) => SizedBox.square(
    dimension: size,
    child: Center(
      child: radio
          ? DecoratedBox(
              decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 6),
            )
          : LucideMark(a.ArcaneIcon.check(), size: size, color: ink),
    ),
  );

  @override
  TableLook get table => TableLook(
    paper: Paper(
      fill: Color(p.card),
      ink: Color(p.foreground),
      shape: PaperShape(
        art: RuleArt(
          head: BorderSide(color: Color(p.foreground)),
          foot: BorderSide(color: Color(p.border)),
        ),
      ),
    ),
    head: Color(p.muted),
    caption: type(fonts.controlOrSans, 11, weight: 500, tracking: .66),
    headInk: Color(p.mutedForeground),
    headLine: BorderSide(color: Color(p.input)),
    line: BorderSide(color: Color(p.border)),
    hover: mix(p.muted, p.card, .5),
    stripe: mix(p.muted, p.card, .4),
    picked: Color(p.accent),
    pickedInk: Color(p.accentForeground),
  );

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: Color(p.input),
    active: Color(p.foreground),
    thickness: 5,
    margin: 2,
    trackLine: Color(p.input),
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.primary),
    selection: Color(p.foreground).withValues(alpha: dark ? .26 : .18),
    handle: Color(p.primary),
    width: 1.5,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(fonts.headingOrSans, 20, line: 28, weight: 500, tracking: -.4),
    titleGap: 16,
    actionGap: 24,
    promptWidth: 512,
    drawerWidth: 360,
    message: const a.TextStyle(fontSize: 14, height: 1.625),
    symbolSize: 14,
    spacing: 8,
  );

  @override
  Widget get sheetHandle =>
      TickGrip(Color(p.foreground), depth: 9, axis: Axis.horizontal);

  @override
  Widget panelHeader(Widget? title, Widget? close) => Builder(
    builder: (BuildContext context) {
      final double reach = coarsePointer(context) ? 44 : closeSize;
      final double line = MediaQuery.textScalerOf(context).scale(28);
      // The cross and the first line of the title share a center.
      final double lift = close == null ? 0 : math.max(0, reach - line) / 2;
      Widget? drop(Widget? part, double by) => part == null
          ? null
          : Padding(
              padding: EdgeInsets.only(top: by),
              child: part,
            );
      return _ruled(
        super.panelHeader(
          drop(title, lift),
          drop(close, math.max(0, line - reach) / 2),
        ),
        below: true,
        room: 12 - lift,
      );
    },
  );

  /// The block of the cross ends with the rule below it.
  @override
  AlignmentGeometry get closeAlignment => AlignmentDirectional.centerEnd;

  @override
  Widget panelActions(Widget actions) =>
      _ruled(actions, below: false, room: 16);

  Widget _ruled(Widget child, {required bool below, required double room}) {
    final BorderSide line = BorderSide(color: Color(p.border));
    return DecoratedBox(
      decoration: BoxDecoration(
        border: below ? PixelBorder(bottom: line) : PixelBorder(top: line),
      ),
      child: Padding(
        padding: below
            ? EdgeInsets.only(bottom: room)
            : EdgeInsets.only(top: room),
        child: child,
      ),
    );
  }

  @override
  Widget closeMark(Set<WidgetState> states) {
    final bool lit =
        states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.pressed);
    return ColoredBox(
      color: Color(lit ? p.foreground : 0),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: LucideMark(
          a.ArcaneIcon.x(),
          size: 16,
          color: Color(lit ? p.background : p.foreground),
        ),
      ),
    );
  }

  /// The icon stands on the first line of the message.
  @override
  Widget prompt(Widget? icon, Widget message) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: <Widget>[
      if (icon != null)
        Padding(padding: const EdgeInsets.only(top: 4), child: icon),
      Expanded(child: message),
    ],
  );

  @override
  TextStyle get tooltip =>
      type(fonts.controlOrSans, 12, line: 18, color: Color(p.background));
}
