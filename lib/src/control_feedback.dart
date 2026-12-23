import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/house.dart';
import 'package:arcane_ui_flutter/src/look.dart' show legible;
import 'package:arcane_ui_flutter/src/looks/book_art.dart' show PressedBlock;
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/panel.dart' show motionCurve;
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const noOverlay = WidgetStatePropertyAll(Colors.transparent);

/// Whether focus that moves now shows a ring, as `:focus-visible` does on the
/// web. A mouse leaves none, unlike in the highlight mode of Flutter.
bool get keyboardInUse {
  final FocusManager focus = FocusManager.instance;
  return focus.highlightMode == FocusHighlightMode.traditional &&
      (!InputWatch._pointed ||
          focus.highlightStrategy != FocusHighlightStrategy.automatic);
}

/// Remembers whether the last press came from a pointer or from a key.
abstract final class InputWatch {
  static bool _pointed = false;
  static int _apps = 0;

  static final Set<LogicalKeyboardKey> _modifiers = <LogicalKeyboardKey>{
    LogicalKeyboardKey.shift,
    LogicalKeyboardKey.control,
    LogicalKeyboardKey.alt,
    LogicalKeyboardKey.meta,
  };

  static void start() {
    if (_apps++ > 0) return;
    _pointed = false;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_press);
    HardwareKeyboard.instance.addHandler(_type);
  }

  static void stop() {
    if (--_apps > 0) return;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_press);
    HardwareKeyboard.instance.removeHandler(_type);
  }

  static void _press(PointerEvent event) {
    if (event is PointerDownEvent) _pointed = true;
  }

  static bool _type(KeyEvent event) {
    final LogicalKeyboardKey key = event.logicalKey;
    if (event is KeyDownEvent &&
        !key.synonyms.any(_modifiers.contains) &&
        !_modifiers.contains(key)) {
      _pointed = false;
    }
    return false;
  }
}

/// The tint of a Shadcn control that is held down.
Color heldWash(a.ArcaneTheme theme) =>
    Color(theme.colors.ink).withValues(alpha: .05);

/// Focus and press of a Shadcn control that is nothing but text.
Widget textFeedback(
  a.ArcaneTheme theme,
  Set<WidgetState> states,
  Widget child,
) => CustomPaint(
  foregroundPainter: states.ringed ? FocusRing.around(theme, radius: 4) : null,
  child: Opacity(
    opacity: states.contains(WidgetState.pressed) ? .7 : 1,
    child: child,
  ),
);

/// Keeps the outline of the app theme off a control that is only text.
Widget bareSurface(BuildContext _, Set<WidgetState> _, Widget? child) => child!;

extension KeyboardFocus on Set<WidgetState> {
  /// Focus that shows a ring. A tap moves focus without leaving one behind.
  bool get ringed => contains(WidgetState.focused) && keyboardInUse;

  /// Menus and their triggers also take focus from a pointer that rests there.
  bool get byKeyboard => ringed && !contains(WidgetState.hovered);
}

/// Flutter reports a ListTile whose Material lies behind a colored box, and
/// real ink would stay hidden there.
Widget choiceSurface(Widget tile) =>
    Material(type: MaterialType.transparency, child: tile);

/// The Material that Flutter widgets draw their ink on. The one of the page
/// lies under every card, so a part that an app puts into a slot gets its own.
/// A window outside the page has none at all, and text fields and ink wells
/// fail without it.
Widget hostSurface(BuildContext context, Widget child) => Material(
  type: MaterialType.transparency,
  textStyle: DefaultTextStyle.of(context).style,
  child: child,
);

/// An InkWell still arbitrates double taps, cancellation, scrolling and
/// intentional long presses. Only rebuild the decoration when states change.
class SurfaceAction extends StatefulWidget {
  const SurfaceAction({
    required this.theme,
    required this.child,
    this.onTap,
    this.onDoubleTap,
    this.onSecondaryTap,
    this.onLongPress,
    this.excludeFromSemantics = false,
    this.focusNode,
    this.card,
    this.parentPaintsFace = false,
    this.ruled = false,
    this.feedbackChild,
    this.restingOffset = 0,
    this.feedbackOffset = 0,
    this.borderRadius,
    this.fill,
    this.lip = 0,
    this.words = false,
    this.hoverFill,
    this.ring = true,
    this.face,
    super.key,
  });

