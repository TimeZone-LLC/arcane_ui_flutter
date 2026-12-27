import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart'
    show FocusRing, focusInk;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/looks/arcane.dart';
import 'package:arcane_ui_flutter/src/looks/ascii.dart';
import 'package:arcane_ui_flutter/src/looks/knowledge_base.dart';
import 'package:arcane_ui_flutter/src/looks/minimalism.dart';
import 'package:arcane_ui_flutter/src/looks/neon.dart';
import 'package:arcane_ui_flutter/src/looks/neubrutalism.dart';
import 'package:arcane_ui_flutter/src/looks/neucomic.dart';
import 'package:arcane_ui_flutter/src/looks/plain.dart';
import 'package:arcane_ui_flutter/src/looks/shadcn.dart';
import 'package:arcane_ui_flutter/src/looks/studio.dart';
import 'package:arcane_ui_flutter/src/looks/win95.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show isStudio;
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

/// Room for the keys of a row in a menu of this [width]. Long ones wrap before
/// the label runs out of space.
BoxConstraints shortcutRoom(BuildContext context, [double? width]) =>
    BoxConstraints(
      maxWidth:
          .42 *
          math.min(width ?? double.infinity, MediaQuery.sizeOf(context).width),
    );

/// Surfaces that float above the page.
enum PaperKind {
  menu,

  /// The list that drops from a select field.
  options,
  context,
  menubar,
  popover,
  tooltip,
  dialog,
  sheet,
  toast,
}

/// Rows, rules and marks of an open menu.
class MenuLook {
  const MenuLook({
    required this.text,
    required this.padding,
    required this.hover,
    required this.hoverInk,
    this.height = 32,
    this.margin = EdgeInsets.zero,
    this.markInset = 28,
    this.markSize = 14,
    this.noteSize,
    this.noteLine,
    this.iconSize,
    this.quietIcons = true,
    this.headWeight = FontWeight.w700,
    this.mark,
    this.chosen,
    this.caption,
    this.corners = BorderRadius.zero,
    this.hoverBorder = BorderSide.none,
    this.focusBorder,
    this.hoverShadow,
    this.picked,
    this.pickedInk,
    this.pointed,
    this.held,
    this.lightsChosen = false,
    this.gutter,
    this.marked = true,
    this.noteInk,
    this.disabledOpacity = .5,
    this.disabledInk,
    this.disabledShadows,
    this.danger,
    this.dangerFill,
  });

  final TextStyle text;
  final EdgeInsetsGeometry padding;
  final EdgeInsets margin;

  /// Height of one row under a pointer. Touch rows are taller.
  final double height;

  /// Start of the label in rows that carry a mark.
  final double markInset, markSize;

  /// Size of descriptions and shortcuts, a step below [text] without it.
  final double? noteSize;

  /// Line box of descriptions and shortcuts. Null keeps the share of [text].
  final double? noteLine;
  final FontWeight headWeight;

  /// Icons with no size of their own take this one.
  final double? iconSize;

  /// Whether icons that take [iconSize] stay muted at rest.
  final bool quietIcons;
  final Color? mark;

  /// Weight of the label of a chosen row, if it differs.
  final FontWeight? chosen;

  /// Headings between groups of rows, or null for a row in bold.
  final TextStyle? caption;
  final Color hover, hoverInk;
  final BorderRadius corners;
  final BorderSide hoverBorder;

  /// Marks the row that the keyboard reached, on top of the hover fill.
  final BorderSide? focusBorder;
  final BoxShadow? hoverShadow;

  /// Behind a chosen row that is not lit, and the ink on it.
  final Decoration? picked;
  final Color? pickedInk;

  /// Ground and ink of the row under a pointer. A row that the keyboard is on
  /// keeps [hover]. Null draws both alike.
  final ({Color fill, Color ink})? pointed;

  /// Ground of a pointed row while it is held down, which a finger gets to see
  /// as well. Null leaves the row as it is lit.
  final Color? held;

  /// Whether a select opened by a finger lights its chosen row like the row
  /// under a pointer. The others leave it to its mark or to [picked].
  final bool lightsChosen;

  /// Column that icons and marks share before every label. Without one, each
  /// row makes room for what it carries.
  final double? gutter;

  /// Whether chosen rows carry a mark.
  final bool marked;

  /// Color of descriptions and shortcuts, which are muted without it.
  final Color? noteInk;
  final double disabledOpacity;
  final Color? disabledInk;
  final List<Shadow>? disabledShadows;

