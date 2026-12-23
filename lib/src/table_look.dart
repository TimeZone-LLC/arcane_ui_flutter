import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show isStudio;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

/// Paper, rules and row states of a table. Metrics come from [a.TableFace].
class TableLook {
  const TableLook({
    required this.paper,
    required this.head,
    required this.headInk,
    required this.headLine,
    required this.line,
    required this.stripe,
    required this.picked,
    required this.pickedInk,
    this.hover,
    this.column,
    this.headArt,
    this.headFont,
    this.caption,
    this.keys,
    this.sortInk,
    this.ring,
    this.pickedDots,
    this.tapLine = false,
    this.printed = false,
    this.figures,
    this.ground,
    this.dashed = false,
    this.size,
    this.columnWidth,
    this.wrapInset = 0,
    this.fine = false,
  });

  final Paper paper;

  /// What shows through a paper without a fill.
  final Color? ground;
  final Color head, headInk, stripe, picked, pickedInk;

  /// Null where rows stay as they are under the pointer.
  final Color? hover;
  final BorderSide headLine, line;

  /// Drawn between columns, in place of the line between rows.
  final BorderSide? column;

  /// Drawn over each cell of the header.
  final EdgeArt? headArt;

  /// Family of the header when it differs from the body.
  final String? headFont;

  /// Type of the header, which is then set in capitals, and of the keys beside
  /// values.
  final TextStyle? caption;

  /// Type of the keys beside values where it is not the semibold of the page.
  final TextStyle? keys;

  /// Sortable title under the pointer. It keeps the ink of the header when this
  /// is null.
  final Color? sortInk;

  /// Focus ring around a sort button.
  final Color? ring;

  /// Dots that rise over a picked row.
  final Color? pickedDots;

  /// Marks a sortable title with a [TapLine] and a ring that stands clear.
  final bool tapLine;

  /// Set like a table in a book: headings in small capitals, close rows.
  final bool printed;
  final List<FontFeature>? figures;

  /// Rows are ruled off in dashes.
  final bool dashed;

  /// Text size of the cells. Null takes the size of the page.
  final double? size;

  /// Least width of a column. Null takes the one of [a.TableFace].
  final double? columnWidth;

  /// Room above and below the words of a cell.
  final double wrapInset;

  /// Fills and rules of the rows end on whole device pixels.
  final bool fine;

  /// Rules above and below take the place of a frame.
  bool get ruled => paper.shape.art is RuleArt;

  Border rule({
    BorderSide top = BorderSide.none,
    BorderSide bottom = BorderSide.none,
  }) => ruled
      ? PixelBorder(top: top, bottom: bottom)
      : Border(top: top, bottom: bottom);

  /// The rule under a row.
  Decoration foot(Color? fill) => dashed
      ? ShapeDecoration(
          color: fill,
          shape: PaperShape(art: _DashedFoot(line)),
        )
      : band(fill, line);

  /// Ground of a row over the [foot] that parts it from the next one.
  Decoration band(Color? fill, [BorderSide foot = BorderSide.none]) => fine
      ? PixelBlock(fill ?? const Color(0x00000000), foot: foot)
      : BoxDecoration(
          color: fill,
          border: rule(bottom: foot),
        );

  TextStyle title(a.TableFace? face, a.ArcaneTheme theme) =>
      caption?.copyWith(color: headInk) ??
      TextStyle(
        fontFamily: headFont ?? theme.font,
        fontFamilyFallback: faceFallback(headFont ?? theme.font),
        leadingDistribution: faceLeading(headFont),
        fontSize: face?.headerSize ?? 16,
        height: headArt == null ? null : 16 / 14,
        fontWeight: FontWeight.values[(face?.headerWeight ?? 600) ~/ 100 - 1],
        color: headInk,
        letterSpacing: printed ? .4 : null,
        fontFeatures: printed
            ? const <FontFeature>[FontFeature.enable('smcp')]
            : null,
      );
}

class _DashedFoot extends EdgeArt {
  const _DashedFoot(this.line);
  final BorderSide line;