  final a.ArcaneTheme theme;
  final Widget child;

  /// Draws the child in each state, in place of the feedback of the theme.
  final Widget Function(BuildContext, Set<WidgetState>)? face;

  /// The child is a line of text without a frame.
  final bool words;

  /// Height of the solid edge under a card.
  final double lip;

  /// Off inside a field, whose frame shows the focus.
  final bool ring;
  final VoidCallback? onTap, onDoubleTap, onSecondaryTap, onLongPress;
  final bool excludeFromSemantics;
  final FocusNode? focusNode;
  final a.CardVariant? card;
  final bool parentPaintsFace;

  /// The child has a rule above and below instead of a frame.
  final bool ruled;
  final ValueGetter<Widget>? feedbackChild;
  final double restingOffset;
  final double feedbackOffset;
  final BorderRadius? borderRadius;
  final Color? fill;

  /// Paints [fill] behind a clear [child], and this under the pointer.
  final Color? hoverFill;

  @override
  State<SurfaceAction> createState() => _SurfaceActionState();
}

class _SurfaceActionState extends State<SurfaceAction> {
  final states = WidgetStatesController();

  @override
  void dispose() {
    states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InkWell(
    focusNode: widget.focusNode,
    statesController: states,
    enableFeedback: false,
    splashFactory: NoSplash.splashFactory,
    overlayColor: noOverlay,
    excludeFromSemantics: widget.excludeFromSemantics,
    onTap: widget.onTap,
    onDoubleTap: widget.onDoubleTap,
    onSecondaryTap: widget.onSecondaryTap,
    onLongPress: widget.onLongPress,
    borderRadius: widget.borderRadius,
    child: ValueListenableBuilder(
      valueListenable: states,
      builder: switch (widget.face) {
        final face? => (
          BuildContext context,
          Set<WidgetState> states,
          Widget? _,
        ) => face(context, states),
        _ => buttonFeedback(
          widget.theme,
          a.ButtonVariant.ghost,
          fill: widget.fill,
          hoverFill: widget.hoverFill,
          card: widget.card,
          lip: widget.lip,
          parentPaintsFace: widget.parentPaintsFace,
          ruled: widget.ruled,
          feedbackChild: widget.feedbackChild,
          restingOffset: widget.restingOffset,
          feedbackOffset: widget.feedbackOffset,
          ring: widget.ring,
          radius: widget.borderRadius?.topLeft.x,
          words: widget.words,
        ),
      },
      child: widget.child,
    ),
  );
}

/// Material paints a button's fill outside its background builder. Listen
/// to the same controller so opacity and brightness include the entire face.
class ControlPress extends StatefulWidget {
  const ControlPress({required this.theme, required this.builder, super.key});

  final a.ArcaneTheme theme;
  final Widget Function(WidgetStatesController) builder;

  @override
  State<ControlPress> createState() => _ControlPressState();
}

class _ControlPressState extends State<ControlPress> {
  late final states = WidgetStatesController()..addListener(_syncHold);
  final held = ValueNotifier(false);

  void _syncHold() {
    // FilledButton changes disabled state while its parent is building.
    // Only publish a change in the hold, and defer a cancellation on disable.
    if (states.value.contains(WidgetState.disabled)) {
      if (held.value) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) held.value = states.value.contains(WidgetState.pressed);
        });
      }
    } else {
      held.value = states.value.contains(WidgetState.pressed);
    }
  }

  @override
  void dispose() {
    states.dispose();
    held.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: held,
    builder: (context, value, child) =>
        pressEffect(widget.theme.surfaceStyle, value, child!),
    child: widget.builder(states),
  );
}

