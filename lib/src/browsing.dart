import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/rules.dart';
import 'package:arcane_ui_flutter/src/scrollbar.dart';
import 'package:arcane_ui_flutter/src/shares.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:arcane_ui_flutter/src/tab_art.dart';
import 'package:arcane_ui_flutter/src/text_chrome.dart' show typeAhead;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollCacheExtent;
import 'package:flutter/services.dart';

class NativeTabBar extends StatefulWidget {
  final a.ArcaneTabBar bar;
  final Widget Function(a.Widget) render;
  final a.ArcaneTheme theme;
  final bool disabled;
  const NativeTabBar(
    this.bar,
    this.render,
    this.theme, {
    this.disabled = false,
    super.key,
  });
  @override
  State<NativeTabBar> createState() => _Tabs();
}

class _Tabs extends State<NativeTabBar> {
  final nodes = <FocusNode>[];

  /// NeuComic draws the chosen tab open on the line of the strip, so its tabs
  /// cannot stand in a second row.
  bool get oneRow =>
      widget.theme.controls.buttonStyle == a.ButtonStyleId.neucomic;

  /// Width of the strip when it last looked for its selected tab.
  double? _span;

  @override
  void didUpdateWidget(NativeTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bar.active != widget.bar.active) revealSelected();
  }

  @override
  void dispose() {
    for (final node in nodes) {
      node.dispose();
    }
    super.dispose();
  }

  void revealSelected([Duration? duration]) {
    if (!oneRow) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.bar.active >= 0) {
        reveal(widget.bar.active, duration);
      }
    });
  }

  /// Brings a tab that is out of sight to the middle of a strip that scrolls.
  void reveal(int index, [Duration? duration]) {
    final BuildContext? tab = nodes[index].context;
    final RenderObject? box = tab?.findRenderObject();
    if (tab == null || box == null) return;
    final ScrollPosition? strip = Scrollable.maybeOf(
      tab,
      axis: Axis.horizontal,
    )?.position;
    if (strip == null) return;
    final RenderAbstractViewport view = RenderAbstractViewport.of(box);
    if (strip.pixels <= view.getOffsetToReveal(box, 0).offset &&
        strip.pixels >= view.getOffsetToReveal(box, 1).offset) {
      return;
    }
    strip.ensureVisible(
      box,
      alignment: .5,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : duration ?? widget.theme.transitions.base.duration,
    );
  }

  KeyEventResult handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final from = nodes.indexWhere((n) => n.hasFocus);
    if (from < 0) return KeyEventResult.ignored;
    final key = {
      LogicalKeyboardKey.arrowRight: 'ArrowRight',
      LogicalKeyboardKey.arrowLeft: 'ArrowLeft',
      LogicalKeyboardKey.home: 'Home',
      LogicalKeyboardKey.end: 'End',
    }[event.logicalKey];
    if (key == null) return KeyEventResult.ignored;
    final next = widget.bar.destination(
      from,
      key,
      rtl: Directionality.of(context) == TextDirection.rtl,
    );
    if (next == null) return KeyEventResult.ignored;
    nodes[next].requestFocus();
    widget.bar.select(next);
    if (oneRow) reveal(next);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final bar = widget.bar;
    while (nodes.length > bar.tabs.length) {
      nodes.removeLast().dispose();
    }
    while (nodes.length < bar.tabs.length) {
      nodes.add(FocusNode());
    }
    if (nodes.isEmpty) return const SizedBox.shrink();
    final active = bar.active;
    final tabStop = bar.tabStop;
    final face = TabFace.resolve(widget.theme);
    // The uprights of neighbouring tabs share one stroke.
    final double gap = face != null && face.ruled && bar.panel == null
        ? -1
        : face?.gap ?? 8;
    // Room for a slab below the ledge of the row before it.
    final double runGap = face != null && face.brutal ? 10 : math.max(0, gap);
    final palette = widget.theme.colors;
    final tabButtons = <Widget>[];
    for (final (i, item) in bar.tabs.indexed) {
      final selected = i == active;
      final bool disabled = widget.disabled || item.disabled;
      final variant = selected
          ? a.ButtonVariant.primary
          : a.ButtonVariant.outline;
      final press = disabled
          ? null
          : () {
              bar.select(i);
              if (oneRow) reveal(i);
            };
      nodes[i].skipTraversal = i != tabStop;
      Widget button = Semantics(
        role: SemanticsRole.tab,
        container: true,
        selected: selected,
        enabled: !disabled,
        label: item.caption,
        onTap: press,
        excludeSemantics: true,
        child: OutlinedButton(
          focusNode: nodes[i],
          onPressed: press,
          // A slab and a focus ring stand outside their tab, a ribbon hangs
          // from above and a line runs on to the end of the strip.
          clipBehavior:
              face != null &&
                  (face.brutal ||
                      face.book ||
                      face.shadcn ||
                      face.neon ||
                      face.studio)
              ? Clip.none
              : null,
          style: face == null
              ? OutlinedButton.styleFrom(
                  overlayColor: Colors.transparent,
                  minimumSize: Size(
                    widget.theme.targetSize,
                    widget.theme.targetSize,
                  ),
                  backgroundBuilder: buttonFeedback(
                    widget.theme,
                    variant,
                    borderWidth: 1,
                  ),
                  backgroundColor: Color(palette.fill(variant)),
                  foregroundColor: Color(palette.foreground(variant)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(widget.theme.radius),
                  ),
                  side: BorderSide(
                    color: Color(selected ? palette.accent : palette.muted),
                  ),
                )
              : face.brutal
              ? _ledgeButton(
                  face,
                  widget.theme,
                  selected,
                  coarsePointer(context),
                )
              : _tabButton(
                  face,
                  widget.theme,
                  selected,
                  coarsePointer(context),
                  panel: bar.panel != null,
                ),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: switch (face) {
              TabFace(shadcn: true) => 6,
              TabFace(studio: true) => face.denseGap,
              _ => 8,
            },
            children: [
              if (item.icon case final a.ArcaneGlyph glyph)
                fitGlyph(
                  glyph,
                  face?.shadcn == true ? 16 : face?.listGlyph,
                  widget.render,
                ),
              if (item.badge case final String count
                  when face != null && face.tallies)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: face.tallyGap,
                  children: <Widget>[
                    Flexible(child: Text(item.label)),
                    Text(
                      count,
                      style: TextStyle(
                        fontSize: face.tallySize,
                        color: Color(face.tallyInk),
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                )
              else
                WholePixels.when(
                  face?.classic == true,
                  child: Text(
                    item.caption,
                    style: face != null && face.classic && disabled
                        ? engraved(face.palette)
                        : null,
                  ),
                ),
            ],
          ),
        ),
      );
      if (selected && face != null && face.shadcn) {
        button = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(face.radius),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x0d000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
          child: button,
        );
      }
      if (disabled &&
          face != null &&
          (face.arcane || face.comic || face.neon || face.shadcn)) {
        button = Opacity(opacity: .6, child: button);
      }
      if (face != null && face.marker > 0 && face.crumbles) {
        final double end = face.horizontal(true) / 2;
        button = Stack(
          fit: StackFit.passthrough,
          children: <Widget>[
            button,
            if (selected)
              Positioned(
                left: end,
                right: end,
                bottom: 0,
                height: face.marker,
                child: IgnorePointer(
                  child: PixelRun(ink: Color(face.palette.mark)),
                ),
              ),
          ],
        );
      }
      tabButtons.add(button);
    }
    // A tab has to be a direct child of the bar, so a strip that scrolls goes
    // around the bar.
    Widget group(Widget child) => Semantics(
      role: SemanticsRole.tabBar,
      container: true,
      explicitChildNodes: true,
      label: bar.label,
      child: child,
    );
    // The rule under the tabs is at least as wide as the span.
    Widget strip(List<Widget> tabs, double span) {
      if (face != null && face.classic) {
        return ClassicTabStrip(
          palette: face.palette,
          chosen: active,
          tabs: tabs,
        );
      }
      final Wrap rows = Wrap(
        spacing: gap,
        runSpacing: runGap,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: tabs,
      );
      return face != null && face.ascii
          ? _characterStrip(face, active, rows)
          : _strip(face, span, oneRow ? group(rows) : rows);
    }

    final Widget tabs = Focus(
      canRequestFocus: false,
      includeSemantics: false,
      onKeyEvent: handleKey,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints bounds) {
          final double span = bounds.hasBoundedWidth ? bounds.maxWidth : 0;
          final bool fills = bar.fill && bounds.hasBoundedWidth;
          final double frame = switch (face) {
            null => 0,
            TabFace(brutal: true) => face.shadowOffset,
            TabFace(ascii: true) => 2 * _bleed,
            TabFace(classic: true) => 4,
            _ => 2 * (face.inset + face.frame),
          };
          final double room = math.max(0, span - frame);
          final List<List<double>> rows = fills
              ? _fillRows(
                  _tabNeeds(context, face, bar.tabs),
                  room,
                  gap,
                  exact: face?.classic == true,
                )
              : const <List<double>>[];
          if (oneRow && rows.length != 1) {
            if (span != _span) {
              _span = span;
              revealSelected(Duration.zero);
            }
            return _strip(
              face,
              span,
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: group(
                  Row(
                    spacing: gap,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: tabButtons,
                  ),
                ),
              ),
            );
          }
          if (!fills) {
            return strip(
              tabButtons,
              bar.panel != null || face?.studio == true ? span : 0,
            );
          }
          return strip(<Widget>[
            for (final (int i, double width)
                in rows.expand((List<double> row) => row).indexed)
              SizedBox(
                width: face?.classic == true && i == active
                    ? width + ClassicTabStrip.overhang * 2
                    : width,
                child: tabButtons[i],
              ),
          ], span);
        },
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: bar.panelGap ?? face?.panelGap ?? 16,
      children: [
        if (oneRow) tabs else group(tabs),
        if (bar.panel != null && active >= 0)
          Semantics(
            role: SemanticsRole.tabPanel,
            container: true,
            label: bar.tabs[active].caption,
            child: KeyedSubtree(
              key: ValueKey(active),
              child: face != null && face.classic
                  ? classicTabSheet(face.palette, widget.render(bar.panel!))
                  : face != null && face.book
                  ? indexTabSheet(
                      Color(face.fill(true)),
                      Color(face.border(true)),
                      widget.render(bar.panel!),
                    )
                  : widget.render(bar.panel!),
            ),
          ),
      ],
    );
  }
}