  @override
  EdgeInsets get insets => EdgeInsets.only(bottom: line.width);

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) {
    canvas.save();
    canvas.translate(0, size.height - line.width);
    CellRulePainter(
      line.color,
      weight: line.width,
      dash: 3,
      gap: 3,
    ).paint(canvas, Size(size.width, line.width));
    canvas.restore();
  }

  @override
  bool operator ==(Object other) => other is _DashedFoot && other.line == line;

  @override
  int get hashCode => line.hashCode;
}

/// The framed region that scrolls a table sideways.
class TableRegion extends StatelessWidget {
  const TableRegion({required this.look, required this.child, super.key});
  final TableLook look;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PaperSurface(
      paper: look.paper,
      style: DefaultTextStyle.of(context).style
          .copyWith(fontSize: look.size, fontFeatures: look.figures),
      child: ClipRRect(borderRadius: look.paper.shape.corners, child: child),
    );
  }
}

enum TableRowState { plain, striped, picked }

class TableRowFace extends StatefulWidget {
  const TableRowFace({
    required this.look,
    required this.child,
    this.header = false,
    this.state = TableRowState.plain,
    this.ruled = true,
    this.columns = const <double>[],
    super.key,
  });

  final TableLook look;
  final Widget child;
  final bool header, ruled;
  final TableRowState state;

  /// Where a column ends, as shares of the width of the row.
  final List<double> columns;

  @override
  State<TableRowFace> createState() => _TableRowFaceState();
}

class _TableRowFaceState extends State<TableRowFace> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    final TableLook look = widget.look;
    final BorderSide? column = look.column;
    final Widget cells = column == null || widget.columns.isEmpty
        ? widget.child
        : CustomPaint(
            foregroundPainter: _ColumnRules(
              column,
              widget.columns,
              Directionality.of(context),
            ),
            child: widget.child,
          );
    if (widget.header) {
      return DecoratedBox(
        decoration: look.band(look.head, look.headLine),
        child: cells,
      );
    }
    final bool picked = widget.state == TableRowState.picked;
    final Color? fill = picked
        ? look.picked
        : hovered && look.hover != null
        ? look.hover
        : widget.state == TableRowState.striped
        ? look.stripe
        : null;
    final Color? dots = picked ? look.pickedDots : null;
    Widget row = DecoratedBox(
      decoration: widget.ruled && column == null
          ? look.foot(dots == null ? fill : null)
          : look.band(dots == null ? fill : null),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: picked ? look.pickedInk : null),
        child: cells,
      ),
    );
    if (dots != null) {
      row = DecoratedBox(
        decoration: InkBox(
          fill: look.picked,
          line: look.picked,
          edge: ComicEdge.none,
          dots: ComicDots.rising,
          dot: dots,
          radius: 0,
        ),
        child: row,
      );
    }
    return MouseRegion(
      opaque: false,
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: row,
    );
  }
}

class _ColumnRules extends CustomPainter {
  const _ColumnRules(this.line, this.ends, this.direction);
  final BorderSide line;
  final List<double> ends;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final PixelGrid grid = PixelGrid(canvas);
    final Paint pen = Paint()..color = line.color;
    for (final double end in ends) {
      final double x =
          size.width * (direction == TextDirection.ltr ? end : 1 - end);
      canvas.drawRect(grid.down(x, 0, size.height, line.width), pen);
    }
  }

  @override
  bool shouldRepaint(_ColumnRules old) =>
      old.line != line ||
      old.direction != direction ||
      !listEquals(old.ends, ends);
}

/// Title of a column. A sortable one is a button in the type of the header.
class TableTitle extends StatelessWidget {
  const TableTitle(
    this.heading, {
    required this.look,
    required this.style,
    super.key,
  });
  final a.Widget heading;
  final TableLook look;
  final TextStyle style;

