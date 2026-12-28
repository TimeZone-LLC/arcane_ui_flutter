import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_border.dart';
import 'package:arcane_ui_flutter/src/styled_fill.dart';
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_marker.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_place.dart';
import 'package:arcane_ui_flutter/src/styled_scroll.dart';
import 'package:arcane_ui_flutter/src/styled_shape.dart';
import 'package:arcane_ui_flutter/src/styled_table.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart';
import 'package:flutter/rendering.dart' hide paintBorder;
import 'package:flutter/widgets.dart' show ScrollPosition;

/// The boxes that a stacking box paints apart from its flow, in their order.
class StackPlan {
  const StackPlan(this.epoch, this.below, this.above);
  final int epoch;
  final List<RenderStyledBox> below, above;

  static StackPlan of(RenderStyledBox stack) {
    final StackPlan? known = stack.plan;
    if (known != null && known.epoch == RenderStyledBox.paintEpoch) {
      return known;
    }
    final List<RenderStyledBox> found = <RenderStyledBox>[];
    void collect(RenderStyledBox from) {
      for (final RenderBox child in from.flowBoxes) {
        if (child is! RenderStyledBox || child.place == null) continue;
        if (child.setup.floats) continue;
        if (child.isLayered) found.add(child);
        if (!child.stacks) collect(child);
      }
    }

    collect(stack);
    final List<(int, int)> order =
        <(int, int)>[
          for (int i = 0; i < found.length; i++) (_layerOf(found[i]), i),
        ]..sort(((int, int) a, (int, int) b) {
          final int byLayer = a.$1.compareTo(b.$1);
          return byLayer != 0 ? byLayer : a.$2.compareTo(b.$2);
        });
    return stack.plan = StackPlan(
      RenderStyledBox.paintEpoch,
      <RenderStyledBox>[
        for (final (int layer, int index) in order)
          if (layer < 0) found[index],
      ],
      <RenderStyledBox>[
        for (final (int layer, int index) in order)
          if (layer >= 0) found[index],
        if (stack.isRoot) ..._floatingOver(stack),
      ],
    );
  }

  static List<RenderStyledBox> _floatingOver(RenderStyledBox page) =>
      <RenderStyledBox>[
        for (final RenderStyledBox box in RenderStyledBox.floating)
          if (box != page && box.place != null && _rootOf(box) == page) box,
      ];

  static RenderStyledBox _rootOf(RenderStyledBox box) {
    RenderStyledBox root = box;
    while (!root.isRoot) {
      final RenderStyledBox? around = root.enclosing;
      if (around == null) break;
      root = around;
    }
    return root;
  }

  static int _layerOf(RenderStyledBox box) => box.look.style.layer ?? 0;
}

/// The color behind selected text where a page names none.
const a.Color selectionInk = a.Color(0x663390ff);

BlendMode _modeOf(a.BoxStyle style) => switch (style.blend) {
  null || a.BoxBlend.normal => BlendMode.srcOver,
  a.BoxBlend.multiply => BlendMode.multiply,
  a.BoxBlend.screen => BlendMode.screen,
  a.BoxBlend.overlay => BlendMode.overlay,
  a.BoxBlend.darken => BlendMode.darken,
  a.BoxBlend.lighten => BlendMode.lighten,
  a.BoxBlend.difference => BlendMode.difference,
};

/// The mask of a box whose lower end fades. It goes away towards the end of
/// what the box can scroll to.
a.BoxFill _fadeOf(RenderStyledBox box) {
  final a.ScrollFade fade = box.look.style.scrollFade!;
  final double way = switch (box.scrollY) {
    final ScrollPosition position
        when position.hasContentDimensions && position.maxScrollExtent > 0 =>
      position.pixels / position.maxScrollExtent,
    _ => 1,
  };
  final double shown = way >= 1
      ? 1
      : math.max(0, (way - fade.until) / (1 - fade.until));
  return a.LinearFill(180, <a.ColorStop>[
    a.ColorStop(
      const a.Color(0xff000000),
      a.Length.sum(<a.Length>[a.Length.full, a.Length.px(-fade.length)]),
    ),
    a.ColorStop(a.Tint(0, shown)),
  ]);
}

/// Whether a box of the flow paints in one go instead of sharing the steps of
/// the box around it.
bool isWhole(RenderStyledBox box) =>
    box.isItem ||
    box.look.clips ||
    box.look.flow == Flow.inlineBlock ||
    box.look.flow == Flow.inlineFlex;

