import 'dart:async';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart' show coarsePointer;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_faces.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_scroll.dart';
import 'package:arcane_ui_flutter/src/styled_select.dart';
import 'package:arcane_ui_flutter/src/styled_window.dart';
import 'package:arcane_ui_flutter/src/text_chrome.dart';
import 'package:flutter/cupertino.dart'
    show
        cupertinoDesktopTextSelectionHandleControls,
        cupertinoTextSelectionHandleControls;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Hands the page to the boxes on it.
class PageScope extends InheritedWidget {
  const PageScope({
    required this.page,
    required this.focusLook,
    required this.selection,
    required this.isDark,
    required super.child,
    super.key,
  });
  final NativePage page;
  final a.BoxStyle? focusLook, selection;

  /// Whether what the adapter draws over the page is dark.
  final bool isDark;

  static PageScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageScope>();

  @override
  bool updateShouldNotify(PageScope oldWidget) =>
      page != oldWidget.page ||
      focusLook != oldWidget.focusLook ||
      isDark != oldWidget.isDark ||
      selection != oldWidget.selection;
}

/// The handles at the ends of selected text.
TextSelectionControls handlesOf(BuildContext context) =>
    selectionControls(context) ??
    (defaultTargetPlatform == TargetPlatform.iOS
        ? cupertinoTextSelectionHandleControls
        : cupertinoDesktopTextSelectionHandleControls);

/// Goes where a link leads. A box outside of a page asks the app around it.
void followLink(
  a.PlatformServices services,
  PageScope? scope,
  a.RouteHistory? history,
  String href,
) {
  if (scope != null) {
    scope.page.open(href);
    return;
  }
  final Uri? target = a.linkDestination(href);
  if (target == null) return;
  if (target.hasScheme) {
    if (services.supports(a.Operation.open)) {
      unawaited(services.call(a.Operation.open, target));
    }
  } else if (history is a.MemoryHistory) {
    history.open(history.location.resolveUri(target));
  }
}

/// The outermost box of a page, which fills the window and scrolls.
class RenderStyledPage extends RenderStyledBox
    implements RenderAbstractViewport {
  RenderStyledPage(super.setup, {required super.vsync});

  PageSelection? words;

  @override
  void paint(PaintingContext context, Offset offset) {
    sight = offset & size;
    super.paint(context, offset);
    words?.paintHandles(context, offset);
    tellNear();
  }

  /// What waits until its box comes near the window.
  final Map<RenderStyledBox, VoidCallback> awaited =
      <RenderStyledBox, VoidCallback>{};

  /// The distance at which Chromium loads a lazy picture.
  static const double _near = 1250;

  void tellNear() {
    if (awaited.isEmpty) return;
    final Rect area = (Offset.zero & size).inflate(_near);
    for (final MapEntry<RenderStyledBox, VoidCallback> entry
        in awaited.entries.toList()) {
      final RenderStyledBox box = entry.key;
      if (!box.attached || box.place == null) continue;
      final Rect rect = MatrixUtils.transformRect(
        box.getTransformTo(this),
        box.borderBox,
      );
      if (!rect.overlaps(area)) continue;
      awaited.remove(box);
      whenFree(entry.value);
    }
  }

  @override
  RevealedOffset getOffsetToReveal(
    RenderObject target,
    double alignment, {
    Rect? rect,
    Axis? axis,
  }) {
    final Rect own = MatrixUtils.transformRect(
      target.getTransformTo(this),
      rect ?? target.paintBounds,
    );
    final double above = insetAbove(this, target);
    final double at = scrollOffset.dy;
    final double room = size.height - above - insetBelow(this, target);
    final double top = own.top + at - above;
    final double most = math.max(0, pageHeight - size.height);
    final double offset = (top - alignment * (room - own.height))
        .clamp(0, most)
        .toDouble();
    return RevealedOffset(
      offset: offset,
      rect: own.shift(Offset(0, at - offset)),
    );
  }

  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {
    final ViewportOffset? offset = scrollY;
    if (descendant == null || descendant == this || offset == null) {
      super.showOnScreen(
        descendant: descendant,
        rect: rect,
        duration: duration,
        curve: curve,
      );
      return;
    }
    if (_isPinned(descendant)) return;
    final RevealedOffset top = getOffsetToReveal(descendant, 0, rect: rect);
    final RevealedOffset bottom = getOffsetToReveal(descendant, 1, rect: rect);
    final double low = math.min(top.offset, bottom.offset);
    final double high = math.max(top.offset, bottom.offset);
    if (offset.pixels >= low && offset.pixels <= high) return;
    unawaited(
      offset.moveTo(
        offset.pixels < low ? low : high,
        duration: duration,
        curve: curve,
      ),
    );
  }

  /// A box that stays with the window is in sight already.
  bool _isPinned(RenderObject target) {
    RenderObject? node = target;
    while (node != null && node != this) {
      if (node is RenderStyledBox &&
          node.look.position == a.BoxPosition.fixed &&
          node.place?.holder == this) {
        return true;
      }
      node = node.parent;
    }
    return false;
  }
}