  /// Text and hover fill of destructive rows. They hover like the others
  /// when these are null.
  final Color? danger, dangerFill;
}

/// Thumb and track of a scrollbar.
class ScrollbarLook {
  const ScrollbarLook({
    required this.thumb,
    required this.active,
    this.thickness = 8,
    this.shape,
    this.radius = Radius.zero,
    this.track,
    this.trackEdge = BorderSide.none,
    this.trackLine,
    this.trackArt,
    this.margin = 0,
    this.pinned = false,
    this.sideways = false,
    this.stepper,
  });

  final Color thumb, active;
  final double thickness, margin;
  final OutlinedBorder? shape;
  final Radius radius;
  final Color? track;

  /// Frame of a pinned bar at its own thickness.
  final BorderSide trackEdge;

  /// Hairline beside a bar that shows all the time.
  final Color? trackLine;

  /// Drawn along a pinned bar in place of [track], below its thumb.
  final CustomPainter? trackArt;

  /// Takes a strip of its own beside the content instead of covering it.
  final bool pinned;

  /// Drawn under a table or a month that is wider than its place as well.
  final bool sideways;

  /// Buttons at both ends of a pinned bar, as wide as the bar.
  final Widget Function(AxisDirection direction, bool held)? stepper;
}

/// Caret, selection and handles of editable and selectable text.
class CaretLook {
  const CaretLook({
    required this.caret,
    required this.selection,
    required this.handle,
    this.marked,
    this.markedInk,
    this.width = 2,
    this.radius = Radius.zero,
    this.roundHandle = false,
  });

  final Color caret, selection, handle;

  /// Fill and ink of marked words in a field. Without them the words keep
  /// their ink on [selection], as they do on the page.
  final Color? marked, markedInk;
  final double width;
  final Radius radius;
  final bool roundHandle;
}

/// How a command palette draws its search field.
enum PaletteField {
  /// In a row that is ruled off from the results.
  bare,

  /// In its own frame, with the icon inside.
  framed,

  /// In its own frame, after the icon.
  beside,
}

/// Sizes of a command palette that reaches the edges of its dialog.
class PaletteLook {
  const PaletteLook({
    required this.width,
    this.margin = 16,
    this.paper = PaperKind.dialog,
    this.focus,
    this.focusWeight = 1,
    this.field = PaletteField.bare,
    this.fieldRoom = EdgeInsets.zero,
    this.search = 48,
    this.icon = 16,
    this.gap = 8,
    this.gutter = 12,
    this.results = const EdgeInsets.all(4),
    this.foot = 48,
    this.touchFoot = 48,
    this.footRule,
    this.noteInset = 12,
    this.noteSize = 12,
    this.noteLine = 16,
    this.noteWeight = FontWeight.w400,
    this.closesAbove = false,
    this.quietClose = false,
    this.shortcut,
    this.heading,
    this.headInset,
  });

  /// Largest width, and the least room beside it.
  final double width, margin;

  /// Surface of the dialog.
  final PaperKind paper;

  /// Rule under the search field while it has focus. Null takes the color of
  /// the key hints.
  final Color? focus;
  final double focusWeight;

  final PaletteField field;

  /// Room around a field in its own frame.
  final EdgeInsets fieldRoom;

  /// Height of the row of the search field, its insets and the room after its
  /// icon.
  final double search, gutter, gap;
  final double icon;

  /// Room around the results.
  final EdgeInsets results;

  /// Height of the row of key hints under a pointer and under a finger.
  final double foot, touchFoot;

  /// Rule above the key hints, a hairline without it.
  final BorderSide? footRule;
  final double noteInset, noteSize, noteLine;
  final FontWeight noteWeight;

  /// Whether the way out stands beside the title instead of the key hints.
  final bool closesAbove;

  /// Whether the way out is drawn without a frame.
  final bool quietClose;

  /// Type size of the shortcuts of the rows, if a menu sets them smaller.
  final double? shortcut;

  /// How headings differ from the key hints. Null draws them as in a menu.
  final TextStyle? heading;

  /// Room around such a heading. Null gives it the insets of a row.
  final EdgeInsets? headInset;

  double footer(BuildContext context) =>
      coarsePointer(context) ? touchFoot : foot;
}

