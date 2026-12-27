import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:arcane_ui_flutter/src/styled_speech.dart';
import 'package:arcane_ui_flutter/src/styled_stack.dart' show selectionInk;
import 'package:arcane_ui_flutter/src/styled_text.dart' show transformed;
import 'package:arcane_ui_flutter/src/text_chrome.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Shows what the reader types in capitals where the style asks for them.
class _FieldText extends TextEditingController {
  _FieldText({super.text});
  a.TextTransform transform = a.TextTransform.none;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) {
    final String shown = transformed(text, transform);
    if (shown == text || shown.length != text.length) {
      return super.buildTextSpan(
        context: context,
        withComposing: withComposing,
        style: style,
      );
    }
    return TextSpan(style: style, text: shown);
  }
}

class FieldHost extends StatefulWidget {
  const FieldHost(this.field, {super.key});
  final a.StyledField field;

  @override
  State<FieldHost> createState() => _FieldHostState();
}

class _FieldHostState extends State<FieldHost>
    with TickerProviderStateMixin
    implements TextSelectionGestureDetectorBuilderDelegate {
  a.StyledField get field => widget.field;

  late final _FieldText _text = _FieldText(text: field.value);
  late final a.TypedText _typed = a.TypedText(field.value);
  late final BoxFocusNode _focus = BoxFocusNode()
    ..onKeyEvent = _onKey
    ..markText = _markText
    ..addListener(_focusChanged);
  late final _FieldGestures _gestures = _FieldGestures(this);
  RenderStyledBox? _render;
  PageScope? _page;
  bool _hadFocus = false, _isPointed = false, _showsHandles = false;

  @override
  final GlobalKey<EditableTextState> editableTextKey =
      GlobalKey<EditableTextState>();
  @override
  bool get forcePressEnabled => false;
  @override
  bool get selectionEnabled => true;

  void _focusChanged() {
    final bool has = _focus.hasFocus;
    _render
      ?..setState(a.BoxState.focusWithin, on: has)
      ..setState(a.BoxState.focused, on: has)
      ..holdsFocus = has;
    if (has == _hadFocus) return;
    setState(() {
      _hadFocus = has;
      if (!has) _showsHandles = false;
    });
    if (!has) _typed.settle();
    field.onFocus?.call(has);
  }

  void _onChanged(String text) {
    final a.ValueChanged<String>? hear = field.onChanged;
    if (hear == null) return;
    _typed.typed(text);
    hear(text);
  }

  void _onSubmitted(String text) {
    _typed.settle();
    field.onSubmitted?.call(text);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (field.onKey?.call(pressOf(event)) ?? false) {
      return KeyEventResult.handled;
    }
    final bool isEnter =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!isEnter ||
        field.onSubmitted == null ||
        _text.value.isComposingRangeValid) {
      return KeyEventResult.ignored;
    }
    _onSubmitted(_text.text);
    return KeyEventResult.handled;
  }

  void _onSelected(TextSelection selection, SelectionChangedCause? cause) {
    final bool shows =
        _gestures.shouldShowSelectionToolbar &&
        cause != SelectionChangedCause.keyboard &&
        !(field.readOnly && selection.isCollapsed) &&
        (cause == SelectionChangedCause.longPress || _text.text.isNotEmpty);
    if (shows != _showsHandles) setState(() => _showsHandles = shows);
    if (cause == SelectionChangedCause.longPress) {
      editableTextKey.currentState?.bringIntoView(selection.extent);
    }
  }

  void _markText() => _text.selection = TextSelection(
    baseOffset: 0,
    extentOffset: _text.text.length,
  );

  void _pointed(bool on) {
    if (mounted) setState(() => _isPointed = on);
  }

  void _clear() {
    _text.clear();
    _onChanged('');
    _focus.requestFocus();
  }

  void _wire(RenderStyledBox render) {
    _render = render;
    _focus.box = render;
    render
      ..focusNode = _focus
      ..onHovered = field.clearable ? _pointed : null
      ..onTouched = field.disabled ? null : _focus.touch
      ..onPress = field.disabled ? null : field.onTap;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = PageScope.of(context);
  }

  @override
  void didUpdateWidget(FieldHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String? value = field.value;
    if (value == null || !_typed.takes(value) || value == _text.text) return;
    final TextSelection before = _text.selection;
    final int end = value.length;
    _text.value = TextEditingValue(
      text: value,
      selection: before.isValid
          ? TextSelection(
              baseOffset: math.min(before.baseOffset, end),
              extentOffset: math.min(before.extentOffset, end),
            )
          : TextSelection.collapsed(offset: end),
    );
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  static TextInputType _keyboard(a.TextInputType type) => switch (type) {
    a.TextInputType.email => TextInputType.emailAddress,
    a.TextInputType.password => TextInputType.visiblePassword,
    a.TextInputType.tel => TextInputType.phone,
    a.TextInputType.url => TextInputType.url,
    a.TextInputType.number => const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    a.TextInputType.text || a.TextInputType.search => TextInputType.text,
  };

  static const Map<String, String> _hints = <String, String>{
    'email': AutofillHints.email,
    'username': AutofillHints.username,
    'current-password': AutofillHints.password,
    'new-password': AutofillHints.newPassword,
    'one-time-code': AutofillHints.oneTimeCode,
    'name': AutofillHints.name,
    'given-name': AutofillHints.givenName,
    'family-name': AutofillHints.familyName,
    'organization': AutofillHints.organizationName,
    'tel': AutofillHints.telephoneNumber,
    'url': AutofillHints.url,
    'street-address': AutofillHints.fullStreetAddress,
    'postal-code': AutofillHints.postalCode,
    'country-name': AutofillHints.countryName,
  };

  /// Asks the app before the text of a paste by key goes into the field.
  Widget _asking(a.PasteHandler onPaste, Widget editor) => Actions(
    actions: <Type, Action<Intent>>{
      PasteTextIntent: CallbackAction<PasteTextIntent>(
        onInvoke: (PasteTextIntent intent) async {
          final ClipboardData? data = await Clipboard.getData(
            Clipboard.kTextPlain,
          );
          final String text = data?.text ?? '';
          if (mounted && text.isNotEmpty && !onPaste(text)) {
            await editableTextKey.currentState?.pasteText(intent.cause);
          }
          return null;
        },
      ),
    },
    child: editor,
  );

  Widget _editor(BuildContext context, TextLook look) {
    final a.StyledField field = this.field;
    final Color marked = inkOf(
      _page?.selection?.background ?? selectionInk,
      look.color,
    );
    _text.transform = look.transform;
    return EditableText(
      key: editableTextKey,
      controller: _text,
      focusNode: _focus,
      readOnly: field.readOnly || field.disabled,
      autofocus: field.autofocus && !field.disabled,
      obscureText: field.type == a.TextInputType.password,
      autocorrect: field.spellcheck && field.type == a.TextInputType.text,
      enableSuggestions:
          field.spellcheck && field.type != a.TextInputType.password,
      style: _styleOf(look),
      cursorColor: look.color,
      backgroundCursorColor: const Color(0xff808080),
      cursorWidth: 1,
      selectionColor: marked,
      textAlign: switch (look.align) {
        a.TextAlign.center => TextAlign.center,
        a.TextAlign.end || a.TextAlign.right => TextAlign.right,
        _ => TextAlign.left,
      },
      textScaler: TextScaler.noScaling,
      keyboardType: field.keypad == a.FieldKeypad.letters
          ? _keyboard(field.type)
          : TextInputType.numberWithOptions(
              decimal: field.keypad == a.FieldKeypad.decimal,
            ),
      textInputAction: field.type == a.TextInputType.search
          ? TextInputAction.search
          : TextInputAction.done,
      autofillHints: switch (_hints[field.autocomplete]) {
        final String hint => <String>[hint],
        null => null,
      },
      onChanged: _onChanged,
      onSubmitted: _onSubmitted,
      onEditingComplete: () {},
      onSelectionChanged: _onSelected,
      onTapOutside: _page == null ? null : (PointerDownEvent _) {},
      rendererIgnoresPointer: true,
      showSelectionHandles: _showsHandles,
      selectionControls: handlesOf(context),
      contextMenuBuilder: editToolbar,
      mouseCursor: MouseCursor.defer,
      scrollPhysics: const ClampingScrollPhysics(),
    );
  }

  static TextStyle _styleOf(TextLook look) => look.face.painting(
    look.color,
    height: fieldLine(look) / look.face.size,
    shadows: look.shadows(look.color),
  );

  @override
  Widget build(BuildContext context) {
    final a.StyledField field = this.field;
    final a.BoxSemantics words = field.semantics;
    _focus
      ..tabIndex = field.tabIndex ?? 0
      ..canRequestFocus = !field.disabled
      ..skipTraversal = field.disabled || (field.tabIndex ?? 0) < 0;
    final bool isInside = InsideStyled.of(context);
    final Widget part = BoxRender(
      vsync: this,
      wire: _wire,
      setup: BoxSetup(
        tag: a.BoxTag.span,
        name: 'input',
        isField: true,
        id: field.id,
        styles: field.styles,
        states: <a.BoxState>{
          if (field.disabled || words.disabled) a.BoxState.disabled,
          if (words.expanded ?? false) a.BoxState.open,
          if (words.invalid) a.BoxState.invalid,
        },
        speech: BoxSpeech(
          words: words,
          isField: true,
          isRequired: field.required,
          isDisabled: field.disabled,
          hint: field.placeholder,
          canFocus: !field.disabled,
          onFocus: _focus.requestFocus,
        ),
        surroundings: isInside ? null : surroundingsOf(context),
        focusLook: _page?.focusLook,
      ),
      children: <Widget>[
        IgnorePointer(
          ignoring: field.disabled,
          child: _gestures.buildGestureDetector(
            behavior: HitTestBehavior.translucent,
            child: _FieldLine(
              controller: _text,
              placeholder: field.placeholder ?? '',
              placeholderStyle: field.placeholderStyle,
              clearable: field.clearable && !field.disabled && !field.readOnly,
              showsClear: _hadFocus || _isPointed,
              onClear: _clear,
              builder: (BuildContext context, TextLook look) =>
                  switch (field.onPaste) {
                    final a.PasteHandler onPaste when !field.readOnly =>
                      _asking(onPaste, _editor(context, look)),
                    _ => _editor(context, look),
                  },
            ),
          ),
        ),
      ],
    );
    return isInside ? part : InsideStyled(child: part);
  }
}

