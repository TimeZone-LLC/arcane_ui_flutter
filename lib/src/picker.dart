import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/meter_face.dart' show PixelArt;
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/box.dart' show OuterCardShadow;
import 'package:arcane_ui_flutter/src/cell_frame.dart' show cellWidth;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/command.dart' show SearchRow;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/escape_watch.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/fonts.dart'
    show GrownMarks, LucideMark, faceFallback;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/shadcn.dart' show shadcnShadow;
import 'package:arcane_ui_flutter/src/menu.dart';
import 'package:arcane_ui_flutter/src/menu_rows.dart';
import 'package:arcane_ui_flutter/src/month.dart';
import 'package:arcane_ui_flutter/src/panel.dart' show Appearing;
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:arcane_ui_flutter/src/prompt_line.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart' show OneLine;
import 'package:arcane_ui_flutter/src/text_chrome.dart' show typeAhead;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The shared controls own selection, filtering and open state. Anchor their
/// panel to the field only, leaving errors and clear actions in normal flow.
class NativePicker extends StatefulWidget {
  final a.PickerFace face;
  final a.ArcaneDialog panel;
  final a.Widget? footer;
  final Widget Function(a.Widget) render;
  final Widget Function(FocusNode) button;
  final FocusNode focus;
  final ValueChanged<FocusScopeNode> focusCalendar;
  final bool disabled;

  const NativePicker({
    required this.face,
    required this.panel,
    required this.footer,
    required this.render,
    required this.button,
    required this.focus,
    required this.focusCalendar,
    required this.disabled,
    super.key,
  });

  bool get open => panel.isOpen && !disabled;

  @override
  State<NativePicker> createState() => _NativePickerState();
}

class _NativePickerState extends State<NativePicker> {
  final portal = OverlayPortalController();
  final scope = FocusScopeNode();
  final EscapeWatch keys = EscapeWatch();
  bool outside = false;

  @override
  void initState() {
    super.initState();
    if (widget.open) show();
  }