/// Insets and type of dialogs, sheets and drawers.
class PanelLook {
  const PanelLook({
    required this.title,
    this.padding = const EdgeInsets.all(24),
    EdgeInsets? narrowPadding,
    this.sheetPadding,
    this.sheetSide,
    this.titleGap = 14,
    this.actionGap = 24,
    this.actionFoot,
    double? footGap,
    this.stack = 16,
    this.margin = 16,
    this.spacing = 10,
    this.titleBar = false,
    this.promptWidth = 420,
    this.dockWidth = double.infinity,
    this.drawerWidth,
    this.ownHeading = false,
    this.promptActions = a.WrapAlignment.end,
    this.message,
    this.symbolSize,
    this.handle = const Size(40, 4),
    this.handleCorners = BorderRadius.zero,
    this.handleInk,
  }) : narrowPadding = narrowPadding ?? padding,
       footGap = footGap ?? actionGap;

  final TextStyle title;

  /// Space around the content, and on phones.
  final EdgeInsets padding, narrowPadding;

  /// Space around the content of a sheet, where it differs from a dialog.
  final EdgeInsets? sheetPadding;

  /// Room left and right of the content of a sheet, where only that differs.
  final double? sheetSide;
  final double titleGap, actionGap, spacing;

  /// Space over the footer of a sheet or drawer.
  final double footGap;

  /// Space under the actions, where it differs from that around the content.
  final double? actionFoot;

  /// Between the parts of the content.
  final double stack;

  /// Least room between a dialog and the window.
  final double margin;

  /// The header spans the frame instead of standing inside [padding].
  final bool titleBar;

  /// Limit of alerts and confirmations.
  final double promptWidth;

  /// Limit of a panel along the top or bottom that sets no width of its own.
  final double dockWidth;

  /// Width of a drawer of the default size at the side of the window.
  final double? drawerWidth;

  /// A heading in the header of a sheet or drawer keeps the type of the page.
  final bool ownHeading;
  final a.WrapAlignment promptActions;

  /// Type of the plain words of an alert, where it differs from the page.
  final a.TextStyle? message;

  /// Size of the sign in an alert, which keeps its own unless it is set.
  final double? symbolSize;

  /// Grip at the top of a sheet, or null where the title bar is the grip.
  final Size? handle;
  final BorderRadius handleCorners;
  final Color? handleInk;
}

/// What only Flutter draws: floating surfaces, menu rows, tables, scrollbars,
/// the caret and tooltips. Each family keeps its values in its own file.
abstract class NativeLook {
  const NativeLook(this.theme);

  factory NativeLook.of(a.ArcaneTheme theme) =>
      switch (theme.colors.roles == null ? null : theme.controls.buttonStyle) {
        null => PlainLook(theme),
        a.ButtonStyleId.arcane => ArcaneLook(theme),
        a.ButtonStyleId.studio => StudioLook(theme),
        a.ButtonStyleId.ascii => AsciiLook(theme),
        a.ButtonStyleId.minimalism => MinimalismLook(theme),
        a.ButtonStyleId.win95 => Win95Look(theme),
        a.ButtonStyleId.neon => NeonLook(theme),
        a.ButtonStyleId.shadcn => ShadcnLook(theme),
        a.ButtonStyleId.neucomic => NeuComicLook(theme),
        a.ButtonStyleId.neubrutalism => NeubrutalismLook(theme),
        a.ButtonStyleId.knowledgeBase => KnowledgeBaseLook(theme),
      };

  static NativeLook from(BuildContext context) =>
      Theme.of(context).extension<LookTheme>()?.look ??
      const PlainLook(a.ArcaneTheme.shadcn);

  final a.ArcaneTheme theme;

  /// Roles of a skinned theme. [PlainLook] serves themes without them.
  a.ThemePalette get p => theme.colors.roles!;
  a.FontConfig get fonts => theme.typefaces;
  bool get dark => p.isDark;

  Paper paper(PaperKind kind);

  /// Paper of a dialog, or of a sheet on one edge of the window.
  Paper panelPaper(a.PanelPlacement placement, TextDirection direction) =>
      paper(
        placement == a.PanelPlacement.center
            ? PaperKind.dialog
            : PaperKind.sheet,
      );
  MenuLook menu({bool bar = false, bool contextual = false});

  /// The options of a select field, which a finger may find in other type.
  MenuLook options({bool touch = false}) => menu();

  /// The actions of a command palette.
  MenuLook get commands => menu();