class _FieldGestures extends TextSelectionGestureDetectorBuilder {
  _FieldGestures(this._state) : super(delegate: _state);
  final _FieldHostState _state;

  @override
  bool get onUserTapAlwaysCalled => true;

  @override
  void onUserTap() => _state.field.onTap?.call();
}

/// The line of a field, which browsers never make lower than the font asks.
double fieldLine(TextLook look) => math.max(
  look.lineHeight,
  look.face.measures.height + look.face.measures.gap,
);

/// Builds the editor once the look of the box around it is known.
class _FieldLine extends AbstractLayoutBuilder<TextLook> {
  const _FieldLine({
    required this.controller,
    required this.placeholder,
    required this.placeholderStyle,
    required this.clearable,
    required this.showsClear,
    required this.onClear,
    required this.builder,
  });
  final TextEditingController controller;
  final String placeholder;
  final a.BoxStyle? placeholderStyle;
  final bool clearable, showsClear;
  final VoidCallback onClear;
  @override
  final Widget Function(BuildContext context, TextLook look) builder;

  @override
  _RenderFieldLine createRenderObject(BuildContext context) =>
      _RenderFieldLine(controller, placeholder, placeholderStyle)
        ..clearable = clearable
        ..showsClear = showsClear
        ..onClear = onClear;

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFieldLine renderObject,
  ) => renderObject
    ..controller = controller
    ..placeholder = placeholder
    ..placeholderStyle = placeholderStyle
    ..clearable = clearable
    ..showsClear = showsClear
    ..onClear = onClear;
}