/// The inline box that paints [box] and what it holds apart from its
/// paragraph, if there is one.
RenderStyledBox? layeredAround(RenderStyledBox? box) {
  RenderStyledBox? node = box;
  while (node != null && node.look.flow == Flow.inline) {
    if (node.isLayered) return node;
    node = node.host;
  }
  return null;
}

/// The boxes from [child] out to [stack] that cut it off, outermost first.
List<RenderStyledBox> clipsBetween(RenderStyledBox stack, RenderBox child) {
  final List<RenderStyledBox> clips = <RenderStyledBox>[];
  RenderStyledBox? holder = RenderStyledBox.placeOf(child)?.holder;
  final bool isFixed =
      child is RenderStyledBox && child.look.position == a.BoxPosition.fixed;
  while (holder != null) {
    if (holder.look.clips && !holder.isPage && !(isFixed && holder.isRoot)) {
      clips.insert(0, holder);
    }
    if (holder == stack) return clips;
    holder = holder.place?.holder;
  }
  // The box around both lies outside of the stacking box, whose own clip does
  // not reach a child that refers to something further out.
  final Set<RenderStyledBox> outer = <RenderStyledBox>{};
  RenderStyledBox? node = stack;
  while (node != null) {
    outer.add(node);
    node = node.place?.holder;
  }
  return clips..removeWhere(outer.contains);
}

/// The edges of [rect] on the pixels of the screen.
Rect _snapped(RenderStyledBox box, Rect rect) =>
    snapRect(rect, box.look.around.pixelRatio);

/// Paints a styled box and everything in it in the order of CSS.
class StackPainter {
  StackPainter(this.context, [this.sight]);
  final PaintingContext context;

  /// The part of the canvas that shows, or null for all of it.
  final Rect? sight;
  Canvas get _canvas => context.canvas;

  /// Paints [box] with its transform and its effects. Its corner lies at [at].
  void paintStack(RenderStyledBox box, Offset at) {
    if ((box.look.style.opacity ?? 1) <= 0) return;
    if (clipPathOf(box)?.getBounds().isEmpty ?? false) return;
    if (box.matrix case final Matrix4 matrix) {
      context.pushTransform(
        box.needsCompositing,
        at,
        matrix,
        (PaintingContext context, Offset at) => StackPainter(
          context,
          _sightThrough(matrix, at),
        )._paintEffects(box, at),
      );
    } else {
      _paintEffects(box, at);
    }
  }

  // Sight

  /// How far marks and letters may reach out of their boxes.
  static const double slightInk = 64;

  /// How far any shadow or outline has reached out of its box so far.
  static double _widestInk = slightInk;

  /// Notes how far a box with [style] paints outside of its frame.
  static void noteInk(a.BoxStyle style) {
    if (style.shadows case final List<a.Shade> shades) {
      for (final a.Shade shade in shades) {
        final double far = math.max(shade.x.abs(), shade.y.abs());
        _widestInk = math.max(
          _widestInk,
          far + shade.spread + shade.blur * 2 + 2,
        );
      }
    }
    if (style.outline case final a.BoxLine line) {
      _widestInk = math.max(_widestInk, line.width + (style.outlineGap ?? 0));
    }
  }

  /// The space around a widget of another kind for what it paints outside.
  static const double _foreignInk = 250;

  bool _shows(Rect? ink) =>
      sight == null || ink == null || ink.overlaps(sight!);

  bool _reaches(Fragment item, Offset at) {
    if (sight == null) return true;
    final bool isForeign =
        item.source != null && item.source is! RenderStyledBox;
    return _shows(
      item.extent
          .shift(at)
          .inflate(isForeign ? math.max(_foreignInk, _widestInk) : _widestInk),
    );
  }

  Rect? _sightThrough(Matrix4 matrix, Offset at) {
    final Rect? sight = this.sight;
    if (sight == null || !_isFlat(matrix)) return null;
    final Matrix4? back = Matrix4.tryInvert(matrix);
    if (back == null) return null;
    return MatrixUtils.transformRect(back, sight.shift(-at)).shift(at);
  }

  static bool _isFlat(Matrix4 matrix) =>
      matrix.entry(3, 0) == 0 &&
      matrix.entry(3, 1) == 0 &&
      matrix.entry(3, 2) == 0;