/// The rule under a row of character tabs starts before the first of them.
const double _bleed = 12;

Widget _characterStrip(TabFace face, int active, Wrap rows) => Container(
  width: double.infinity,
  padding: const EdgeInsets.symmetric(horizontal: _bleed),
  child: RuledTabs(
    selected: active,
    ink: Color(face.palette.border),
    bleed: _bleed,
    child: rows,
  ),
);

/// Room that each name needs at the size the reader set.
List<double> _tabNeeds(
  BuildContext context,
  TabFace? face,
  List<a.ArcaneTabBarItem> tabs,
) {
  final TextScaler scaler = MediaQuery.textScalerOf(context);
  final double inset = switch (face) {
    // The padding and the line of a button in high contrast.
    null => 24 + 1,
    TabFace(ascii: true) => face.horizontal(true),
    TabFace(comic: true) => face.horizontal(true) + 4,
    _ => face.horizontal(true) + face.edge,
  };
  final TextPainter pen = TextPainter(
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  );
  final List<double> needs = <double>[
    for (final a.ArcaneTabBarItem tab in tabs)
      () {
        pen
          ..text = TextSpan(
            text: tab.caption,
            style: face == null
                ? Theme.of(context).textTheme.labelLarge
                : TextStyle(
                    fontFamily: face.font,
                    fontFamilyFallback: faceFallback(face.font),
                    fontSize: face.fontSize,
                    letterSpacing: face.comic ? .3 : 0,
                    fontWeight: FontWeight.values[face.weight(true) ~/ 100 - 1],
                  ),
          )
          ..layout();
        final double mark = tab.icon == null
            ? 0
            : scaler.scale(face?.listGlyph ?? 20) + 8;
        return math.max(100.0, pen.width.ceilToDouble() + mark + 2 * inset);
      }(),
  ];
  pen.dispose();
  return needs;
}

