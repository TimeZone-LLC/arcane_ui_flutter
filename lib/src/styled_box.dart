import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/look.dart' show QuietLine, coarsePointer;
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_menu.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_wheel.dart';
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:arcane_ui_flutter/src/styled_piece.dart';
import 'package:arcane_ui_flutter/src/styled_scroll.dart';
import 'package:arcane_ui_flutter/src/styled_speech.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What the outermost styled box asks its widgets for.
Surroundings surroundingsOf(
  BuildContext context, {
  bool sparesMotion = false,
  bool night = false,
}) => Surroundings(
  window: MediaQuery.sizeOf(context),
  textScale: MediaQuery.textScalerOf(context).scale(16) / 16,
  pixelRatio: MediaQuery.devicePixelRatioOf(context),
  reducedMotion: MediaQuery.disableAnimationsOf(context),
  sparesMotion: sparesMotion,
  night: night,
  coarsePointer: coarsePointer(context),
  forcedColors: MediaQuery.highContrastOf(context),
  dark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
);

/// Marks the widgets inside of a styled box.
class InsideStyled extends InheritedWidget {
  const InsideStyled({required super.child, this.isInside = true, super.key});

  /// False for what lies over the window apart from the boxes around it.
  final bool isInside;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<InsideStyled>()?.isInside ??
      false;

  @override
  bool updateShouldNotify(InsideStyled oldWidget) =>
      isInside != oldWidget.isInside;
}

/// The render object of a styled box, with what its widget does.
class BoxRender extends MultiChildRenderObjectWidget {
  const BoxRender({
    required this.setup,
    required this.vsync,
    this.wire,
    super.children,
    super.key,
  });
  final BoxSetup setup;
  final TickerProvider vsync;
  final ValueChanged<RenderStyledBox>? wire;

  @override
  RenderStyledBox createRenderObject(BuildContext context) {
    final RenderStyledBox box = RenderStyledBox(setup, vsync: vsync);
    wire?.call(box);
    return box;
  }

  @override
  void updateRenderObject(BuildContext context, RenderStyledBox renderObject) {
    renderObject
      ..vsync = vsync
      ..setup = setup;
    wire?.call(renderObject);
  }
}

class RunRender extends LeafRenderObjectWidget {
  const RunRender(this.text, {super.key});
  final String text;

  @override
  RenderTextRun createRenderObject(BuildContext context) => RenderTextRun(text);

  @override
  void updateRenderObject(BuildContext context, RenderTextRun renderObject) =>
      renderObject.text = text;
}

/// The text of a piece, which comes from the styles of its box.
class _Sign extends LeafRenderObjectWidget {
  const _Sign();

  @override
  RenderTextRun createRenderObject(BuildContext context) => RenderTextRun('');
}

/// The style that changes from frame to frame, without its conditions.
a.BoxStyle? movingStyle(a.BoxStyle? moving) =>
    moving == null || moving.on.isEmpty
    ? moving
    : a.layersOf(<a.BoxStyle>[moving]).first.style;

typedef RenderWidget = Widget Function(a.Widget widget);

class BoxHost extends StatefulWidget {
  const BoxHost(
    this.box,
    this.render,
    this.services,
    this.history, {
    super.key,
  });
  final a.StyledBox box;
  final RenderWidget render;
  final a.PlatformServices services;
  final a.RouteHistory? history;

  @override
  State<BoxHost> createState() => BoxHostState();
}

/// Lets a summary fold the details box around it.
class _Folds extends InheritedWidget {
  const _Folds(this.state, {required this.isOpen, required super.child});
  final BoxHostState state;
  final bool isOpen;

  @override
  bool updateShouldNotify(_Folds oldWidget) => isOpen != oldWidget.isOpen;
}

class BoxHostState extends State<BoxHost> with TickerProviderStateMixin {
  a.StyledBox get box => widget.box;

