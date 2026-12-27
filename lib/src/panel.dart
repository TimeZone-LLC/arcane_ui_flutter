import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/dialog_face.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/month.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show isStudio;
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Curve motionCurve(a.Easing easing) => switch (easing) {
  a.Easing.linear => Curves.linear,
  a.Easing.bounce => const Cubic(0.68, -0.55, 0.265, 1.55),
  a.Easing.ease => Curves.ease,
  a.Easing.easeIn => Curves.easeIn,
  a.Easing.easeOut => Curves.easeOut,
  a.Easing.easeInOut => Curves.easeInOut,
};

/// Lets what opens over a page of the Studio family appear, as the web does.
/// It takes the focus and a press from the first frame on.
class Appearing extends StatelessWidget {
  const Appearing({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final a.ArcaneTheme theme = NativeLook.from(context).theme;
    if (!isStudio(theme)) return child;
    final a.MotionTiming timing = MediaQuery.disableAnimationsOf(context)
        ? a.MotionTiming.none
        : theme.transitions.slow;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: timing.duration == Duration.zero ? 1 : 0,
        end: 1,
      ),
      duration: timing.duration,
      curve: motionCurve(timing.easing),
      builder: (BuildContext context, double seen, Widget? child) =>
          Opacity(opacity: seen, alwaysIncludeSemantics: true, child: child),
      child: child,
    );
  }
}

class NativePanel extends StatefulWidget {
  final a.Panel panel;
  final Widget child;
  final a.MotionTiming timing;
  const NativePanel(this.panel, this.child, this.timing, {super.key});
  @override
  State<NativePanel> createState() => _PanelState();
}

class _PanelState extends State<NativePanel> {
  OverlayEntry? entry;
  late CapturedThemes themes;
  late TextDirection direction;
  bool scheduled = false;
  final scope = FocusScopeNode(debugLabel: 'Arcane panel');

  /// The papers of the themes differ in depth, and the content outlives them.
  final GlobalKey content = GlobalKey();
  FocusNode? trigger;