/// The widths of the tabs in each row of a bar that is [room] wide. [exact]
/// rows end on its edge, the others up to a pixel for each tab before it.
List<List<double>> _fillRows(
  List<double> needs,
  double room,
  double gap, {
  required bool exact,
}) {
  final List<List<double>> rows = <List<double>>[];
  double used = 0;
  for (final double need in needs) {
    if (rows.isEmpty || used + gap + need > room) {
      rows.add(<double>[]);
      used = -gap;
    }
    rows.last.add(math.min(need, room));
    used += gap + need;
  }
  return <List<double>>[
    for (final List<double> row in rows)
      () {
        final double free = room - gap * (row.length - 1);
        final List<double> widths = <double>[
          for (final double share in evenShares(row, free))
            share.floorToDouble(),
        ];
        if (exact) {
          widths.last = widths
              .take(widths.length - 1)
              .fold(free, (double rest, double width) => rest - width);
        }
        return widths;
      }(),
  ];
}

Widget _strip(TabFace? face, double span, Widget child) {
  if (face == null) return child;
  if (face.brutal) {
    // Every tab draws the ledge of its row, which ends with the strip.
    return ClipRect(
      child: Padding(
        padding: EdgeInsetsDirectional.only(end: face.shadowOffset),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: child,
        ),
      ),
    );
  }
  if (face.book) return indexTabStrip(Color(face.border(true)), child);
  if (face.ruled) {
    // The rule runs on past the last tab, under the full width of the panel.
    final Widget strip = DecoratedBox(
      decoration: BoxDecoration(
        border: PixelBorder(bottom: BorderSide(color: Color(face.rule))),
      ),
      child: child,
    );
    return span > 0
        ? SizedBox(width: span, child: strip)
        : Align(alignment: AlignmentDirectional.centerStart, child: strip);
  }
  if (face.studio) {
    // Every tab draws the line of its row, which ends with the strip.
    return ClipRect(
      child: ColoredBox(
        color: Color(face.frameFill),
        child: SizedBox(width: span > 0 ? span : null, child: child),
      ),
    );
  }
  if (face.arcane) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Stack(
        children: <Widget>[
          // The ground the marked tab stands on.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 1,
            child: ColoredBox(color: Color(face.outlineInk)),
          ),
          child,
        ],
      ),
    );
  }
  return Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      constraints: BoxConstraints(minWidth: face.comic ? span : 0),
      padding: EdgeInsets.all(face.inset),
      decoration: BoxDecoration(
        color: Color(face.frameFill),
        borderRadius: BorderRadius.circular(face.frameRadius),
        border: face.frame > 0
            ? Border.all(
                color: Color(
                  face.neon ? face.palette.controlLine : face.palette.border,
                ),
                width: face.frame,
              )
            : face.comic
            ? Border(
                bottom: BorderSide(color: Color(face.palette.border), width: 3),
              )
            : null,
      ),
      child: child,
    ),
  );
}