// CSS brightness multiplies RGB and preserves alpha. Keep the child mounted
// across pointer changes and avoid allocating an image layer while idle.
Widget pressEffect(a.SurfaceStyle style, bool held, Widget child) {
  switch (style) {
    case a.SurfaceStyle.plain:
      return ImageFiltered(
        enabled: held,
        imageFilter: const ColorFilter.matrix([
          .92, 0, 0, 0, 0, // red
          0, .92, 0, 0, 0, // green
          0, 0, .92, 0, 0, // blue
          0, 0, 0, 1, 0, // alpha
        ]),
        child: child,
      );
    case a.SurfaceStyle.outlined:
      return Opacity(opacity: held ? .9 : 1, child: child);
    default:
      return child;
  }
}

/// A face standing on a hard slab. The slab stays on the ground while the
/// face rises under the pointer, and the face covers it when pressed.
class SlabFace extends StatelessWidget {
  const SlabFace({
    required this.theme,
    required this.depth,
    required this.child,
    this.ink,
    this.corners = BorderRadius.zero,
    this.lift = 2,
    this.hover = false,
    this.held = false,
    this.sunk = false,
    super.key,
  });

  final a.ArcaneTheme theme;

  /// Color of the slab, or null when the parent paints it.
  final Color? ink;
  final double depth, lift;
  final BorderRadius corners;
  final bool hover, held;

  /// Stays pressed, as a toggle does while it is on.
  final bool sunk;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool still =
        theme.reducedMotion || MediaQuery.disableAnimationsOf(context);
    final a.MotionTiming timing = held
        ? theme.transitions.fast
        : theme.transitions.base;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        end: sunk || held && !still
            ? depth
            : hover && !still
            ? -lift
            : 0,
      ),
      duration: still ? Duration.zero : timing.duration,
      curve: motionCurve(timing.easing),
      builder: (_, double travel, _) {
        final double rest = held ? 0 : depth - travel;
        return Transform.translate(
          offset: Offset(travel, travel),
          transformHitTests: false,
          child: CustomPaint(
            painter: rest <= 0 || ink == null
                ? null
                : OuterCardShadow(
                    corners,
                    BoxShadow(color: ink!, offset: Offset(rest, rest)),
                    tuck: 1,
                  ),
            child: child,
          ),
        );
      },
    );
  }
}

Color focusInk(a.Palette colors, Color base) => Color(
  <int>[colors.focusRing, colors.ink, colors.onAccent].firstWhere(
    (int ink) => a.contrastRatio(ink, base.toARGB32()) >= 3,
    orElse: () => colors.surface,
  ),
);

/// Whether faces lie on a hard shadow that they press flat.
bool standsOnSlabs(a.ArcaneTheme theme) =>
    theme.controls.buttonStyle == a.ButtonStyleId.neubrutalism;