  void show() {
    portal.show();
    keys.start(context, () {
      if (!widget.open || widget.panel.onClose == null) return false;
      close();
      return true;
    });
    if (widget.face.date) {
      // Autofocus alone does not transfer focus from a keyboard-opened trigger.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !widget.open || scope.context == null) return;
        scope.requestFocus();
        widget.focusCalendar(scope);
      });
    }
  }

  @override
  void didUpdateWidget(NativePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.open) {
        show();
      } else {
        portal.hide();
        keys.end();
        if (!outside && !widget.disabled && widget.focus.canRequestFocus) {
          widget.focus.requestFocus();
        }
      }
      outside = false;
    });
  }

  @override
  void dispose() {
    keys.end();
    scope.dispose();
    super.dispose();
  }

  void close() => widget.panel.onClose?.call();

  @override
  Widget build(BuildContext context) {
    final panel = widget.panel;
    final field = widget.face.field;
    final dismissible = widget.open && panel.onClose != null;
    return PopScope(
      canPop: !dismissible,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && dismissible) close();
      },
      child: CallbackShortcuts(
        bindings: {
          if (dismissible)
            const SingleActivator(LogicalKeyboardKey.escape): close,
        },
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: portal,
          overlayChildBuilder: (context, info) {
            if (!widget.open) return const SizedBox.shrink();
            final anchor = MatrixUtils.transformRect(
              info.childPaintTransform,
              Offset.zero & info.childSize,
            );
            final bool touch = coarsePointer(context);
            final insets = WindowInsets.of(context).obscured;
            final viewport = insets.deflateRect(Offset.zero & info.overlaySize);
            if (dismissible && !viewport.overlaps(anchor)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || !widget.open || widget.panel != panel) return;
                outside = true;
                close();
              });
              return const SizedBox.shrink();
            }
            return CustomSingleChildLayout(
              delegate: _Placement(
                anchor,
                widget.face,
                insets,
                touch,
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
              child: Appearing(
                child: TapRegion(
                  groupId: this,
                  child: FocusScope(
                    node: scope,
                    autofocus: true,
                    child: Semantics(
                      container: true,
                      explicitChildNodes: true,
                      role: SemanticsRole.dialog,
                      identifier: panel.id,
                      label: panel.title ?? panel.defaultLabel,
                      child: _surface(
                        context,
                        field,
                        widget.face.date
                            ? widget.render(
                                insetMonth(
                                  panel.child!,
                                  _monthPadding(field, touch).left,
                                ),
                              )
                            : GrownMarks(child: _Options(widget)),
                        month: widget.face.date ? viewport.width : null,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: TapRegion(
            groupId: this,
            onTapOutside: !dismissible
                ? null
                : (_) {
                    outside = true;
                    close();
                  },
            child: widget.button(widget.focus),
          ),
        ),
      ),
    );
  }
}

class _Placement extends SingleChildLayoutDelegate {
  final Rect anchor;
  final a.PickerFace face;
  final EdgeInsets insets;

  /// Days under a finger need a wider month.
  final bool touch;
  final bool rtl;
  _Placement(
    this.anchor,
    this.face,
    this.insets,
    this.touch, {
    required this.rtl,
  });

  double get gap => switch (face.field.style) {
    a.ButtonStyleId.win95 => face.date ? 2 : 0,
    a.ButtonStyleId.ascii => face.date ? 8 : 0,
    a.ButtonStyleId.neucomic ||
    a.ButtonStyleId.neubrutalism => face.date ? 16 : 8,
    a.ButtonStyleId.neon => 8,
    a.ButtonStyleId.minimalism => 0,
    a.ButtonStyleId.studio => 4,
    _ => face.date ? 8 : 4,
  };

  double margin(Size size) => touch && face.date
      ? monthMargin(size.width - insets.horizontal, 3, 8)
      : 8;

  double get above => anchor.top - gap - insets.top - 8;
  double below(Size size) =>
      size.height - anchor.bottom - gap - insets.bottom - 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final size = constraints.biggest;
    final available = math.max(
      0.0,
      size.width - insets.horizontal - 2 * margin(size),
    );
    final width = !face.date
        ? anchor.width.ceilToDouble()
        : switch (face.field.style) {
            a.ButtonStyleId.ascii ||
            a.ButtonStyleId.neon ||
            a.ButtonStyleId.win95 when touch => 384.0,
            a.ButtonStyleId.minimalism when touch => anchor.width.clamp(
              352.0,
              384.0,
            ),
            a.ButtonStyleId.neubrutalism when touch => anchor.width.clamp(
              352.0,
              440.0,
            ),
            a.ButtonStyleId.knowledgeBase when touch => anchor.width.clamp(
              352.0,
              400.0,
            ),
            _ when touch => 352.0,
            a.ButtonStyleId.ascii => math.min(288.0, size.width * .88),
            a.ButtonStyleId.win95 => 240.0,
            a.ButtonStyleId.neon => anchor.width.clamp(219.0, 312.0),
            a.ButtonStyleId.neucomic => anchor.width.clamp(211.0, 306.0),
            a.ButtonStyleId.neubrutalism => anchor.width.clamp(203.0, 312.0),
            a.ButtonStyleId.arcane => anchor.width.clamp(268.0, 320.0),
            // Seven days of 34 between the insets and the edges.
            a.ButtonStyleId.studio => 256.0,
            _ => anchor.width.clamp(219.0, 302.0),
          };
    final height = math.max(0.0, size.height - insets.vertical - 16);
    return BoxConstraints.tightFor(width: math.min(width, available)).copyWith(
      // A month covers its field before it scrolls.
      maxHeight: face.date
          ? height
          : math.min(
              math.max(48.0, math.max(above, below(size))),
              math.min(switch (face.field.style) {
                a.ButtonStyleId.neubrutalism => double.infinity,
                a.ButtonStyleId.knowledgeBase => 400,
                _ => 320,
              }, height),
            ),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final up = below(size) < childSize.height && above > below(size);
    final top = up ? anchor.top - childSize.height - gap : anchor.bottom + gap;
    final side = margin(size);
    final minX = insets.left + side, minY = insets.top + 8;
    return Offset(
      (rtl ? anchor.right - childSize.width : anchor.left).clamp(
        minX,
        math.max(minX, size.width - childSize.width - insets.right - side),
      ),
      top.clamp(
        minY,
        math.max(minY, size.height - childSize.height - insets.bottom - 8),
      ),
    );
  }

  @override
  bool shouldRelayout(_Placement old) =>
      anchor != old.anchor ||
      face != old.face ||
      insets != old.insets ||
      touch != old.touch ||
      rtl != old.rtl;
}

EdgeInsets _monthPadding(a.FieldFace field, bool touch) =>
    switch (field.style) {
      a.ButtonStyleId.ascii => const EdgeInsets.all(6),
      a.ButtonStyleId.win95 => const EdgeInsets.all(1),
      a.ButtonStyleId.knowledgeBase => const EdgeInsets.all(12),
      a.ButtonStyleId.studio => EdgeInsets.all(touch ? 4 : 8),
      _ => EdgeInsets.all(touch ? 4 : 12),
    };

/// The frame around a list of options, or around a month. [month] is the
/// width of the window then.
Widget _surface(
  BuildContext context,
  a.FieldFace field,
  Widget content, {
  double? month,
}) {
  final bool date = month != null;
  final EdgeInsets padding = date
      ? EdgeInsets.symmetric(
          vertical: _monthPadding(field, coarsePointer(context)).top,
        )
      : EdgeInsets.all(field.neon ? 4 : 0);
  if (!(field.classic || field.brutal || field.minimal || field.shadcn)) {
    final NativeLook look = NativeLook.from(context);
    final Paper paper = date
        ? monthPaper(look, PaperKind.menu, month)
        : look.paper(PaperKind.menu);
    return PaperSurface(
      paper: field.comic && !date ? paper : paper.withPadding(EdgeInsets.zero),
      child: SingleChildScrollView(
        primary: false,
        padding: padding,
        child: content,
      ),
    );
  }
  final a.ThemePalette p = field.palette;
  final BorderRadius radius = BorderRadius.circular(field.shadcn ? 8 : 0);
  final Widget body = SingleChildScrollView(
    primary: false,
    padding: padding,
    child: content,
  );
  final Widget frame = field.classic && date
      ? ClassicBox(palette: p, edge: ClassicEdge.window, child: body)
      : Container(
          decoration: BoxDecoration(
            color: Color(
              field.classic
                  ? p.input
                  : field.brutal || date
                  ? p.card
                  : p.popover,
            ),
            borderRadius: radius,
            border: Border.all(
              color: Color(
                field.classic
                    ? a.ClassicEdges.of(p).dark
                    : field.minimal
                    ? p.foreground
                    : p.border,
              ),
              width: field.brutal ? 3 : 1,
            ),
          ),
          child: body,
        );
  return DecoratedBox(
    decoration: ShapeDecoration(
      shape: PaperShape(
        corners: radius,
        shadows: <BoxShadow>[
          if (field.brutal)
            BoxShadow(color: Color(p.border), offset: const Offset(5, 5))
          else if (field.shadcn)
            ...shadcnShadow(p.isDark),
        ],
        slab: field.brutal,
      ),
    ),
    child: field.classic && !date ? WholePixels.surface(child: frame) : frame,
  );
}

class _Options extends StatefulWidget {
  final NativePicker picker;
  const _Options(this.picker);
  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options> {
  final searchFocus = FocusNode();
  final nodes = <a.Key, FocusNode>{};

  /// How many options a long list draws before somebody scrolls on.
  static const int step = 100;
  int drawn = step;
  ScrollPosition? scroll;
  NativePicker get picker => widget.picker;
  a.FieldFace get field => picker.face.field;
  List<a.Widget> get content => picker.panel.children!;
  a.TextInput? get search {
    final first = content.firstOrNull;
    return first is a.TextInput && first != picker.footer ? first : null;
  }

  late final controller = MarkedText(() => searchFocus, text: search?.value);
  bool isOption(a.Widget item) =>
      item is a.Button &&
      item.key != null &&
      item.label != null &&
      item.pressed != null &&
      item != picker.footer;

  /// Subtitle and description of the option at [index].
  Iterable<a.Text> captions(int index) => content
      .skip(index + 1)
      .takeWhile((item) => item is a.Text && item.muted && !item.heading)
      .cast<a.Text>();

  Iterable<a.Button> get options => content.where(isOption).cast<a.Button>();
  Iterable<a.Button> get enabled => options.where((item) => item.enabled);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ScrollPosition? found = Scrollable.maybeOf(context)?.position;
    if (found == scroll) return;
    scroll?.removeListener(scrolled);
    scroll = found?..addListener(scrolled);
  }

  /// Draws more options once the end of the drawn ones is near.
  void scrolled() {
    if (scroll!.extentAfter > 600 || drawn >= options.length) return;
    setState(() => drawn += step);
  }

  void focusOption(a.Button item) {
    void give() {
      final FocusNode? target = nodes[item.key];
      target?.requestFocus();
      if (target?.context case final BuildContext context?) {
        Scrollable.ensureVisible(context);
      }
    }

    final int place = options.toList().indexOf(item) + 1;
    if (place <= drawn) return give();
    setState(() => drawn = place + step);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) give();
    });
  }

  @override
  void didUpdateWidget(_Options oldWidget) {
    super.didUpdateWidget(oldWidget);
    final a.Widget? before = oldWidget.picker.panel.children!.firstOrNull;
    if (before is a.TextInput && before.value != search?.value) drawn = step;
    final keys = content.where(isOption).map((item) => item.key).toSet();
    nodes.removeWhere((key, node) {
      if (keys.contains(key)) return false;
      node.dispose();
      return true;
    });
  }

  @override
  void dispose() {
    scroll?.removeListener(scrolled);
    searchFocus.dispose();
    controller.dispose();
    for (final node in nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void submit() => enabled.firstOrNull?.onPressed?.call();

  KeyEventResult navigate(FocusNode list, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (event is KeyUpEvent ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        searchFocus.hasFocus && !controller.value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    if (keyboard.isShiftPressed) return typeAhead(list, event);
    final key = event.logicalKey;
    if (searchFocus.hasFocus &&
        (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter)) {
      submit();
      return KeyEventResult.handled;
    }
    final List<a.Button> choices = enabled.toList();
    if (choices.isEmpty) return KeyEventResult.ignored;
    final index = choices.indexWhere(
      (item) => nodes[item.key]?.hasFocus ?? false,
    );
    if (index < 0 && !searchFocus.hasFocus) return KeyEventResult.ignored;
    final next = switch (key) {
      LogicalKeyboardKey.arrowDown => (index + 1) % choices.length,
      LogicalKeyboardKey.arrowUp => index <= 0 ? choices.length - 1 : index - 1,
      LogicalKeyboardKey.home when index >= 0 => 0,
      LogicalKeyboardKey.end when index >= 0 => choices.length - 1,
      _ => null,
    };
    if (next == null) return typeAhead(list, event);
    focusOption(choices[next]);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final editor = search;
    final first = editor == null ? enabled.firstOrNull : null;
    final rows = <Widget>[];
    int places = 0;
    for (int i = 0; i < content.length && places < drawn; i++) {
      final item = content[i];
      if (item == editor || item == picker.footer) continue;
      if (item is a.Button && isOption(item)) {
        places++;
        final notes = captions(i).toList();
        rows.add(option(item, item == first, notes));
        i += notes.length;
      } else if (item is a.Text) {
        rows.add(note(item));
      } else {
        rows.add(picker.render(item));
      }
    }
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: navigate,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (editor != null) searchField(editor),
          Padding(
            padding: field.book
                ? EdgeInsets.only(top: editor == null ? 5 : 6, bottom: 6)
                : EdgeInsets.all(
                    field.shadcn || field.studio
                        ? 4
                        : field.arcane
                        ? 5
                        : field.brutal
                        ? 6
                        : 0,
                  ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
          ),
          if (picker.footer case final footer?) picker.render(footer),
        ],
      ),
    );
  }

  Widget searchField(a.TextInput input) {
    final f = field;
    final p = f.palette;
    final (double outer, double x, double y, int fill) = switch (f.style) {
      a.ButtonStyleId.ascii => (0.0, 0.0, 8.0, 0),
      a.ButtonStyleId.win95 => (2.0, 6.0, 6.0, p.input),
      a.ButtonStyleId.neon => (8.0, 11.0, 6.0, p.well),
      a.ButtonStyleId.neucomic => (4.0, 12.0, 8.0, p.card),
      a.ButtonStyleId.neubrutalism => (0.0, 16.0, 13.0, p.card),
      a.ButtonStyleId.knowledgeBase => (0.0, 14.0, 9.0, 0),
      a.ButtonStyleId.shadcn => (
        0.0,
        0.0,
        coarsePointer(context) ? 12.0 : 8.0,
        0,
      ),
      a.ButtonStyleId.studio => (0.0, 0.0, (rowHeight - f.lineHeight) / 2, 0),
      a.ButtonStyleId.minimalism => (0.0, 12.0, 9.0, 0),
      a.ButtonStyleId.arcane => (
        8.0,
        12.0,
        math.max(4.0, (rowHeight - f.lineHeight) / 2 - 1),
        p.card,
      ),
    };
    final Widget editor = _editor(
      input,
      f.textStyle.copyWith(
        fontFamily: f.minimal ? f.labelFont : null,
        fontFamilyFallback: f.minimal ? faceFallback(f.labelFont) : null,
        fontSize: switch (f.style) {
          a.ButtonStyleId.arcane || a.ButtonStyleId.studio => null,
          a.ButtonStyleId.minimalism => 13,
          a.ButtonStyleId.shadcn || a.ButtonStyleId.win95 => 14,
          a.ButtonStyleId.neon => 15,
          _ => 16,
        },
      ),
      EdgeInsets.symmetric(horizontal: x, vertical: y),
    );
    if (f.ascii) return PromptLine(child: editor);
    if (f.shadcn || f.studio) {
      return SearchRow(
        rest: Color(p.border),
        focused: Color(f.studio ? p.ring : p.mutedForeground),
        weight: f.studio ? 2 : 1,
        minHeight: coarsePointer(context)
            ? 44
            : f.studio
            ? _skin.denseSearch
            : 36,
        // The icon stands above the labels of the rows.
        gutter: f.studio ? 4 + _inset.$1 : 12,
        child: Row(
          spacing: f.studio ? _skin.denseGap : 8,
          children: <Widget>[
            LucideMark(
              a.ArcaneIcon.search(),
              size: 16,
              color: Color(p.mutedForeground),
            ),
            Expanded(child: editor),
          ],
        ),
      );
    }
    final BorderRadius radius = BorderRadius.circular(
      f.arcane
          ? f.radius
          : f.neon
          ? 2
          : 0,
    );
    Decoration? mark(bool focused) => switch (f.style) {
      a.ButtonStyleId.win95 => ShapeDecoration(
        shape: PaperShape(art: ClassicArt(p, ClassicEdge.well)),
      ),
      // The search stands on a rule that takes ink with the focus.
      a.ButtonStyleId.minimalism ||
      a.ButtonStyleId.knowledgeBase => BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(
              focused
                  ? f.focusBorder
                  : f.book
                  ? p.border
                  : p.input,
            ),
            width: focused ? 2 : 1,
          ),
        ),
      ),
      // Always there, or the editor would be rebuilt on focus.
      a.ButtonStyleId.arcane || a.ButtonStyleId.neon => BoxDecoration(
        borderRadius: radius,
        border: focused ? Border.all(color: Color(f.ring), width: 2) : null,
      ),
      // One pixel outside of the ink line, in the same color.
      a.ButtonStyleId.neucomic => BoxDecoration(
        border: focused
            ? Border.all(color: Color(f.ring), width: 2, strokeAlign: 2)
            : null,
      ),
      _ => null,
    };
    return Container(
      margin: f.neon ? const EdgeInsets.only(bottom: 4) : null,
      decoration: f.comic || f.minimal || f.book
          ? null
          : BoxDecoration(
              color: f.classic ? Color(p.card) : null,
              border: Border(
                bottom: BorderSide(
                  color: Color(
                    f.classic ? a.ClassicEdges.of(p).dark : p.border,
                  ),
                  width: f.brutal ? 3 : 1,
                ),
              ),
            ),
      padding: EdgeInsets.fromLTRB(
        outer,
        outer,
        outer,
        f.comic ? 2 * outer : outer,
      ),
      child: ListenableBuilder(
        listenable: searchFocus,
        builder: (BuildContext context, Widget? editor) => Container(
          decoration: f.comic
              ? InkBox(fill: Color(fill), line: Color(f.border))
              : BoxDecoration(
                  color: Color(fill),
                  borderRadius: radius,
                  border: f.arcane
                      ? Border.all(color: Color(p.input))
                      : f.neon
                      ? Border.all(
                          color: Color(
                            searchFocus.hasFocus ? f.ring : f.border,
                          ),
                        )
                      : null,
                ),
          foregroundDecoration: mark(searchFocus.hasFocus),
          child: editor,
        ),
        child: editor,
      ),
    );
  }

  Widget _editor(a.TextInput input, TextStyle style, EdgeInsets insets) =>
      arcaneEditor(
        context,
        focusNode: searchFocus,
        autofocus: true,
        controller: controller,
        textInputAction: TextInputAction.search,
        onChanged: input.onChanged,
        onEditingComplete: () {},
        onSubmitted: (_) => submit(),
        style: style,
        decoration: bareInput.copyWith(
          hintText: input.label,
          hintStyle: style.copyWith(color: Color(field.hint)),
          contentPadding: insets,
        ),
      );

  Skin get _skin => Skin(NativeLook.from(context).theme);
  a.ControlConfig get controls => _skin.controls;

  /// Height of a row that follows the controls of its theme.
  double get rowHeight => math.max(
    field.studio ? controls.heightMd : controls.heightSm,
    coarsePointer(context) ? 44 : 0,
  );

  /// Insets of an option's label.
  (double, double) get _inset => switch (field.style) {
    a.ButtonStyleId.arcane => (controls.paddingX, 4.0),
    a.ButtonStyleId.ascii => (10.0, 4.0),
    a.ButtonStyleId.win95 => (6.0, 2.0),
    a.ButtonStyleId.neon => (10.0, 6.0),
    a.ButtonStyleId.neucomic => (12.0, 9.0),
    a.ButtonStyleId.neubrutalism => (14.0, 10.0),
    a.ButtonStyleId.knowledgeBase => (14.0, 5.0),
    a.ButtonStyleId.shadcn => (8.0, 6.0),
    a.ButtonStyleId.minimalism => (12.0, 8.0),
    a.ButtonStyleId.studio => (field.paddingX, 5.0),
  };

  /// Caption ink on a row filled with [active].
  Color _quiet(Color active, Color ink) {
    final p = field.palette;
    return legible(p.mutedForeground, ink.toARGB32(), <int>[
      Color.alphaBlend(active, Color(p.card)).toARGB32(),
      Color.alphaBlend(active, Color(p.background)).toARGB32(),
    ]);
  }

  /// Heading of a group, or the word for an empty or loading list.
  Widget note(a.Text text) {
    final (x, y) = _inset;
    final p = field.palette;
    if ((field.comic || field.studio) && text.heading) {
      final NativeLook look = NativeLook.from(context);
      return Semantics(
        header: true,
        child: look.menuHeading(text.data, look.menu(), Color(p.foreground)),
      );
    }
    final String? font = field.minimal || text.heading && field.brutal
        ? field.labelFont
        : null;
    return Semantics(
      header: text.heading,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          field.brutal ? x + 4 : x,
          text.heading ? y + 4 : y,
          x,
          y,
        ),
        child: Text(
          text.data,
          style: text.heading && field.book
              ? NativeLook.from(context).menu().caption
              : field.textStyle.copyWith(
                  fontFamily: font,
                  fontFamilyFallback: font == null ? null : faceFallback(font),
                  fontSize: field.studio
                      ? null
                      : field.minimal || text.heading && !field.classic
                      ? 13
                      : 14,
                  height: field.classic ? 16 / 14 : 1.4,
                  fontWeight: text.heading
                      ? FontWeight.w700
                      : FontWeight.normal,
                  color: Color(text.heading ? p.foreground : p.mutedForeground),
                ),
        ),
      ),
    );
  }

  /// Icon and label of an option with its [notes] below, whose ink follows
  /// the ink of the label.
  Widget _entry(
    a.Button item,
    List<a.Text> notes, {
    required Color Function(Color label) quiet,
    double spacing = 8,
    Widget? lead,
    Widget? check,
  }) => ActionContent(
    child: Row(
      spacing: spacing,
      children: [
        ?lead,
        if (item.icon case final icon?) picker.render(icon),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              WholePixels.when(field.classic, child: OneLine(item.label!)),
              for (final note in notes)
                Builder(
                  builder: (context) => WholePixels.when(
                    field.classic,
                    child: Text(
                      note.data,
                      style: TextStyle(
                        fontSize: field.classic || field.ascii
                            ? 14
                            : field.shadcn || field.studio
                            ? 12
                            : 13,
                        height: field.classic
                            ? 16 / 14
                            : field.shadcn || field.studio
                            ? 16 / 12
                            : field.ascii
                            ? 1.6
                            : 1.4,
                        fontWeight: FontWeight.normal,
                        color: quiet(DefaultTextStyle.of(context).style.color!),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        ?check,
      ],
    ),
  );

  /// An option that looks like the row of a menu.
  Widget _menuOption(a.Button item, bool first, List<a.Text> notes) {
    final bool studio = field.studio;
    final a.ThemePalette p = field.palette;
    final NativeLook look = NativeLook.from(context);
    final MenuLook rows = studio
        ? look.options(touch: coarsePointer(context))
        : look.menu();
    final double gap = studio ? _skin.denseGap : 10;
    final Widget entry = _entry(
      item,
      notes,
      spacing: gap,
      lead: studio
          ? null
          : SizedBox(
              width: rows.markInset - rows.padding.horizontal / 2 - gap,
              child: item.pressed!
                  ? Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: look.menuMark(
                        true,
                        rows.markSize,
                        Color(p.popoverForeground),
                      ),
                    )
                  : null,
            ),
      quiet: (Color label) => studio && label != Color(p.primaryForeground)
          ? Color(p.mutedForeground)
          : label.withValues(alpha: (studio ? 1 : .8) * label.a),
      check: studio && item.pressed!
          ? LucideMark(a.ArcaneIcon.check(), size: 14)
          : null,
    );
    return Semantics(
      key: ValueKey(item.key),
      selected: item.pressed,
      child: TextButton(
        focusNode: nodes.putIfAbsent(item.key!, FocusNode.new),
        autofocus: first,
        onPressed: item.enabled ? item.onPressed : null,
        style: RowInk(
          rows,
          Color(p.popoverForeground),
          chosen: item.pressed!,
        ).style(context, 44, (_) => entry),
        child: entry,
      ),
    );
  }

  Widget option(a.Button item, bool first, List<a.Text> notes) {
    final f = field;
    if (f.comic || f.studio) return _menuOption(item, first, notes);
    final p = f.palette;
    final selected = item.pressed!;
    final (x, y) = _inset;
    final (Color active, Color ink) = switch (f.style) {
      a.ButtonStyleId.ascii ||
      a.ButtonStyleId.minimalism => (Color(p.foreground), Color(p.background)),
      a.ButtonStyleId.arcane ||
      a.ButtonStyleId.win95 ||
      a.ButtonStyleId.neubrutalism => (
        Color(p.primary),
        Color(p.primaryForeground),
      ),
      a.ButtonStyleId.neon => (
        Color(p.ring).withValues(alpha: .12),
        Color(p.glow),
      ),
      _ => (Color(p.accent), Color(p.accentForeground)),
    };
    // A chosen row looks like the highlighted one, unless it is told by a tint
    // or a mark of its own.
    final (Color chosen, Color chosenInk) = switch (f.style) {
      a.ButtonStyleId.arcane => (Color(p.accent), Color(p.accentForeground)),
      a.ButtonStyleId.ascii || a.ButtonStyleId.minimalism => (
        Colors.transparent,
        Color(p.popoverForeground),
      ),
      a.ButtonStyleId.neubrutalism => (
        Color(p.muted),
        Color(p.popoverForeground),
      ),
      _ => (active, ink),
    };
    bool lit(Set<WidgetState> states) =>
        states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.focused);
    final tall = coarsePointer(context);
    final radius = BorderRadius.circular(
      f.shadcn
          ? 6
          : f.neon
          ? 2
          : f.arcane
          ? f.radius
          : 0,
    );
    final String? font = f.minimal || f.brutal ? f.labelFont : null;
    final (double? size, double height) = switch (f.style) {
      a.ButtonStyleId.arcane => (null, 1.35),
      a.ButtonStyleId.minimalism => (13, 20 / 13),
      a.ButtonStyleId.shadcn => (14, 20 / 14),
      a.ButtonStyleId.win95 => (14, 16 / 14),
      a.ButtonStyleId.neubrutalism => (14, 1.2),
      a.ButtonStyleId.neon => (15, 1.45),
      a.ButtonStyleId.knowledgeBase => (16, 1.4),
      _ => (16, 1.6),
    };
    final style = f.textStyle.copyWith(
      fontFamily: font,
      fontFamilyFallback: font == null ? null : faceFallback(font),
      fontSize: size,
      height: height,
      fontWeight: switch (f.style) {
        a.ButtonStyleId.neubrutalism => FontWeight.w700,
        a.ButtonStyleId.minimalism when selected => FontWeight.w700,
        a.ButtonStyleId.knowledgeBase when selected => FontWeight.w600,
        a.ButtonStyleId.neon => FontWeight.w500,
        _ => FontWeight.normal,
      },
    );
    return Semantics(
      key: ValueKey(item.key),
      selected: selected,
      child: Padding(
        padding: f.brutal
            ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
            : EdgeInsets.zero,
        child: TextButton(
          // The fill marks the row in use, so its ring stays cut off here.
          clipBehavior: f.arcane || f.minimal || f.neon
              ? Clip.antiAlias
              : Clip.none,
          focusNode: nodes.putIfAbsent(item.key!, FocusNode.new),
          autofocus: first,
          onPressed: item.enabled ? item.onPressed : null,
          style:
              TextButton.styleFrom(
                enableFeedback: false,
                animationDuration: Duration.zero,
                splashFactory: NoSplash.splashFactory,
                overlayColor: Colors.transparent,
                minimumSize: Size(
                  0,
                  f.arcane
                      ? rowHeight
                      : tall
                      ? 44
                      : f.ascii
                      ? 34
                      : f.classic
                      ? 20
                      : 0,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.standard,
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(borderRadius: radius),
                padding: EdgeInsets.symmetric(horizontal: x, vertical: y),
                backgroundBuilder: !f.brutal
                    ? null
                    : (_, states, child) => CustomPaint(
                        painter: lit(states)
                            ? OuterCardShadow(
                                radius,
                                BoxShadow(
                                  color: Color(p.border),
                                  offset: const Offset(2, 2),
                                ),
                                tuck: 1,
                              )
                            : null,
                        child: child,
                      ),
              ).copyWith(
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => !item.enabled
                      ? f.classic
                            ? disabledInk(p)
                            : Color(p.mutedForeground)
                      : lit(states)
                      ? ink
                      : selected
                      ? chosenInk
                      : Color(p.popoverForeground),
                ),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => lit(states)
                      ? active
                      : selected
                      ? chosen
                      : Colors.transparent,
                ),
                side: switch (f.style) {
                  a.ButtonStyleId.knowledgeBase =>
                    WidgetStateProperty.resolveWith(
                      (states) => lit(states)
                          ? BorderSide(color: Color(p.primary), width: 2)
                          : BorderSide.none,
                    ),
                  a.ButtonStyleId.shadcn => WidgetStateProperty.resolveWith(
                    (states) => states.byKeyboard
                        ? BorderSide(color: Color(p.ring))
                        : BorderSide.none,
                  ),
                  // Yellow is for the row in use, so a frame tells the chosen.
                  a.ButtonStyleId.neubrutalism =>
                    WidgetStateProperty.resolveWith(
                      (states) => BorderSide(
                        color: lit(states)
                            ? Color(p.slabLine(p.primary))
                            : selected
                            ? Color(p.border)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  _ => null,
                },
                textStyle: WidgetStatePropertyAll<TextStyle>(style),
              ),
          child: _entry(
            item,
            notes,
            spacing: f.brutal
                ? 12
                : f.ascii
                ? cellWidth
                : 8,
            lead: !f.ascii
                ? null
                : SizedBox(
                    width: cellWidth,
                    child: ExcludeSemantics(child: Text(selected ? '●' : '')),
                  ),
            check: !selected || f.ascii || f.classic
                ? null
                : f.book
                ? PenTick(18, Color(p.primary))
                : f.arcane
                ? Builder(
                    builder: (context) => PixelMark(
                      PixelArt.tick,
                      ink: DefaultTextStyle.of(context).style.color!,
                    ),
                  )
                : LucideMark(a.ArcaneIcon.check(), size: f.minimal ? 12 : 14),
            // The label's ink tells whether the row is filled.
            quiet: (Color label) => label == ink
                ? f.classic
                      ? ink
                      : _quiet(active, ink)
                : selected && label == chosenInk
                ? _quiet(chosen, chosenInk)
                : Color(p.mutedForeground),
          ),
        ),
      ),
    );
  }
}