  RenderStyledBox? _render;
  BoxFocusNode? _focus;
  bool _usesFocus = false;
  bool _hadFocus = false;
  PageScope? _page;
  _Folds? _folds;
  final TitleTip _tip = TitleTip();
  final BoxPointer _pointer = BoxPointer();
  final BoxAsk _ask = BoxAsk();

  // Details

  late bool _isOpen = box.open;
  AnimationController? _fold;
  Curve _foldCurve = Curves.linear;

  void toggle() {
    setState(() => _isOpen = !_isOpen);
    final a.BoxFold fold = _render?.look.style.fold ?? a.BoxFold.none;
    final AnimationController controller = _fold ??= AnimationController(
      vsync: this,
      value: _isOpen ? 0 : 1,
    )..addListener(_applyFold);
    if (fold.duration == Duration.zero) {
      controller.value = _isOpen ? 1 : 0;
    } else {
      final a.BoxCurve curve = fold.curve;
      _foldCurve = Cubic(curve.x1, curve.y1, curve.x2, curve.y2);
      controller.animateTo(_isOpen ? 1 : 0, duration: fold.duration);
    }
    box.onToggle?.call(_isOpen);
  }

  void _applyFold() {
    final double at = _fold!.value;
    // A closing box runs the curve from its other end.
    _render?.foldShare = _isOpen
        ? _foldCurve.transform(at)
        : 1 - _foldCurve.transform(1 - at);
  }

  // Focus

  bool get _isLink => box.href != null && !box.disabled;
  bool get _isSummary =>
      box.tag == a.BoxTag.summary && (_folds?.state.mounted ?? false);

  bool get _canFocus =>
      !(box.disabled && box.tag == a.BoxTag.button) &&
      (box.tabIndex != null ||
          box.tag == a.BoxTag.button ||
          _isLink ||
          _isSummary);