class _RenderFieldLine extends RenderBox
    with
        RenderObjectWithChildMixin<RenderBox>,
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<TextLook, RenderBox>
    implements LookFollower {
  _RenderFieldLine(this._controller, this._placeholder, this._placeholderStyle);

  TextEditingController _controller;
  set controller(TextEditingController value) {
    if (_controller == value) return;
    if (attached) _controller.removeListener(_textChanged);
    _controller = value;
    if (attached) _controller.addListener(_textChanged);
  }

  void _textChanged() {
    if (hasSize && _clearRoom != size.width - _editorWidth) markNeedsLayout();
    markNeedsPaint();
  }

  bool _clearable = false;
  set clearable(bool value) {
    if (_clearable == value) return;
    _clearable = value;
    markNeedsLayout();
  }

  bool _showsClear = false;
  set showsClear(bool value) {
    if (_showsClear == value) return;
    _showsClear = value;
    markNeedsPaint();
  }

  VoidCallback? onClear;
  late final _ClearMark _mark = _ClearMark(this);
  bool get _marks => _showsClear && _clearRoom > 0;

  /// The text ends before the button, also while it is out of sight.
  double get _clearRoom => _clearable && _controller.text.isNotEmpty ? 10 : 0;
  double _editorWidth = 0;

  String _placeholder;
  set placeholder(String value) {
    if (_placeholder == value) return;
    _placeholder = value;
    markNeedsPaint();
  }

  a.BoxStyle? _placeholderStyle;
  set placeholderStyle(a.BoxStyle? value) {
    if (_placeholderStyle == value) return;
    _placeholderStyle = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller.addListener(_textChanged);
  }

  @override
  void detach() {
    _controller.removeListener(_textChanged);
    _mark.dispose();
    super.detach();
  }

  RenderStyledBox? get _box => RenderStyledBox.enclosingOf(this);
  TextLook get _look => _box?.look.text ?? const TextLook();

  @override
  TextLook get layoutInfo => _look;

  @override
  void followLook() => scheduleLayoutCallback();

  /// The room for twenty letters that browsers give a field.
  double get _width {
    final TypeFace face = _look.face;
    final double x = face.widthOfX;
    final double letter = math.max(x, x.roundToDouble());
    return (letter * 19 + face.measures.ascent).ceilToDouble();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _width;
  @override
  double computeMaxIntrinsicWidth(double height) => _width;
  @override
  double computeMinIntrinsicHeight(double width) => fieldLine(_look);
  @override
  double computeMaxIntrinsicHeight(double width) => fieldLine(_look);
  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size(constraints.maxWidth, fieldLine(_look)));

  double get _baseline {
    final FaceMeasures face = _look.face.measures;
    return ((fieldLine(_look) - face.height) / 2).floorToDouble() + face.ascent;
  }

  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) => _baseline;

  Offset _childAt = Offset.zero;

  @override
  void performLayout() {
    size = computeDryLayout(constraints);
    _editorWidth = math.max(0, size.width - _clearRoom);
    runLayoutCallback();
    final RenderBox? child = this.child;
    if (child == null) return;
    child.layout(
      BoxConstraints(maxHeight: size.height).tighten(width: _editorWidth),
      parentUsesSize: true,
    );
    final double own =
        child.getDistanceToBaseline(TextBaseline.alphabetic) ?? _baseline;
    _childAt = Offset(-_look.face.tracking / 2, _baseline - own);
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.translateByDouble(_childAt.dx, _childAt.dy, 0, 1);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final double reach = _box?.look.around.coarsePointer ?? false ? 28 : 12;
    if (_marks && position.dx > size.width - reach) {
      result.add(HitTestEntry<_ClearMark>(_mark));
      return true;
    }
    return result.addWithPaintOffset(
      offset: _childAt,
      position: position,
      hitTest: (BoxHitTestResult result, Offset at) =>
          child?.hitTest(result, position: at) ?? false,
    );
  }

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_controller.text.isEmpty && _placeholder.isNotEmpty) {
      _paintPlaceholder(context.canvas, offset);
    }
    if (child case final RenderBox child) {
      context.paintChild(child, offset + _childAt);
    }
    if (_marks) _mark.paint(context.canvas, offset & size, _look.color);
  }

  void _paintPlaceholder(Canvas canvas, Offset offset) {
    final RenderStyledBox? box = _box;
    if (box == null) return;
    TextLook look = _look;
    double opacity = 1;
    if (_placeholderStyle case final a.BoxStyle own) {
      final a.BoxStyle style = box.resolve(own);
      look = look.under(style, box.look.around);
      opacity = style.opacity ?? 1;
    }
    if (!look.visible) return;
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: transformed(_placeholder, look.transform),
        style: _FieldHostState._styleOf(look),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double own = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final double free = size.width - painter.width;
    final double left = switch (look.align) {
      a.TextAlign.center => math.max(0, free / 2),
      a.TextAlign.end || a.TextAlign.right => math.max(0, free),
      _ => 0,
    };
    final Rect frame = offset & size;
    canvas
      ..save()
      ..clipRect(frame);
    if (opacity < 1) {
      canvas.saveLayer(
        frame,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    painter.paint(
      canvas,
      offset + Offset(left - look.face.tracking / 2, _baseline - own),
    );
    if (opacity < 1) canvas.restore();
    canvas.restore();
    painter.dispose();
  }
}

/// The button at the end of a search field that empties it.
class _ClearMark extends MouseTrackerAnnotation implements HitTestTarget {
  _ClearMark(this._line) : super(cursor: SystemMouseCursors.basic);
  final _RenderFieldLine _line;
  TapGestureRecognizer? _tap;

  void paint(Canvas canvas, Rect line, Color ink) {
    final Offset center = line.centerRight - const Offset(5.5, 0);
    final Paint paint = Paint()
      ..color = ink.withValues(alpha: ink.a * .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const Offset down = Offset(2.4, 2.4), up = Offset(2.4, -2.4);
    canvas
      ..drawLine(center - down, center + down, paint)
      ..drawLine(center - up, center + up, paint);
  }

  @override
  void handleEvent(PointerEvent event, HitTestEntry entry) {
    if (event is! PointerDownEvent || event.buttons != kPrimaryButton) return;
    (_tap ??= TapGestureRecognizer(
      debugOwner: this,
    )..onTap = () => _line.onClear?.call()).addPointer(event);
  }

  void dispose() {
    _tap?.dispose();
    _tap = null;
  }

  @override
  bool get validForMouseTracker => _line.attached;
}
