import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';

// The tile owns the main action's hover edge. Header and footer controls
// retain their own feedback, including when they are also ghost cards.
class FlexiTile extends InheritedWidget {
  const FlexiTile(this.content, {required super.child, super.key});

  final a.Widget content;

  static bool owns(BuildContext context, a.Card card) {
    final content = context
        .dependOnInheritedWidgetOfExactType<FlexiTile>()
        ?.content;
    return content is a.Collection && content.children.contains(card);
  }

  @override
  bool updateShouldNotify(FlexiTile oldWidget) => content != oldWidget.content;
}

Widget nativeFlexiCards(
  BuildContext context,
  a.FlexiCardRun run,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  bool disabled,
) {
  final a.ArcaneFlexiCards group = run.group;
  final CardFace? face = theme.colors.roles == null ? null : CardFace(theme);
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final bool ascii = theme.controls.buttonStyle == a.ButtonStyleId.ascii;
  final bool classic = face != null && face.classic;
  final bool sheet = face != null && face.minimal;
  final bool dense = face != null && face.studio;
  final bool reduced =
      classic || theme.reducedMotion || MediaQuery.disableAnimationsOf(context);
  final Duration duration = Duration(
    milliseconds: reduced ? 0 : group.pace(theme),
  );
  return LayoutBuilder(
    builder: (context, bounds) {
      final width = bounds.hasBoundedWidth
          ? bounds.maxWidth
          : MediaQuery.sizeOf(context).width;
      final widths = group.widths(width, run.active);
      Widget tile(int i) {
        final selected = i == run.active;
        final frame = run.frame(theme, i);
        final double stroke = classic
            ? 0
            : print == null
            ? frame.border
            : 3;
        final parts = run.content(
          i,
          padding: ascii
              ? 10
              : dense
              ? face.denseInset
              : 20,
        );
        final content = FlexiTile(parts, child: render(parts));
        final double edges = 2 * (ascii ? cellHeight : stroke);
        final before = group.heightPreLock;
        final after = group.heightPostLock ?? before;
        final body = after == null
            ? content
            : TweenAnimationBuilder<double>(
                duration: duration,
                curve: Curves.fastOutSlowIn,
                tween: Tween(end: selected ? 1 : 0),
                child: SingleChildScrollView(primary: false, child: content),
                builder: (_, progress, viewport) => _CardHeight(
                  before: before == null
                      ? null
                      : (before - edges).clamp(0.0, double.infinity),
                  after: (after - edges).clamp(0.0, double.infinity),
                  progress: progress,
                  child: viewport!,
                ),
              );
        final surface = AnimatedContainer(
          duration: duration,
          curve: Curves.fastOutSlowIn,
          width: widths[i],
          transformAlignment: Alignment.center,
          transform: Matrix4.diagonal3Values(
            1,
            selected && group.scaleHeight && !reduced
                ? group.heightScaleFactor
                : 1,
            1,
          ),
          decoration: print != null
              ? InkBox(
                  fill: Color(selected ? print.tone : theme.colors.surface),
                  line: Color(print.line),
                  weight: stroke,
                  edge: ComicEdge.panel,
                  dots: selected ? ComicDots.rising : ComicDots.none,
                  dot: Color(print.dot),
                  radius: 0,
                )
              : dense
              ? FineBox(
                  fill: Color(theme.colors.surface),
                  side: BorderSide(color: Color(frame.edge), width: stroke),
                  radius: theme.radius,
                )
              : BoxDecoration(
                  borderRadius: sheet
                      ? null
                      : BorderRadius.circular(theme.radius),
                  color: Color(
                    classic && selected
                        ? face.hoverBackground
                        : theme.colors.surface,
                  ),
                  border: ascii || classic
                      ? null
                      : sheet
                      ? crisp(theme, boxBorder(face.panelBorder(face.edge)))
                      : Border.all(color: Color(frame.edge), width: stroke),
                  boxShadow: [
                    if (frame.depth > 0)
                      BoxShadow(
                        color: Color(frame.edge),
                        offset: Offset(frame.depth, frame.depth),
                      ),
                  ],
                ),
          foregroundDecoration: classic
              ? ShapeDecoration(
                  shape: PaperShape(
                    art: ClassicArt(
                      face.palette,
                      run.pinned == i
                          ? ClassicEdge.pressed
                          : ClassicEdge.raised,
                    ),
                  ),
                )
              : sheet
              ? BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Color(selected ? face.palette.foreground : 0),
                      width: 3,
                    ),
                  ),
                )
              : null,
          child: ascii
              ? CellFramed(
                  frame: CellFrame(
                    ink: Color(frame.edge),
                    rule: selected ? CellRule.twin : CellRule.single,
                    corner: selected ? CellCorner.square : CellCorner.round,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: cellWidth,
                      vertical: cellHeight,
                    ),
                    child: body,
                  ),
                )
              : body,
        );
        return MouseRegion(
          key: group.items[i].key == null ? null : ValueKey(group.items[i].key),
          onEnter: disabled ? null : (_) => run.hover(i, true),
          onExit: disabled ? null : (_) => run.hover(i, false),
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: disabled ? null : (focus) => run.focus(i, focus),
            onKeyEvent: (_, event) {
              if (disabled ||
                  event is! KeyDownEvent ||
                  event.logicalKey != LogicalKeyboardKey.escape ||
                  run.active == null) {
                return KeyEventResult.ignored;
              }
              run.dismiss();
              return KeyEventResult.handled;
            },
            child: surface,
          ),
        );
      }

      return _TileRows(
        spacing: group.gap,
        runSpacing: group.gap,
        locked: <int>{
          for (int i = 0; i < widths.length; i++)
            if (group.heightLock(i == run.active) != null) i,
        },
        children: [for (var i = 0; i < widths.length; i++) tile(i)],
      );
    },
  );
}

