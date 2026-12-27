import 'dart:math' as math;

import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/escape_watch.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/panel.dart' show Appearing;
import 'package:arcane_ui_flutter/src/panel_hits.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart' show PointerDeviceKind, kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The trigger of a popover or a hover card, inside the hint of its button.
class _HintedTrigger extends a.Widget {
  final Widget child;
  const _HintedTrigger(this.child);
}

class NativeFloating extends StatefulWidget {
  final a.FloatingSurface surface;
  final Widget Function(a.Widget) render;
  final Widget Function(a.Button, FocusNode) button;
  final a.ArcaneTheme theme;
  final bool disabled;
  const NativeFloating(
    this.surface,
    this.render,
    this.button,
    this.theme,
    this.disabled, {
    super.key,
  });
  @override
  State<NativeFloating> createState() => _FloatingState();
}

class _FloatingState extends State<NativeFloating> {
  final portal = OverlayPortalController();
  final placed = _Placed();
  final trigger = FocusNode();
  final panel = FocusScopeNode();
  final EscapeWatch keys = EscapeWatch();
  bool pointerFocus = false;
  void pointerDown(PointerDownEvent event) {
    pointerFocus = true;
    final press = surface.press;
    if (press != null) {
      press();
    } else if (card.closeOnPress) {
      surface.dismiss();
    }
  }

  void pointerEnd(PointerEvent event) {
    WidgetsBinding.instance.addPostFrameCallback((_) => pointerFocus = false);
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Where a finger came down, and whether the surface was open by then.
  (Offset, bool)? touched;

  /// Touch has no hover. A tap opens the surface beside the action of its
  /// trigger. A navigation action leaves the page, so that one is held.
  Widget touchable(Widget child, {required bool held}) {
    if (!surface.hover || widget.disabled) return child;
    if (held) {
      // Without words the hold belongs to the control.
      return GestureDetector(
        onLongPress: card.textContent?.isEmpty ?? false
            ? null
            : () => surface.change(true),
        child: child,
      );
    }
    return Listener(
      onPointerDown: (PointerDownEvent event) =>
          touched = event.kind == PointerDeviceKind.mouse
          ? null
          : (event.position, visible),
      onPointerUp: (PointerUpEvent event) {
        final (Offset, bool)? touch = touched;
        touched = null;
        if (touch == null ||
            (event.position - touch.$1).distance > kTouchSlop) {
          return;
        }
        surface.enter(false);
        if (!touch.$2) surface.enter(true);
      },
      child: child,
    );
  }

  a.FloatingSurface get surface => widget.surface;
  a.ArcaneHoverCard get card => surface.card;
  bool get visible => surface.open && !widget.disabled;
  bool get expanded => surface.expanded && !widget.disabled;
  @override
  void initState() {
    super.initState();
    if (!visible) return;
    portal.show();
    listen();
  }

  void listen() => keys.start(context, () {
    if (!visible || !card.closeOnEscape) return false;
    escape();
    // A hint under the pointer goes too, and the key goes on.
    return !surface.hover;
  });

  @override
  void didUpdateWidget(NativeFloating previous) {
    super.didUpdateWidget(previous);
    if (visible == (previous.surface.open && !previous.disabled)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!visible) {
        if (!surface.hover && panel.hasFocus && trigger.canRequestFocus) {
          trigger.requestFocus();
        }
        portal.hide();
        keys.end();
        return;
      }
      portal.show();
      listen();
      if (card.triggerType == a.FloatingTrigger.click) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !visible || panel.context == null) return;
          final controls = panel.traversalDescendants.where(
            (node) =>
                node.context?.findAncestorWidgetOfExactType<SelectionArea>() ==
                null,
          );
          (controls.firstOrNull ?? panel).requestFocus();
        });
      }
    });
  }

  @override
  void dispose() {
    keys.end();
    trigger.dispose();
    panel.dispose();
    super.dispose();
  }

  void escape() {
    surface.dismiss();
    if (!surface.hover && trigger.canRequestFocus) trigger.requestFocus();
  }

  Widget region(Widget child, {bool popup = false}) {
    return TapRegion(
      groupId: this,
      onTapOutside: !popup && visible && card.closeOnOutsideClick
          ? (_) => surface.dismiss()
          : null,
      child: MouseRegion(
        onEnter: widget.disabled ? null : (_) => surface.enter(true),
        onExit: widget.disabled ? null : (_) => surface.enter(false),
        child: CallbackShortcuts(
          bindings: {
            if (visible && card.closeOnEscape)
              const SingleActivator(LogicalKeyboardKey.escape): escape,
          },
          child: Listener(
            onPointerDown: surface.hover && !widget.disabled
                ? pointerDown
                : null,
            onPointerUp: surface.hover ? pointerEnd : null,
            onPointerCancel: surface.hover ? pointerEnd : null,
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = surface.trigger;
    final bool navigation = source is a.NavigationAction;
    final bool hinted = source is _HintedTrigger;
    Widget child = hinted
        ? source.child
        : source is a.Button
        ? MenuOpen(
            open: expanded && !surface.hover,
            child: widget.button(source, trigger),
          )
        : Focus(
            focusNode: trigger,
            canRequestFocus:
                source is! a.IconButton && !navigation && !widget.disabled,
            child: FocusFrame(
              theme: widget.theme,
              node: trigger,
              child: widget.render(source),
            ),
          );
    if (surface.triggerHint case final String hint) {
      child = widget.render(surface.hinted(_HintedTrigger(child), hint));
    }
    final look = NativeLook.of(widget.theme);
    final a.Widget content = switch (surface.content) {
      final a.Collection stack when stack.fillWidth => a.Collection(
        key: stack.key,
        gap: stack.gap,
        fillWidth: false,
        children: stack.children,
      ),
      final a.Widget other => other,
    };
    // Rich content sets its own ink, which an inverted tooltip would hide.
    final plain = surface.tooltip && card.content == null;
    final paper = look.paper(plain ? PaperKind.tooltip : PaperKind.popover);
    final tail = card.showArrow || surface.tooltip
        ? look.tail(paper, () => placed.speaker, hint: surface.tooltip)
        : null;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final Widget host = PopScope(
      canPop: !visible || !card.closeOnEscape,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && visible && card.closeOnEscape) escape();
      },
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) {
          if (widget.disabled) return;
          // A popover that a mouse has closed gives the focus back as well.
          final bool shows = !pointerFocus && (!hinted || keyboardInUse);
          if (!focused || shows) surface.focus(focused);
        },
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: portal,
          overlayChildBuilder: (context, info) {
            if (!visible) return const SizedBox.shrink();
            final anchor = MatrixUtils.transformRect(
              info.childPaintTransform,
              Offset.zero & info.childSize,
            );
            return CustomSingleChildLayout(
              delegate: _Placement(
                anchor,
                card,
                rtl,
                WindowInsets.of(context).obscured,
                (
                  least: surface.tooltip ? 0 : look.floatWidth.least,
                  most:
                      card.maxWidth ??
                      (surface.tooltip && card.isTextTooltip
                          ? 250
                          : look.floatWidth.most),
                ),
                tail == null ? 0 : look.tailGap,
                placed,
              ),
              child: Appearing(
                child: IgnorePointer(
                  ignoring: surface.tooltip,
                  child: PanelHits(
                    controlsOnly: surface.passThrough,
                    child: region(
                      FocusScope(
                        node: panel,
                        canRequestFocus: !surface.tooltip,
                        child: CustomPaint(
                          foregroundPainter: tail,
                          child: PaperSurface(
                            paper: paper.withPadding(EdgeInsets.zero),
                            style: plain ? look.tooltip : null,
                            child: SingleChildScrollView(
                              padding: paper.padding,
                              child: plain
                                  ? Text(
                                      card.textContent ?? '',
                                      textAlign: TextAlign.center,
                                    )
                                  : widget.render(content),
                            ),
                          ),
                        ),
                      ),
                      popup: true,
                    ),
                  ),
                ),
              ),
            );
          },
          child: region(
            Semantics(
              tooltip: surface.tooltip && !navigation ? card.textContent : null,
              expanded: surface.hover ? null : expanded,
              child: touchable(child, held: navigation),
            ),
          ),
        ),
      ),
    );
    return navigation || hinted || source is a.Button && source.fullWidth
        ? host
        : LabelWidth(child: host);
  }
}

