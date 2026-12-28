import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart' show keyboardInUse;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_choice_list.dart';
import 'package:arcane_ui_flutter/src/styled_field_line.dart' show fieldStyle;
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:arcane_ui_flutter/src/styled_speech.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart' show transformed;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A [a.StyledSelect], which shows its text as a browser does and opens a list
/// of the adapter.
class ChoiceHost extends StatefulWidget {
  const ChoiceHost(this.select, {super.key});
  final a.StyledSelect select;

  @override
  State<ChoiceHost> createState() => _ChoiceHostState();
}

class _ChoiceHostState extends State<ChoiceHost> with TickerProviderStateMixin {
  a.StyledSelect get select => widget.select;

  late final BoxFocusNode _focus = BoxFocusNode()..addListener(_focusChanged);
  final Typing _typing = Typing();
  RenderStyledBox? _render;
  PageScope? _page;
  bool _hadFocus = false, _isOpen = false;

  void _focusChanged() {
    // The list has the focus for the select while it is open.
    if (_isOpen) return;
    final bool has = _focus.hasFocus;
    _render
      ?..setState(a.BoxState.focusWithin, on: has)
      ..setState(a.BoxState.focused, on: has && keyboardInUse)
      ..holdsFocus = has;
    if (has == _hadFocus) return;
    _hadFocus = has;
    select.onFocus?.call(has);
  }

  void _choose(String value) {
    if (value != select.value) select.onChanged?.call(value);
  }

  Future<void> _open() async {
    final RenderStyledBox? render = _render;
    if (_isOpen || select.disabled || render == null) return;
    _focus.requestFocus();
    setState(() => _isOpen = true);
    final String? value = await showChoices(
      context,
      select,
      render,
      dark: _page?.isDark,
    );
    if (!mounted) return;
    _focus.requestFocus();
    FocusManager.instance.applyFocusChangesIfNeeded();
    setState(() => _isOpen = false);
    _focusChanged();
    if (value != null) _choose(value);
  }

  static final Set<LogicalKeyboardKey> _openers = <LogicalKeyboardKey>{
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowUp,
  };

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (_openers.contains(event.logicalKey) && !_typing.takes(event)) {
      _open();
      return KeyEventResult.handled;
    }
    final int? found = _typing.find(
      event,
      select.items,
      select.items.indexWhere((a.SelectItem i) => i.value == select.value),
    );
    if (found == null) return KeyEventResult.ignored;
    if (found >= 0) _choose(select.items[found].value);
    return KeyEventResult.handled;
  }

  void _wire(RenderStyledBox render) {
    _render = render;
    _focus.box = render;
    render
      ..focusNode = _focus
      ..onTouched = select.disabled ? null : _focus.touch
      ..onPress = select.disabled ? null : _open;
  }

  /// How a browser shows a select before any style.
  static const a.BoxStyle _plain = a.BoxStyle(cursor: a.BoxCursor.pointer);

  late List<a.BoxStyle> _styles = _stylesOf(select);

  static List<a.BoxStyle> _stylesOf(a.StyledSelect select) => <a.BoxStyle>[
    _plain,
    ...select.styles,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = PageScope.of(context);
  }

  @override
  void didUpdateWidget(ChoiceHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.select != select) _styles = _stylesOf(select);
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  String get _shown {
    final String? value = select.value;
    if (value == null) return select.placeholder;
    for (final a.SelectItem item in select.items) {
      if (item.value == value) return wordsOf(item);
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final a.StyledSelect select = this.select;
    final a.BoxSemantics words = select.semantics;
    final int tabIndex = select.tabIndex ?? 0;
    _focus
      ..tabIndex = tabIndex
      ..canRequestFocus = !select.disabled
      ..skipTraversal = select.disabled || tabIndex < 0;
    final bool isInside = InsideStyled.of(context);
    final String shown = _shown;
    final Widget part = Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      includeSemantics: false,
      child: BoxRender(
        vsync: this,
        wire: _wire,
        setup: BoxSetup(
          tag: a.BoxTag.span,
          name: 'select',
          isField: true,
          id: select.id,
          styles: _styles,
          groups: select.groups,
          states: <a.BoxState>{
            if (select.disabled || words.disabled) a.BoxState.disabled,
            if (words.expanded ?? false) a.BoxState.open,
            if (words.invalid) a.BoxState.invalid,
          },
          speech: BoxSpeech(
            words: words,
            isButton: true,
            isDisabled: select.disabled,
            expanded: _isOpen,
            value: shown,
            canFocus: !select.disabled,
            onFocus: _focus.requestFocus,
            onTap: select.disabled ? null : _open,
          ),
          surroundings: isInside ? null : surroundingsOf(context),
          focusLook: _page?.focusLook,
        ),
        children: <Widget>[
          _ChoiceLine(shown, <String>[
            if (select.value == null) select.placeholder,
            for (final a.SelectItem item in select.items) wordsOf(item),
          ]),
        ],
      ),
    );
    return isInside ? part : InsideStyled(child: part);
  }
}

