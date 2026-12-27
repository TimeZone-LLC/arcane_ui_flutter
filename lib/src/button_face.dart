import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/link_rule.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart' show InkBox;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show BoxParentData, RenderShiftedBox;

import 'box.dart';
import 'cell_frame.dart';
import 'control_feedback.dart';
import 'look.dart';
import 'looks/book_art.dart';
import 'looks/comic_states.dart' show HeldLine;
import 'meters.dart';
import 'neon.dart';
import 'panel.dart';
import 'studio.dart' show FineBox;
import 'whole_words.dart';

double buttonTapPadding(
  BuildContext context,
  a.ArcaneTheme theme,
  a.ButtonFace face,
) => keepsTapRoom(context, theme)
    ? math.max(0, kMinInteractiveDimension - face.height)
    : 0;

// A horizontal button row measures its gap between painted faces. Count
// the invisible touch padding towards that gap when the row wraps.
class ButtonRun extends InheritedWidget {
  const ButtonRun(
    this.inset, {
    this.top,
    this.reach = 0,
    this.forRow,
    required super.child,
    super.key,
  });

  final double inset;
  final double? top;

  /// What an icon button adds to its width for a finger.
  final double reach;
  final a.Wrap? forRow;

  static a.ButtonFace? plainFace(a.Widget child, a.ArcaneTheme theme) {
    if (child is! a.Button ||
        child.runtimeType != a.Button ||
        child.label == null ||
        child.size.isIcon) {
      return null;
    }
    return theme.buttonFace(child.variant, child.size);
  }

  static double sharedInset(
    BuildContext context,
    a.Wrap row,
    a.ArcaneTheme theme,
  ) {
    if (row.direction != a.Axis.horizontal ||
        row.runSpacing == 0 ||
        row.children.length < 2 ||
        !keepsTapRoom(context, theme)) {
      return 0;
    }
    double inset = 0;
    for (final child in row.children) {
      // Mixed rows and specialized controls keep their own layout rules.
      final face = plainFace(child, theme);
      if (face == null) return 0;
      inset = math.max(inset, kMinInteractiveDimension - face.height);
    }
    return math.min(row.runSpacing, inset);
  }

  /// The icon buttons of a Shadcn row take the gaps between them, so their
  /// faces stay as far apart on a touch screen as the page asked for.
  static double sharedReach(
    BuildContext context,
    a.Wrap row,
    a.ArcaneTheme theme,
  ) {
    if (theme.controls.buttonStyle != a.ButtonStyleId.shadcn ||
        row.direction != a.Axis.horizontal ||
        !coarsePointer(context)) {
      return 0;
    }
    double reach = 0;
    for (final a.Widget child in row.children) {
      final a.Widget button = child is a.ButtonSource ? child.button : child;
      if (button is! a.Button || !button.size.isIcon) return 0;
      final double face = theme.buttonFace(button.variant, button.size)!.height;
      reach = math.max(reach, theme.targetSize - face);
    }
    return reach;
  }

  @override
  bool updateShouldNotify(ButtonRun oldWidget) =>
      oldWidget.inset != inset ||
      oldWidget.top != top ||
      oldWidget.reach != reach ||
      oldWidget.forRow != forRow;

