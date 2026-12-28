import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_field_line.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:arcane_ui_flutter/src/styled_scroll.dart';
import 'package:arcane_ui_flutter/src/styled_speech.dart';
import 'package:arcane_ui_flutter/src/styled_stack.dart' show selectionInk;
import 'package:arcane_ui_flutter/src/styled_text.dart' show transformed;
import 'package:arcane_ui_flutter/src/text_chrome.dart';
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

/// Takes no more letters once the text has [most] of them, counted as a browser
/// does. A longer text of the app stays until the reader makes it shorter.
class _Shortened extends TextInputFormatter {
  const _Shortened(this.most);
  final int most;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String before = oldValue.text, after = newValue.text;
    if (after.length <= most) return newValue;
    final int shorter = math.min(before.length, after.length);
    int start = 0, end = 0;
    while (start < shorter && before[start] == after[start]) {
      start++;
    }
    while (end < shorter - start &&
        before[before.length - 1 - end] == after[after.length - 1 - end]) {
      end++;
    }
    final int kept = start + end;
    final StringBuffer added = StringBuffer();
    for (final String letter
        in after.substring(start, after.length - end).characters) {
      if (kept + added.length + letter.length > most) break;
      added.write(letter);
    }
    return TextEditingValue(
      text:
          '${after.substring(0, start)}$added'
          '${after.substring(after.length - end)}',
      selection: TextSelection.collapsed(offset: start + added.length),
    );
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
  late final BoxScrolls _scrolls = BoxScrolls(() => context, this);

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
        field.lines != null ||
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

  void _markText() {
    if (field.lines != null) return;
    _text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _text.text.length,
    );
  }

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
    if (field.lines == null) return;
    render
      ..makeScroll = _scrolls.make
      ..onPointer = (PointerEvent event) => _scrolls.handle(event, render);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = PageScope.of(context);
  }

  @override
  void didUpdateWidget(FieldHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.field != field) _styles = _stylesOf(field);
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
    _scrolls.dispose();
    _text.dispose();
    super.dispose();
  }

  static TextInputType _keyboardFor(a.StyledField field) =>
      switch (field.keypad) {
        _ when field.lines != null => TextInputType.multiline,
        a.FieldKeypad.letters => _keyboard(field.type),
        a.FieldKeypad.whole => const TextInputType.numberWithOptions(),
        a.FieldKeypad.decimal => const TextInputType.numberWithOptions(
          decimal: true,
        ),
        a.FieldKeypad.address => TextInputType.url,
      };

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
    final bool isArea = field.lines != null;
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
      style: fieldStyle(look, isArea ? look.lineHeight : fieldLine(look)),
      maxLines: isArea ? null : 1,
      inputFormatters: <TextInputFormatter>[
        if (field.maxLength case final int most) _Shortened(most),
      ],
      cursorColor: look.color,
      backgroundCursorColor: const Color(0xff808080),
      cursorWidth: fieldCaret,
      selectionColor: marked,
      textAlign: switch (look.align) {
        a.TextAlign.center => TextAlign.center,
        a.TextAlign.end || a.TextAlign.right => TextAlign.right,
        _ => TextAlign.left,
      },
      textScaler: TextScaler.noScaling,
      keyboardType: _keyboardFor(field),
      textInputAction: isArea
          ? TextInputAction.newline
          : field.type == a.TextInputType.search
          ? TextInputAction.search
          : TextInputAction.done,
      scrollPadding: isArea ? EdgeInsets.zero : const EdgeInsets.all(20),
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

  /// How a browser shows a text on several lines before any style.
  static const a.BoxStyle _areaStyle = a.BoxStyle(
    overflowX: a.BoxOverflow.auto,
    overflowY: a.BoxOverflow.auto,
    whiteSpace: a.WhiteSpace.preWrap,
  );

  late List<a.BoxStyle> _styles = _stylesOf(field);

  static List<a.BoxStyle> _stylesOf(a.StyledField field) => field.lines == null
      ? field.styles
      : <a.BoxStyle>[_areaStyle, ...field.styles];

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
        name: field.lines == null ? 'input' : 'textarea',
        isField: true,
        lines: field.lines,
        id: field.id,
        styles: _styles,
        groups: field.groups,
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
            child: FieldLine(
              controller: _text,
              isArea: field.lines != null,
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