/// The line below a tab and the rest of its row. The bar of the current tab
/// covers the part under it.
class _LinedTab extends CustomPainter {
  const _LinedTab({
    required this.line,
    required this.bar,
    required this.weight,
    required this.rtl,
  });

  final Color line;
  final Color? bar;
  final double weight;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..isAntiAlias = false;
    canvas.drawRect(
      Rect.fromLTRB(
        rtl ? -4096 : 0,
        size.height - 1,
        rtl ? size.width : 4096,
        size.height,
      ),
      paint..color = line,
    );
    if (bar case final Color bar) {
      canvas.drawRect(
        Rect.fromLTRB(0, size.height - weight, size.width, size.height),
        paint..color = bar,
      );
    }
  }

  @override
  bool shouldRepaint(_LinedTab old) =>
      line != old.line ||
      bar != old.bar ||
      weight != old.weight ||
      rtl != old.rtl;
}

/// A tab that stands on the ledge of its row, with a slab at its side.
class _LedgeTab extends CustomPainter {
  const _LedgeTab({
    required this.fill,
    required this.line,
    required this.slab,
    required this.ledge,
    required this.edge,
    required this.depth,
    this.ring,
  });

  final Color fill, line, slab, ledge;
  final double edge, depth;
  final Color? ring;

  @override
  void paint(Canvas canvas, Size size) {
    // Tabs of one row repeat its ledge. Soft edges would add up.
    final Paint paint = Paint()..isAntiAlias = false;
    void box(Rect rect, Color color) =>
        canvas.drawRect(rect, paint..color = color);
    final double floor = size.height - edge;
    if (depth > 0) {
      box(Rect.fromLTRB(depth, depth, size.width + depth, floor), slab);
    }
    box(Rect.fromLTRB(0, 0, size.width, floor), line);
    box(Rect.fromLTRB(edge, edge, size.width - edge, floor), fill);
    // The strip clips the ledge at both ends.
    box(Rect.fromLTRB(-4096, floor, 4096, size.height), ledge);
    if (ring case final Color ring) {
      FocusRing(ring, 0, edge + 2, width: 2).paint(canvas, size);
    }
  }

  @override
  bool shouldRepaint(_LedgeTab old) =>
      fill != old.fill ||
      line != old.line ||
      slab != old.slab ||
      ledge != old.ledge ||
      edge != old.edge ||
      depth != old.depth ||
      ring != old.ring;
}

/// Fill, ink and line of a tab in its present state.
({Color fill, Color ink, Color line}) _ledgePaint(
  TabFace face,
  bool selected,
  Set<WidgetState> states,
) {
  final bool on =
      selected ||
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.pressed);
  final Color ink = Color(face.ink(on));
  if (states.contains(WidgetState.disabled)) {
    final Color faint = Color.lerp(Color(face.palette.background), ink, .55)!;
    return (fill: Color(face.fill(on)), ink: faint, line: faint);
  }
  return (fill: Color(face.fill(on)), ink: ink, line: Color(face.border(on)));
}