  // The toolbar and panel include padding around the action row. Spend
  // that space on the outer halves of the first and last hit targets.
  static EdgeInsets? surfacePadding(
    BuildContext context,
    a.ArcaneTheme theme,
    a.Widget? child,
    EdgeInsets? padding,
  ) {
    if (padding == null ||
        padding.vertical == 0 ||
        !keepsTapRoom(context, theme)) {
      return padding;
    }
    // A width constraint does not add any space around the controls.
    if (child is a.ArcaneBox &&
        child.child is a.Collection &&
        child.margin == null &&
        child.padding == null &&
        child.border == null &&
        child.background == null &&
        child.height == null) {
      child = child.child;
    }
    // Only the outer edges of a shrink-wrapped stack can use its padding.
    // The column already credits the gap above its last action.
    final stack = switch (child) {
      a.Collection() => (child.children, child.gap),
      a.Column()
          when child.mainAxisSize == a.MainAxisSize.min &&
              child.effectiveDirection == a.FlexDirection.column &&
              child.effectiveMainAxisAlignment == a.MainAxisAlignment.start =>
        (child.children, child.effectiveSpacing),
      _ => null,
    };
    if (stack != null) {
      final (items, gap) = stack;
      if (items.isEmpty) return padding;
      final first = items.first;
      final last = items.last;
      final top = first is a.Wrap
          ? sharedInset(context, first, theme) / 2
          : 0.0;
      double bottom = items.length == 1 ? top : 0;
      if (items.length > 1 && gap > 0 && last.runtimeType == a.Button) {
        final face = plainFace(last, theme);
        if (face != null && theme.targetSize <= kMinInteractiveDimension) {
          bottom = math.max(0, theme.targetSize - face.height - gap);
        }
      }
      return padding.copyWith(
        top: math.max(0, padding.top - top),
        bottom: math.max(0, padding.bottom - bottom),
      );
    }
    if (child is! a.Wrap ||
        child.direction != a.Axis.horizontal ||
        child.children.isEmpty) {
      return padding;
    }
    final inset = sharedInset(context, child, theme);
    double? extra;
    for (final button in child.children) {
      final face = plainFace(button, theme);
      if (face == null) return padding;
      final space = inset > 0
          ? math.max(inset, theme.targetSize - face.height)
          : math.max(0.0, kMinInteractiveDimension - face.height);
      extra = math.min(extra ?? space, space);
    }
    final used = math.min(extra ?? 0.0, padding.vertical);
    final top = (used / 2).clamp(
      math.max(0.0, used - padding.bottom),
      padding.top,
    );
    return padding.copyWith(
      top: padding.top - top,
      bottom: math.max(0, padding.bottom - (used - top)),
    );
  }
}

// A thick border adds several pixels to the natural width. On narrow
// surfaces let the label use that much of the inner padding before wrapping.
class _FlexibleInset extends SingleChildRenderObjectWidget {
  final double inset;
  const _FlexibleInset(this.inset, {required super.child});

  @override
  _RenderFlexibleInset createRenderObject(BuildContext context) =>
      _RenderFlexibleInset(inset);

  @override
  void updateRenderObject(BuildContext context, _RenderFlexibleInset box) {
    if (box.inset == inset) return;
    box.inset = inset;
    box.markNeedsLayout();
  }
}

class _RenderFlexibleInset extends RenderShiftedBox {
  double inset;
  _RenderFlexibleInset(this.inset) : super(null);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      super.computeMaxIntrinsicWidth(height) + 2 * inset;

  Size _size(BoxConstraints bounds, Size label) =>
      bounds.constrain(Size(label.width + 2 * inset, label.height));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _size(constraints, child!.getDryLayout(constraints));

  @override
  void performLayout() {
    final label = child!..layout(constraints, parentUsesSize: true);
    size = _size(constraints, label.size);
    (label.parentData! as BoxParentData).offset = Offset(
      (size.width - label.size.width) / 2,
      0,
    );
  }
}