  void show() {
    trigger = FocusManager.instance.primaryFocus;
    // A modal barrier hides the page's semantics. A portal tied to that
    // page would lose its traversal parent, hiding the dialog as well.
    final overlay = Overlay.of(context);
    entry = OverlayEntry(
      builder: (context) {
        if (!mounted || !widget.panel.isOpen) return const SizedBox.shrink();
        return themes.wrap(
          Directionality(
            textDirection: direction,
            child: Builder(builder: buildOverlay),
          ),
        );
      },
    );
    overlay.insert(entry!);
    // The entry mounts the controls on the next frame. Autofocus alone
    // leaves focus on a trigger that already owns the enclosing route.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.panel.isOpen || scope.context == null) return;
      // Selectable titles and descriptions can take focus. Start with the
      // first control while keeping the surrounding text available to copy.
      final controls = scope.traversalDescendants.where(
        (node) =>
            node.context?.findAncestorWidgetOfExactType<SelectionArea>() ==
            null,
      );
      final content = controls.where(
        (node) =>
            node.context?.findAncestorWidgetOfExactType<PanelClose>() == null,
      );
      (content.firstOrNull ?? controls.firstOrNull ?? scope).requestFocus();
    });
  }

  void releaseFocus() {
    final previous = trigger;
    trigger = null;
    if (!scope.hasFocus) return;
    if (widget.panel.restoreFocus &&
        previous?.context?.mounted == true &&
        previous!.canRequestFocus) {
      previous.requestFocus();
    } else {
      // Clear the parent history before Flutter detaches the focused child.
      scope.unfocus();
    }
  }

  void remove() {
    entry?.remove();
    entry?.dispose();
    entry = null;
  }

  @override
  void dispose() {
    releaseFocus();
    remove();
    scope.dispose();
    super.dispose();
  }

  void scheduleUpdate() {
    if (scheduled) return;
    scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scheduled = false;
      if (!mounted) return;
      if (!widget.panel.isOpen) {
        releaseFocus();
        remove();
      } else if (entry == null) {
        show();
      } else {
        entry!.markNeedsBuild();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final panel = widget.panel;
    if (panel.isOpen) {
      direction = Directionality.of(context);
      themes = InheritedTheme.capture(
        from: context,
        to: Overlay.of(context).context,
      );
    }
    if (panel.isOpen || entry != null) scheduleUpdate();
    scope.traversalEdgeBehavior = panel.focusTrap
        ? TraversalEdgeBehavior.closedLoop
        : TraversalEdgeBehavior.parentScope;
    return PopScope(
      canPop: !panel.isOpen,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && panel.isOpen) panel.onClose?.call();
      },
      child: const SizedBox.shrink(),
    );
  }

  Widget buildOverlay(BuildContext context) {
    final panel = widget.panel;
    final timing = MediaQuery.disableAnimationsOf(context)
        ? a.MotionTiming.none
        : widget.timing;
    final NativeLook look = NativeLook.from(context);
    final double margin = palette(look)?.margin ?? look.panel.margin;
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: timing.duration == Duration.zero ? 1.0 : 0.0,
        end: 1.0,
      ),
      duration: timing.duration,
      curve: motionCurve(timing.easing),
      builder: (context, progress, child) {
        final amount = timing.duration == Duration.zero ? 1.0 : progress;
        return Opacity(
          // Overshooting curves may stretch the panel past its final scale.
          opacity: amount.clamp(0.0, 1.0),
          alwaysIncludeSemantics: true,
          child: Stack(
            children: [
              if (panel.focusTrap)
                ModalBarrier(
                  color: panel.showBackdrop
                      ? NativeLook.from(context).barrier
                      : Colors.transparent,
                  dismissible: panel.barrierDismissible,
                  onDismiss: () => panel.onClose?.call(),
                  semanticsLabel: panel.closeLabel,
                ),
              SafeArea(
                minimum: WindowInsets.of(context).obscured,
                child: Align(
                  alignment: switch (panel.placement) {
                    a.PanelPlacement.start => AlignmentDirectional.centerStart,
                    a.PanelPlacement.end => AlignmentDirectional.centerEnd,
                    a.PanelPlacement.left => Alignment.centerLeft,
                    a.PanelPlacement.right => Alignment.centerRight,
                    a.PanelPlacement.top => Alignment.topCenter,
                    a.PanelPlacement.bottom => Alignment.bottomCenter,
                    a.PanelPlacement.center =>
                      panel.nearTop ? Alignment.topCenter : Alignment.center,
                  },
                  child: Padding(
                    padding:
                        panel.placement != a.PanelPlacement.center ||
                            fills(context)
                        ? EdgeInsets.zero
                        : EdgeInsets.symmetric(
                            vertical: margin,
                            horizontal: fingerMonth(context)
                                ? monthMargin(
                                    room(context),
                                    paper(context).insets.left,
                                    margin,
                                  )
                                : margin,
                          ).copyWith(top: panel.nearTop ? top(context) : null),
                    child: LayoutBuilder(
                      builder: (context, bounds) {
                        final size = MediaQuery.sizeOf(context);
                        final viewport = (
                          width: size.width,
                          height: size.height,
                        );
                        final rem = MediaQuery.textScalerOf(context).scale(16);
                        if (fills(context)) {
                          return SizedBox.fromSize(
                            size: bounds.biggest,
                            child: _enter(panel.placement, amount, child!),
                          );
                        }
                        final width =
                            panel.width?.resolve(
                              bounds.maxWidth,
                              viewport: viewport,
                              rem: rem,
                            ) ??
                            bounds.maxWidth;
                        return SizedBox(
                          width: width.clamp(0.0, panel.maxWidth).toDouble(),
                          height: panel.height?.resolve(
                            bounds.maxHeight,
                            viewport: viewport,
                            rem: rem,
                          ),
                          child: _enter(panel.placement, amount, child!),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: surface(context, panel),
    );
  }

  bool fills(BuildContext context) =>
      widget.panel.fillsPhone &&
      MediaQuery.sizeOf(context).width <= a.ArcaneDialog.phoneWidth;

  /// The room above a dialog that stands near the top.
  double top(BuildContext context) {
    final (double part, double most) = a.ArcaneDialog.topRoom;
    return math.min(MediaQuery.sizeOf(context).height * part, most);
  }

  /// The days of a month need more of a phone than other content.
  bool fingerMonth(BuildContext context) =>
      coarsePointer(context) &&
      switch (widget.panel.content) {
        final PanelContent content => content.month,
        _ => false,
      };

  double room(BuildContext context) =>
      MediaQuery.sizeOf(context).width -
      WindowInsets.of(context).obscured.horizontal;

  /// The look of the commands, where the panel holds them.
  PaletteLook? palette(NativeLook look) => switch (widget.panel.content) {
    final PanelContent content when content.palette(look) != null =>
      look.palette,
    _ => null,
  };

  Paper paper(BuildContext context) {
    final look = NativeLook.from(context);
    if (fills(context)) {
      final Paper whole = _paper(context, look);
      return Paper(fill: whole.fill, ink: whole.ink, padding: whole.padding);
    }
    return _paper(context, look);
  }

  Paper _paper(BuildContext context, NativeLook look) {
    if (palette(look) case final PaletteLook palette) {
      return look.paper(palette.paper);
    }
    return widget.panel.placement == a.PanelPlacement.center &&
            fingerMonth(context)
        ? monthPaper(look, PaperKind.dialog, room(context))
        : look.panelPaper(widget.panel.placement, direction);
  }

  Widget surface(BuildContext context, a.Panel panel) {
    final look = NativeLook.from(context);
    final paper = this.paper(context);
    return TapRegion(
      onTapOutside: !panel.focusTrap && panel.barrierDismissible
          ? (_) => panel.onClose?.call()
          : null,
      child: Semantics(
        identifier: panel.id,
        role: panel.alert ? SemanticsRole.alertDialog : SemanticsRole.dialog,
        scopesRoute: panel.focusTrap,
        namesRoute: panel.focusTrap,
        explicitChildNodes: true,
        label: panel.label,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () {
              if (panel.escapeCloses) panel.onClose?.call();
            },
          },
          child: FocusScope(
            node: scope,
            child: hostSurface(
              context,
              PaperSurface(
                paper: paper,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (look.sheetHandle case final Widget handle
                          when panel.showDragHandle)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: handle,
                          ),
                        ),
                      Padding(
                        padding: panel.content is PanelContent
                            ? EdgeInsets.zero
                            : look.panel.padding,
                        child: KeyedSubtree(key: content, child: widget.child),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Dialogs settle in place. Sheets and drawers travel from their edge.
  Widget _enter(a.PanelPlacement placement, double amount, Widget child) {
    final rest = 1 - amount;
    final Offset? from = switch (placement) {
      a.PanelPlacement.center => null,
      a.PanelPlacement.top => Offset(0, -rest),
      a.PanelPlacement.bottom => Offset(0, rest),
      a.PanelPlacement.left => Offset(-rest, 0),
      a.PanelPlacement.right => Offset(rest, 0),
      a.PanelPlacement.start || a.PanelPlacement.end => Offset(
        (placement == a.PanelPlacement.start) ==
                (direction == TextDirection.ltr)
            ? -rest
            : rest,
        0,
      ),
    };
    return from == null
        ? Transform.scale(scale: .96 + .04 * amount, child: child)
        : FractionalTranslation(translation: from, child: child);
  }
}
