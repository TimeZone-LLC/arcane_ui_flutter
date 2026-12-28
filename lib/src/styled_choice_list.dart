import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/menu_rows.dart';
import 'package:arcane_ui_flutter/src/native_theme.dart';
import 'package:arcane_ui_flutter/src/panel.dart' show Appearing;
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

String wordsOf(a.SelectItem item) => (item.text ?? item.value).trim();

/// Finds an entry by its first letters, as the lists of a platform do.
class Typing {
  static const Duration _pause = Duration(seconds: 1);
  String _typed = '';
  Duration _last = Duration.zero;

  /// Whether a space goes on with what the reader has begun to type.
  bool takes(KeyEvent event) =>
      event.logicalKey == LogicalKeyboardKey.space &&
      _typed.isNotEmpty &&
      event.timeStamp - _last < _pause;

  /// The entry of [items] from [at] on that [event] leads to: -1 where none has
  /// these letters, and null where the key is no letter.
  int? find(KeyEvent event, List<a.SelectItem> items, int at) {
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    final String letter = event.character ?? '';
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        !takes(event) &&
            !RegExp(r'^[^\s\p{C}]', unicode: true).hasMatch(letter)) {
      return null;
    }
    if (event.timeStamp - _last >= _pause) _typed = '';
    _last = event.timeStamp;
    _typed += letter.toLowerCase();
    // The same letter again goes on to the next entry that begins with it.
    final bool again = _typed.split('').toSet().length == 1;
    final String wanted = again ? _typed[0] : _typed;
    final int from = math.max(0, again || _typed.length == 1 ? at + 1 : at);
    for (int i = 0; i < items.length; i++) {
      final int index = (from + i) % items.length;
      final a.SelectItem item = items[index];
      if (!item.disabled && wordsOf(item).toLowerCase().startsWith(wanted)) {
        return index;
      }
    }
    return -1;
  }
}

/// Opens the list of [select] at [box] and returns what the reader chooses.
/// [dark] is null outside of a page, where the theme around says it.
Future<String?> showChoices(
  BuildContext context,
  a.StyledSelect select,
  RenderStyledBox box, {
  required bool? dark,
}) {
  final NavigatorState navigator = Navigator.of(context);
  final CapturedThemes around = InheritedTheme.capture(
    from: context,
    to: navigator.context,
  );
  return navigator.push(
    _ChoiceRoute(
      select,
      box,
      (Widget list) => dark == null
          ? around.wrap(list)
          : Theme(data: dark ? _dark : _light, child: list),
    ),
  );
}

final ThemeData _light = nativeTheme(a.ArcaneTheme.shadcn);
final ThemeData _dark = nativeTheme(
  a.ArcaneTheme.shadcn.preferences(dark: true),
);

class _ChoiceRoute extends PopupRoute<String> {
  _ChoiceRoute(this.select, this.box, this.themed);
  final a.StyledSelect select;
  final RenderStyledBox box;
  final Widget Function(Widget list) themed;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String get barrierLabel => 'Close';
  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => themed(
    Builder(
      builder: (BuildContext context) {
        final RenderBox window =
            navigator!.context.findRenderObject()! as RenderBox;
        return CustomSingleChildLayout(
          delegate: _Placement(
            MatrixUtils.transformRect(
              box.getTransformTo(window),
              Offset.zero & box.size,
            ),
            WindowInsets.of(context).obscured,
          ),
          child: Appearing(child: _ChoiceList(select)),
        );
      },
    ),
  );
}

/// Under the select, or over it where there is more room.
class _Placement extends SingleChildLayoutDelegate {
  const _Placement(this.anchor, this.insets);
  final Rect anchor;
  final EdgeInsets insets;
  static const double _gap = 4, _edge = 8, _most = 320;