/// Keyboard focus of a control on [fill]. Windows dots the rectangle of the
/// label and Neon lights its ring. Themes whose rings stand outside keep one
/// color for all of them, or one that reads on the [ground] around the control.
/// Cells that are [joined] to their neighbors leave no room for that.
/// Elsewhere the ring reads on [fill], inside a [border] of its own color and
/// [outset] from any other edge. One in the color of the page goes inside too.
CustomPainter focusMark(
  a.ArcaneTheme theme, {
  required Color fill,
  Color? ground,
  Color border = Colors.transparent,
  double borderWidth = 0,
  double radius = 0,
  double width = 3,
  double outset = 0,
  bool joined = false,
}) {
  if (isStudio(theme)) {
    return studioRing(theme, fill: fill, radius: radius, joined: joined);
  }
  final a.Palette colors = theme.colors;
  final a.ButtonStyleId style = theme.controls.buttonStyle;
  final int base = Color.alphaBlend(fill, Color(colors.background)).toARGB32();
  if (theme.surfaceStyle == a.SurfaceStyle.classic) {
    return DottedFocus(
      legible(
        colors.ink,
        colors.roles?.primaryForeground ?? colors.background,
        <int>[base],
        ratio: 3,
      ),
      inset: borderWidth + 3,
    );
  }
  if (isNeon(theme)) return NeonRing(Color(colors.focusRing), radius: radius);
  final Color outer = ground == null
      ? Color(colors.focusRing)
      : focusInk(colors, ground);
  if (joined && style == a.ButtonStyleId.neucomic) {
    return FocusRing(outer, 0, borderWidth + 2, width: 2);
  }
  final bool fine = hairlines(theme);
  if (FocusRing.outside(theme) && !(joined && fine)) {
    return FocusRing.around(theme, radius: radius, color: outer);
  }
  final Color ring = focusInk(colors, Color(base));
  final bool dashed = theme.surfaceStyle == a.SurfaceStyle.terminal;
  if (!dashed && a.contrastRatio(ring.toARGB32(), colors.background) < 3) {
    return FocusRing(ring, radius, borderWidth + 2, width: 2, hairline: fine);
  }
  final bool hidden =
      border.a > 0 && a.contrastRatio(ring.toARGB32(), border.toARGB32()) < 3;
  return FocusRing(
    ring,
    radius,
    hidden ? borderWidth : -outset,
    width: width,
    dashed: dashed,
    hairline: fine,
  );
}

/// Ring around a part that takes focus without being a control.
class FocusFrame extends StatelessWidget {
  const FocusFrame({
    required this.theme,
    required this.node,
    required this.child,
    super.key,
  });

  final a.ArcaneTheme theme;
  final FocusNode node;
  final Widget child;

  Color get _page => Color(theme.colors.background);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: node,
    builder: (_, Widget? child) => CustomPaint(
      foregroundPainter: !node.hasPrimaryFocus || !keyboardInUse
          ? null
          : isNeon(theme)
          ? NeonRing(Color(theme.colors.focusRing), radius: theme.radius)
          : theme.surfaceStyle == a.SurfaceStyle.classic ||
                theme.surfaceStyle == a.SurfaceStyle.terminal
          // Dots and dashes around the words, never through them.
          ? focusMark(theme, fill: _page, borderWidth: -5, outset: wordOutset)
          : FocusRing.around(
              theme,
              radius: theme.radius,
              color: focusInk(theme.colors, _page),
            ),
      child: child,
    ),
    child: child,
  );
}

/// Ring inside the edge of a control, or outside it when [inset] is negative.
/// A [dashed] ring closes its corners as character frames do.
class FocusRing extends CustomPainter {
  const FocusRing(
    this.color,
    this.radius,
    this.inset, {
    this.width = 3,
    this.dashed = false,
    this.hairline = false,
    this.whole = false,
    this.lip = 0,
    this.open = false,
  });

  /// Along the inner edge of a mark, where no scroll viewport clips it.
  FocusRing.inside(
    a.ArcaneTheme theme,
    Color color, {
    double radius = 0,
    bool open = false,
  }) : this(
         color,
         radius,
         0,
         width: 2,
         dashed: theme.surfaceStyle == a.SurfaceStyle.terminal,
         hairline: hairlines(theme),
         open: open,
       );

  /// Outside a control and the [lip] under it, with the gap and the weight of
  /// [theme]. A line around the control pushes it [clear].
  FocusRing.around(
    a.ArcaneTheme theme, {
    double radius = 0,
    Color? color,
    double lip = 0,
    double clear = 0,
  }) : this(
         color ?? Color(theme.colors.focusRing),
         radius,
         -_distance(theme) - clear,
         width: _weight(theme),
         dashed: theme.surfaceStyle == a.SurfaceStyle.terminal,
         hairline: hairlines(theme),
         whole: isHouse(theme) || isNeon(theme),
         lip: lip,
       );

