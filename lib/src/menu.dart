import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui/menu_face.dart';
import 'package:arcane_ui_flutter/src/browsing.dart' show NativeCommandRegion;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/escape_watch.dart';
import 'package:arcane_ui_flutter/src/field_face.dart' show FieldListShown;
import 'package:arcane_ui_flutter/src/house.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/menu_bar.dart';
import 'package:arcane_ui_flutter/src/menu_rows.dart';
import 'package:arcane_ui_flutter/src/native_theme.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart' show pixelRest;
import 'package:arcane_ui_flutter/src/studio.dart'
    show FineBox, isStudio, studioRing;
import 'package:arcane_ui_flutter/src/styled_focus.dart'
    show TitledRegion, isAppleKeyboard;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/services.dart';

/// Let the enclosing action handle taps, long presses and secondary clicks.
/// A nested SelectionArea can consume those gestures on text.
class ActionContent extends InheritedWidget {
  const ActionContent({required super.child, super.key});
  static bool contains(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ActionContent>() != null;
  @override
  bool updateShouldNotify(ActionContent oldWidget) => false;
}

class NativeMenu extends StatefulWidget {
  final a.ArcaneDropdownMenu menu;
  final Widget? fieldTrigger;
  final FocusNode? fieldFocus;
  final a.ArcaneTheme theme;
  final bool disabled;
  final Widget Function(a.Widget) render;
  final Widget Function(a.Button, FocusNode, bool) trigger;
  final a.VoidCallback? Function(a.MenuItemAction) resolve;
  final Map<String, String> keyNames;
  const NativeMenu({
    required this.menu,
    this.fieldTrigger,
    this.fieldFocus,
    required this.theme,
    required this.disabled,
    required this.render,
    required this.trigger,
    required this.resolve,
    this.keyNames = const <String, String>{},
    super.key,
  });

  @override
  State<NativeMenu> createState() => _NativeMenuState();
}

class _NativeMenuState extends State<NativeMenu> {
  final anchor = MenuController();
  final fallback = FocusNode(debugLabel: 'Menu trigger');
  FocusNode get trigger => widget.fieldFocus ?? fallback;
  final first = FocusNode(debugLabel: 'First menu choice');
  final last = FocusNode(debugLabel: 'Last menu choice');
  final selected = FocusNode(debugLabel: 'Selected menu choice');
  final EscapeWatch keys = EscapeWatch();
  MenuBarKeysState? bar;

  /// What had the focus before a menu that hangs away from its trigger.
  FocusNode? refocus;

  bool get field => widget.fieldTrigger != null;
  bool get custom => field || widget.menu.triggerLabel != null;
  late NativeLook look = NativeLook.of(widget.theme);
  MenuLook get rowLook => field
      ? look.options(touch: coarsePointer(context))
      : look.menu(
          bar: widget.menu.inMenubar,
          contextual: widget.menu is a.ArcaneContextMenu,
        );
  Paper get paper => look.paper(
    field
        ? PaperKind.options
        : widget.menu is a.ArcaneContextMenu
        ? PaperKind.context
        : widget.menu.inMenubar
        ? PaperKind.menubar
        : PaperKind.menu,
  );
  OverlayEntry? modal;
  Rect bounds = Rect.zero;
  Offset settle = Offset.zero;

  void removeModal() {
    modal?.remove();
    modal?.dispose();
    modal = null;
  }