ButtonStyle _ledgeButton(
  TabFace face,
  a.ArcaneTheme theme,
  bool selected,
  bool touch,
) {
  return _tabButton(face, theme, selected, touch).copyWith(
    backgroundColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
    side: const WidgetStatePropertyAll<BorderSide>(BorderSide.none),
    foregroundColor: WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) => _ledgePaint(face, selected, states).ink,
    ),
    backgroundBuilder: (_, Set<WidgetState> states, Widget? child) {
      final ({Color fill, Color ink, Color line}) paint = _ledgePaint(
        face,
        selected,
        states,
      );
      return CustomPaint(
        painter: _LedgeTab(
          fill: paint.fill,
          line: paint.line,
          slab: states.contains(WidgetState.disabled)
              ? paint.line
              : Color(face.shadow),
          ledge: Color(face.outlineInk),
          edge: face.edge,
          depth: states.contains(WidgetState.pressed) ? 0 : face.shadowOffset,
          ring: states.ringed ? paint.ink : null,
        ),
        child: child,
      );
    },
  );
}

ButtonStyle _tabButton(
  TabFace face,
  a.ArcaneTheme theme,
  bool selected,
  bool touch, {
  bool panel = false,
}) {
  final double height = face.book
      ? math.max(touch ? 44 : 0, face.height(selected))
      : math.max(touch ? 44 : 0, face.height(false)) + face.rise(selected);
  final BorderSide border =
      face.edge == 0 || face.book || face.ascii || face.comic
      ? BorderSide.none
      : BorderSide(color: Color(face.border(selected)), width: face.edge);
  final bool answers =
      face.studio ||
      face.ascii ||
      face.shadcn ||
      face.ruled ||
      (face.book || face.neon) && !selected;
  return OutlinedButton.styleFrom(
    animationDuration: face.studio ? Duration.zero : null,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.standard,
    elevation: 0,
    minimumSize: Size(0, height),
    padding: face.comic
        ? EdgeInsets.fromLTRB(
            face.horizontal(selected) + 4,
            a.ComicPrint.tabHead,
            face.horizontal(selected) + 4,
            0,
          )
        : EdgeInsets.symmetric(
            horizontal:
                face.horizontal(selected) + (face.ascii ? 0 : face.edge),
            // Enlarged labels stay clear of the lamp.
            vertical: face.neon ? 7 : 0,
          ),
    // The border is painted last, so the ring goes inside it.
    backgroundBuilder: (BuildContext context, states, child) => face.comic
        ? _comicTab(face, theme.colors, selected, states, child!)
        : CustomPaint(
            painter: face.neon
                ? NeonLamp(face.palette, on: selected)
                : face.classic
                ? ClassicTab(face.palette, selected: selected)
                : face.book
                ? IndexTab(
                    fill: Color(
                      face.fill(
                        selected || states.contains(WidgetState.hovered),
                      ),
                    ),
                    line: Color(face.border(selected)),
                    foot: selected ? null : Color(face.border(true)),
                    ribbon: selected ? Color(face.palette.primary) : null,
                    ribbonLength: states.contains(WidgetState.hovered)
                        ? 25
                        : 19,
                    held: states.contains(WidgetState.pressed),
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  )
                // Without a panel below, the choices stand on a ruler.
                : face.ruled && !panel
                ? Uprights(Color(face.rule), 8)
                : face.studio
                ? _LinedTab(
                    line: Color(face.outlineInk),
                    bar: selected ? Color(face.markerInk) : null,
                    weight: face.marker,
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  )
                : null,
            foregroundPainter: states.ringed
                ? _tabRing(face, theme, selected)
                : null,
            child: face.ruled
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      border: PixelBorder(
                        bottom: _tabRule(face, selected, states),
                      ),
                    ),
                    child: child,
                  )
                : face.shadcn && states.contains(WidgetState.pressed)
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      color: heldWash(theme),
                      borderRadius: BorderRadius.circular(face.radius),
                    ),
                    child: child,
                  )
                : child,
          ),
    backgroundColor: Color(face.fill(selected)),
    foregroundColor: Color(face.ink(selected)),
    disabledForegroundColor: Color(face.ink(selected)),
    overlayColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    shape: RoundedRectangleBorder(
      borderRadius: face.arcane
          ? BorderRadius.vertical(top: Radius.circular(face.radius))
          : BorderRadius.circular(face.radius),
    ),
    side: border,
    textStyle: TextStyle(
      fontFamily: face.font,
      fontFamilyFallback: faceFallback(face.font),
      leadingDistribution: faceLeading(face.font),
      fontSize: face.fontSize,
      letterSpacing: face.comic ? .3 : 0,
      fontWeight: FontWeight.values[face.weight(selected) ~/ 100 - 1],
      height: face.lineHeight / face.fontSize,
    ),
  ).copyWith(
    foregroundColor: face.comic
        ? comicInk(face.inks, Color(face.ink(selected)))
        : answers
        ? WidgetStateProperty.resolveWith(
            (states) => _tabInk(face, selected, states),
          )
        : null,
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      final bool hover = states.contains(WidgetState.hovered);
      final bool held = states.contains(WidgetState.pressed);
      return Color(
        face.classic || face.book || face.ascii || face.comic
            ? 0
            : face.ruled
            ? (hover ? face.palette.accent : 0)
            : face.neon || face.studio
            ? face.fill(selected, hover: hover, held: held)
            : !face.shadcn && (held || hover && !selected)
            ? face.palette.muted
            : face.fill(selected),
      );
    }),
    side: !face.neon
        ? null
        : WidgetStateProperty.resolveWith(
            (states) => BorderSide(
              color: Color(
                states.contains(WidgetState.hovered) ||
                        states.contains(WidgetState.pressed)
                    ? face.palette.ring
                    : face.border(selected),
              ),
              width: face.edge,
            ),
          ),
  );
}