  static double _distance(a.ArcaneTheme theme) =>
      switch (theme.controls.buttonStyle) {
        a.ButtonStyleId.minimalism || a.ButtonStyleId.ascii => 5,
        a.ButtonStyleId.neucomic ||
        a.ButtonStyleId.neubrutalism ||
        a.ButtonStyleId.knowledgeBase => 6,
        a.ButtonStyleId.studio => 3,
        _ => 4,
      };

  static double _weight(a.ArcaneTheme theme) =>
      switch (theme.controls.buttonStyle) {
        a.ButtonStyleId.knowledgeBase ||
        a.ButtonStyleId.neucomic ||
        a.ButtonStyleId.neubrutalism => 3,
        _ => 2,
      };

  /// Whether the rings of all controls stand outside their edge, as on the web.
  /// The others keep them inside, where no scroll viewport clips them.
  static bool outside(a.ArcaneTheme theme) =>
      switch (theme.controls.buttonStyle) {
        a.ButtonStyleId.minimalism ||
        a.ButtonStyleId.neucomic ||
        a.ButtonStyleId.shadcn ||
        a.ButtonStyleId.knowledgeBase ||
        a.ButtonStyleId.neubrutalism => true,
        a.ButtonStyleId.arcane => isHouse(theme),
        _ => false,
      };

  /// Room that a ring takes outside its control, or none where it stays in.
  static double reach(a.ArcaneTheme theme) =>
      outside(theme) ? _distance(theme) : 0;

  static double weight(a.ArcaneTheme theme) =>
      outside(theme) || isStudio(theme) ? _weight(theme) : 3;

  final Color color;
  final double radius, inset, width, lip;
  final bool dashed;

  /// Keeps the ring on whole device pixels.
  final bool hairline;

  /// A label ends on a fraction of a pixel, which would blur the far side.
  final bool whole;

  /// Squares the lower corners, where a panel hangs from the control.
  final bool open;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect edge = Offset.zero & size;
    final Rect box = hairline
        ? PixelGrid(canvas).frame(edge)
        : whole
        ? Rect.fromLTRB(
            0,
            0,
            size.width.roundToDouble(),
            (size.height + lip).roundToDouble(),
          )
        : edge;
    if (dashed) return CellFocus(color).paint(canvas, box.deflate(inset));
    final RRect outer = growShape(
      BorderRadius.vertical(
        top: Radius.circular(radius),
        bottom: Radius.circular(open ? 0 : radius),
      ).toRRect(box),
      -inset,
    );
    canvas.drawDRRect(outer, growShape(outer, -width), Paint()..color = color);
  }

  @override
  bool shouldRepaint(FocusRing old) =>
      color != old.color ||
      radius != old.radius ||
      inset != old.inset ||
      width != old.width ||
      lip != old.lip ||
      dashed != old.dashed ||
      hairline != old.hairline ||
      whole != old.whole ||
      open != old.open;
}

/// Thick line below a control that has no face.
class TapLine extends CustomPainter {
  const TapLine(this.color, this.width);
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTWH(0, size.height, size.width, width),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(TapLine old) => color != old.color || width != old.width;
}

/// Whether controls without a frame take the color of the pointer state. A box
/// at the edge of their characters would run through them.
bool inkFeedback(a.ArcaneTheme theme) =>
    theme.colors.roles != null &&
    theme.controls.buttonStyle == a.ButtonStyleId.ascii;

/// Room between words and the dashes around them.
const double wordOutset = 4;