  // An inline MenuAnchor places its popup in the trigger's semantics
  // subtree. Keep a named modal menu in its own entry so the drawer and
  // article behind it are inactive while the menu is being read.
  void insertModal(bool fromEnd) {
    final overlay = Overlay.of(context);
    final box = context.findRenderObject()! as RenderBox;
    final ancestor = overlay.context.findRenderObject();
    bounds = box.localToGlobal(Offset.zero, ancestor: ancestor) & box.size;
    final themes = InheritedTheme.capture(from: context, to: overlay.context);
    final TextDirection direction = Directionality.of(context);
    final entry = modal = OverlayEntry(
      builder: (_) => Positioned.fromRect(
        rect: bounds,
        child: BlockSemantics(
          child: Directionality(
            textDirection: direction,
            child: themes.wrap(buildAnchor(const SizedBox.expand())),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    final controlled = syncing;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || modal != entry) return;
      if (!enabled || (controlled && widget.menu.isOpen == false)) {
        removeModal();
        return;
      }
      syncing = controlled;
      try {
        open(fromEnd: fromEnd);
      } finally {
        syncing = false;
      }
    });
  }

  bool available(a.ArcaneMenuItem item) => switch (item) {
    a.MenuItemAction() => widget.resolve(item) != null,
    a.MenuItemSubmenu() => !item.disabled && item.children.any(available),
    _ => item.enabled,
  };

  /// Whether a menu opens for the item, which may only say why it is off.
  bool opensFor(a.ArcaneMenuItem item) =>
      available(item) ||
      switch (item) {
        a.MenuItemSubmenu() => !item.disabled && item.children.any(opensFor),
        _ => !item.enabled && item.reachable,
      };

  bool get enabled =>
      !widget.disabled &&
      widget.menu.enabled &&
      widget.menu.items.any(opensFor);

  @override
  void initState() {
    super.initState();
    if (widget.menu.isOpen ?? widget.menu.initiallyOpen) {
      syncVisibility(initial: true);
    }
  }

  @override
  void didUpdateWidget(NativeMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.theme != oldWidget.theme) look = NativeLook.of(widget.theme);
    if (widget.menu.isOpen != null ||
        oldWidget.menu.isOpen != null ||
        !enabled) {
      syncVisibility();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    bar?.menus.remove(trigger);
    bar = widget.menu.inMenubar ? MenuBarKeys.maybeOf(context) : null;
    bar?.menus[trigger] = open;
  }

  /// The arrow that goes [back] a level or in the bar, and the one that goes on.
  SingleActivator sideways({required bool back}) => SingleActivator(
    back == (Directionality.of(context) == TextDirection.ltr)
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowRight,
  );

  /// Goes to the next menu of the bar, which opens if this one was open.
  void turn(int step) {
    final bool wasOpen = showing;
    if (wasOpen) anchor.close();
    bar!.turn(trigger, step, open: wasOpen);
  }

  bool syncing = false;
  bool showing = false;

  // MenuController requires a mounted anchor. Resolve the latest request
  // after layout so an older scheduled open cannot revive a disabled menu.
  void syncVisibility({bool initial = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final visible =
          enabled &&
          (widget.menu.isOpen ?? (initial && widget.menu.initiallyOpen));
      if (visible == showing) {
        if (visible) modal?.markNeedsBuild();
        return;
      }
      syncing = true;
      try {
        if (visible) {
          hang();
        } else {
          anchor.close();
        }
      } finally {
        syncing = false;
      }
    });
  }

  // The overlay stays mounted until its exit animation completes. Report
  // the direction change once, before a sibling can take focus.
  void visibilityChanged(AnimationStatus status) {
    final visible = status.isForwardOrCompleted;
    if (visible == showing) return;
    showing = visible;
    if (!visible && custom && mounted) {
      trigger.requestFocus();
      removeModal();
    }
    if (!visible) {
      if (refocus case final FocusNode held when held.context != null) {
        held.requestFocus();
      }
      refocus = null;
      keys.end();
    }
    if (!mounted) return;
    if (visible) {
      keys.start(context, () {
        anchor.close();
        return true;
      });
    }
    if (field) {
      FieldListShown(shown: visible).dispatch(context);
    }
    if (!syncing) widget.menu.onOpenChange?.call(visible);
  }

  @override
  void dispose() {
    removeModal();
    keys.end();
    bar?.menus.remove(trigger);
    fallback.dispose();
    first.dispose();
    last.dispose();
    selected.dispose();
    super.dispose();
  }

  bool get minimal =>
      widget.theme.controls.buttonStyle == a.ButtonStyleId.minimalism;

  /// Minimalism rows reach the panel's edge, so its context menu opens just off
  /// the pointer.
  Offset beside(Offset pointer) =>
      minimal ? pointer + const Offset(2, 2) : pointer;

  void open({bool fromEnd = false, Offset? position}) {
    if (!enabled) return;
    if (custom && modal == null) {
      insertModal(fromEnd);
      return;
    }
    trigger.requestFocus();
    final bool shown = showing;
    if (!shown || position != null) show(position);
    // A pointer enters a branch without moving focus. The first arrow key takes
    // it to the first row.
    if (!custom && !keyboardInUse) return;
    void enter() {
      if (!mounted || !showing) return;
      final target = !field && fromEnd && last.context != null
          ? last
          : selected.context != null
          ? selected
          : first;
      target.requestFocus();
      if (custom && target.context != null) {
        Scrollable.ensureVisible(target.context!, alignment: .5);
      }
    }

    // An open menu brings no new frame to wait for.
    if (shown) return enter();
    WidgetsBinding.instance.addPostFrameCallback((_) => enter());
  }

  /// Opens the menu where the app has asked for it.
  void hang() {
    final a.PointerSpot? at = widget.menu.at;
    if (at == null) return open();
    refocus = FocusManager.instance.primaryFocus;
    final RenderBox box = context.findRenderObject()! as RenderBox;
    open(position: beside(box.globalToLocal(Offset(at.x, at.y))));
  }