  static int _pass = 0, _lastPass = 0;

  /// Runs [paint] with measures of its own, as boxes move from frame to frame.
  static void measured(VoidCallback paint) {
    final int before = _pass;
    _pass = ++_lastPass;
    paint();
    _pass = before;
  }

  /// What [box] and all that it stacks may paint, against its own corner, or
  /// null where that is not known.
  static Rect? inkOfStack(RenderStyledBox box) {
    if (box.inkPass == _pass) return box.ink;
    box
      ..inkPass = _pass
      ..ink = _measureInk(box);
    return box.ink;
  }

  static Rect? _measureInk(RenderStyledBox box) {
    // A box with a layer of its own moves without another frame of this one.
    if (box.isRepaintBoundary) return null;
    Rect? ink;
    if (box.inlineLines case final TextLines lines) {
      ink = lines.extent.shift(box.inlineOrigin - box.place!.origin);
    } else {
      ink = box.fragment?.extent;
    }
    if (ink == null) return null;
    ink = ink.inflate(_widestInk);
    if (!box.stacks) return ink;
    final StackPlan plan = StackPlan.of(box);
    for (final RenderStyledBox child in plan.below.followedBy(plan.above)) {
      final Rect? part = inkOfStack(child);
      if (part == null) return null;
      ink = ink!.expandToInclude(part.shift(box.offsetTo(child)));
    }
    if (box.look.filters) {
      ink = ink!.inflate(box.look.style.filter!.blur * 3);
    }
    if (box.matrix case final Matrix4 matrix) {
      if (!_isFlat(matrix)) return null;
      ink = MatrixUtils.transformRect(matrix, ink!);
    }
    return ink;
  }

