import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/meter_face.dart' show PixelArt;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

/// The house family. Themes that name no family of their own draw with it, so
/// every size and corner comes from the theme.
class ArcaneLook extends NativeLook {
  const ArcaneLook(super.theme);

  Skin get _skin => Skin(theme);
  Color get _edge => Color(theme.borderColor);
  BorderRadius get _sm => BorderRadius.circular(_skin.cornerSm);
  BorderRadius get _md => BorderRadius.circular(_skin.cornerMd);

  List<BoxShadow> get _lift => <BoxShadow>[
    // The soft shadow lies below the lip.
    for (final a.BoxShadow shadow in _skin.lift(floating: true).reversed)
      BoxShadow(
        color: Color(shadow.color.value),
        offset: Offset(shadow.offsetX, shadow.offsetY),
        blurRadius: shadow.blurRadius,
      ),
  ];

  @override
  Paper paper(PaperKind kind) => kind == PaperKind.tooltip
      ? Paper(
          fill: Color(p.foreground),
          ink: Color(p.background),
          shape: PaperShape(corners: _sm),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        )
      : Paper(
          fill: Color(p.popover),
          ink: Color(p.popoverForeground),
          shape: PaperShape(
            side: BorderSide(color: _edge),
            corners: kind == PaperKind.sheet ? BorderRadius.zero : _md,
            shadows: _lift,
          ),
          padding: switch (kind) {
            PaperKind.dialog || PaperKind.sheet => EdgeInsets.zero,
            PaperKind.popover => EdgeInsets.all(theme.gap),
            PaperKind.toast => const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            _ => const EdgeInsets.all(5),
          },
        );

  /// Rounds the corners that face the page. The others sit on its edge.
  @override
  Paper panelPaper(a.PanelPlacement placement, TextDirection direction) => super
      .panelPaper(placement, direction)
      .withCorners(dockedCorners(placement, _md.topLeft, direction));

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => _rows();

  @override
  MenuLook options({bool touch = false}) => _rows(
    picked: BoxDecoration(color: Color(p.accent), borderRadius: _sm),
  );

  MenuLook _rows({Decoration? picked}) {
    final a.ControlConfig controls = theme.controls;
    return MenuLook(
      text: type(
        fonts.controlOrSans,
        controls.fontSize,
        line: controls.fontSize * 1.35,
      ),
      padding: EdgeInsets.symmetric(horizontal: controls.paddingX, vertical: 4),
      height: math.max(controls.heightSm, theme.targetSize),
      markInset: controls.paddingX + 28,
      hover: Color(p.primary),
      hoverInk: Color(p.primaryForeground),
      pointed: (fill: Color(p.accent), ink: Color(p.inkOn(p.accent))),
      corners: _sm,
      danger: Color(p.destructive),
      dangerFill: Color(p.destructive),
      picked: picked,
      pickedInk: Color(p.accentForeground),
    );
  }

  @override
  bool get optionMarkLast => true;

  @override
  double menuWidth({bool bar = false}) => 208;

  @override
  Widget get menuRule => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    color: _edge,
  );

  @override
  Widget menuMark(bool radio, double size, Color ink) => SizedBox(
    // As wide as the icon of a row without a mark.
    width: a.IconSize.md.pixels,
    child: Center(
      heightFactor: 1,
      child: PixelMark(radio ? PixelArt.dot : PixelArt.tick, ink: ink),
    ),
  );

  @override
  TableLook get table {
    final BorderSide rule = BorderSide(color: _edge);
    return TableLook(
      paper: Paper(
        fill: Color(p.card),
        ink: Color(p.foreground),
        shape: PaperShape(side: rule, corners: _md),
      ),
      head: Color(p.muted),
      headInk: Color(p.foreground),
      headLine: rule,
      line: rule,
      hover: Color(p.muted),
      stripe: mix(p.muted, p.card, .55),
      picked: Color(p.accent),
      pickedInk: Color(p.accentForeground),
      ring: Color(theme.colors.focusRing),
    );
  }

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: Color(p.input),
    active: Color(p.mark),
    thickness: 6,
    margin: 3,
    shape: NotchedBlock(math.min(2, _skin.cornerXs)),
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.mark),
    selection: Color(p.primary).withValues(alpha: dark ? .4 : .28),
    handle: Color(p.mark),
    radius: const Radius.circular(1),
    roundHandle: true,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(
      fonts.headingOrSans,
      20,
      line: 27,
      weight: 600,
      tracking: -.2,
      color: Color(p.popoverForeground),
    ),
    padding: EdgeInsets.all(theme.gap * 1.5),
    titleGap: 14,
    actionGap: theme.gap * 1.25,
    spacing: 8,
    message: const a.TextStyle(fontSize: 15, height: 1.5),
    handleInk: Color(p.input),
  );

  @override
  PaletteLook get palette => PaletteLook(
    width: 640,
    focus: Color(theme.colors.focusRing),
    shortcut: theme.controls.fontSize - 1,
    heading: const TextStyle(fontWeight: FontWeight.w500),
  );

  @override
  Widget promptSign(Widget icon, {required bool danger}) =>
      DefaultTextStyle.merge(
        style: TextStyle(color: Color(danger ? p.destructive : p.mark)),
        child: icon,
      );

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

  /// The first line of the title stands level with the cross.
  @override
  Widget panelHeader(Widget? title, Widget? close) {
    if (title == null || close == null) return super.panelHeader(title, close);
    return Builder(
      builder: (BuildContext context) => super.panelHeader(
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: coarsePointer(context) ? 44 : closeSize,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: title,
          ),
        ),
        close,
      ),
    );
  }

  @override
  Widget headerBand(Widget header, Widget? close) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: _edge)),
    ),
    child: Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: headerRow(
        header,
        close,
        room: const EdgeInsetsDirectional.symmetric(
          horizontal: 24,
          vertical: 20,
        ),
      ),
    ),
  );

  @override
  Widget closeMark(Set<WidgetState> states) {
    final bool lit =
        states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.pressed);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: lit ? Color(p.accent) : null,
        borderRadius: BorderRadius.circular(_skin.cornerXs),
      ),
      child: LucideMark(
        a.ArcaneIcon.x(),
        size: 18,
        color: Color(lit ? p.inkOn(p.accent) : p.mutedForeground),
      ),
    );
  }

  @override
  Color get barrier => Color(p.overlay);

  @override
  TextStyle get tooltip {
    final double size = theme.controls.fontSize - 1;
    return type(fonts.sans, size, line: size * 1.4, color: Color(p.background));
  }
}