  void show(Offset? position) {
    if (!isStudio(widget.theme)) return anchor.open(position: position);
    final RenderBox box = context.findRenderObject()! as RenderBox;
    if (position != null) {
      return anchor.open(
        position: position + pixelRest(context, box, position),
      );
    }
    final Offset foot = box.size.bottomLeft(Offset.zero);
    setState(() => settle = pixelRest(context, box, foot));
    modal?.markNeedsBuild();
    anchor.open();
  }

  void toggle() {
    if (showing) {
      anchor.close();
      trigger.requestFocus();
    } else {
      open();
    }
  }

  /// A list of options reaches as wide as its field.
  double widthLimit(bool root) => math.min(
    MediaQuery.sizeOf(context).width - 24,
    root && custom ? math.max(480.0, bounds.width) : 480.0,
  );

  MenuStyle style({bool root = false}) {
    final double limit = widthLimit(root);
    final size = root ? widget.menu.width?.clamp(0.0, limit) : null;
    final minimum = root && custom
        ? bounds.width.clamp(0.0, limit)
        : look.menuWidth(bar: widget.menu.inMenubar).clamp(0.0, limit);
    return paperMenu(paper).copyWith(
      alignment: !root
          ? null
          : widget.menu.alignment == a.DropdownAlignment.center
          ? Alignment.bottomCenter
          : AlignmentDirectional.bottomStart,
      minimumSize: WidgetStatePropertyAll(Size(size ?? minimum, 0)),
      maximumSize: WidgetStatePropertyAll(Size(size ?? limit, double.infinity)),
    );
  }