  /// Frame around [rows] of a command palette. A rule closes them without one.
  Widget? commandList(Widget rows) => null;

  TableLook get table;
  ScrollbarLook get scrollbar;
  CaretLook get caret;
  PanelLook get panel;
  TextStyle get tooltip;

  /// Figures of running text. Controls set their own.
  List<FontFeature>? get figures => null;

  Color get barrier => const Color(0x80000000);

  /// Space between a trigger and the menu it opens.
  double get menuGap => 4;

  /// Least width of a menu, or of the menus in a bar.
  double menuWidth({bool bar = false}) => bar ? 208 : 160;

  /// Space between a row and the submenu it opens, and the least width of a row
  /// in there.
  ({double gap, double width}) get branch => (gap: 0, width: 0);

  /// Pointer from a popover or a [hint] to its speaker, and the room it needs.
  CustomPainter? tail(
    Paper paper,
    ValueGetter<Rect?> speaker, {
    required bool hint,
  }) => null;
  double get tailGap => 0;

  /// Rule between groups of menu rows.
  Widget get menuRule;

  /// Title over a group of menu rows.
  Widget menuHeading(String label, MenuLook rows, Color ink) => Padding(
    padding: rows.margin
        .add(rows.padding)
        .add(EdgeInsetsDirectional.only(start: rows.gutter ?? 0)),
    child: WholePixels.when(
      a.isBitmapFace(rows.text.fontFamily ?? ''),
      child: Text(
        label,
        style:
            rows.caption ??
            rows.text.copyWith(color: ink, fontWeight: rows.headWeight),
      ),
    ),
  );

  /// Labels of a menu with ticks or icons all start at the same edge.
  bool get alignsMenuLabels => false;

  /// Mark of a chosen row, and the arrow of a row that opens another menu.
  /// Both follow the [ink] of the row.
  Widget menuMark(bool radio, double size, Color ink) => LucideMark(
    radio ? a.ArcaneIcon.dot() : a.ArcaneIcon.check(),
    size: radio ? size + 2 : size,
    color: ink,
  );

  /// Keys that run a menu row, or a [cap] that stands for them in a palette.
  Widget shortcut(String keys, TextStyle style, {bool cap = false}) =>
      Text(keys, style: style);

  /// An icon that the theme draws itself, or null for the one of the set.
  Widget? drawn(a.ArcaneGlyph glyph, double size, Color? ink) => null;

  /// Whether the options of a select carry their check behind the label.
  bool get optionMarkLast => false;

  Widget submenuMark(Color ink) =>
      LucideMark(a.ArcaneIcon.chevronRight(), size: 14, color: ink);

  /// Whether the title of an alert takes the sign above its message.
  bool get titleSigns => false;
  Widget markedTitle(Widget title, String? sign) => title;