class _PageRender extends BoxRender {
  const _PageRender({
    required super.setup,
    required super.vsync,
    required super.children,
    super.wire,
  });

  @override
  RenderStyledPage createRenderObject(BuildContext context) {
    final RenderStyledPage box = RenderStyledPage(setup, vsync: vsync);
    wire?.call(box);
    return box;
  }
}

class PageHost extends StatefulWidget {
  const PageHost(
    this.page,
    this.render,
    this.services,
    this.history, {
    super.key,
  });
  final a.StyledPage page;
  final RenderWidget render;
  final a.PlatformServices services;
  final a.RouteHistory? history;

  @override
  State<PageHost> createState() => _PageHostState();
}

/// Up and Down, which stay with a field that has the focus.
///
/// A field takes them for more kinds of keys than the region around it names,
/// and the framework throws when it asks the region first.
class _LineKeys extends Action<DirectionalCaretMovementIntent> {
  final BuildContext? Function() region;
  _LineKeys(this.region);

  @override
  bool isEnabled(DirectionalCaretMovementIntent intent) =>
      callingAction?.isEnabled(intent) ?? true;

  @override
  Object? invoke(DirectionalCaretMovementIntent intent) {
    if (callingAction case final Action<Intent> field?) {
      return field.invoke(intent);
    }
    return switch (region()) {
      final BuildContext region => Actions.maybeInvoke<Intent>(region, intent),
      null => null,
    };
  }
}

/// Holds the selection of a page while nothing else has the focus. A box that
/// takes a press for itself keeps it.
class _WordsFocus extends FocusNode {
  _WordsFocus() : super(debugLabel: 'StyledPage text', skipTraversal: true);

  @override
  void requestFocus([FocusNode? node]) {
    final PointerDownEvent? press = BoxPointer.last;
    if (hasFocus && press != null && BoxFocusNode.isTaken(press)) return;
    super.requestFocus(node);
  }
}

/// Hands the text of the page to the region around it. The widgets of other
/// kinds on the page stay out.
class _Words extends StatefulWidget {
  const _Words(this.words, this.child);
  final PageSelection words;
  final Widget child;

  @override
  State<_Words> createState() => _WordsState();
}

class _WordsState extends State<_Words> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.words.registrar = SelectionContainer.maybeOf(context);
  }

  @override
  void dispose() {
    widget.words.registrar = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SelectionContainer.disabled(child: widget.child);
}

class _PageHostState extends State<PageHost> with TickerProviderStateMixin {
  late final NativePage _page = NativePage(
    this,
    widget.services,
    () => setState(() {}),
  );
  final PageOrder _order = PageOrder();
  final FocusScopeNode _scope = FocusScopeNode(debugLabel: 'StyledPage');
  Size? _window;

  final _WordsFocus _wordsFocus = _WordsFocus();
  late final PageSelection _words = PageSelection(_follow);
  final GlobalKey<ScrollableState> _view = GlobalKey<ScrollableState>();
  EdgeDraggingAutoScroller? _edge;

  /// Scrolls while the hand that selects is above or below the page.
  void _follow(Offset pointer) {
    final ScrollableState? view = _view.currentState;
    if (view == null || _page.isHeld) return;
    if (_edge?.scrollable != view) {
      _edge?.stopAutoScroll();
      _edge = EdgeDraggingAutoScroller(
        view,
        onScrollViewScrolled: _words.repeat,
        velocityScalar: 30,
      );
    }
    _edge!.startAutoScrollIfNecessary(
      Rect.fromCenter(center: pointer, width: 1, height: 1),
    );
  }