  List<Widget> choices(List<a.ArcaneMenuItem> items, {bool root = false}) {
    final start = items.indexWhere(available);
    final end = items.lastIndexWhere(available);
    final checked = items.indexWhere(
      (item) => item is a.MenuItemRadio && item.selected && item.enabled,
    );
    final double lead = _lead(items);
    return [
      for (final (index, item) in items.indexed)
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: root ? 0 : look.branch.width,
            maxWidth: root
                ? (widget.menu.width ?? widthLimit(true)).clamp(
                    0.0,
                    widthLimit(true),
                  )
                : widthLimit(false),
          ),
          child: turning(
            back: root,
            on: item is! a.MenuItemSubmenu,
            choice(
              item,
              lead: lead,
              !root
                  ? null
                  : index == checked
                  ? selected
                  : index == start
                  ? first
                  : index == end
                  ? last
                  : null,
            ),
          ),
        ),
    ];
  }

  /// A row of a menu bar whose arrows go [back] and [on] to the menus beside
  /// it, unless they open or close a branch.
  Widget turning(Widget row, {required bool back, required bool on}) =>
      bar == null
      ? row
      : CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            if (back) sideways(back: true): () => turn(-1),
            if (on) sideways(back: false): () => turn(1),
          },
          child: row,
        );

  double _lead(List<a.ArcaneMenuItem> items) => switch (rowLook.gutter) {
    final double gutter => gutter,
    _ when !look.alignsMenuLabels => 0,
    _ when isStudio(widget.theme) =>
      items.any(
            (a.ArcaneMenuItem item) =>
                item.icon != null ||
                item is a.MenuItemRadio ||
                item is a.MenuItemCheckbox,
          )
          ? rowLook.markInset -
                rowLook.padding.horizontal / 2 -
                rowLook.iconSize! +
                MediaQuery.textScalerOf(context).scale(rowLook.iconSize!)
          : 0,
    _ when items.any((a.ArcaneMenuItem item) => item.icon != null) => 28,
    _
        when items.any(
          (a.ArcaneMenuItem item) =>
              item is a.MenuItemRadio || item is a.MenuItemCheckbox,
        ) =>
      22,
    _ => 0,
  };

  /// [lead] is the column that all rows of the menu keep for marks and icons.
  Widget choice(
    a.ArcaneMenuItem item,
    FocusNode? node, {
    required double lead,
  }) {
    if (item is a.MenuItemSeparator) return look.menuRule;
    final theme = widget.theme;
    final rows = rowLook;
    final fill = paper.fill.toARGB32();
    final ink = paper.ink;
    if (item is a.MenuItemLabel) return look.menuHeading(item.label, rows, ink);
    final muted = legible(theme.colors.muted, ink.toARGB32(), [fill]);
    final danger = item is a.MenuItemAction && item.destructive
        ? rows.danger
        : null;
    final checked = switch (item) {
      a.MenuItemRadio() => item.selected,
      a.MenuItemCheckbox() => item.checked,
      _ => null,
    };
    final inks = RowInk(
      rows,
      ink,
      danger: danger,
      dangerFill: danger == null ? null : rows.dangerFill,
      roving: true,
      chosen: checked == true,
    );
    final radio = item is a.MenuItemRadio;
    final bool markLast = field && look.optionMarkLast;
    final String? shortcut = keysOnDevice(
      item.shortcut,
      apple: isAppleKeyboard,
      hovers:
          !coarsePointer(context) ||
          RendererBinding.instance.mouseTracker.mouseIsConnected,
      names: widget.keyNames,
    );
    final String? description = item.description;
    final a.ArcaneGlyph? glyph = item.icon;
    final submenu = item is a.MenuItemSubmenu;
    final bool inLead = lead > 0 && (checked == null || rows.gutter != null);
    Widget content(Set<WidgetState> states) {
      final active = inks.lit(states);
      final color = inks.of(states);
      final quiet = active || states.contains(WidgetState.disabled)
          ? color
          : muted;
      final Color glyphInk = rows.quietIcons && danger == null ? quiet : color;
      final note = inks.note(states, muted);
      final mark = checked != true || !rows.marked
          ? null
          : ExcludeSemantics(
              // A mark behind the option is a check for every kind of choice.
              child: look.menuMark(
                radio && !markLast,
                rows.markSize,
                active || markLast ? color : rows.mark ?? color,
              ),
            );
      final Widget? icon = switch (glyph) {
        null => null,
        a.ArcaneGlyph(size: a.IconSize.md) when rows.iconSize != null =>
          LucideMark(glyph, size: rows.iconSize!, color: glyphInk),
        _ => widget.render(glyph),
      };
      final row = Row(
        children: [
          if (inLead)
            // A drawing may be higher than the line it stands on.
            SizedBox(
              width: lead,
              height: rows.text.fontSize,
              child: OverflowBox(
                alignment: AlignmentDirectional.centerStart,
                maxHeight: lead,
                child: mark == null
                    ? icon
                    : SizedBox(
                        width: math.max(16, rows.markSize),
                        child: Center(child: mark),
                      ),
              ),
            )
          else if (checked != null && rows.marked && !markLast)
            SizedBox(
              width: lead > 0
                  ? lead
                  : rows.markInset - rows.padding.horizontal / 2,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: mark,
              ),
            ),
          if (icon != null && !inLead) ...[icon, const SizedBox(width: 8)],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.label),
                if (description != null)
                  Text(
                    description,
                    style: rows.text.fontWeight!.value >= 600
                        ? note.copyWith(fontWeight: FontWeight.w400)
                        : note,
                  ),
              ],
            ),
          ),
          if (shortcut != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 20),
              child: ConstrainedBox(
                constraints: shortcutRoom(context, widget.menu.width),
                child: look.shortcut(shortcut, note),
              ),
            ),
          if (mark != null && markLast)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: mark,
            ),
          if (submenu)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16),
              child: look.submenuMark(rows.iconSize == null ? color : glyphInk),
            ),
        ],
      );
      final Widget line = WholePixels.when(
        a.isBitmapFace(rows.text.fontFamily ?? ''),
        child: row,
      );
      return item is a.MenuItemAction && item.destination != null
          ? Semantics(link: true, child: line)
          : line;
    }

    final buttonStyle = inks.style(context, theme.targetSize, content);
    final close = !widget.menu.keepOpenOnAction;
    Widget row = item is a.MenuItemSubmenu
        ? _Branch(
            key: ValueKey(item.id ?? item.label),
            style: buttonStyle,
            open: isStudio(theme) ? rows.pointed?.fill : null,
            menuStyle: style(),
            gap: look.branch.gap,
            node: node,
            items: opensFor(item) ? choices(item.children) : const [],
            label: item.label,
          )
        : MenuItemButton(
            focusNode: node,
            style: buttonStyle,
            clipBehavior: Clip.none,
            closeOnActivate: close,
            onPressed: switch (item) {
              a.MenuItemAction() => widget.resolve(item),
              _ when checked != null && item.enabled => switch (item) {
                a.MenuItemRadio() => item.activate,
                a.MenuItemCheckbox() => item.activate,
                _ => null,
              },
              _ => null,
            },
            child: Text(item.label),
          );
    if (checked != null) {
      // Keep the check state, label, focus and tap action on one node.
      // MenuItemButton merges only its own descendants.
      row = MergeSemantics(
        child: Semantics(
          checked: checked,
          inMutuallyExclusiveGroup: radio,
          child: row,
        ),
      );
    }
    return rows.margin == EdgeInsets.zero
        ? row
        : Padding(padding: rows.margin, child: row);
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;
    final contextual = menu is a.ArcaneContextMenu;
    final source = menu.trigger;
    if (source == null) {
      return buildAnchor(
        Focus(focusNode: trigger, child: const SizedBox.shrink()),
      );
    }
    final Widget face = Semantics(
      label: menu.triggerDescription,
      excludeSemantics: menu.triggerDescription != null,
      child: ActionContent(child: widget.fieldTrigger ?? widget.render(source)),
    );
    Widget child = custom
        ? Semantics(
            label: menu.triggerLabel,
            button: true,
            enabled: enabled,
            child: SurfaceAction(
              focusNode: trigger,
              theme: widget.theme,
              card: a.CardVariant.ghost,
              ring: !field,
              face: field && _answersInFrame ? (_, _) => face : null,
              onTap: enabled ? toggle : null,
              child: face,
            ),
          )
        : menu.inMenubar && _skinned(widget.theme)
        ? Builder(
            builder: (BuildContext context) => _triggerFace(
              context,
              MenuFace(widget.theme),
              menu.triggerButton(toggle).label ?? '',
              trigger,
              enabled ? toggle : null,
            ),
          )
        : contextual && source is! a.Button
        ? Focus(
            focusNode: trigger,
            canRequestFocus: enabled,
            child: FocusFrame(
              theme: widget.theme,
              node: trigger,
              child: widget.render(source),
            ),
          )
        : widget.trigger(
            menu.triggerButton(toggle),
            trigger,
            !enabled && !(contextual && source is a.Button && source.enabled),
          );
    if (menu.triggerHint case final String hint) {
      child = TitledRegion(title: hint, child: child);
    }
    if (custom) {
      return Semantics(
        expanded: menu.isOpen ?? showing,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => open(),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                open(fromEnd: true),
          },
          child: child,
        ),
      );
    }
    final Widget anchored = buildAnchor(child);
    return contextual
        ? Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            heightFactor: 1,
            child: anchored,
          )
        : anchored;
  }

  /// The frame of a field already answers to focus, and in these themes to the
  /// pointer as well.
  bool get _answersInFrame => switch (widget.theme.controls.buttonStyle) {
    a.ButtonStyleId.arcane => isHouse(widget.theme),
    a.ButtonStyleId.minimalism ||
    a.ButtonStyleId.ascii ||
    a.ButtonStyleId.knowledgeBase => true,
    a.ButtonStyleId.studio => isStudio(widget.theme),
    _ => false,
  };

  Widget buildAnchor(Widget child) {
    final menu = widget.menu;
    final contextual = menu is a.ArcaneContextMenu;
    final entries = [
      ...choices(menu.items, root: true),
      if (menu.footer != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: widget.render(menu.footer!),
        ),
    ];
    Widget panel() {
      Widget content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: entries,
      );
      if (menu.menuLabel != null) {
        content = Semantics(
          container: true,
          explicitChildNodes: true,
          label: menu.menuLabel,
          onDismiss: anchor.close,
          child: NativeCommandRegion(child: content),
        );
      }
      return content;
    }

    // The anchor always hangs a menu from the edge where the page starts to
    // read, so for the other edge it reads the other way.
    final TextDirection reading = Directionality.of(context);
    final bool ends = menu.alignment == a.DropdownAlignment.right;
    Widget upright(Widget child) =>
        ends ? Directionality(textDirection: reading, child: child) : child;
    final Widget hung = MenuAnchor(
      controller: anchor,
      consumeOutsideTap: custom,
      onAnimationStatusChanged: visibilityChanged,
      crossAxisUnconstrained: false,
      childFocusNode: trigger,
      style: style(root: true),
      clipBehavior: Clip.none,
      alignmentOffset: contextual
          ? Offset.zero
          : Offset(0, look.menuGap) + settle,
      menuChildren: [
        for (final Widget entry
            in menu.menuLabel != null ? <Widget>[panel()] : entries)
          upright(entry),
      ],
      builder: (context, controller, _) => upright(
        Semantics(
          expanded: controller.isOpen,
          child: CallbackShortcuts(
            bindings: {
              if (contextual && enabled) ...{
                const SingleActivator(LogicalKeyboardKey.contextMenu): () =>
                    open(),
                const SingleActivator(
                  LogicalKeyboardKey.f10,
                  shift: true,
                ): () =>
                    open(),
              } else if (!contextual) ...{
                const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                    open(),
                const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                    open(fromEnd: true),
                if (bar != null) ...{
                  sideways(back: true): () => turn(-1),
                  sideways(back: false): () => turn(1),
                },
              },
            },
            child: contextual && enabled
                ? GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onSecondaryTapUp: (details) =>
                        open(position: beside(details.localPosition)),
                    onLongPressStart: (details) =>
                        open(position: beside(details.localPosition)),
                    child: ActionContent(child: child),
                  )
                : MenuOpen(open: controller.isOpen, child: child),
          ),
        ),
      ),
    );
    return ends
        ? Directionality(
            textDirection: switch (reading) {
              TextDirection.ltr => TextDirection.rtl,
              TextDirection.rtl => TextDirection.ltr,
            },
            child: hung,
          )
        : hung;
  }
}