CustomPainter _tabRing(TabFace face, a.ArcaneTheme theme, bool selected) {
  if (face.neon) {
    return NeonRing(Color(face.palette.ring), radius: face.radius, gap: 0);
  }
  if (face.classic) {
    return DottedFocus(Color(face.palette.foreground), inset: 4);
  }
  if (face.shadcn) return FocusRing.around(theme, radius: face.radius);
  if (face.studio) {
    return studioRing(theme, fill: Color(face.fill(selected)), joined: true);
  }
  return FocusRing(
    focusInk(
      theme.colors,
      Color.alphaBlend(
        Color(face.fill(selected)),
        Color(theme.colors.background),
      ),
    ),
    math.max(0, face.radius - face.edge),
    face.edge,
    width: 2,
    dashed: face.ascii,
  );
}

/// Ink of the tabs that answer to the pointer in their letters.
Color _tabInk(TabFace face, bool selected, Set<WidgetState> states) {
  final a.ThemePalette p = face.palette;
  final Color rest = Color(face.ink(selected));
  final bool hover = states.contains(WidgetState.hovered);
  final bool held = states.contains(WidgetState.pressed);
  if (face.shadcn) return hover || held ? Color(face.ink(true)) : rest;
  if (face.neon) return hover || held ? Color(p.foreground) : rest;
  if (states.contains(WidgetState.disabled)) {
    return face.ascii ? Color(p.mutedForeground) : rest.withValues(alpha: .6);
  }
  if (face.ascii && held) return Color(p.success);
  if (!hover) return rest;
  return Color(
    face.ascii
        ? p.primary
        : face.ruled
        ? face.ruleOn
        : p.foreground,
  );
}

Widget _comicTab(
  TabFace face,
  a.Palette colors,
  bool selected,
  Set<WidgetState> states,
  Widget label,
) {
  final ComicTint? tint = comicTint(face.inks, states, chosen: selected);
  return Stack(
    fit: StackFit.passthrough,
    children: <Widget>[
      if (!selected && tint != null)
        Positioned.fill(
          left: 4,
          top: a.ComicPrint.tabHead,
          right: 4,
          child: ColoredBox(color: tint.fill),
        ),
      CustomPaint(
        painter: selected
            ? ComicTab(
                fill: tint?.fill ?? Color(face.fill(true)),
                line: Color(face.border(true)),
                dot: tint?.dots ?? true
                    ? Color(face.inks.dot)
                    : Colors.transparent,
              )
            : null,
        child: label,
      ),
      if (states.contains(WidgetState.focused))
        Positioned.fill(
          left: 6,
          top: a.ComicPrint.tabHead + 2,
          right: 6,
          bottom: 4,
          child: IgnorePointer(
            child: CustomPaint(
              painter: FocusRing(Color(colors.focusRing), 0, 0, width: 2),
            ),
          ),
        ),
    ],
  );
}

BorderSide _tabRule(TabFace face, bool selected, Set<WidgetState> states) =>
    selected || states.contains(WidgetState.pressed)
    ? BorderSide(color: Color(face.ruleOn), width: 3)
    : states.contains(WidgetState.hovered)
    ? BorderSide(color: Color(face.ruleOn), width: 2)
    : BorderSide(color: Color(face.rule));

class NativeScrollArea extends StatefulWidget {
  final a.ArcaneScrollArea area;
  final Widget child;
  final a.ArcaneTheme theme;
  const NativeScrollArea(this.area, this.child, this.theme, {super.key});
  @override
  State<NativeScrollArea> createState() => _Area();
}