/// Paint the entire face inside Material's stationary tap and focus target.
/// Padded targets let even a 24px Win95 face receive taps over 48px.
Widget styledButton(
  BuildContext context,
  a.Button button,
  a.ArcaneTheme theme,
  a.ButtonFace face,
  Widget Function(a.Widget) render,
  FocusNode? focusNode,
  VoidCallback? action, {
  bool row = false,
}) {
  final reduced =
      theme.reducedMotion || MediaQuery.disableAnimationsOf(context);
  final target = theme.targetSize;
  final a.ThemePalette palette = theme.colors.roles!;
  final minimum = button is a.InputGroupButton && face.comic
      ? math.max(face.height, button.editorHeight)
      : face.height;
  final bool studio = face.studio;
  final bool grown = studio
      ? coarsePointer(context)
      : target > kMinInteractiveDimension;
  final height = grown ? math.max(minimum, target) : minimum;
  final double letters = controlLetters(context, theme, face.size);
  final radius = BorderRadius.circular(face.radius);
  Widget settled(Widget layer) =>
      face.arcane ? PixelAnchor(child: layer) : anchored(theme, layer);
  // A button that stays pressed keeps the face of the pointer, unless its
  // fill, its print or its icon tells already.
  final bool pressed =
      button.pressed == true &&
      switch (face.style) {
        a.ButtonStyleId.neucomic || a.ButtonStyleId.neon => false,
        a.ButtonStyleId.arcane || a.ButtonStyleId.shadcn =>
          !face.ghost && button.variant != a.ButtonVariant.primary,
        a.ButtonStyleId.minimalism => button.variant != a.ButtonVariant.primary,
        a.ButtonStyleId.neubrutalism => !face.ghost,
        a.ButtonStyleId.knowledgeBase => button is! a.RatingButton,
        a.ButtonStyleId.studio => false,
        _ => true,
      };
  final run = context.dependOnInheritedWidgetOfExactType<ButtonRun>();
  final gap = run?.inset ?? 0;
  final bool neon = isNeon(theme);
  // Place the gap inside the hit area but outside the paint, even when
  // an enlarged label wraps. Keep at least the theme's target size when
  // the available gap is smaller than the transparent tap padding.
  // An icon of these themes takes no more than the target of the theme, so a
  // title or a line of text beside it keeps its room on a phone.
  final double reach = !button.size.isIcon
      ? 0
      : run != null && run.reach > 0
      ? run.reach
      : (neon || face.shadcn) && keepsTapRoom(context, theme)
      ? math.max(0, target - height)
      : 0;
  final inset = gap > 0 || reach > 0 ? math.max(gap, target - height) : 0.0;
  final narrow = face.classic && button.compact && !button.size.isIcon;
  final flexibleInset = face.brutal && !button.size.isIcon
      ? face.borderWidth
      : 0.0;
  // Only the builders below run inside the menu that opened. These themes
  // light its trigger, and Win95 and Studio hold it down.
  bool opened(BuildContext context) =>
      (face.brutal || face.comic || face.arcane || neon) &&
      MenuOpen.of(context);
  // Minimalism swaps the ink and paper of a trigger while its panel is open.
  bool turned(BuildContext context, Set<WidgetState> states) =>
      face.style == a.ButtonStyleId.minimalism &&
      !states.contains(WidgetState.disabled) &&
      MenuOpen.of(context);
  bool lit(BuildContext context, Set<WidgetState> states) =>
      !states.contains(WidgetState.disabled) &&
      (states.contains(WidgetState.hovered) || pressed || opened(context));
  bool down(BuildContext context, Set<WidgetState> states) =>
      !states.contains(WidgetState.disabled) &&
      (states.contains(WidgetState.pressed) ||
          studio && button is! a.RatingButton && button.pressed == true ||
          (face.classic || studio) && MenuOpen.of(context));
  // The arrow of an Ascii action gives way to an icon.
  final arrow =
      button.variant == a.ButtonVariant.primary &&
      button.icon == null &&
      !button.loading &&
      button.label != null;
  return FilledButton(
    // The background builder paints raised shadows and translates the face.
    // Material's default clip would cut both off at the resting bounds.
    clipBehavior: Clip.none,
    focusNode: focusNode,
    autofocus: button.autofocus,
    onPressed: action,
    style: FilledButton.styleFrom(
      elevation: 0,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      overlayColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      disabledBackgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius),
      tapTargetSize: inset > 0 || !keepsTapRoom(context, theme)
          ? MaterialTapTargetSize.shrinkWrap
          : MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      minimumSize: Size(
        math.max(
          button.minWidth ?? 0,
          button.size.isIcon
              ? height + reach
              : narrow
              ? height
              : studio && !grown && button.label == null
              ? 0
              : math.max(target, face.classic ? face.minWidth : 0),
        ),
        height + inset,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: button is a.InputGroupButton && face.terminal
            ? a.InputGroupButton.paddingX
            : narrow
            ? 7
            : face.paddingX - flexibleInset,
        // Enlarged and wrapped words stay inside the frame.
        vertical: face.terminal && button.label != null
            ? math.max(0, (face.height - face.lineHeight.ceil() + inset) / 2)
            : button.words == null || button.truncate
            ? 0
            : _labelRoom(face, button.icon),
      ),
      alignment: row ? AlignmentDirectional.centerStart : null,
      animationDuration: reduced ? Duration.zero : theme.motionDuration,
      textStyle: TextStyle(
        fontFamily: face.font,
        fontFamilyFallback: faceFallback(face.font),
        leadingDistribution: face.arcane
            ? TextLeadingDistribution.even
            : faceLeading(face.font),
        fontSize: letters,
        height:
            (letters > face.size
                ? math.max(face.lineHeight, letters * 1.25)
                : face.lineHeight) /
            letters,
        letterSpacing: face.tracking,
        fontWeight: FontWeight.values[(face.weight ~/ 100 - 1).clamp(0, 8)],
      ),
      foregroundBuilder: (context, states, child) {
        final disabled = states.contains(WidgetState.disabled);
        final held = down(context, states);
        // Play keeps its brackets when focus leaves. Reduced motion uses
        // the same brackets with muted text, without toggled semantics.
        final paused =
            face.terminal &&
            face.ghost &&
            button is a.AsciiButton &&
            button.motionPaused == true;
        final hover = lit(context, states);
        final ink = Color(
          disabled && face.classic
              ? disabledInk(palette).toARGB32()
              : disabled && face.terminal
              ? theme.colors.muted
              : disabled && _broken(face, button)
              ? theme.colors.ink
              : turned(context, states)
              ? theme.colors.surface
              : held
              ? face.heldInk
              : hover || paused
              ? face.hoverInk
              : face.ink,
        );
        final secondary = button.variant == a.ButtonVariant.secondary;
        final bracketed = paused || hover || states.ringed;
        final chevrons = face.ghost && !bracketed;
        final braces = button is! a.RatingButton && (secondary || face.ghost);
        final underline = hover || held ? face.hoverUnderline : face.underline;
        Widget glyph(String text) => ExcludeSemantics(
          child: Text(
            text,
            style: braces && (!disabled || paused)
                ? TextStyle(
                    color: Color(
                      bracketed
                          ? theme.colors.accent
                          : face.ghost
                          ? theme.colors.muted
                          : face.hoverInk,
                    ),
                  )
                : null,
          ),
        );
        return DefaultTextStyle.merge(
          style: TextStyle(
            color: ink,
            decoration: underline
                ? TextDecoration.underline
                : TextDecoration.none,
            decorationColor: studio
                ? ruledOff
                : face.shadcn && !hover && !held
                ? ink.withValues(alpha: .45)
                : ink,
            // Two pixels, from the .05 em line of Space Grotesk.
            decorationThickness: face.brutal ? 2 / (.05 * face.size) : null,
          ),
          child: face.classic
              ? disabled
                    ? DefaultTextStyle.merge(
                        style: engraved(palette),
                        child: child!,
                      )
                    : child!
              : flexibleInset > 0
              ? _FlexibleInset(flexibleInset, child: child!)
              : !face.terminal || !braces && !arrow
              ? child!
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: face.size * .60205 * face.gapCh,
                  children: [
                    if (braces) glyph(chevrons ? '‹' : '['),
                    Flexible(child: child!),
                    glyph(
                      chevrons
                          ? '›'
                          : braces
                          ? ']'
                          : disabled
                          ? '×'
                          : held
                          ? '√'
                          : hover
                          ? '»'
                          : labelAlongLine(context, '→'),
                    ),
                  ],
                ),
        );
      },
      backgroundBuilder: (context, states, child) {
        final disabled = states.contains(WidgetState.disabled);
        final held = down(context, states);
        final hover = lit(context, states);
        final active = hover || held;
        final bool over = turned(context, states);
        final fill = Color(
          over
              ? theme.colors.ink
              : held
              ? face.heldFill
              : hover
              ? face.hoverFill
              : face.fill,
        );
        final border = Color(
          over
              ? theme.colors.ink
              : active
              ? face.hoverBorder
              : face.border,
        );
        final timing = held ? theme.transitions.fast : theme.transitions.base;
        final duration = reduced || studio ? Duration.zero : timing.duration;
        final curve = motionCurve(timing.easing);
        final offset = held
            ? 0.0
            : hover && !reduced
            ? face.hoverShadowOffset
            : face.shadowOffset;
        final shadow = face.shadcn && !face.quiet
            ? const BoxShadow(
                color: Color(0x0d000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              )
            : offset > 0 && (disabled || !face.brutal)
            ? BoxShadow(
                color: Color(face.shadowColor),
                offset: Offset(face.arcane ? 0 : offset, offset),
              )
            : null;
        final focus = !disabled && states.ringed;
        final broken = disabled && _broken(face, button);
        Widget result = face.classic
            ? _classicFace(button, face, palette, fill, held, disabled, child!)
            : CustomPaint(
                painter: shadow == null
                    ? null
                    : OuterCardShadow(
                        radius,
                        shadow,
                        tuck: face.brutal ? 1 : 0,
                      ),
                foregroundPainter: face.link
                    ? null
                    : face.terminal &&
                          !face.quiet &&
                          button.variant != a.ButtonVariant.secondary
                    ? CellFramePainter(
                        CellFrame(
                          ink: Color(
                            disabled
                                ? theme.colors.muted
                                : held
                                ? face.heldInk
                                : hover ||
                                      button.variant == a.ButtonVariant.outline
                                ? face.hoverInk
                                : face.ink,
                          ),
                          corner: active
                              ? CellCorner.square
                              : button.variant == a.ButtonVariant.primary &&
                                    !disabled
                              ? CellCorner.plus
                              : CellCorner.round,
                          rule: active
                              ? CellRule.twin
                              : disabled
                              ? CellRule.dashed
                              : CellRule.single,
                        ),
                      )
                    : face.book
                    ? PressedBlock(
                        inlay: face.inlay == 0 ? null : Color(face.inlay),
                        inset: face.borderWidth + 2,
                        held: held,
                      )
                    : face.comic && held && face.borderWidth > 0
                    ? HeldLine(border, face.borderWidth)
                    : null,
                child: AnimatedContainer(
                  duration: duration,
                  curve: curve,
                  decoration: face.comic
                      ? InkBox(
                          fill: fill,
                          line: border,
                          weight: face.borderWidth,
                          radius: face.radius,
                          // The color snaps into register under the pointer.
                          slip: active || disabled ? 0 : face.slip,
                          paper: Color(theme.colors.roles!.card),
                        )
                      : studio
                      ? FineBox(
                          fill: fill,
                          side: BorderSide(
                            color: border,
                            width: face.borderWidth,
                          ),
                          radius: face.radius,
                        )
                      : BoxDecoration(
                          color: broken ? Colors.transparent : fill,
                          borderRadius: radius,
                          border: crisp(
                            theme,
                            broken
                                ? DashedBorder(
                                    BorderSide(color: Color(theme.colors.ink)),
                                  )
                                : face.borderWidth > 0
                                ? Border.all(
                                    width: face.borderWidth,
                                    color: border,
                                  )
                                : null,
                          ),
                        ),
                  child: child,
                ),
              );
        if (focus) {
          result = CustomPaint(
            // The lip belongs to the button, so the ring goes around both.
            foregroundPainter:
                face.arcane || studio && button.variant != a.ButtonVariant.ghost
                ? FocusRing.around(theme, radius: face.radius, lip: offset)
                : focusMark(
                    theme,
                    fill: fill,
                    border: border,
                    borderWidth: face.borderWidth,
                    radius: face.radius,
                    outset: face.terminal && face.link ? wordOutset : 0,
                  ),
            child: result,
          );
        }
        // A lip of three pixels would otherwise blur into four.
        if (face.arcane) result = settled(result);
        if (face.brutal && !disabled && face.shadowOffset > 0) {
          result = SlabFace(
            theme: theme,
            ink: Color(face.shadowColor),
            depth: face.shadowOffset,
            lift: face.hoverShadowOffset - face.shadowOffset,
            corners: radius,
            hover:
                hover &&
                (!opened(context) || states.contains(WidgetState.hovered)),
            held: held,
            child: result,
          );
        }
        result = Padding(
          padding: run?.top != null
              ? EdgeInsets.only(
                  top: run!.top!,
                  bottom: math.max(0, inset - run.top!),
                )
              : EdgeInsets.symmetric(
                  horizontal: reach / 2,
                  vertical: inset / 2,
                ),
          child: result,
        );
        if (disabled) {
          final bool spins = button.loading && neon;
          return settled(
            Opacity(
              opacity: face.terminal || face.classic || spins ? 1 : .5,
              child: result,
            ),
          );
        }
        final lands = face.arcane && face.shadowOffset > 0;
        if ((lands || face.comic && !face.quiet) && !reduced) {
          final delta = held
              // The face lands on its lip.
              ? (lands ? Offset(0, face.shadowOffset) : const Offset(1, 1))
              : Offset.zero;
          return TweenAnimationBuilder<Offset>(
            tween: Tween(end: delta),
            duration: duration,
            curve: curve,
            builder: (_, value, child) => Transform.translate(
              offset: value,
              transformHitTests: false,
              child: child,
            ),
            child: result,
          );
        }
        return switch (face.style) {
          a.ButtonStyleId.minimalism => pressEffect(
            a.SurfaceStyle.plain,
            held,
            result,
          ),
          a.ButtonStyleId.knowledgeBase when !face.link => Transform.translate(
            offset: Offset(0, held ? 1 : 0),
            transformHitTests: false,
            child: result,
          ),
          _ => result,
        };
      },
    ),
    child: WholePixels.when(
      face.classic,
      child: _content(button, face, render, row),
    ),
  );
}