class _Branch extends StatefulWidget {
  final MenuStyle menuStyle;
  final ButtonStyle style;

  /// Ground of the row while its own menu is open and the pointer is there.
  final Color? open;

  /// Space between the row and its menu.
  final double gap;
  final FocusNode? node;
  final List<Widget> items;
  final String label;
  const _Branch({
    required this.style,
    required this.open,
    required this.menuStyle,
    required this.gap,
    required this.node,
    required this.items,
    required this.label,
    super.key,
  });

  @override
  State<_Branch> createState() => _BranchState();
}

class _BranchState extends State<_Branch> {
  final controller = MenuController();
  final fallback = FocusNode();
  bool showing = false;
  Offset settle = Offset.zero;
  FocusNode get node => widget.node ?? fallback;

  ButtonStyle get style => switch (widget.open) {
    final Color open when showing => widget.style.copyWith(
      backgroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        final Color? fill = widget.style.backgroundColor?.resolve(states);
        return fill == Colors.transparent ? open : fill;
      }),
    ),
    _ => widget.style,
  };

  void show(bool open) {
    if (!mounted) return;
    setState(() {
      showing = open;
      if (open && widget.gap > 0) settle = _rest();
    });
  }

  /// Brings the menu to whole pixels. Its offset runs with the text.
  Offset _rest() {
    final RenderBox row = context.findRenderObject()! as RenderBox;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final Offset rest = pixelRest(
      context,
      row,
      rtl ? Offset.zero : Offset(row.size.width, 0),
    );
    return rtl ? Offset(-rest.dx, rest.dy) : rest;
  }

  @override
  void dispose() {
    fallback.dispose();
    super.dispose();
  }

  void back() {
    controller.close();
    node.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    // Transfer focus before Flutter opens the branch. An action losing
    // focus closes its sibling menus, including a newly opened submenu.
    return Listener(
      onPointerDown: widget.items.isEmpty
          ? null
          : (_) {
              if (!node.hasFocus) {
                FocusScope.of(context).focusedChild?.unfocus();
                FocusManager.instance.applyFocusChangesIfNeeded();
              }
            },
      child: SubmenuButton(
        controller: controller,
        style: style,
        onOpen: () => show(true),
        onClose: () => show(false),
        menuStyle: widget.menuStyle,
        alignmentOffset: Offset(widget.gap, 0) + settle,
        focusNode: node,
        clipBehavior: Clip.none,
        menuChildren: [
          for (final item in widget.items)
            CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): back,
              },
              child: item,
            ),
        ],
        child: Text(widget.label),
      ),
    );
  }
}