class _Area extends State<NativeScrollArea> {
  final vertical = ScrollController(), horizontal = ScrollController();
  // The optional scrollbar and hover wrappers can change independently of
  // the scroll positions, focused editor and keyed state in the viewport.
  final viewport = GlobalKey();
  bool hover = false;
  @override
  void dispose() {
    vertical.dispose();
    horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final area = widget.area;
    final frame = area.frame(widget.theme);
    final bool well = frame?.well == true;
    final a.EdgeInsets? padding = well
        ? frame!.padding
        : area.padding ?? frame?.padding;
    // The viewport invalidates its paint on every offset change. Retain
    // the document below it so a scroll can translate the same layer
    // without recording every paragraph and control, including clipped ones.
    Widget child = anchored(widget.theme, RepaintBoundary(child: widget.child));
    if (padding != null) {
      child = Padding(
        padding: EdgeInsets.fromLTRB(
          padding.left,
          padding.top,
          padding.right,
          padding.bottom,
        ),
        child: child,
      );
    }
    if (area.horizontal) {
      child = SingleChildScrollView(
        controller: horizontal,
        scrollDirection: Axis.horizontal,
        child: child,
      );
    }
    if (area.vertical) {
      child = SingleChildScrollView(
        key: area.scrollPersistenceId == null
            ? null
            : PageStorageKey<String>(area.scrollPersistenceId!),
        controller: vertical,
        child: child,
      );
    }
    child = KeyedSubtree(key: viewport, child: child);
    final a.ButtonStyleId style = widget.theme.controls.buttonStyle;
    final bool ascii = style == a.ButtonStyleId.ascii;
    final bool brutal = style == a.ButtonStyleId.neubrutalism;
    final bool comic = style == a.ButtonStyleId.neucomic;
    final bool studio = isStudio(widget.theme);
    final visible =
        area.scrollbar == a.ScrollbarVisibility.always ||
        area.scrollbar == a.ScrollbarVisibility.hover && hover;
    if (area.scrollbar != a.ScrollbarVisibility.hidden) {
      for (final axis in [
        if (area.vertical) Axis.vertical,
        if (area.horizontal) Axis.horizontal,
      ]) {
        child = LookScrollbar(
          controller: axis == Axis.vertical ? vertical : horizontal,
          axis: axis,
          predicate: (n) =>
              n.metrics.axis == axis &&
              n.depth == (area.vertical && axis == Axis.horizontal ? 1 : 0),
          look: comic && area.scrollbarStyle == a.ScrollbarStyle.minimal
              ? _hairlineBar(NativeLook.of(widget.theme).scrollbar)
              : null,
          thickness: switch (area.scrollbarStyle) {
            _ when well => null,
            a.ScrollbarStyle.default_ when ascii || brutal || comic || studio =>
              null,
            a.ScrollbarStyle.minimal when comic => null,
            a.ScrollbarStyle.thin when comic => 8,
            a.ScrollbarStyle.thin when studio => 6,
            a.ScrollbarStyle.thin when !ascii => null,
            _ => area.thickness,
          },
          visible: visible,
          thumb: area.thumbColor != null
              ? Color(area.thumbColor!.value)
              : brutal && area.scrollbarStyle == a.ScrollbarStyle.minimal
              ? Color(widget.theme.colors.ink)
              : null,
          track: area.trackColor == null ? null : Color(area.trackColor!.value),
          child: child,
        );
      }
    }
    child = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: child,
    );
    if (area.scrollbar == a.ScrollbarVisibility.hover) {
      child = MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() => hover = false),
        child: child,
      );
    }
    if (frame != null && well) {
      child = ClassicBox(
        palette: widget.theme.colors.roles!,
        edge: ClassicEdge.well,
        fill: Color(frame.fill),
        child: child,
      );
    } else if (frame != null) {
      final edge = Color(frame.edge);
      child = Container(
        decoration: BoxDecoration(
          color: Color(frame.fill),
          border: Border.all(color: edge, width: frame.border),
          borderRadius: BorderRadius.circular(frame.radius),
          boxShadow: [
            if (frame.depth > 0)
              BoxShadow(color: edge, offset: Offset(frame.depth, frame.depth)),
          ],
        ),
        child: child,
      );
    }
    return Semantics(
      label: area.label,
      container: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: area.maxWidth ?? double.infinity,
          maxHeight: area.maxHeight ?? double.infinity,
        ),
        child: SizedBox(width: area.width, height: area.height, child: child),
      ),
    );
  }
}

/// The bar of [look] without its frame and track.
ScrollbarLook _hairlineBar(ScrollbarLook look) => ScrollbarLook(
  thumb: look.thumb,
  active: look.active,
  thickness: 3,
  margin: 2,
  pinned: true,
);