/// A broken outline marks a Minimalism button that is not available. A quiet
/// one has no outline to break, and a loading one keeps its face.
bool _broken(a.ButtonFace face, a.Button button) =>
    face.style == a.ButtonStyleId.minimalism &&
    !face.ghost &&
    !face.link &&
    !button.loading;

/// Text without a style of its own takes the type and ink of its button.
bool _plain(a.Text text) =>
    text.runtimeType == a.Text &&
    text.role == a.TextRole.inline &&
    !text.heading &&
    !text.muted &&
    text.size == null &&
    text.weight == null &&
    text.family == null &&
    text.color == null &&
    text.style == null &&
    text.maxLines == null &&
    text.decoration == null &&
    text.fontStyle == null &&
    text.lineHeight == null &&
    text.letterSpacing == null;

/// The default and the dangerous button stand inside a ring of their own.
Widget _classicFace(
  a.Button button,
  a.ButtonFace face,
  a.ThemePalette palette,
  Color fill,
  bool held,
  bool disabled,
  Widget child,
) {
  if (face.link) return child;
  final bool stays = button.pressed == true;
  final Widget body = ClassicButton(
    palette: palette,
    fill: fill,
    down: held || stays,
    dithered: stays && !held,
    flat: face.ghost && !stays,
    child: child,
  );
  return face.borderWidth == 0
      ? body
      : CustomPaint(
          painter: PixelFill(
            Color(disabled ? a.ClassicEdges.of(palette).shade : face.border),
          ),
          child: Padding(
            padding: EdgeInsets.all(face.borderWidth),
            child: body,
          ),
        );
}