/// A navigation disclosure keeps ordinary tab traversal inside its content.
class NativeNavDropdown extends StatefulWidget {
  final a.ArcaneNavDropdown menu;
  final a.ArcaneTheme theme;
  final bool disabled;
  final Widget Function(a.Widget) render;
  final Widget Function(a.Button, FocusNode) trigger;
  const NativeNavDropdown({
    required this.menu,
    required this.theme,
    required this.disabled,
    required this.render,
    required this.trigger,
    super.key,
  });
  @override
  State<NativeNavDropdown> createState() => _NativeNavDropdownState();
}

class _NativeNavDropdownState extends State<NativeNavDropdown> {
  final controller = MenuController();
  final trigger = FocusNode();
  final content = FocusNode();
  final EscapeWatch keys = EscapeWatch();
  Timer? departure;
  bool transient = false;
  double shift = 0;
  Offset settle = Offset.zero;
  @override
  void dispose() {
    departure?.cancel();
    keys.end();
    trigger.dispose();
    content.dispose();
    super.dispose();
  }

  /// The panel is a scope of its own, which Tab skips.
  void enter() {
    for (final FocusNode node in content.traversalDescendants) {
      if (node.context?.findAncestorWidgetOfExactType<SelectionArea>() ==
          null) {
        node.requestFocus();
        return;
      }
    }
    trigger.nextFocus();
  }