  /// Title row of a dialog, with room for its close button.
  Widget panelHeader(Widget? title, Widget? close) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: <Widget>[
      Expanded(
        child: title == null
            ? const SizedBox.shrink()
            : DefaultTextStyle.merge(style: panel.title, child: title),
      ),
      ?close,
    ],
  );

  /// The own header of a sheet or drawer as a band across its frame. Null
  /// keeps it inside the padding, where a title would stand.
  Widget? headerBand(Widget header, Widget? close) => null;

  /// A [header] with its close mark in the [room] of a band. The target of a
  /// finger reaches into that room.
  Widget headerRow(
    Widget header,
    Widget? close, {
    required EdgeInsetsDirectional room,
  }) => Builder(
    builder: (BuildContext context) {
      final double reach = close != null && coarsePointer(context)
          ? (44 - closeSize) / 2
          : 0;
      return Padding(
        padding: room.subtract(
          EdgeInsetsDirectional.fromSTEB(0, reach, reach, reach),
        ),
        child: Row(
          spacing: 12,
          children: <Widget>[
            Expanded(child: header),
            ?close,
          ],
        ),
      );
    },
  );

  /// Bounds of a popover or hover card. The lower one gives way to a width of
  /// its own.
  ({double least, double most}) get floatWidth => (least: 180, most: 360);

  /// A command palette whose rows reach the edges of its dialog. Null keeps the
  /// title and the insets of other dialogs.
  PaletteLook? get palette => null;

  /// The top of a command palette, or null where the search field comes first.
  Widget? paletteHead(Widget? title, Widget? close) => null;

  /// Cross in the corner of a dialog. The tap area extends past [size].
  double get closeSize => 32;

  /// Place of the cross inside a target for fingers.
  AlignmentGeometry get closeAlignment => Alignment.center;
  double get closeInset => 2;

  /// Focus ring around the cross, or null where the mark shows focus itself.
  CustomPainter? get closeRing => FocusRing.inside(
    theme,
    focusInk(theme.colors, paper(PaperKind.dialog).fill),
  );
  Widget closeMark(Set<WidgetState> states) =>
      LucideMark(a.ArcaneIcon.x(), size: 16);

  Widget panelActions(Widget actions) => actions;

  /// Whether the actions of a dialog share the width of its frame.
  bool fillsActions(BuildContext context) => false;
  Widget panelFooter(Widget footer) => footer;

  /// Mark at the top of a sheet that can be pulled.
  Widget? get sheetHandle => switch (panel.handle) {
    final Size handle => Container(
      width: handle.width,
      height: handle.height,
      decoration: BoxDecoration(
        color: panel.handleInk ?? paper(PaperKind.sheet).ink,
        borderRadius: panel.handleCorners,
      ),
    ),
    null => null,
  };

  /// Icon of an alert. [danger] is set when one of its actions destroys.
  Widget promptSign(Widget icon, {required bool danger}) => icon;

  /// Icon and message of an alert, one above the other.
  Widget prompt(Widget? icon, Widget message) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: <Widget>[
      ?icon,
      DefaultTextStyle.merge(textAlign: TextAlign.center, child: message),
    ],
  );

  TextStyle type(
    String font,
    double size, {
    double? line,
    int weight = 400,
    double tracking = 0,
    Color? color,
  }) => TextStyle(
    fontFamily: font == 'sans-serif' ? null : font,
    fontFamilyFallback: faceFallback(font),
    leadingDistribution: faceLeading(font),
    fontSize: size,
    height: line == null ? null : line / size,
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    letterSpacing: tracking,
    color: color,
    decoration: TextDecoration.none,
  );
}

/// Whether controls need a 44 px target for fingers.
bool coarsePointer(BuildContext context) =>
    switch (Theme.of(context).platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };

/// Marks a line without an editor, such as the foot of a page or a message.
/// Its controls keep the small type of the words beside them.
class QuietLine extends InheritedWidget {
  const QuietLine({this.isFoot = false, required super.child, super.key});
  final bool isFoot;

  static QuietLine? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<QuietLine>();

  @override
  bool updateShouldNotify(QuietLine oldWidget) => isFoot != oldWidget.isFoot;
}

/// Type of a control that is drawn at [size]. In the Studio family a finger
/// finds every control of a row in the type of the editors beside it.
double controlLetters(BuildContext context, a.ArcaneTheme theme, double size) {
  if (!isStudio(theme) || !coarsePointer(context)) return size;
  return switch (QuietLine.of(context)?.isFoot) {
    null => math.max(fingerLetters, size),
    true => size,
    false => math.max(theme.bodySize, size),
  };
}

const double fingerLetters = 16;

/// Whether a small control keeps a finger sized target around its paint. A
/// mouse finds it at the size it is painted, and the Studio family paints the
/// whole target.
bool keepsTapRoom(BuildContext context, a.ArcaneTheme theme) =>
    coarsePointer(context) && !isStudio(theme);

/// Shift [tone] toward [ink] until it reaches [ratio] on every surface.
Color legible(int tone, int ink, Iterable<int> surfaces, {double ratio = 4.5}) {
  for (int step = 0; step < 10; step++) {
    final int candidate = a.PaletteGenerator.blendColors(ink, tone, step / 10);
    if (surfaces.every(
      (int surface) => a.contrastRatio(candidate, surface) >= ratio,
    )) {
      return Color(candidate);
    }
  }
  return Color(ink);
}

/// Flat mix of two opaque colors.
Color mix(int color, int over, double amount) =>
    Color(a.PaletteGenerator.blendColors(color, over, amount));

/// Carries the look of the nearest theme to widgets that Flutter builds in
/// overlays and routes of its own.
class LookTheme extends ThemeExtension<LookTheme> {
  const LookTheme(this.look);
  final NativeLook look;

  @override
  LookTheme copyWith({NativeLook? look}) => LookTheme(look ?? this.look);

  @override
  LookTheme lerp(LookTheme? other, double t) =>
      t < .5 || other == null ? this : other;
}