  void _focusChanged() {
    final BoxFocusNode node = _focus!;
    final bool has = node.hasFocus;
    _render
      ?..setState(a.BoxState.focusWithin, on: has)
      ..setState(a.BoxState.focused, on: node.hasPrimaryFocus && keyboardInUse)
      ..holdsFocus = node.hasPrimaryFocus;
    if (has == _hadFocus) return;
    _hadFocus = has;
    box.onFocus?.call(has);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (box.onKey?.call(pressOf(event)) ?? false) {
      return KeyEventResult.handled;
    }
    if (_menuOf(box) case final a.ValueChanged<a.PointerSpot> onMenu) {
      final a.PointerSpot? spot = menuSpotOf(
        event,
        _render!,
        Directionality.of(context),
      );
      if (spot != null) {
        onMenu(spot);
        return KeyEventResult.handled;
      }
    }
    if (!node.hasPrimaryFocus || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    final bool isEnter =
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter;
    final bool isSpace = key == LogicalKeyboardKey.space;
    final bool acts =
        isEnter && (_isLink || box.tag == a.BoxTag.button || _isSummary) ||
        isSpace && (box.tag == a.BoxTag.button || _isSummary);
    if (!acts || box.disabled) return KeyEventResult.ignored;
    if (!_isUsedAround(event)) _act();
    return KeyEventResult.handled;
  }

  /// Whether a box around uses a key that would press this one. As in a
  /// browser they see it first.
  bool _isUsedAround(KeyEvent event) {
    BoxHostState? around = context.findAncestorStateOfType<BoxHostState>();
    while (around != null) {
      if (around.box.onKey?.call(pressOf(event)) ?? false) return true;
      around = around.context.findAncestorStateOfType<BoxHostState>();
    }
    return false;
  }

  // Taps

  bool get _acts =>
      !box.disabled &&
      (box.onTap != null ||
          box.onHeldTap != null ||
          _isLink ||
          _isSummary ||
          box.labelFor != null);

  static a.ValueChanged<a.PointerSpot>? _menuOf(a.StyledBox box) =>
      box.disabled ? null : box.onMenu;

  /// Answers a pointer, which can come with keys held.
  void _tapped() {
    if (!mounted || box.disabled) return;
    final a.HeldKeys keys = heldKeys;
    if (keys.shift || keys.control || keys.meta) {
      if (box.onHeldTap case final a.ValueChanged<a.HeldKeys> onHeldTap) {
        onHeldTap(keys);
        return;
      }
      if (_isLink) {
        followLink(widget.services, _page, widget.history, box.href!);
        return;
      }
    }
    _act();
  }

  void _act() {
    if (!mounted || box.disabled) return;
    box.onTap?.call();
    if (!mounted) return;
    if (_isSummary) _folds!.state.toggle();
    if (_isLink && box.onTap == null) {
      followLink(widget.services, _page, widget.history, box.href!);
    }
    if (box.labelFor case final String id) _page?.page.press(id);
  }

  void _onAsk(PointerDownEvent event) {
    if (_menuOf(box) case final a.ValueChanged<a.PointerSpot> onMenu) {
      _ask.handle(event, onMenu, _render!);
    }
  }

  void _onTouched() {
    final BoxFocusNode? node = _focus;
    if (node != null && node.canRequestFocus) node.touch();
  }

  void _onHovered(bool on) {
    if (!mounted) return;
    box.onHover?.call(on);
    if (box.title case final String title when title.isNotEmpty) {
      on ? _tip.show(context, title) : _tip.hide();
    }
  }

  // Scrolling

  late final BoxScrolls _scrolls = BoxScrolls(() => context, this);

  void _onPointer(PointerEvent event) {
    final RenderStyledBox render = _render!;
    WheelTurns.offer(event, render);
    _scrolls.handle(event, render);
    _pointer.handle(event, box, render);
  }

  void _wire(RenderStyledBox render) {
    _render = render;
    _focus?.box = render;
    render
      ..focusNode = _focus
      ..onPress = _acts ? _tapped : null
      ..swallowsTaps = box.disabled && box.tag == a.BoxTag.button
      ..followsDrags = box.drag != null && !box.disabled
      ..onHovered = box.onHover != null || box.title != null ? _onHovered : null
      ..onTouched = _focus == null ? null : _onTouched
      ..onPointer = _onPointer
      ..onWheel = box.disabled ? null : box.onWheel
      ..onAsk = _menuOf(box) == null ? null : _onAsk
      ..makeScroll = _scrolls.make;
    if (box.tag == a.BoxTag.details && _fold == null) {
      render.foldShare = _isOpen ? 1 : 0;
    }
  }

  late final VoidCallback _speak = _act;
  late final VoidCallback _speakFocus = () => _focus?.requestFocus();

  List<a.BoxStyle>? _still;
  a.BoxStyle? _moving;
  List<a.BoxStyle> _whole = const <a.BoxStyle>[];

  /// What a dialog has before any style: the whole window, and no ground.
  static const a.BoxStyle _overAll = a.BoxStyle(
    position: a.BoxPosition.fixed,
    top: a.Length.zero,
    right: a.Length.zero,
    bottom: a.Length.zero,
    left: a.Length.zero,
  );

  bool get _isDialog => box.tag == a.BoxTag.dialog;

  /// The same list for the same look, so that nothing is worked out again.
  List<a.BoxStyle> _stylesOf(a.StyledBox box) {
    final a.BoxStyle? moving = box.moving;
    if (moving == null && !_isDialog) return box.styles;
    if (!identical(_still, box.styles) || _moving != moving) {
      _still = box.styles;
      _moving = moving;
      _whole = <a.BoxStyle>[
        if (_isDialog) _overAll,
        ...box.styles,
        ?movingStyle(moving),
      ];
    }
    return _whole;
  }

  static final Expando<bool> _asking = Expando<bool>('focus');

  static bool _asksFocus(List<a.BoxStyle> styles) => _asking[styles] ??= a
      .layersOf(styles)
      .any((a.BoxLayer layer) => layer.when != null && _names(layer.when!));

  static bool _names(a.BoxWhen when) => switch (when) {
    a.BoxIs(:final a.BoxState state) =>
      state == a.BoxState.focused || state == a.BoxState.focusWithin,
    a.WhenAll(:final List<a.BoxWhen> of) ||
    a.WhenAny(:final List<a.BoxWhen> of) => of.any(_names),
    a.WhenNot(:final a.BoxWhen of) => _names(of),
    _ => false,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = PageScope.of(context);
    _folds = box.tag == a.BoxTag.summary
        ? context.dependOnInheritedWidgetOfExactType<_Folds>()
        : null;
  }

  @override
  void dispose() {
    _tip.hide();
    _pointer.dispose();
    _ask.dispose();
    _fold?.dispose();
    _focus?.dispose();
    _scrolls.dispose();
    super.dispose();
  }

  Widget? _piece(PieceSide side) => PieceLook.isIn(box.styles, side)
      ? BoxRender(
          key: ValueKey<PieceSide>(side),
          vsync: this,
          setup: BoxSetup(tag: a.BoxTag.span, styles: box.styles, piece: side),
          children: const <Widget>[_Sign()],
        )
      : null;

  @override
  Widget build(BuildContext context) {
    final a.StyledBox box = this.box;
    final a.BoxSemantics words = box.semantics;
    final bool isInside = InsideStyled.of(context);
    final bool isDetails = box.tag == a.BoxTag.details;
    final bool canFocus = _canFocus;
    _usesFocus =
        _usesFocus ||
        canFocus ||
        box.onFocus != null ||
        box.onKey != null ||
        box.onMenu != null ||
        box.groups.isNotEmpty ||
        _asksFocus(box.styles);
    if (_usesFocus && _focus == null) {
      _focus = BoxFocusNode()..addListener(_focusChanged);
    }
    _focus
      ?..tabIndex = box.tabIndex ?? 0
      ..canRequestFocus = canFocus
      ..skipTraversal = !canFocus || (box.tabIndex ?? 0) < 0;
    _pointer.watch(box, () => _render);
    Widget part = BoxRender(
      vsync: this,
      wire: _wire,
      setup: BoxSetup(
        tag: box.tag,
        styles: _stylesOf(box),
        groups: box.groups,
        id: box.id,
        states: <a.BoxState>{
          if (box.disabled || words.disabled) a.BoxState.disabled,
          if ((words.expanded ?? false) || isDetails && _isOpen || _isDialog)
            a.BoxState.open,
          if (words.current != null) a.BoxState.current,
          if (words.selected ?? false) a.BoxState.selected,
          if ((words.checked ?? false) && !words.mixed) a.BoxState.checked,
          if (words.invalid) a.BoxState.invalid,
        },
        columnSpan: box.columnSpan,
        rowSpan: box.rowSpan,
        number: box.number,
        inert: box.inert,
        floats: _isDialog,
        isModal: _isDialog,
        tabPasses: box.tabPasses,
        speech: BoxSpeech(
          words: words,
          link: _isLink ? box.href : null,
          isButton: box.tag == a.BoxTag.button || _isSummary,
          isDisabled: box.disabled,
          expanded: _isSummary ? _folds!.isOpen : null,
          canFocus: canFocus && !box.disabled,
          onFocus: canFocus ? _speakFocus : null,
          onTap: _acts ? _speak : null,
          hint: box.title,
        ),
        surroundings: isInside ? null : surroundingsOf(context),
        focusLook: canFocus ? _page?.focusLook : null,
      ),
      children: <Widget>[
        ?_piece(PieceSide.before),
        for (final a.Widget child in box.children) widget.render(child),
        ?_piece(PieceSide.after),
      ],
    );
    if (_usesFocus) {
      part = Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        includeSemantics: false,
        child: part,
      );
    }
    if (isDetails) part = _Folds(this, isOpen: _isOpen, child: part);
    if (box.tag == a.BoxTag.footer) {
      part = QuietLine(isFoot: true, child: part);
    } else if (box.semantics.role case a.BoxRole.alert || a.BoxRole.status) {
      part = QuietLine(
        isFoot: QuietLine.of(context)?.isFoot ?? false,
        child: part,
      );
    }
    return isInside ? part : InsideStyled(child: part);
  }
}