  @override
  void didUpdateWidget(NativeNavDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.disabled && controller.isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.disabled) controller.close();
      });
    }
  }

  void close() {
    controller.close();
    trigger.requestFocus();
  }

  double get panelWidth => math.max(
    0,
    math.min(widget.menu.width, MediaQuery.sizeOf(context).width - 24),
  );

  /// Material lets a panel touch the side of the window. Keep 12px there.
  void open() {
    final RenderBox box = context.findRenderObject()! as RenderBox;
    final double edge = MediaQuery.sizeOf(context).width - 12;
    final double right = box.localToGlobal(Offset(panelWidth, 0)).dx;
    setState(() {
      shift =
          widget.menu.alignRight ||
              Directionality.of(context) == TextDirection.rtl
          ? 0
          : math.min(0, edge - right);
      settle = isStudio(widget.theme)
          ? pixelRest(context, box, box.size.bottomLeft(Offset.zero))
          : Offset.zero;
    });
    controller.open();
  }

  void toggle() {
    departure?.cancel();
    if (controller.isOpen && !transient) {
      close();
    } else {
      transient = false;
      trigger.requestFocus();
      open();
    }
  }

  Widget watch(Widget child, {bool launch = false}) => MouseRegion(
    onEnter: (event) {
      departure?.cancel();
      if (launch &&
          event.kind == PointerDeviceKind.mouse &&
          !widget.disabled &&
          !controller.isOpen) {
        transient = true;
        open();
      }
    },
    onExit: (_) {
      if (!transient) return;
      departure?.cancel();
      departure = Timer(const Duration(milliseconds: 180), () {
        if (mounted && transient && controller.isOpen) controller.close();
      });
    },
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final w = widget.menu;
    final MenuFace face = MenuFace(widget.theme, nav: true);
    final look = NativeLook.of(widget.theme);
    final paper = look.paper(
      isStudio(widget.theme) ? PaperKind.menu : PaperKind.popover,
    );
    final double width = math.max(0, panelWidth - paper.insets.horizontal);
    return MenuAnchor(
      controller: controller,
      onOpen: () => keys.start(context, () {
        close();
        return true;
      }),
      onClose: keys.end,
      childFocusNode: trigger,
      crossAxisUnconstrained: false,
      clipBehavior: Clip.none,
      alignmentOffset:
          Offset(
            shift,
            standsOnSlabs(widget.theme) || isStudio(widget.theme)
                ? look.menuGap
                : 0,
          ) +
          settle,
      style: paperMenu(paper).copyWith(
        alignment: w.alignRight
            ? Alignment.bottomRight
            : AlignmentDirectional.bottomStart,
      ),
      menuChildren: [
        watch(
          SizedBox(
            width: width,
            child: Focus(
              focusNode: content,
              canRequestFocus: false,
              onFocusChange: (active) {
                if (active) transient = false;
              },
              child: widget.render(w.panel(close)),
            ),
          ),
        ),
      ],
      builder: (context, controller, _) => Semantics(
        expanded: controller.isOpen,
        child: CallbackShortcuts(
          bindings: {
            if (controller.isOpen)
              const SingleActivator(LogicalKeyboardKey.tab): enter,
          },
          child: watch(
            MenuOpen(
              open: controller.isOpen,
              child: Builder(
                builder: (BuildContext context) =>
                    _skinned(widget.theme) &&
                        !(face.classic || face.minimal || face.arcane)
                    ? _triggerFace(
                        context,
                        face,
                        w.label,
                        trigger,
                        widget.disabled ? null : toggle,
                      )
                    : widget.trigger(w.trigger(widget.theme, toggle), trigger),
              ),
            ),
            launch: true,
          ),
        ),
      ),
    );
  }
}

/// High contrast has no roles for the trigger of a skin.
bool _skinned(a.ArcaneTheme theme) => theme.colors.roles != null;