/// Paint inside the control so a scroll viewport cannot clip its focus ring.
/// Transform the content only. Its pointer target stays fixed while held.
/// [words] are a link in running text or a title, see [inkFeedback]. A control
/// that is not [framed] draws its own hover and press.
ButtonLayerBuilder buttonFeedback(
  a.ArcaneTheme theme,
  a.ButtonVariant variant, {
  double borderWidth = 0,
  Color? fill,
  Color? hoverFill,
  double? radius,
  bool field = false,
  a.CardVariant? card,
  ValueGetter<Widget>? feedbackChild,
  double restingOffset = 0,
  double feedbackOffset = 0,
  bool outerEffect = false,
  bool parentPaintsFace = false,
  bool ruled = false,
  bool words = false,
  bool framed = true,
  double ringOutset = 0,
  double lip = 0,
  bool ring = true,
}) => (context, states, child) {
  final enabled = !states.contains(WidgetState.disabled);
  final held = enabled && states.contains(WidgetState.pressed);
  final hover = enabled && states.contains(WidgetState.hovered);
  final focused = enabled && ring && states.ringed;
  final style = theme.surfaceStyle;
  final colors = theme.colors;
  final base = fill == null
      ? Color(colors.fill(variant))
      : Color.alphaBlend(fill, Color(colors.surface));
  final slabs = standsOnSlabs(theme);
  // Shadcn fields show focus in their own frame.
  final around =
      FocusRing.outside(theme) &&
      !slabs &&
      (theme.controls.buttonStyle != a.ButtonStyleId.shadcn ||
          card != null ||
          !field);
  final outline = around ? Color(colors.focusRing) : focusInk(colors, base);
  final outset = around
      ? math.max(ringOutset, FocusRing.reach(theme))
      : ringOutset;
  final edge = radius ?? theme.radius;
  final inked = words && inkFeedback(theme);
  if (inked) {
    child = ImageFiltered(
      enabled: held || hover,
      imageFilter: ColorFilter.mode(
        Color(held ? colors.roles!.success : colors.roles!.secondaryForeground),
        BlendMode.srcIn,
      ),
      child: child,
    );
  }
  final motion =
      !theme.reducedMotion && !MediaQuery.disableAnimationsOf(context);
  if (feedbackChild != null) {
    // A custom face owns the whole hover and press treatment. Keep the
    // keyboard ring and hit testing anchored to the original target.
    final active = held || hover;
    final delta = motion ? (active ? feedbackOffset : restingOffset) : 0.0;
    return CustomPaint(
      foregroundPainter: focused
          ? _ControlEdge(
              theme,
              outline,
              edge,
              borderWidth,
              false,
              false,
              true,
              outset: outset,
            )
          : null,
      child: Transform.translate(
        offset: Offset(delta, delta),
        transformHitTests: false,
        child: active ? feedbackChild() : child,
      ),
    );
  }
  if (isStudio(theme)) {
    return studioFeedback(
      theme,
      states,
      child!,
      radius: words ? 2 : radius ?? theme.radius,
      bare: field || parentPaintsFace,
      words: words,
      ring: ring,
    );
  }
  if (isHouse(theme)) {
    return houseFeedback(
      context,
      theme,
      states,
      child!,
      radius: radius ?? (words ? 4 : theme.radius),
      solid: variant == a.ButtonVariant.ghost ? null : base,
      card: card != null && card != a.CardVariant.ghost,
      bare: words || field || parentPaintsFace,
      lip: lip,
    );
  }
  // A ghost card wraps a control that paints its own surface. Keep the
  // keyboard ring without painting a second face across its hit target.
  final ghost =
      card == a.CardVariant.ghost &&
      (style == a.SurfaceStyle.bold || parentPaintsFace);
  final slabRing = focused && slabs ? FocusRing.around(theme) : null;
  if (slabs && card != null && !ghost) {
    return SlabFace(
      theme: theme,
      depth: 5,
      hover: hover,
      held: held,
      child: CustomPaint(foregroundPainter: slabRing, child: child),
    );
  }
  if (slabs && card == null && !field && variant == a.ButtonVariant.ghost) {
    // Text without a face of its own is underlined and stays in place.
    return CustomPaint(
      painter: held || hover
          ? TapLine(
              DefaultTextStyle.of(context).style.color ?? Color(colors.ink),
              held ? 5 : 3,
            )
          : null,
      foregroundPainter: slabRing,
      child: child,
    );
  }
  final underlined = words && style == a.SurfaceStyle.paper;
  final interactive =
      framed && !ghost && !inked && !underlined && (held || hover);
  if (underlined && (held || hover)) {
    child = DefaultTextStyle.merge(
      style: TextStyle(
        decoration: TextDecoration.underline,
        decorationThickness: held ? 2 : 1,
      ),
      child: child!,
    );
  }
  // A Shadcn card darkens under the pointer instead of fading.
  final bool tinted =
      card != null && theme.controls.buttonStyle == a.ButtonStyleId.shadcn;
  if (style == a.SurfaceStyle.bold && motion && !field) {
    final bool comic = a.ComicPrint.of(theme) != null;
    final offset = held
        ? (comic ? const Offset(1, 1) : const Offset(2, 2))
        : !hover
        ? Offset.zero
        : ghost
        ? const Offset(-1, -1)
        : comic
        ? Offset.zero
        : const Offset(-2, -2);
    child = Transform.translate(
      offset: offset,
      transformHitTests: false,
      child: child,
    );
  } else if (ghost &&
      (style == a.SurfaceStyle.bold ||
          style == a.SurfaceStyle.classic ||
          style == a.SurfaceStyle.terminal ||
          style == a.SurfaceStyle.paper)) {
    child = anchored(theme, Opacity(opacity: held ? .9 : 1, child: child));
  }
  final control = CustomPaint(
    painter: hoverFill != null
        ? PixelFill(interactive ? hoverFill : base)
        : interactive &&
              style != a.SurfaceStyle.paper &&
              (field || style == a.SurfaceStyle.bold)
        ? _ControlFill(theme, base, edge, held)
        : null,
    foregroundPainter: interactive || focused
        ? _ControlEdge(
            theme,
            outline,
            edge,
            borderWidth,
            interactive && held,
            interactive && hover,
            focused,
            outset: inked
                ? wordOutset
                : slabs && ghost
                ? FocusRing.reach(theme)
                : outset,
            card: card != null,
            ruled: ruled,
            words: words,
            tint: tinted && interactive
                ? Color(colors.ink).withValues(alpha: held ? .07 : .03)
                : null,
          )
        : null,
    child: child,
  );
  return field || outerEffect || tinted
      ? control
      : pressEffect(style, held, control);
};