class NativeCommandRegion extends StatefulWidget {
  final Widget child;
  const NativeCommandRegion({required this.child, super.key});
  @override
  State<NativeCommandRegion> createState() => _CommandRegionState();
}

class _CommandRegionState extends State<NativeCommandRegion> {
  final region = FocusNode(skipTraversal: true, canRequestFocus: false);
  @override
  void dispose() {
    region.dispose();
    super.dispose();
  }

  void move(int step) {
    final nodes = WidgetOrderTraversalPolicy()
        .sortDescendants(region.traversalDescendants, region)
        .toList();
    final current = nodes.indexWhere((node) => node.hasPrimaryFocus);
    if (current < 0) return;
    final next = nodes[(current + step) % nodes.length];
    next.requestFocus();
    if (next.context != null) {
      Scrollable.ensureVisible(next.context!, alignment: 0.5);
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: region,
    skipTraversal: true,
    canRequestFocus: false,
    onKeyEvent: typeAhead,
    child: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => move(-1),
      },
      // Announce headings and keyboard hints in their own reading order.
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: widget.child,
      ),
    ),
  );
}

/// Each embedded list owns its position independently of the page scroll.
class NativeVirtualList extends StatefulWidget {
  final a.ListView list;
  final double viewportHeight;
  final IndexedWidgetBuilder buildItem;
  const NativeVirtualList(
    this.list,
    this.viewportHeight,
    this.buildItem, {
    super.key,
  });

  @override
  State<NativeVirtualList> createState() => _VirtualListState();
}

class _VirtualListState extends State<NativeVirtualList> {
  late final ScrollController controller;
  late double offset;
  bool applying = false;

  @override
  void initState() {
    super.initState();
    final list = widget.list;
    offset = list.clampOffset(
      list.scrollTop,
      viewportHeight: widget.viewportHeight,
    );
    controller = ScrollController(
      initialScrollOffset: offset,
      keepScrollOffset: false,
    )..addListener(report);
  }

  void report() {
    if (applying || !controller.hasClients) return;
    final position = controller.position;
    if (!position.hasContentDimensions) return;
    final next = position.pixels.clamp(0.0, position.maxScrollExtent);
    if (next == offset) return;
    offset = next;
    widget.list.onScroll?.call(next);
  }

  @override
  void didUpdateWidget(NativeVirtualList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final list = widget.list;
    final previous = oldWidget.list;
    final requested = list.scrollTop != previous.scrollTop;
    if ((!requested || offset == list.scrollTop) &&
        widget.viewportHeight == oldWidget.viewportHeight &&
        list.itemCount == previous.itemCount &&
        list.itemExtent == previous.itemExtent) {
      return;
    }
    // A filter may have shortened the list. Wait for the new viewport bounds
    // before jumping, and avoid cancelling a user drag on a parent echo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !controller.hasClients) return;
      final position = controller.position;
      if (!position.hasContentDimensions) return;
      final target = requested ? list.scrollTop : offset;
      final next = target.isNaN
          ? 0.0
          : target.clamp(0.0, position.maxScrollExtent);
      final changed = next != offset;
      offset = next;
      if (position.pixels != next) {
        applying = true;
        try {
          controller.jumpTo(next);
        } finally {
          applying = false;
        }
      }
      if (!requested && changed) widget.list.onScroll?.call(next);
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.list;
    return SizedBox(
      height: widget.viewportHeight,
      child: CustomScrollView(
        controller: controller,
        semanticChildCount: list.itemCount,
        scrollCacheExtent: ScrollCacheExtent.pixels(
          list.itemExtent * list.overscan,
        ),
        slivers: [_VirtualRows(list, widget.buildItem)],
      ),
    );
  }
}

// The visible fixed-height boxes can stay identical when a filter changes
// thousands of rows beyond the viewport. Invalidate the scroll extent even
// then, without replacing the position or the state of visible rows.
class _VirtualRows extends SliverFixedExtentList {
  _VirtualRows(a.ListView list, IndexedWidgetBuilder buildItem)
    : super.builder(
        itemExtent: list.itemExtent,
        itemCount: list.itemCount,
        itemBuilder: buildItem,
      );

  @override
  SliverMultiBoxAdaptorElement createElement() => _VirtualRowsElement(this);
}

class _VirtualRowsElement extends SliverMultiBoxAdaptorElement {
  _VirtualRowsElement(_VirtualRows super.widget);

  @override
  void update(_VirtualRows newWidget) {
    final previous = (widget as _VirtualRows).delegate.estimatedChildCount;
    super.update(newWidget);
    if (newWidget.delegate.estimatedChildCount != previous) {
      renderObject.markNeedsLayout();
    }
  }
}