/// Keeps a trigger as wide as its label in a column that stretches.
class LabelWidth extends StatelessWidget {
  const LabelWidth({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: 1,
    heightFactor: 1,
    child: child,
  );
}

/// Where the last layout put the trigger, seen from the panel. The tail reads
/// it while painting.
class _Placed {
  Rect? speaker;
}

/// Probe the panel locally before adding anything to the real hit path.
class _Placement extends SingleChildLayoutDelegate {
  final Rect anchor;
  final a.ArcaneHoverCard card;
  final bool rtl;
  final EdgeInsets insets;
  final ({double least, double most}) width;
  final double gap;
  final _Placed placed;
  _Placement(
    this.anchor,
    this.card,
    this.rtl,
    this.insets,
    this.width,
    this.gap,
    this.placed,
  );

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final double most = math.max(
      0,
      math.min(width.most, constraints.maxWidth - insets.horizontal - 16),
    );
    return BoxConstraints(
      minWidth: math.min(width.least, most),
      maxWidth: most,
      maxHeight: math.max(0, constraints.maxHeight - insets.vertical - 16),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final position = a.placeFloating(
      anchor: (
        left: anchor.left - insets.left,
        top: anchor.top - insets.top,
        width: anchor.width,
        height: anchor.height,
      ),
      width: childSize.width,
      height: childSize.height,
      viewportWidth: size.width - insets.horizontal,
      viewportHeight: size.height - insets.vertical,
      position: card.position,
      offset: math.max(card.offset.toDouble(), gap),
      rtl: rtl,
    );
    final Offset place = Offset(
      position.left + insets.left,
      position.top + insets.top,
    );
    placed.speaker = anchor.shift(-place);
    return place;
  }

  @override
  bool shouldRelayout(_Placement old) =>
      anchor != old.anchor ||
      card != old.card ||
      rtl != old.rtl ||
      insets != old.insets ||
      width != old.width ||
      gap != old.gap;
}
