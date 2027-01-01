import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui show BoxHeightStyle;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_caret_frame.dart';
import 'package:arcane_ui_flutter/src/styled_caret_text.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:arcane_ui_flutter/src/styled_speech.dart';
import 'package:arcane_ui_flutter/src/styled_stack.dart' show selectionInk;
import 'package:arcane_ui_flutter/src/text_chrome.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Shows a [a.CaretField]. The letters are drawn once, in the colors of the
/// app, so they always stand where the caret expects them.
class CaretFieldHost extends StatefulWidget {
  const CaretFieldHost(this.field, {super.key});
  final a.CaretField field;

  @override
  State<CaretFieldHost> createState() => _CaretFieldHostState();
}

class _CaretFieldHostState extends State<CaretFieldHost>
    with TickerProviderStateMixin
    implements TextSelectionGestureDetectorBuilderDelegate, a.CaretHost {
  a.CaretField get field => widget.field;

  late final CaretEditing _text = CaretEditing(field)..addListener(_settle);
  late final BoxFocusNode _focus = BoxFocusNode()
    ..onKeyEvent = _onKey
    ..markText = _markText
    ..addListener(_focusChanged);
  late final TextSelectionGestureDetectorBuilder _gestures =
      TextSelectionGestureDetectorBuilder(delegate: this);
  final ScrollController _along = ScrollController();
  final ScrollController _down = ScrollController();
  final GlobalKey _frame = GlobalKey();
  VoidCallback? _leave;
  PageScope? _page;
  RenderStyledBox? _render;
  bool _hadFocus = false, _showsHandles = false, _settles = false;

  /// What the app has heard of last.
  late a.CaretText _told;
  late final a.TypedText _typed = a.TypedText(field.shown);
  String _said = '';

  @override
  final GlobalKey<EditableTextState> editableTextKey =
      GlobalKey<EditableTextState>();
  @override
  bool get forcePressEnabled => false;
  @override
  bool get selectionEnabled => true;

  RenderEditable? get _letters {
    final RenderEditable? letters =
        editableTextKey.currentState?.renderEditable;
    return letters != null && letters.attached && letters.hasSize
        ? letters
        : null;
  }

  @override
  void initState() {
    super.initState();
    _told = value;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) _leave = field.control?.attach(this);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = PageScope.of(context);
    _text.isNight = _page?.isDark ?? false;
  }

  @override
  void didUpdateWidget(CaretFieldHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    final a.CaretControl? before = oldWidget.field.control;
    if (before != field.control) {
      _leave?.call();
      _leave = field.control?.attach(this);
    }
    _text.field = field;
    final String? text = field.shown;
    if (text == null || !_typed.takes(text) || text == _text.text) return;
    if (_text.value.isComposingRangeValid) return;
    final a.CaretText now = value;
    final a.CaretEdit edit = a.CaretEdit.between(now.text, text);
    _text.caret = _told = a.CaretText(
      text,
      anchor: edit.moved(now.anchor),
      caret: edit.moved(now.caret),
    );
  }

  @override
  void dispose() {
    _leave?.call();
    _focus.dispose();
    _text.dispose();
    _along.dispose();
    _down.dispose();
    super.dispose();
  }

  // Caret

  @override
  a.CaretText get value => _text.caret;

  /// The caret has a place once the text is laid out again.
  void _settle() {
    if (_settles) return;
    _settles = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((Duration _) {
        _settles = false;
        if (mounted) _tell();
      }, debugLabel: 'CaretField')
      ..ensureVisualUpdate();
  }

  void _tell() {
    final a.CaretText now = value;
    _say(now);
    if (now == _told) return;
    _told = now;
    field.onCaret?.call(now, areaAt(now.caret));
  }

  /// Speaks of a mistake at the caret.
  void _say(a.CaretText now) {
    final String said = _focus.hasFocus
        ? field.reasonAt(now.text, now.caret)
        : '';
    if (said == _said) return;
    setState(() => _said = said);
    if (said.isEmpty || !SemanticsBinding.instance.semanticsEnabled) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        said,
        Directionality.of(context),
      ),
    );
  }

  void _onTyped(String _) => _report(value);

  void _report(a.CaretText now) {
    final a.ValueChanged<a.CaretText>? hear = field.onChanged;
    if (hear == null) return;
    _typed.typed(now.text);
    hear(now);
  }

  void _onSubmitted(String text) {
    _typed.settle();
    field.onSubmitted?.call(text);
  }

  @override
  void edit(a.CaretText next) {
    if (field.readOnly || field.disabled) return;
    final bool changes = next.text != _text.text;
    _text.caret = next;
    _focus.requestFocus();
    if (changes) _report(next);
    _follow(next.caret);
  }

  @override
  void select(int anchor, int caret, {required bool focuses}) {
    final a.CaretText next = a.CaretText(
      _text.text,
      anchor: anchor,
      caret: caret,
    ).clamped();
    _text.caret = next;
    if (focuses) _focus.requestFocus();
    _follow(next.caret);
  }

  @override
  void focus() {
    _focus.requestFocus();
    _follow(value.caret);
  }

  /// Brings the caret into sight once the text is laid out again.
  void _follow(int offset) {
    SchedulerBinding.instance
      ..addPostFrameCallback((Duration _) {
        if (mounted) reveal(offset, centers: false);
      }, debugLabel: 'CaretField')
      ..ensureVisualUpdate();
  }

  void _markText() {
    if (field.multiline) return;
    _text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _text.text.length,
    );
  }

  /// The place of a letter in the frame around the text.
  Rect? _placeOf(int offset) {
    final RenderEditable? letters = _letters;
    final RenderObject? frame = _frame.currentContext?.findRenderObject();
    if (letters == null || frame is! RenderBox) return null;
    final Rect caret = letters.getLocalRectForCaret(
      TextPosition(offset: math.min(offset, letters.plainText.length)),
    );
    final double line = letters.preferredLineHeight;
    return MatrixUtils.transformRect(
      letters.getTransformTo(frame),
      Rect.fromLTWH(caret.left, caret.center.dy - line / 2, 1, line),
    );
  }

  @override
  a.BoxArea? areaAt(int offset) {
    final Rect? place = _placeOf(offset);
    if (place == null) return null;
    final RenderBox frame =
        _frame.currentContext!.findRenderObject()! as RenderBox;
    // Half of a line that is cut off still shows the caret.
    final Rect seen = Offset.zero & frame.size;
    if (place.center.dy < seen.top ||
        place.center.dy > seen.bottom ||
        place.right < seen.left ||
        place.left > seen.right + 1) {
      return null;
    }
    final Rect area = MatrixUtils.transformRect(
      frame.getTransformTo(_page?.page.root),
      place,
    );
    return a.BoxArea(area.left, area.top, area.width, area.height);
  }

  @override
  void reveal(int offset, {required bool centers}) {
    final RenderEditable? letters = _letters;
    if (letters == null) return;
    if (centers && _down.hasClients) {
      final Rect? place = _placeOf(offset);
      if (place != null && !(areaAt(offset) != null && _isCalm(place))) {
        final ScrollPosition position = _down.position;
        position.jumpTo(
          (position.pixels + place.center.dy - position.viewportDimension / 2)
              .clamp(position.minScrollExtent, position.maxScrollExtent),
        );
      }
    }
    editableTextKey.currentState!.bringIntoView(
      TextPosition(offset: math.min(offset, letters.plainText.length)),
    );
  }

  /// Whether there are lines in sight on both sides of a place.
  bool _isCalm(Rect place) =>
      place.top > place.height &&
      place.bottom < _down.position.viewportDimension - place.height;

  // Focus and keys

  void _focusChanged() {
    final bool has = _focus.hasFocus;
    _render
      ?..setState(a.BoxState.focusWithin, on: has)
      ..holdsFocus = has;
    if (has == _hadFocus) return;
    setState(() {
      _hadFocus = has;
      if (!has) _showsHandles = false;
    });
    if (!has) _typed.settle();
    field.onFocus?.call(has);
    _settle();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (_text.value.isComposingRangeValid) return KeyEventResult.ignored;
    final a.KeyPress press = pressOf(event);
    if (field.onKey?.call(press) ?? false) return KeyEventResult.handled;
    if (press.key != a.BoxKey.enter || field.multiline) {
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

  // Pointer

  int? _pointed;

  void _onHover(PointerEvent event) => _point(_letterAt(event.position));

  void _point(int? offset) {
    if (offset == _pointed) return;
    _pointed = offset;
    field.onPoint?.call(offset, offset == null ? null : areaAt(offset));
  }

  int? _letterAt(Offset point) {
    final RenderEditable? letters = _letters;
    if (letters == null) return null;
    final Offset at = letters.globalToLocal(point);
    final int near = letters.getPositionForPoint(point).offset;
    for (final int letter in <int>[near, near - 1]) {
      if (letter < 0 || letter >= _text.text.length) continue;
      final List<TextBox> boxes = letters.getBoxesForSelection(
        TextSelection(baseOffset: letter, extentOffset: letter + 1),
      );
      if (_text.text.codeUnitAt(letter) != 0x0a &&
          boxes.any((TextBox box) => box.toRect().contains(at))) {
        return letter;
      }
    }
    return null;
  }

  void _wire(RenderStyledBox render) {
    _render = render;
    _focus.box = render;
    render
      ..focusNode = _focus
      ..onTouched = field.disabled ? null : _focus.touch;
  }

  // Look

  static const a.BoxStyle _plain = a.BoxStyle(display: a.BoxDisplay.block);
  List<a.BoxStyle> _given = const <a.BoxStyle>[];
  List<a.BoxStyle>? _merged;
  a.BoxStyle? _ring;

  /// The styles of the field over those that it has without any.
  List<a.BoxStyle> _stylesOf(a.BoxStyle? ring) {
    if (_merged case final List<a.BoxStyle> merged
        when ring == _ring && listEquals(_given, field.styles)) {
      return merged;
    }
    _ring = ring;
    _given = field.styles;
    return _merged = <a.BoxStyle>[
      _plain,
      if (ring != null)
        a.BoxStyle(on: <a.BoxOn>[a.BoxOn(a.BoxWhen.focusWithin, ring)]),
      ...field.styles,
    ];
  }

  TextDirection get _direction => switch (field.side) {
    a.BoxReading.leftToRight => TextDirection.ltr,
    a.BoxReading.rightToLeft => TextDirection.rtl,
    _ => Directionality.of(context),
  };

  TextAlign _alignOf(TextLook look) => switch (look.align) {
    a.TextAlign.center => TextAlign.center,
    a.TextAlign.end => TextAlign.end,
    a.TextAlign.left => TextAlign.left,
    a.TextAlign.right => TextAlign.right,
    _ when field.multiline => TextAlign.start,
    // One line keeps its order, and still starts where the page does.
    _ =>
      Directionality.of(context) == TextDirection.rtl
          ? TextAlign.right
          : TextAlign.left,
  };

  Widget _editor(BuildContext context, TextLook look) {
    _text.look = look;
    final a.CaretField field = this.field;
    final bool several = field.multiline;
    return EditableText(
      key: editableTextKey,
      controller: _text,
      focusNode: _focus,
      scrollController: several ? _down : _along,
      scrollBehavior: ScrollConfiguration.of(context)
          .copyWith(scrollbars: false, overscroll: false),
      readOnly: field.readOnly || field.disabled,
      showCursor: field.readOnly && !field.disabled ? true : null,
      autofocus: field.autofocus && !field.disabled,
      autocorrect: false,
      enableSuggestions: false,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      selectAllOnFocus: false,
      minLines: several
          ? field.minLines ?? (field.maxLines == null ? null : 1)
          : 1,
      maxLines: several ? field.maxLines : 1,
      forceLine: !several || field.wraps,
      style: caretLetters(look),
      textDirection: _direction,
      textAlign: _alignOf(look),
      textScaler: TextScaler.noScaling,
      cursorColor: look.color,
      backgroundCursorColor: const Color(0xff808080),
      cursorWidth: 1,
      selectionColor: inkOf(
        _page?.selection?.background ?? selectionInk,
        look.color,
      ),
      keyboardType: several ? TextInputType.multiline : TextInputType.text,
      textInputAction: several ? TextInputAction.newline : TextInputAction.done,
      inputFormatters: <TextInputFormatter>[
        if (several) FilteringTextInputFormatter.deny('\r'),
      ],
      onChanged: _onTyped,
      onSubmitted: several ? null : _onSubmitted,
      onEditingComplete: () {},
      onSelectionChanged: _onSelected,
      onTapOutside: _page == null ? null : (PointerDownEvent _) {},
      rendererIgnoresPointer: true,
      selectionHeightStyle: ui.BoxHeightStyle.strut,
      showSelectionHandles: _showsHandles,
      selectionControls: handlesOf(context),
      contextMenuBuilder: editToolbar,
      mouseCursor: SystemMouseCursors.text,
      scrollPhysics: const ClampingScrollPhysics(),
    );
  }

  Widget _inside(BuildContext context, TextLook look) {
    final a.CaretField field = this.field;
    Widget editor = _editor(context, look);
    if (field.placeholder case final String words) {
      editor = _withPlaceholder(words, look, editor);
    }
    if (field.multiline) {
      if (!field.wraps) {
        editor = CustomPaint(
          foregroundPainter: _text.painter(
            _down,
            direction: _direction,
            align: _alignOf(look),
          ),
          child: editor,
        );
        editor = _sliding(context, editor);
      }
      editor = _barred(look, editor);
    }
    editor = KeyedSubtree(key: _frame, child: editor);
    final a.CaretGutter? gutter = field.gutter;
    if (gutter == null) return editor;
    final double side = CaretNumbers.widthOf(_text.paint.lines, look);
    return Stack(
      children: <Widget>[
        Padding(
          padding: EdgeInsetsDirectional.only(start: side).resolve(_direction),
          child: editor,
        ),
        Positioned.directional(
          textDirection: _direction,
          start: 0,
          top: 0,
          bottom: 0,
          width: side,
          child: CustomPaint(painter: CaretNumbers(gutter, _text, look, _down)),
        ),
      ],
    );
  }

  /// Lines that do not break move sideways in a view of their own.
  Widget _sliding(BuildContext context, Widget editor) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints room) => ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(scrollbars: false, overscroll: false),
      child: SingleChildScrollView(
        controller: _along,
        scrollDirection: Axis.horizontal,
        reverse: _direction != Directionality.of(context),
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: room.maxWidth),
          child: editor,
        ),
      ),
    ),
  );

  Widget _barred(TextLook look, Widget editor) {
    Widget bar(Axis axis, ScrollController controller, Widget child) =>
        RawScrollbar(
          controller: controller,
          notificationPredicate: (ScrollNotification it) =>
              it.metrics.axis == axis,
          thumbColor: look.color.withValues(alpha: look.color.a * .28),
          thickness: 6,
          radius: const Radius.circular(3),
          child: child,
        );
    return bar(
      Axis.vertical,
      _down,
      field.wraps ? editor : bar(Axis.horizontal, _along, editor),
    );
  }

  Widget _withPlaceholder(String words, TextLook look, Widget editor) {
    final RenderStyledBox? box = _render;
    TextLook own = look;
    double opacity = 1;
    if (field.placeholderStyle case final a.BoxStyle style when box != null) {
      final a.BoxStyle resolved = box.resolve(style);
      own = look.under(resolved, box.look.around);
      opacity = resolved.opacity ?? 1;
    }
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _text,
                builder: (BuildContext context, TextEditingValue now, _) =>
                    now.text.isEmpty
                    ? Opacity(
                        opacity: opacity,
                        child: RichText(
                          text: TextSpan(text: words, style: caretLetters(own)),
                          textDirection: _direction,
                          textAlign: _alignOf(look),
                          maxLines: field.multiline ? null : 1,
                          overflow: TextOverflow.clip,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        editor,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final a.CaretField field = this.field;
    final a.BoxSemantics words = field.semantics;
    _focus
      ..tabIndex = field.tabIndex ?? 0
      ..canRequestFocus = !field.disabled
      ..skipTraversal = field.disabled || (field.tabIndex ?? 0) < 0;
    final bool isInside = InsideStyled.of(context);
    final Widget part = CaretBox(
      key: ValueKey<bool>(field.multiline),
      multiline: field.multiline,
      vsync: this,
      wire: _wire,
      setup: BoxSetup(
        name: 'textarea',
        isField: true,
        id: field.id,
        styles: _stylesOf(_page?.focusLook),
        states: <a.BoxState>{
          if (field.disabled || words.disabled) a.BoxState.disabled,
          if (words.expanded ?? false) a.BoxState.open,
          if (words.invalid) a.BoxState.invalid,
        },
        speech: BoxSpeech(
          words: words,
          isField: true,
          isDisabled: field.disabled,
          hint: <String>[
            ?field.placeholder,
            if (_said.isNotEmpty) _said,
          ].join('\n'),
          canFocus: !field.disabled,
          onFocus: _focus.requestFocus,
        ),
        surroundings: isInside ? null : surroundingsOf(context),
      ),
      children: <Widget>[
        IgnorePointer(
          ignoring: field.disabled,
          child: MouseRegion(
            onEnter: field.onPoint == null ? null : _onHover,
            onHover: field.onPoint == null ? null : _onHover,
            onExit: field.onPoint == null ? null : (_) => _point(null),
            cursor: SystemMouseCursors.text,
            child: Listener(
              onPointerDown: (_) => _point(null),
              child: _gestures.buildGestureDetector(
                behavior: HitTestBehavior.translucent,
                child: CaretFrame(builder: _inside),
              ),
            ),
          ),
        ),
      ],
    );
    return isInside ? part : InsideStyled(child: part);
  }
}
