import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

/// The high contrast palette, which has no color roles.
class PlainLook extends NativeLook {
  const PlainLook(super.theme);

  a.Palette get _colors => theme.colors;

  @override
  bool get dark =>
      Color(_colors.background).computeLuminance() <
      Color(_colors.ink).computeLuminance();

  /// The theme's own edge, darkened until it separates two surfaces.
  Color get _edge => legible(
    mix(
      theme.borderColor & 0xffffff | 0xff000000,
      _colors.surface,
      (theme.borderColor >>> 24) / 255,
    ).toARGB32(),
    _colors.ink,
    <int>[_colors.surface],
    ratio: 1.6,
  );

  BorderRadius _corners([double most = 16]) =>
      BorderRadius.circular(theme.radius > most ? most : theme.radius);

  double get _width => theme.borderWidth < 1 ? 1 : theme.borderWidth;

  @override
  Paper paper(PaperKind kind) => switch (kind) {
    PaperKind.tooltip => Paper(
      fill: Color(_colors.ink),
      ink: Color(_colors.surface),
      shape: PaperShape(corners: _corners(6)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    _ => Paper(
      fill: Color(_colors.surface),
      ink: Color(_colors.ink),
      shape: PaperShape(
        side: BorderSide(color: _edge, width: _width),
        corners: kind == PaperKind.sheet ? BorderRadius.zero : _corners(),
        shadows: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .4 : .14),
            offset: const Offset(0, 6),
            blurRadius: 22,
          ),
        ],
      ),
      padding: switch (kind) {
        PaperKind.dialog || PaperKind.sheet => EdgeInsets.zero,
        PaperKind.popover => const EdgeInsets.all(12),
        PaperKind.toast => const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        _ => const EdgeInsets.all(5),
      },
    ),
  };

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) {
    final a.ControlConfig controls = theme.controls;
    final int danger = _colors.fill(a.ButtonVariant.destructive);
    return MenuLook(
      text: type(fonts.controlOrSans, controls.fontSize),
      padding: EdgeInsets.symmetric(horizontal: controls.paddingX, vertical: 4),
      height: controls.heightSm > theme.targetSize
          ? controls.heightSm
          : theme.targetSize,
      markInset: controls.paddingX + 22,
      markSize: 14,
      hover: Color(_colors.accent),
      hoverInk: Color(_colors.onAccent),
      corners: _corners(8),
      disabledOpacity: 1,
      disabledInk: Color(_colors.muted),
      danger: legible(danger, _colors.ink, <int>[_colors.surface]),
      dangerFill: Color(danger),
    );
  }

  @override
  Widget get menuRule => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    color: _edge,
  );

  @override
  ({double least, double most}) get floatWidth => (least: 0, most: 360);

  @override
  TableLook get table {
    final int paper = _colors.surface, ink = _colors.ink;
    final BorderSide rule = BorderSide(color: mix(_colors.muted, paper, .4));
    return TableLook(
      paper: Paper(
        fill: Color(paper),
        ink: Color(ink),
        shape: PaperShape(
          side: rule,
          corners: BorderRadius.circular(theme.radius),
        ),
      ),
      head: mix(_colors.muted, paper, .1),
      headInk: Color(ink),
      headLine: rule,
      line: rule,
      hover: mix(_colors.accent, paper, .05),
      stripe: mix(_colors.muted, paper, .06),
      picked: mix(_colors.accent, paper, .12),
      pickedInk: Color(ink),
    );
  }

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: mix(_colors.muted, _colors.background, .7),
    active: Color(_colors.accent),
    thickness: 6,
    margin: 2,
    radius: const Radius.circular(3),
  );

  @override
  CaretLook get caret => CaretLook(
    caret: legible(_colors.accent, _colors.ink, <int>[
      _colors.surface,
      _colors.background,
    ], ratio: 3),
    selection: Color(_colors.accent).withValues(alpha: dark ? .38 : .24),
    handle: Color(_colors.accent),
    radius: const Radius.circular(1),
    roundHandle: true,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(fonts.headingOrSans, 20, line: 28, weight: 700),
    padding: const EdgeInsets.all(20),
    spacing: 8,
    actionGap: 20,
    handle: const Size(36, 4),
    handleCorners: const BorderRadius.all(Radius.circular(2)),
    handleInk: Color(_colors.muted),
  );

  @override
  TextStyle get tooltip =>
      type(fonts.sans, 13, line: 18, color: Color(_colors.surface));
}
