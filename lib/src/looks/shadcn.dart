import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart' show FocusRing;
import 'package:arcane_ui_flutter/src/fonts.dart' show LucideMark;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

/// Only floating surfaces are raised. Dark pages need a stronger shadow
/// before it separates two near black surfaces.
List<BoxShadow> shadcnShadow(bool dark, {bool modal = false}) => <BoxShadow>[
  BoxShadow(
    color: Colors.black.withValues(
      alpha: dark
          ? .3
          : modal
          ? .05
          : .06,
    ),
    offset: Offset(0, modal ? 2 : 1),
    blurRadius: modal ? 6 : 3,
  ),
  BoxShadow(
    color: Colors.black.withValues(
      alpha: modal ? (dark ? .6 : .22) : (dark ? .5 : .14),
    ),
    offset: Offset(0, modal ? 24 : 10),
    blurRadius: modal ? 48 : 24,
    spreadRadius: modal ? -12 : -6,
  ),
];

class ShadcnLook extends NativeLook {
  const ShadcnLook(super.theme);

  static const BorderRadius _lg = BorderRadius.all(Radius.circular(12));
  static const BorderRadius _md = BorderRadius.all(Radius.circular(10));
  static const BorderRadius _sm = BorderRadius.all(Radius.circular(6));

  @override
  Paper paper(PaperKind kind) => switch (kind) {
    PaperKind.tooltip => Paper(
      fill: Color(p.primary),
      ink: Color(p.primaryForeground),
      shape: const PaperShape(corners: _sm),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    PaperKind.dialog || PaperKind.sheet => Paper(
      fill: Color(p.popover),
      ink: Color(p.popoverForeground),
      shape: PaperShape(
        side: BorderSide(color: Color(p.border)),
        corners: kind == PaperKind.dialog ? _lg : BorderRadius.zero,
        shadows: shadcnShadow(dark, modal: true),
      ),
    ),
    _ => Paper(
      fill: Color(p.popover),
      ink: Color(p.popoverForeground),
      shape: PaperShape(
        side: BorderSide(color: Color(p.border)),
        corners: _md,
        shadows: shadcnShadow(dark),
      ),
      padding: switch (kind) {
        PaperKind.popover => const EdgeInsets.all(16),
        PaperKind.toast => const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        _ => const EdgeInsets.all(4),
      },
    ),
  };

  @override
  double menuWidth({bool bar = false}) => bar ? 192 : 160;

  @override
  ({double least, double most}) get floatWidth => (least: 288, most: 360);

  @override
  PaletteLook get palette => const PaletteLook(
    width: 640,
    foot: 40,
    heading: TextStyle(fontWeight: FontWeight.w500),
  );

  /// A sheet from the top or bottom keeps the corners away from its edge.
  @override
  Paper panelPaper(a.PanelPlacement placement, TextDirection direction) {
    final Paper sheet = super.panelPaper(placement, direction);
    final BorderRadius? corners = switch (placement) {
      a.PanelPlacement.bottom => BorderRadius.vertical(top: _lg.topLeft),
      a.PanelPlacement.top => BorderRadius.vertical(bottom: _lg.topLeft),
      _ => null,
    };
    return corners == null ? sheet : sheet.withCorners(corners);
  }

  @override
  double get closeSize => 24;
  @override
  double get closeInset => 0;
  @override
  CustomPainter get closeRing => FocusRing.around(theme, radius: _sm.topLeft.x);

  @override
  Widget closeMark(Set<WidgetState> states) {
    final bool held = states.contains(WidgetState.pressed);
    final bool hover = states.contains(WidgetState.hovered);
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: held
            ? Color(p.accentHover)
            : hover
            ? Color(p.accent)
            : null,
        borderRadius: _sm,
      ),
      child: LucideMark(
        a.ArcaneIcon.x(),
        size: 16,
        color: Color(held || hover ? p.foreground : p.mutedForeground),
      ),
    );
  }

  @override
  Widget panelHeader(Widget? title, Widget? close) => Row(
    spacing: 12,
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
  Widget prompt(Widget? icon, Widget message) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: <Widget>[
      if (icon != null)
        Padding(padding: const EdgeInsets.only(top: 2), child: icon),
      Expanded(child: message),
    ],
  );

  @override
  MenuLook menu({bool bar = false, bool contextual = false}) => MenuLook(
    text: type(fonts.controlOrSans, 14, line: 20),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    markInset: 32,
    markSize: 14,
    noteSize: 12,
    iconSize: 16,
    headWeight: FontWeight.w600,
    hover: Color(p.accent),
    hoverInk: Color(p.accentForeground),
    focusBorder: BorderSide(color: Color(p.ring)),
    corners: _sm,
    danger: Color(p.destructive),
    dangerFill: mix(p.destructive, p.popover, dark ? .2 : .1),
  );

  @override
  Widget get menuRule => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: CustomPaint(
      size: const Size.fromHeight(1),
      painter: _FullRule(Color(p.border)),
    ),
  );

  @override
  Widget menuMark(bool radio, double size, Color ink) => radio
      ? Container(
          width: 8,
          height: 8,
          margin: EdgeInsets.all((size - 8) / 2),
          decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
        )
      : super.menuMark(radio, size, ink);

  @override
  bool get optionMarkLast => true;

  @override
  Widget submenuMark(Color ink) =>
      LucideMark(a.ArcaneIcon.chevronRight(), size: 16, color: ink);

  @override
  TableLook get table => TableLook(
    paper: Paper(
      fill: Color(p.card),
      ink: Color(p.foreground),
      shape: PaperShape(
        side: BorderSide(color: Color(p.border)),
        corners: _md,
      ),
    ),
    size: 14,
    head: Color(p.card),
    headInk: Color(p.mutedForeground),
    headLine: BorderSide(color: Color(p.border)),
    line: BorderSide(color: Color(p.border)),
    hover: mix(p.muted, p.card, .5),
    stripe: mix(p.muted, p.card, .4),
    picked: Color(p.accent),
    pickedInk: Color(p.accentForeground),
  );

  @override
  ScrollbarLook get scrollbar => ScrollbarLook(
    thumb: Color(p.foreground).withValues(alpha: .46),
    active: Color(p.foreground).withValues(alpha: .64),
    thickness: 6,
    margin: 2,
    radius: const Radius.circular(3),
  );

  @override
  CaretLook get caret => CaretLook(
    caret: Color(p.foreground),
    selection: Color(p.foreground).withValues(alpha: dark ? .24 : .16),
    handle: Color(p.primary),
    radius: const Radius.circular(1),
    roundHandle: true,
  );

  @override
  PanelLook get panel => PanelLook(
    title: type(fonts.headingOrSans, 18, line: 24, weight: 600, tracking: -.2),
    titleGap: 16,
    actionGap: 16,
    promptWidth: 512,
    message: a.TextStyle(
      fontSize: 14,
      height: 1.5,
      color: a.Color(p.mutedForeground),
    ),
    symbolSize: 16,
    spacing: 8,
    handle: const Size(40, 4),
    handleCorners: const BorderRadius.all(Radius.circular(2)),
    handleInk: Color(p.input),
  );

  @override
  TextStyle get tooltip =>
      type(fonts.sans, 12, line: 16, color: Color(p.primaryForeground));
}

/// A hairline that runs through the inset of a menu to its edges.
class _FullRule extends CustomPainter {
  const _FullRule(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTRB(-4, 0, size.width + 4, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_FullRule old) => old.color != color;
}