class _ControlFill extends CustomPainter {
  const _ControlFill(this.theme, this.base, this.radius, this.held);

  final a.ArcaneTheme theme;
  final Color base;
  final double radius;
  final bool held;

  @override
  void paint(Canvas canvas, Size size) {
    final p = theme.colors;
    final a.ComicPrint? print = a.ComicPrint.of(theme);
    final color = switch (theme.surfaceStyle) {
      a.SurfaceStyle.bold when print != null => Color(print.hover),
      a.SurfaceStyle.classic || a.SurfaceStyle.terminal => null,
      a.SurfaceStyle.plain when held => Color.lerp(base, Colors.black, .08),
      a.SurfaceStyle.glow => Color.lerp(base, Color(p.focusRing), .12),
      a.SurfaceStyle.bold => Color.lerp(base, Color(p.ink), held ? .14 : .05),
      _ => Color.lerp(
        base,
        Color(base == Color(p.surface) ? p.ink : p.background),
        held ? .16 : .10,
      ),
    };
    if (color != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_ControlFill old) =>
      theme != old.theme ||
      base != old.base ||
      radius != old.radius ||
      held != old.held;
}

class _ControlEdge extends CustomPainter {
  const _ControlEdge(
    this.theme,
    this.ring,
    this.radius,
    this.inset,
    this.held,
    this.hover,
    this.focused, {
    this.outset = 0,
    this.card = false,
    this.ruled = false,
    this.words = false,
    this.tint,
  });