class _ChoiceLine extends LeafRenderObjectWidget {
  const _ChoiceLine(this.shown, this.all);
  final String shown;
  final List<String> all;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderChoiceLine(shown, all);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderChoiceLine renderObject,
  ) => renderObject.show(shown, all);
}

/// The chosen text, with the room of the longest one.
class _RenderChoiceLine extends RenderBox implements LookFollower {
  _RenderChoiceLine(this._shown, this._all);
  String _shown;
  List<String> _all;

  void show(String shown, List<String> all) {
    _all = all;
    _shown = shown;
    markNeedsLayout();
    markNeedsPaint();
  }

  @override
  void followLook() {
    markNeedsLayout();
    markNeedsPaint();
  }

  TextLook get _look =>
      RenderStyledBox.enclosingOf(this)?.look.text ?? const TextLook();

  TextPainter _painterOf(String text) {
    final TextLook look = _look;
    return TextPainter(
      text: TextSpan(
        text: transformed(text, look.transform),
        style: fieldStyle(look, look.lineHeight),
      ),
      textDirection: TextDirection.ltr,
      textAlign: switch (look.align) {
        a.TextAlign.center => TextAlign.center,
        a.TextAlign.end || a.TextAlign.right => TextAlign.right,
        _ => TextAlign.left,
      },
      maxLines: look.wraps ? null : 1,
    );
  }

  double _measure() {
    double widest = 0;
    for (final String text in _all) {
      final TextPainter painter = _painterOf(text)..layout();
      widest = math.max(widest, painter.maxIntrinsicWidth);
      painter.dispose();
    }
    return widest;
  }

  @override
  double computeMinIntrinsicWidth(double height) => _measure();
  @override
  double computeMaxIntrinsicWidth(double height) => _measure();
  @override
  double computeMinIntrinsicHeight(double width) => _sizeAt(width).height;
  @override
  double computeMaxIntrinsicHeight(double width) => _sizeAt(width).height;

  /// Also an empty text takes up a line.
  Size _sizeAt(double width) {
    final TextPainter painter = _painterOf(_shown)..layout(maxWidth: width);
    final int lines = math.max(1, painter.computeLineMetrics().length);
    painter.dispose();
    return Size(width, lines * _look.lineHeight);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    _sizeAt(
      constraints.hasBoundedWidth
          ? constraints.maxWidth
          : getMaxIntrinsicWidth(double.infinity),
    ),
  );

  @override
  void performLayout() => size = computeDryLayout(constraints);

  /// The first baseline, from the upper edge.
  double get _baseline {
    final TextLook look = _look;
    final FaceMeasures face = look.face.measures;
    return ((look.lineHeight - face.height) / 2).floorToDouble() + face.ascent;
  }

  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) => _baseline;

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final TextLook look = _look;
    if (!look.visible || _shown.isEmpty || size.isEmpty) return;
    final TextPainter painter = _painterOf(_shown)
      ..layout(minWidth: size.width, maxWidth: size.width);
    final double own = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    context.canvas
      ..save()
      ..clipRect(offset & size);
    painter.paint(
      context.canvas,
      offset + Offset(-look.face.tracking / 2, _baseline - own),
    );
    context.canvas.restore();
    painter.dispose();
  }
}