  @override
  void initState() {
    super.initState();
    _page
      ..scroller.addListener(_words.refreshLater)
      ..isFocused = () {
        final FocusNode? focused = FocusManager.instance.primaryFocus;
        return _scope.hasFocus && focused != _scope && focused != _wordsFocus;
      };
    PaintingBinding.instance.systemFonts.addListener(_remeasure);
    if (!Faces.isLoaded) unawaited(Faces.load().then((_) => _remeasure()));
  }

  void _remeasure() {
    TypeFace.forgetMeasures();
    if (mounted) _page.root?.remeasure();
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_remeasure);
    _edge?.stopAutoScroll();
    _words.dispose();
    _wordsFocus.dispose();
    _page.dispose();
    _scope.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final a.KeyPress press = pressOf(event);
    if (_page.usesKey(press) || (widget.page.onKey?.call(press) ?? false)) {
      return KeyEventResult.handled;
    }
    if (press.key == a.BoxKey.escape && _page.escape()) {
      return KeyEventResult.handled;
    }
    if (press.key == a.BoxKey.tab && _tabLater(press)) {
      return KeyEventResult.handled;
    }
    if (press.typing) return KeyEventResult.ignored;
    return _scrollBy(event) ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  /// Lets what a key handler has shown or hidden take effect before the focus
  /// moves on.
  bool _tabLater(a.KeyPress press) {
    if (press.control || press.alt || press.meta) return false;
    if (!SchedulerBinding.instance.hasScheduledFrame) return false;
    _page.afterBuild(() {
      final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
      if (focused == null || !focused.mounted) return;
      Actions.maybeInvoke<Intent>(
        focused,
        press.shift ? const PreviousFocusIntent() : const NextFocusIntent(),
      );
    });
    return true;
  }