/// A mark left at its default size takes the one the face asks for.
double _markSize(a.ButtonFace face, a.ArcaneGlyph glyph) =>
    glyph.size == a.IconSize.md ? face.iconSize : glyph.size.pixels;

/// Space that keeps a second line of a label off the border. It is a pixel less
/// than a single line has, so that one never grows its button.
double _labelRoom(a.ButtonFace face, a.ArcaneGlyph? icon) {
  final double line = math.max(
    face.lineHeight,
    icon == null ? 0 : _markSize(face, icon),
  );
  return math.max(0, (face.height - line) / 2 - face.borderWidth - 1);
}

/// Label, icon or both, in the measures of the face. A button that is
/// loading says so in place of either.
Widget _content(
  a.Button button,
  a.ButtonFace face,
  Widget Function(a.Widget) render,
  bool row,
) {
  Widget mark(a.ArcaneGlyph glyph) =>
      LucideMark(glyph, size: _markSize(face, glyph));
  final String? caption = button.caption;
  final a.ArcaneGlyph? icon = button.loading ? null : button.icon;
  final a.Widget? inner = button.child;
  if (caption == null) {
    final a.Widget? child = icon ?? inner;
    final Widget content = child is a.ArcaneGlyph
        ? mark(child)
        : child == null
        ? const SizedBox.shrink()
        : child is a.Text && _plain(child)
        ? Text(child.displayed, textAlign: TextAlign.center)
        : render(child);
    return button.accessibleName == null
        ? content
        : Semantics(
            label: button.accessibleName,
            excludeSemantics: true,
            child: content,
          );
  }
  final Widget text = Text(
    caption,
    semanticsLabel: button.accessibleName ?? caption,
    textAlign: row ? TextAlign.start : TextAlign.center,
    maxLines: button.truncate ? 1 : null,
    overflow: button.truncate ? TextOverflow.ellipsis : null,
  );
  final Widget words =
      button.variant == a.ButtonVariant.link &&
          face.style == a.ButtonStyleId.studio
      ? LinkRule(child: text)
      : text;
  final Widget label = button.truncate || row
      ? words
      : WholeWords(align: .5, child: words);
  final Widget? busy = !button.loading
      ? null
      : face.terminal
      ? const BusyCell()
      : face.shadcn || face.style == a.ButtonStyleId.neon
      ? ExcludeSemantics(
          child: render(
            a.ArcaneLoadingSpinner(size: 14, color: a.Color(face.ink)),
          ),
        )
      : null;
  if (icon == null && busy == null) return label;
  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: face.terminal ? face.size * .60205 * face.gapCh : face.gap,
    children: <Widget>[
      ?busy,
      if (icon != null && button.iconPosition == a.ButtonIconPosition.leading)
        mark(icon),
      Flexible(child: label),
      if (icon != null && button.iconPosition == a.ButtonIconPosition.trailing)
        mark(icon),
    ],
  );
}