  void _paintEffects(RenderStyledBox box, Offset at) {
    final a.BoxStyle style = box.look.style;
    final double opacity = (style.opacity ?? 1).clamp(0, 1).toDouble();
    final BlendMode mode = _modeOf(style);
    final List<a.BoxFill> mask = box.look.fades
        ? <a.BoxFill>[_fadeOf(box)]
        : box.look.mask;
    final Path? clip = clipPathOf(box);
    final ui.ImageFilter? filter = box.look.filters
        ? filterOf(style.filter!, backdrop: false)
        : null;
    if (box.needsCompositing) {
      _paintLayers(box, at, opacity, mode, mask, clip, filter);
      return;
    }
    int layers = 0;
    if (opacity < 1 || mode != BlendMode.srcOver || _isolates(box)) {
      _canvas.saveLayer(
        null,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, opacity)
          ..blendMode = mode,
      );
      layers++;
    }
    if (mask.isNotEmpty) {
      _canvas.saveLayer(null, Paint());
      layers++;
    }
    if (clip != null) {
      _canvas
        ..save()
        ..clipPath(clip.shift(at));
    }
    if (filter != null) _canvas.saveLayer(null, Paint()..imageFilter = filter);
    _paintLayer(box, at);
    if (filter != null) _canvas.restore();
    if (clip != null) _canvas.restore();
    if (mask.isNotEmpty) {
      final FillPainter fills = _maskPainter(box, at);
      for (final a.BoxFill fill in mask) {
        fills.mask(_canvas, fill);
      }
    }
    for (; layers > 0; layers--) {
      _canvas.restore();
    }
  }

  /// Whether something in [box] mixes with what lies behind it, which ends at
  /// the box that stacks it.
  static bool _isolates(RenderStyledBox box) {
    if (box.isRoot) return false;
    final StackPlan plan = StackPlan.of(box);
    return plan.below
        .followedBy(plan.above)
        .any((RenderStyledBox child) => child.look.blends);
  }

  FillPainter _maskPainter(RenderStyledBox box, Offset at) {
    final Rect rect = at & box.place!.size;
    return FillPainter(
      look: box.look,
      box: RRect.fromRectAndRadius(rect, Radius.zero),
      area: rect,
      onPicture: box.markNeedsPaint,
    );
  }

  /// The same effects for a box with layers of its own inside.
  void _paintLayers(
    RenderStyledBox box,
    Offset at,
    double opacity,
    BlendMode mode,
    List<a.BoxFill> mask,
    Path? clip,
    ui.ImageFilter? filter,
  ) {
    PaintingContextCallback paint = (PaintingContext context, Offset moved) =>
        StackPainter(context, sight?.shift(moved - at))._paintLayer(box, moved);
    if (filter != null) {
      final PaintingContextCallback inner = paint;
      paint = (PaintingContext context, Offset at) =>
          context.pushLayer(ImageFilterLayer(imageFilter: filter), inner, at);
    }
    final Size size = box.place!.size;
    if (clip != null) {
      final PaintingContextCallback inner = paint;
      paint = (PaintingContext context, Offset at) =>
          context.pushClipPath(true, at, clip.getBounds(), clip, inner);
    }
    if (mask.isNotEmpty && !size.isEmpty) {
      final double ratio = box.look.around.pixelRatio;
      for (final a.BoxFill fill in mask) {
        final ui.PictureRecorder recorder = ui.PictureRecorder();
        final Canvas canvas = Canvas(recorder)
          ..scale(ratio)
          ..saveLayer(null, Paint())
          ..drawPaint(Paint());
        _maskPainter(box, Offset.zero).mask(canvas, fill);
        canvas.restore();
        final ui.Picture record = recorder.endRecording();
        final ui.Image image = record.toImageSync(
          (size.width * ratio).ceil(),
          (size.height * ratio).ceil(),
        );
        record.dispose();
        final PaintingContextCallback inner = paint;
        paint = (PaintingContext context, Offset at) => context.pushLayer(
          ShaderMaskLayer(
            shader: ui.ImageShader(
              image,
              TileMode.decal,
              TileMode.decal,
              Matrix4.diagonal3Values(1 / ratio, 1 / ratio, 1).storage,
            ),
            maskRect: at & size,
            blendMode: BlendMode.dstIn,
          ),
          inner,
          at,
        );
      }
    }
    if (opacity < 1) {
      final PaintingContextCallback inner = paint;
      paint = (PaintingContext context, Offset at) =>
          context.pushOpacity(at, (opacity * 255).round(), inner);
    }
    if (mode != BlendMode.srcOver || _isolates(box)) {
      // The layers of Flutter mix only what a backdrop filter starts from,
      // which is nothing here.
      context.pushLayer(
        BackdropFilterLayer(filter: _nothing, blendMode: mode),
        paint,
        at,
      );
    } else {
      paint(context, at);
    }
  }

  static const ui.ColorFilter _nothing = ui.ColorFilter.mode(
    Color(0x00000000),
    BlendMode.src,
  );

  void _paintLayer(RenderStyledBox box, Offset at) {
    final StackPlan plan = StackPlan.of(box);
    if (box.look.flow != Flow.inline) _paintFrame(box, at);
    for (final RenderStyledBox child in plan.below) {
      _paintEntry(box, at, child);
    }
    _paintInside(box, at);
    for (final RenderStyledBox child in plan.above) {
      _paintEntry(box, at, child);
    }
    paintBars(box, _canvas, at);
  }

  void _paintEntry(RenderStyledBox stack, Offset at, RenderStyledBox child) {
    final Offset place = at + stack.offsetTo(child);
    final Rect? ink = sight == null ? null : inkOfStack(child)?.shift(place);
    if (!_shows(ink)) return;
    final List<RenderStyledBox> clips = clipsBetween(stack, child);
    void paint(StackPainter painter, int step) {
      if (step < clips.length) {
        final RenderStyledBox clip = clips[step];
        painter._clipped(
          clip,
          at + stack.offsetTo(clip),
          stack.needsCompositing,
          (StackPainter painter) => paint(painter, step + 1),
        );
      } else if (!painter._shows(ink)) {
        return;
      } else if (child.stacks) {
        child.sight = painter.sight;
        painter.context.paintChild(child, place);
        child.sight = null;
      } else {
        painter
          .._paintFrame(child, place)
          .._paintInside(child, place);
      }
    }

    paint(this, 0);
  }

  void _clipped(
    RenderStyledBox box,
    Offset at,
    bool layers,
    void Function(StackPainter painter) paint,
  ) {
    final RRect clip = clipOf(box);
    final Rect rect = _snapped(box, clip.outerRect.shift(at));
    final Rect seen = sight?.intersect(rect) ?? rect;
    if (seen.width <= 0 || seen.height <= 0) return;
    if (clip.isRect) {
      context.pushClipRect(
        layers,
        Offset.zero,
        rect,
        (PaintingContext context, Offset _) =>
            paint(StackPainter(context, seen)),
      );
    } else {
      context.pushClipRRect(
        layers,
        Offset.zero,
        rect,
        RRect.fromRectAndCorners(
          rect,
          topLeft: clip.tlRadius,
          topRight: clip.trRadius,
          bottomRight: clip.brRadius,
          bottomLeft: clip.blRadius,
        ),
        (PaintingContext context, Offset _) =>
            paint(StackPainter(context, seen)),
      );
    }
  }

  /// The content of [box] without the boxes that another one paints.
  void _paintInside(RenderStyledBox box, Offset at) {
    if (box.inlineLines case final TextLines lines) {
      paintLines(lines, at - (box.place!.origin - box.inlineOrigin), box);
      return;
    }
    final Fragment? fragment = box.fragment;
    if (fragment == null) return;
    if (box.content case final Replaced content) {
      if (box.look.text.visible) {
        content.paint(
          context,
          _snapped(
            box,
            (at + Offset(fragment.contentLeft, fragment.contentTop)) &
                Size(fragment.innerWidth, fragment.innerHeight ?? 0),
          ),
          box,
        );
      }
    } else {
      void paint(StackPainter painter, Offset at) => painter
        .._paintBacks(fragment, at)
        .._paintFront(fragment, at);
      if (box.look.clips && !box.isPage) {
        _clipped(
          box,
          at,
          box.needsCompositing,
          (StackPainter painter) => paint(painter, at - box.scrollOffset),
        );
      } else {
        paint(this, at - box.scrollOffset);
      }
    }
    if (box.look.text.visible) {
      paintOutline(
        _canvas,
        box.look,
        cornersOf(box.look, _snapped(box, at & box.place!.size)),
      );
    }
    if (!box.stacks) paintBars(box, _canvas, at);
  }

  void _paintFrame(RenderStyledBox box, Offset at) {
    if (box.look.flow == Flow.inline) return;
    final Fragment? fragment = box.fragment;
    if (fragment == null || !box.look.text.visible) return;
    final Rect rect = _snapped(
      box,
      Rect.fromLTWH(
        at.dx,
        at.dy + fragment.captionHeight,
        fragment.width,
        fragment.height - fragment.captionHeight,
      ),
    );
    _paintBox(box, rect, fragment.border, fragment.padding);
  }

  /// The color, the lines and the shadows of a box.
  void _paintBox(
    RenderStyledBox box,
    Rect rect,
    Sides border,
    Sides padding, {
    bool isFirst = true,
    bool isLast = true,
  }) {
    final Look look = box.look;
    final a.BoxStyle style = look.style;
    final bool hasFill =
        style.background != null || (style.fills?.isNotEmpty ?? false);
    final bool isPlain =
        !hasFill &&
        style.border == null &&
        style.shadows == null &&
        !look.blursBackdrop;
    if (isPlain) return;
    final RRect frame = cornersOf(look, rect, isFirst: isFirst, isLast: isLast);
    if (box.isPage) {
      _paintPageFill(box, rect);
      return;
    }
    paintShadows(_canvas, look, frame);
    void paint(PaintingContext context) {
      final Canvas canvas = context.canvas;
      final RRect inner = insideOf(frame, border);
      if (hasFill) {
        FillPainter(
          look: look,
          box: switch (style.groundReach) {
            null || a.BoxReach.border => frame,
            a.BoxReach.padding => inner,
            a.BoxReach.content => insideOf(frame, border + padding),
          },
          area: inner.outerRect,
          window: _windowFor(box, rect.topLeft),
          onPicture: box.markNeedsPaint,
        ).paint(canvas);
      }
      paintInnerShadows(canvas, look, inner);
      if (box.sharedBorder == null) {
        paintBorder(canvas, look, frame, border);
      }
    }

    if (!look.blursBackdrop) {
      paint(context);
      return;
    }
    final ui.ImageFilter? filter = filterOf(style.backdrop!, backdrop: true);
    context.pushClipRRect(true, Offset.zero, rect, frame, (
      PaintingContext context,
      Offset _,
    ) {
      context.pushLayer(BackdropFilterLayer(filter: filter), (
        PaintingContext context,
        Offset _,
      ) {
        // The engine leaves out a layer in which nothing is drawn.
        context.canvas.drawRect(rect, Paint()..color = const Color(0x01808080));
        paint(context);
      }, Offset.zero);
    });
  }

  /// The colors of a page reach over the whole window.
  void _paintPageFill(RenderStyledBox box, Rect rect) {
    final Offset scroll = box.scrollOffset;
    final Rect window = rect.topLeft & box.place!.size;
    FillPainter(
      look: box.look,
      box: RRect.fromRectAndRadius(window, Radius.zero),
      area: Rect.fromLTWH(
        rect.left - scroll.dx,
        rect.top - scroll.dy,
        rect.width,
        box.pageHeight,
      ),
      window: window,
      onPicture: box.markNeedsPaint,
    ).paint(_canvas);
  }

  /// The window in the coordinates of a box that is painted at [at].
  static Rect? _windowFor(RenderStyledBox box, Offset at) {
    if (!(box.look.style.fills?.any((a.BoxFill fill) => fill.place.pinned) ??
        false)) {
      return null;
    }
    RenderStyledBox root = box;
    while (root.parent is RenderStyledBox) {
      root = root.parent! as RenderStyledBox;
    }
    return (at - root.offsetTo(box)) & root.look.around.window;
  }

  void _paintBacks(Fragment item, Offset at) {
    for (final Placed child in item.children) {
      final Offset place = at + Offset(child.x, child.y);
      if (!_reaches(child.fragment, place)) continue;
      switch (child.fragment.source) {
        case final RenderStyledBox box:
          if (box.isLayered || isWhole(box)) continue;
          _paintFrame(box, place);
          if (box.content == null) _paintBacks(child.fragment, place);
        case null:
          _folded(
            child.fragment,
            place,
            (StackPainter painter) =>
                painter._paintBacks(child.fragment, place),
          );
        case _:
      }
    }
  }

  void _paintFront(Fragment item, Offset at) {
    // Lines that cells share cover the colors of the cells.
    for (final SharedLine line in item.shared) {
      line.paint(_canvas, at, item.look);
    }
    for (final Placed child in item.children) {
      final Offset place = at + Offset(child.x, child.y);
      if (_reaches(child.fragment, place)) _paintItem(child.fragment, place);
    }
    if (item.lines case final TextLines lines) {
      paintLines(lines, at + Offset(item.linesX, item.linesY), null);
    }
    if (item.source case final RenderStyledBox box) {
      paintMarker(_canvas, box, item, at);
    }
  }

  void _paintItem(Fragment item, Offset at) {
    switch (item.source) {
      case final RenderStyledBox box:
        if (box.isLayered) return;
        if (isWhole(box)) _paintFrame(box, at);
        _paintInsideFlow(box, at);
      case final RenderBox foreign:
        context.paintChild(foreign, at);
      case null:
        _folded(
          item,
          at,
          (StackPainter painter) => painter._paintFront(item, at),
        );
    }
  }

  void _paintInsideFlow(RenderStyledBox box, Offset at) {
    if (isWhole(box) || box.content != null) {
      _paintInside(box, at);
      return;
    }
    _paintFront(box.fragment!, at);
    if (box.look.text.visible) {
      paintOutline(
        _canvas,
        box.look,
        cornersOf(box.look, _snapped(box, at & box.place!.size)),
      );
    }
  }

  void _folded(
    Fragment item,
    Offset at,
    void Function(StackPainter painter) paint,
  ) {
    if (item.foldAt == null) {
      paint(this);
      return;
    }
    context.pushClipRect(
      false,
      Offset.zero,
      at & Size(item.width, item.height),
      (PaintingContext context, Offset _) =>
          paint(StackPainter(context, sight)),
    );
  }

  /// The parts of a paragraph that belong to [layer], or to none.
  void paintLines(TextLines lines, Offset at, RenderStyledBox? layer) {
    for (final InlinePiece piece in lines.pieces) {
      if (layeredAround(piece.box) != layer || !piece.box.look.text.visible) {
        continue;
      }
      final Look own = piece.box.look;
      Sides shown(Sides sides) => Sides(
        sides.top,
        piece.isLast ? sides.right : 0,
        sides.bottom,
        piece.isFirst ? sides.left : 0,
      );
      final Rect rect = _snapped(piece.box, piece.rect.shift(at));
      _paintBox(
        piece.box,
        rect,
        shown(own.border),
        shown(own.padding(piece.box.place?.holder?.fragment?.innerWidth ?? 0)),
        isFirst: piece.isFirst,
        isLast: piece.isLast,
      );
      paintOutline(_canvas, own, cornersOf(own, rect));
    }
    for (int i = 0; i < lines.boxes.length; i++) {
      if (lines.unseen.contains(i) || layeredAround(lines.owners[i]) != layer) {
        continue;
      }
      final Placed child = lines.boxes[i];
      final Offset place = at + Offset(child.x, child.y);
      if (!_reaches(child.fragment, place)) continue;
      if (child.fragment.source case final RenderStyledBox box
          when !box.isLayered && !isWhole(box)) {
        // A block between words has nothing before it that it could cover.
        _paintFrame(box, place);
        if (box.content == null) _paintBacks(child.fragment, place);
        _paintInsideFlow(box, place);
      } else {
        _paintItem(child.fragment, place);
      }
    }
    for (final TextPiece text in lines.texts) {
      if (text.isSeen &&
          layeredAround(text.owner) == layer &&
          _shows(
            Rect.fromLTWH(text.x, text.line.top, text.width, text.line.height)
                .shift(at)
                .inflate(math.max(slightInk, text.bit.run.look.face.size)),
          )) {
        _paintText(lines, text, at);
      }
    }
  }

  void _paintText(TextLines lines, TextPiece text, Offset at) {
    final TextLook look = text.bit.run.look;
    if (!look.visible) return;
    final TextRange? picked = text.bit.run.selected[text.bit.part];
    final Rect? marked = picked == null ? null : text.marked(picked)?.shift(at);
    if (marked == null) {
      _paintLetters(text, look, at);
      return;
    }
    final a.BoxStyle? colors = RenderStyledBox.enclosingOf(text.bit.run)
        ?.page
        ?.setup
        .selection;
    _canvas.drawRect(
      marked,
      Paint()..color = inkOf(colors?.background ?? selectionInk, look.color),
    );
    final a.Color? color = colors?.color;
    if (color == null) {
      _paintLetters(text, look, at);
      return;
    }
    _canvas
      ..save()
      ..clipRect(marked, clipOp: ui.ClipOp.difference);
    _paintLetters(text, look, at);
    _canvas
      ..restore()
      ..save()
      ..clipRect(marked);
    _paintLetters(text, look, at, inkOf(color, look.color));
    _canvas.restore();
  }

  void _paintLetters(TextPiece text, TextLook look, Offset at, [Color? color]) {
    final Offset base = at + Offset(text.x, text.baseline);
    for (final TextRule rule in look.rules) {
      if (rule.kind != a.TextDecoration.lineThrough) {
        _paintRule(rule, text, look, base, color);
      }
    }
    final ui.Paragraph shaped = text.painted(
      color ?? look.color,
      shadows: look.shadows(color ?? look.color),
    );
    _canvas.drawParagraph(
      shaped,
      base - Offset(look.face.tracking / 2, shaped.alphabeticBaseline),
    );
    for (final TextRule rule in look.rules) {
      if (rule.kind == a.TextDecoration.lineThrough) {
        _paintRule(rule, text, look, base, color);
      }
    }
  }

  void _paintRule(
    TextRule rule,
    TextPiece text,
    TextLook look,
    Offset base,
    Color? color,
  ) {
    final double ratio =
        RenderStyledBox.enclosingOf(text.bit.run)?.look.around.pixelRatio ?? 1;
    double whole(double value) => (value * ratio + .5).floorToDouble() / ratio;
    final double ascent = look.face.measures.ascent;
    final double width = switch (rule.width) {
      final double width => math.max(1 / ratio, whole(width)),
      null => math.max(1 / ratio, look.face.size / 10),
    };
    final double thick = (width * ratio).floorToDouble() / ratio;
    final double top = switch (rule.kind) {
      a.TextDecoration.underline =>
        ascent + (rule.gap?.roundToDouble() ?? (width / 2).ceilToDouble()),
      a.TextDecoration.overline => -thick,
      _ => ascent * 2 / 3 - width / 2,
    };
    final double y = whole(whole(base.dy - ascent) + top);
    _canvas.drawRect(
      Rect.fromLTWH(base.dx, y, text.width, thick),
      Paint()..color = color ?? rule.color,
    );
  }
}