  final a.ArcaneTheme theme;
  final Color ring;
  final double radius, inset, outset;
  final bool held, hover, focused, card, ruled, words;
  final Color? tint;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = Offset.zero & size;
    final Rect rect = hairlines(theme) ? PixelGrid(canvas).frame(box) : box;
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius),
    ).scaleRadii();
    final paint = Paint();
    if (tint case final Color tint) {
      canvas.drawRRect(shape, Paint()..color = tint);
    }
    void stroke(Color color, double width, double gap) {
      final outer = growShape(shape, -gap);
      if (outer.isEmpty) return;
      final inner = growShape(outer, -width);
      paint.color = color;
      if (inner.isEmpty) {
        canvas.drawRRect(outer, paint);
      } else {
        canvas.drawDRRect(outer, inner, paint);
      }
    }

    // A target no taller than its text has no room for a line inside.
    final bool low = size.height < 28;
    final p = theme.colors;
    final a.ComicPrint? print = a.ComicPrint.of(theme);
    if (ruled && hover && !held) {
      final side = BorderSide(color: Color(p.ink), width: 2);
      Border(top: side, bottom: side).paint(canvas, rect);
    } else if (ruled && held) {
      stroke(Color(p.ink), 2, 0);
    } else if (held || hover) {
      switch (theme.surfaceStyle) {
        case a.SurfaceStyle.classic:
          final a.ThemePalette? palette = p.roles;
          if (palette == null) {
            stroke(Color(p.ink), held ? 2 : 1, inset);
          } else if (held || card) {
            paintClassicEdge(
              canvas,
              rect.deflate(inset),
              palette,
              held ? ClassicEdge.pressed : ClassicEdge.raised,
            );
          }
        case a.SurfaceStyle.terminal:
          stroke(
            Color(
              held
                  ? p.roles?.success ?? p.accent
                  : p.roles?.accentForeground ?? p.ink,
            ),
            held ? 2 : 1,
            inset,
          );
        case a.SurfaceStyle.glow:
          // Words have no edge to light, so the ground behind them does.
          final double wash = held ? (words ? .24 : .14) : (words ? .12 : 0);
          canvas.drawRRect(
            words ? shape.inflate(2) : shape,
            paint..color = Color(p.focusRing).withValues(alpha: wash),
          );
          if (!words) stroke(Color(p.focusRing), 1, inset);
        case a.SurfaceStyle.bold when print != null:
          stroke(Color(print.line), 1, inset);
        case a.SurfaceStyle.bold:
          stroke(ring, held ? 2 : 1, inset);
        case a.SurfaceStyle.plain:
          if (!held && !low) stroke(Color(p.muted), 1, inset);
        case a.SurfaceStyle.paper:
          stroke(ring, 1, inset);
          if (held) const PressedBlock(held: true).paint(canvas, size);
        case a.SurfaceStyle.outlined:
          stroke(ring, 1, inset);
      }
    }
    if (!focused) return;
    switch (theme.surfaceStyle) {
      case a.SurfaceStyle.terminal:
        CellFocus(ring).paint(canvas, rect.inflate(outset));
      case a.SurfaceStyle.classic:
        DottedFocus(
          ring,
          inset: outset > 0 ? 1 - outset : inset + 3,
        ).paint(canvas, size);
      case a.SurfaceStyle.glow:
        NeonRing(
          ring,
          radius: radius,
          gap: words ? 2 : outset,
        ).paint(canvas, size);
      default:
        final double reach = outset == 0 && low ? 5 : outset;
        stroke(ring, FocusRing.weight(theme), reach > 0 ? -reach : inset + 1);
    }
  }

  @override
  bool shouldRepaint(_ControlEdge old) =>
      theme != old.theme ||
      ring != old.ring ||
      radius != old.radius ||
      inset != old.inset ||
      outset != old.outset ||
      tint != old.tint ||
      ruled != old.ruled ||
      words != old.words ||
      held != old.held ||
      hover != old.hover ||
      card != old.card ||
      focused != old.focused;
}

/// Tells a trigger that its menu is showing. The trigger keeps its
/// tint until it closes.
class MenuOpen extends InheritedWidget {
  const MenuOpen({required this.open, required super.child, super.key});
  final bool open;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MenuOpen>()?.open ?? false;

  @override
  bool updateShouldNotify(MenuOpen old) => open != old.open;
}