Widget _triggerFace(
  BuildContext context,
  MenuFace f,
  String label,
  FocusNode node,
  VoidCallback? press,
) {
  final colors = f.theme.colors;
  final a.ComicPrint? print = a.ComicPrint.of(f.theme);
  final rows = NativeLook.of(f.theme).menu(bar: true);
  // These keep the tint while the menu of the trigger is showing.
  final bool studio = isStudio(f.theme);
  final bool touch = coarsePointer(context);
  final bool open =
      (f.classic || f.bold || studio || isNeon(f.theme) || isHouse(f.theme)) &&
      MenuOpen.of(context);
  bool over(Set<WidgetState> states) =>
      open ||
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.pressed);
  bool lit(Set<WidgetState> states) =>
      print == null && (!f.nav || f.brutal || studio) && over(states);
  return TextButton(
    clipBehavior: f.bold || f.shadcn || studio ? Clip.none : null,
    focusNode: node,
    onPressed: press,
    style:
        TextButton.styleFrom(
          animationDuration: studio ? Duration.zero : null,
          splashFactory: NoSplash.splashFactory,
          overlayColor: Colors.transparent,
          visualDensity: VisualDensity.standard,
          // A brutal bar is touch height already and its rules fill it.
          tapTargetSize: touch && !studio && (f.nav || !f.brutal)
              ? MaterialTapTargetSize.padded
              : MaterialTapTargetSize.shrinkWrap,
          minimumSize: studio && touch
              ? Size(f.theme.targetSize, math.max(f.height, f.theme.targetSize))
              : Size(0, f.height),
          padding: EdgeInsets.symmetric(horizontal: f.padding + f.edge),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(f.radius),
          ),
          textStyle: TextStyle(
            fontFamily: f.font,
            fontFamilyFallback: faceFallback(f.font),
            leadingDistribution: faceLeading(f.font),
            fontSize: f.size,
            fontWeight: FontWeight.values[f.weight ~/ 100 - 1],
            height: f.line / f.size,
            letterSpacing: f.tracking,
          ),
        ).copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => print != null
                ? comicTint(print, states)?.ink ?? Color(colors.ink)
                : states.contains(WidgetState.disabled)
                ? Color(colors.muted)
                : lit(states)
                ? rows.pointed?.ink ?? rows.hoverInk
                : Color(
                    f.nav && !open && !states.contains(WidgetState.hovered)
                        ? f.navInk
                        : colors.ink,
                  ),
          ),
          backgroundBuilder: (_, states, child) {
            if (f.book) {
              return CustomPaint(
                foregroundPainter: PressedBlock(
                  held: states.contains(WidgetState.pressed),
                ),
                child: child,
              );
            }
            if (studio) {
              final Color? fill = open || states.contains(WidgetState.pressed)
                  ? rows.held
                  : lit(states)
                  ? rows.pointed!.fill
                  : null;
              return CustomPaint(
                foregroundPainter: states.byKeyboard
                    ? studioRing(f.theme, fill: fill, radius: f.radius)
                    : null,
                child: DecoratedBox(
                  decoration: FineBox(fill: fill, radius: f.radius),
                  child: child,
                ),
              );
            }
            if (print != null) child = comicFade(states, child!);
            if (!states.byKeyboard) return child!;
            if (f.ascii) {
              return DecoratedBox(
                decoration: BoxDecoration(
                  border: CellFocus(Color(colors.focusRing)),
                ),
                child: child,
              );
            }
            if (f.classic) {
              return CustomPaint(
                foregroundPainter: focusMark(
                  f.theme,
                  fill: Color(colors.background),
                ),
                child: child,
              );
            }
            if (f.brutal && !f.nav) {
              return CustomPaint(
                foregroundPainter: FocusRing(
                  lit(states) ? rows.hoverInk : Color(colors.ink),
                  0,
                  4,
                  width: 2,
                ),
                child: child,
              );
            }
            return f.bold || f.shadcn
                ? CustomPaint(
                    foregroundPainter: FocusRing.around(
                      f.theme,
                      radius: f.radius,
                    ),
                    child: child,
                  )
                : child!;
          },
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => print != null
                ? comicTint(print, states)?.fill ??
                      (open ? Color(print.hover) : Colors.transparent)
                : studio
                ? Colors.transparent
                : lit(states)
                ? rows.pointed?.fill ?? rows.hover
                : f.nav && over(states)
                ? Color(colors.roles?.muted ?? colors.background)
                : Colors.transparent,
          ),
          side: WidgetStateProperty.resolveWith(
            (states) => f.brutal
                // The rules of the bar already frame a trigger in it.
                ? lit(states) && f.nav
                      ? rows.hoverBorder.copyWith(width: f.edge)
                      : BorderSide.none
                : studio
                ? BorderSide.none
                : states.byKeyboard &&
                      !f.ascii &&
                      !f.shadcn &&
                      !f.comic &&
                      !f.classic
                ? BorderSide(color: Color(colors.focusRing), width: 2)
                : lit(states)
                ? rows.hoverBorder
                : BorderSide.none,
          ),
        ),
    child: Wrap(
      spacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (f.classic && !f.nav && label.isNotEmpty)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label.characters.first,
                  style: const TextStyle(decoration: TextDecoration.underline),
                ),
                TextSpan(text: label.characters.skip(1).toString()),
              ],
            ),
            semanticsLabel: label,
          )
        else
          Text(label),
        if (f.nav)
          ExcludeSemantics(
            child: Transform.translate(
              offset: Offset(
                0,
                f.brutal || f.shadcn || studio
                    ? 0
                    : f.ascii
                    ? 1
                    : -1,
              ),
              child: SizedBox(
                width: f.chevron,
                child: f.ascii
                    ? const Text(
                        '⌄',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, height: 1),
                      )
                    : LucideMark(a.ArcaneIcon.chevronDown(), size: f.chevron),
              ),
            ),
          ),
      ],
    ),
  );
}