/// Tiles beside each other are as tall as the tallest of them. A [locked] tile
/// keeps the height that the page gave it.
class _TileRows extends Wrap {
  const _TileRows({
    required super.spacing,
    required super.runSpacing,
    required this.locked,
    required super.children,
  });
  final Set<int> locked;

  @override
  _RenderTileRows createRenderObject(BuildContext context) => _RenderTileRows(
    spacing: spacing,
    runSpacing: runSpacing,
    textDirection: Directionality.of(context),
    locked: locked,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderTileRows renderObject) {
    super.updateRenderObject(context, renderObject);
    renderObject.locked = locked;
  }
}

class _RenderTileRows extends RenderWrap {
  _RenderTileRows({
    required super.spacing,
    required super.runSpacing,
    required super.textDirection,
    required this._locked,
  });

  Set<int> _locked;
  set locked(Set<int> value) {
    if (setEquals(value, _locked)) return;
    _locked = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    super.performLayout();
    final List<RenderBox> tiles = getChildrenAsList();
    double top(RenderBox tile) =>
        (tile.parentData! as WrapParentData).offset.dy;
    final Map<double, double> heights = <double, double>{};
    for (final RenderBox tile in tiles) {
      heights.update(
        top(tile),
        (double height) => math.max(height, tile.size.height),
        ifAbsent: () => tile.size.height,
      );
    }
    for (final (int i, RenderBox tile) in tiles.indexed) {
      final double height = heights[top(tile)]!;
      if (_locked.contains(i) || tile.size.height >= height) continue;
      tile.layout(
        BoxConstraints(maxWidth: constraints.maxWidth, minHeight: height),
        parentUsesSize: true,
      );
    }
  }
}

// Width may be animating at the same time. Measure the natural height at the
// current width instead of interpolating a BoxConstraints with infinite height.
class _CardHeight extends SingleChildRenderObjectWidget {
  final double? before;
  final double after, progress;
  const _CardHeight({
    required this.before,
    required this.after,
    required this.progress,
    required super.child,
  });
  @override
  _RenderCardHeight createRenderObject(BuildContext context) =>
      _RenderCardHeight((before, after, progress));
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCardHeight renderObject,
  ) {
    renderObject.dimensions = (before, after, progress);
  }
}

class _RenderCardHeight extends RenderProxyBox {
  (double?, double, double) _dimensions;
  _RenderCardHeight(this._dimensions);

  set dimensions((double?, double, double) value) {
    if (_dimensions == value) return;
    _dimensions = value;
    markNeedsLayout();
  }

  Size _measure(BoxConstraints bounds, Size Function(BoxConstraints) measure) {
    final (before, after, progress) = _dimensions;
    if (progress == 1) return measure(bounds.tighten(height: after));
    final natural = before == null ? measure(bounds) : null;
    if (natural != null && progress == 0) return natural;
    final from = before ?? natural!.height;
    return measure(bounds.tighten(height: from + (after - from) * progress));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _measure(constraints, child!.getDryLayout);

  @override
  void performLayout() {
    final viewport = child!;
    size = _measure(constraints, (bounds) {
      viewport.layout(bounds, parentUsesSize: true);
      return viewport.size;
    });
  }
}