  double get _above => anchor.top - _gap - insets.top - _edge;
  double _below(Size window) =>
      window.height - anchor.bottom - _gap - insets.bottom - _edge;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final Size window = constraints.biggest;
    final double widest = math.max(
      0,
      window.width - insets.horizontal - 2 * _edge,
    );
    return BoxConstraints(
      minWidth: math.min(anchor.width, widest),
      maxWidth: widest,
      maxHeight: math.max(
        48,
        math.min(_most, math.max(_above, _below(window))),
      ),
    );
  }

  @override
  Offset getPositionForChild(Size window, Size list) {
    final bool up = _below(window) < list.height && _above > _below(window);
    final double top = up
        ? anchor.top - list.height - _gap
        : anchor.bottom + _gap;
    double within(double at, double least, double most) =>
        at.clamp(least, math.max(least, most));
    return Offset(
      within(
        anchor.left,
        insets.left + _edge,
        window.width - insets.right - _edge - list.width,
      ),
      within(
        top,
        insets.top + _edge,
        window.height - insets.bottom - _edge - list.height,
      ),
    );
  }

  @override
  bool shouldRelayout(_Placement oldDelegate) =>
      anchor != oldDelegate.anchor || insets != oldDelegate.insets;
}

class _ChoiceList extends StatefulWidget {
  const _ChoiceList(this.select);
  final a.StyledSelect select;

  @override
  State<_ChoiceList> createState() => _ChoiceListState();
}

class _ChoiceListState extends State<_ChoiceList> {
  List<a.SelectItem> get _items => widget.select.items;
  late final List<FocusNode> _nodes = <FocusNode>[
    for (final a.SelectItem item in _items)
      FocusNode(canRequestFocus: !item.disabled),
  ];
  final Typing _typing = Typing();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) return;
      final int chosen = _items.indexWhere(
        (a.SelectItem item) =>
            item.value == widget.select.value && !item.disabled,
      );
      _go(chosen < 0 ? _next(-1, 1) : chosen);
    });
  }

  @override
  void dispose() {
    for (final FocusNode node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  /// The next entry from [at] on in the direction of [step] that can be chosen,
  /// or [at] at the end.
  int _next(int at, int step) {
    for (int i = at + step; i >= 0 && i < _items.length; i += step) {
      if (!_items[i].disabled) return i;
    }
    return at;
  }

  void _go(int index) {
    if (index < 0 || index >= _items.length) return;
    _nodes[index].requestFocus();
    if (_nodes[index].context case final BuildContext row) {
      for (final ScrollPositionAlignmentPolicy policy
          in const <ScrollPositionAlignmentPolicy>[
            ScrollPositionAlignmentPolicy.keepVisibleAtStart,
            ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ]) {
        Scrollable.ensureVisible(row, alignmentPolicy: policy);
      }
    }
  }

  void _close([String? value]) => Navigator.pop(context, value);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final int at = _nodes.indexWhere((FocusNode node) => node.hasPrimaryFocus);
    final int? to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => _next(at, 1),
      LogicalKeyboardKey.arrowUp => at < 0 ? _next(0, -1) : _next(at, -1),
      LogicalKeyboardKey.home || LogicalKeyboardKey.pageUp => _next(-1, 1),
      LogicalKeyboardKey.end ||
      LogicalKeyboardKey.pageDown => _next(_items.length, -1),
      LogicalKeyboardKey.escape || LogicalKeyboardKey.tab => null,
      _ => _typing.find(event, _items, at),
    };
    if (event.logicalKey == LogicalKeyboardKey.escape ||
        event.logicalKey == LogicalKeyboardKey.tab) {
      _close();
      return KeyEventResult.handled;
    }
    if (to == null) return KeyEventResult.ignored;
    _go(to);
    return KeyEventResult.handled;
  }

  Widget _row(BuildContext context, NativeLook look, int index) {
    final a.SelectItem item = _items[index];
    final bool isChosen = item.value == widget.select.value;
    final MenuLook rows = look.options(touch: coarsePointer(context));
    final Color ink = look.paper(PaperKind.menu).ink;
    final Widget words = Row(
      spacing: 8,
      children: <Widget>[
        Expanded(child: Text(wordsOf(item))),
        if (isChosen) look.menuMark(false, rows.markSize, rows.mark ?? ink),
      ],
    );
    return Semantics(
      selected: isChosen,
      child: TextButton(
        focusNode: _nodes[index],
        onPressed: item.disabled ? null : () => _close(item.value),
        style: RowInk(
          rows,
          ink,
          chosen: isChosen,
          roving: true,
        ).style(context, 44, (Set<WidgetState> _) => words),
        child: words,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final NativeLook look = NativeLook.from(context);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.select.semantics.label,
        child: hostSurface(
          context,
          PaperSurface(
            paper: look.paper(PaperKind.menu),
            child: SingleChildScrollView(
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < _items.length; i++)
                      _row(context, look, i),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