  /// Moves the page by the keys that a browser uses for it.
  bool _scrollBy(KeyEvent event) {
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return false;
    }
    final bool selects =
        keyboard.isShiftPressed &&
        _words.value.status == SelectionStatus.uncollapsed;
    if (selects && event.logicalKey != LogicalKeyboardKey.space) return false;
    final a.PageScroll scroll = _page.scroll;
    final double screen = scroll.height * .875;
    final double? to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => scroll.y + 40,
      LogicalKeyboardKey.arrowUp => scroll.y - 40,
      LogicalKeyboardKey.pageDown => scroll.y + screen,
      LogicalKeyboardKey.pageUp => scroll.y - screen,
      LogicalKeyboardKey.space =>
        scroll.y + (keyboard.isShiftPressed ? -screen : screen),
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => scroll.maxY,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowRight => scroll.y,
      _ => null,
    };
    if (to == null) return false;
    if (!_page.isHeld) scroll.moveTo(y: to);
    return true;
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _edge?.stopAutoScroll();
      _words.release();
    }
    if (event is! PointerDownEvent || BoxFocusNode.isTaken(event)) return;
    // A press beside every control takes the focus away from the last one.
    final FocusNode? focused = FocusManager.instance.primaryFocus;
    if (focused is BoxFocusNode && _scope.hasFocus) focused.unfocus();
  }

  /// The style of a page with every layer changed by [change].
  static Iterable<a.BoxStyle> _each(
    a.BoxStyle style,
    a.BoxStyle Function(a.BoxStyle style) change,
  ) => a
      .layersOf(<a.BoxStyle>[style])
      .map(
        (a.BoxLayer layer) => layer.when == null
            ? change(layer.style)
            : a.BoxStyle(
                on: <a.BoxOn>[a.BoxOn(layer.when!, change(layer.style))],
              ),
      );

  a.StyledPage? _read;
  late List<a.BoxStyle> _paper, _body;

  /// The window takes the colors of the page, and the box in it the rest.
  void _readStyles(a.StyledPage page) {
    if (page == _read) return;
    _read = page;
    _paper = <a.BoxStyle>[
      a.BoxStyle(
        scrollPadding: a.Insets.only(top: a.Length.px(page.scrollInset)),
      ),
      ..._each(
        page.style,
        (a.BoxStyle style) => a.BoxStyle(
          background: style.background,
          fills: style.fills,
          scrollPadding: style.scrollPadding,
        ),
      ),
    ];
    _body = _each(
      page.style,
      (a.BoxStyle style) => style.under(
        const a.BoxStyle(background: a.Color(0x00000000), fills: <a.BoxFill>[]),
      ),
    ).toList();
  }

  void _wire(RenderStyledBox render) {
    _page.root = render;
    _words.page = render;
    (render as RenderStyledPage).words = _words;
    render.onPointer = _onPointer;
  }

  /// Lets the reader select the text of the page.
  Widget _selectable(BuildContext context, Widget view) {
    if (Overlay.maybeOf(context) == null) return view;
    return SelectableRegion(
      focusNode: _wordsFocus,
      selectionControls: handlesOf(context),
      contextMenuBuilder: selectionToolbar,
      child: Actions(
        actions: <Type, Action<Intent>>{
          ExtendSelectionVerticallyToAdjacentLineIntent: _lineKeys,
        },
        child: _Words(_words, view),
      ),
    );
  }

  late final _LineKeys _lineKeys = _LineKeys(() => _wordsFocus.context);

  @override
  Widget build(BuildContext context) {
    final a.StyledPage page = widget.page;
    _page
      ..routes = page.routes
      ..join(widget.history);
    final Surroundings around = surroundingsOf(
      context,
      sparesMotion: page.sparesMotion,
      night: page.dark,
    );
    if (_window != null && _window != around.window) {
      _page.afterBuild(_page.tellSize);
    }
    _window = around.window;
    _readStyles(page);
    final a.PageScrollbar? bars = page.scrollbar;
    final a.BoxStyle? selection = page.selection?.lit(dark: page.dark);
    final bool isCoarse = coarsePointer(context);
    final ScrollBehavior behavior = ScrollConfiguration.of(context);
    final ScrollPhysics physics = behavior.getScrollPhysics(context);
    final Widget view = ScrollConfiguration(
      behavior: behavior.copyWith(scrollbars: false, overscroll: false),
      child: Scrollable(
        key: _view,
        controller: _page.scroller,
        physics: _page.isHeld
            ? NeverScrollableScrollPhysics(parent: physics)
            : physics,
        excludeFromSemantics: false,
        viewportBuilder: (BuildContext context, ViewportOffset offset) =>
            _PageRender(
              vsync: this,
              setup: BoxSetup(
                styles: _paper,
                surroundings: around,
                isPage: true,
                bars: bars,
                selection: selection,
              ),
              wire: (RenderStyledBox render) {
                _wire(render);
                render.scrollY = offset;
              },
              children: <Widget>[
                BoxRender(
                  vsync: this,
                  setup: BoxSetup(styles: _body),
                  children: <Widget>[
                    widget.render(
                      a.PageWindowScope(window: _page, child: page.child),
                    ),
                  ],
                ),
              ],
            ),
      ),
    );
    return PageScope(
      page: _page,
      focusLook: page.focus,
      selection: selection,
      isDark: page.dark,
      child: InsideStyled(
        child: FocusTraversalGroup(
          policy: _order,
          child: FocusScope(
            node: _scope,
            autofocus: true,
            onKeyEvent: _onKey,
            child: SizedBox.expand(
              child: _selectable(
                context,
                isCoarse
                    ? view
                    : RawScrollbar(
                        controller: _page.scroller,
                        thumbVisibility: true,
                        thickness: bars?.thin ?? false ? 6 : 8,
                        radius: const Radius.circular(6),
                        thumbColor: inkOf(
                          (bars?.thumb ?? const a.Color(0x80808080)).lit(
                            dark: page.dark,
                          ),
                          const Color(0xff000000),
                        ),
                        trackVisibility: (bars?.track.value ?? 0) >>> 24 > 0,
                        trackColor: inkOf(
                          (bars?.track ?? const a.Color(0x00000000)).lit(
                            dark: page.dark,
                          ),
                          const Color(0xff000000),
                        ),
                        child: view,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