  static bool _touched(Set<WidgetState> states) =>
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.pressed);

  Color _ink(a.ArcaneTheme theme, Set<WidgetState> states) {
    if (!_touched(states)) return look.headInk;
    if (look.printed) return look.pickedInk;
    if (look.sortInk case final Color lit) {
      return states.contains(WidgetState.pressed) ? look.pickedInk : lit;
    }
    return theme.controls.buttonStyle == a.ButtonStyleId.shadcn
        ? Color(theme.colors.ink)
        : look.headInk;
  }

  /// What lies behind the words of a sort button, and the ring around them.
  /// Null leaves both to the button theme.
  ButtonLayerBuilder? _surface(a.ArcaneTheme theme) {
    if (look.printed || inkFeedback(theme)) {
      return buttonFeedback(
        theme,
        a.ButtonVariant.ghost,
        words: true,
        ringOutset: 6,
      );
    }
    final a.ButtonStyleId style = theme.controls.buttonStyle;
    if (style == a.ButtonStyleId.shadcn) return bareSurface;
    final bool comic = look.pickedDots != null;
    if (!comic && !look.tapLine && look.ring == null) return null;
    return (_, Set<WidgetState> states, Widget? child) {
      final bool held = states.contains(WidgetState.pressed);
      return CustomPaint(
        painter: look.tapLine && _touched(states)
            ? TapLine(look.headInk, held ? 5 : 3)
            : look.sortInk != null && held
            ? _HeldTitle(look.sortInk!)
            : null,
        foregroundPainter: !states.ringed
            ? null
            : comic
            ? focusMark(theme, fill: look.head, ground: look.head, radius: 2)
            : FocusRing.around(
                theme,
                color: look.ring ?? look.headInk,
                radius: switch (style) {
                  a.ButtonStyleId.arcane => 4,
                  a.ButtonStyleId.studio => 2,
                  _ => 0,
                },
              ),
        child: child,
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    String shown(String text) =>
        look.caption == null ? text : text.toUpperCase();
    Widget placed(Text title) =>
        WholePixels.when(a.isBitmapFace(style.fontFamily!), child: title);
    final a.ArcaneTheme theme = NativeLook.from(context).theme;
    final bool quiet = theme.controls.buttonStyle == a.ButtonStyleId.shadcn;
    // Their ink answers alone.
    final bool plain = quiet || isStudio(theme);
    final ButtonLayerBuilder? surface = _surface(theme);
    return switch (heading) {
      final a.Button sort => TextButton(
        clipBehavior: Clip.none,
        onPressed: sort.onPressed,
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.zero),
          minimumSize: WidgetStatePropertyAll<Size>(
            coarsePointer(context)
                ? const Size(44, 44)
                : Size(24, 24 - (look.headArt?.insets.vertical ?? 0)),
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          splashFactory: NoSplash.splashFactory,
          overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          backgroundColor: const WidgetStatePropertyAll<Color>(
            Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (Set<WidgetState> states) => _ink(theme, states),
          ),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(),
          ),
          side: surface != null || look.ruled
              ? null
              : WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) => states.ringed
                      ? BorderSide(color: look.headInk, width: 2)
                      : BorderSide.none,
                ),
          backgroundBuilder: surface,
          foregroundBuilder: !quiet
              ? null
              : (_, Set<WidgetState> states, Widget? child) =>
                    textFeedback(theme, states, child!),
          textStyle: WidgetStateProperty.resolveWith(
            (Set<WidgetState> states) => style.copyWith(
              color: look.printed ? null : style.color,
              decoration: _touched(states) && !look.tapLine && !plain
                  ? TextDecoration.underline
                  : TextDecoration.none,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: <Widget>[
            Flexible(
              child: placed(
                Text(
                  shown(sort.label ?? ''),
                  semanticsLabel: sort.accessibleName,
                ),
              ),
            ),
            if (sort.icon case final a.ArcaneGlyph mark?)
              LucideMark(mark, size: quiet ? 14 : mark.size.pixels),
          ],
        ),
      ),
      a.Text(:final String data) => placed(
        Text(shown(data), semanticsLabel: data, style: style),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// Tint of a title that is held down, clear of its letters.
class _HeldTitle extends CustomPainter {
  const _HeldTitle(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromLTRBR(
      -4,
      0,
      size.width + 4,
      size.height,
      const Radius.circular(2),
    ),
    Paint()..color = ink.withValues(alpha: .2),
  );

  @override
  bool shouldRepaint(_HeldTitle old) => ink != old.ink;
}
