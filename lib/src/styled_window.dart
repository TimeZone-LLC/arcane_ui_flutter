import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_scroll.dart';
import 'package:arcane_ui_flutter/src/styled_speech.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const Duration _smooth = Duration(milliseconds: 400);

/// Runs [work] now, or after the frame where the widgets are being built or
/// removed and none of them may ask for another build.
void whenFree(VoidCallback work) {
  final SchedulerBinding scheduler = SchedulerBinding.instance;
  if (scheduler.schedulerPhase != SchedulerPhase.persistentCallbacks) {
    work();
    return;
  }
  scheduler
    ..addPostFrameCallback((Duration _) => work(), debugLabel: 'NativePage')
    ..ensureVisualUpdate();
}

/// The scroll position of a page or of a box in it.
class _Scroll implements a.PageScroll {
  const _Scroll(this._across, this._along, this._seen);
  final ScrollPosition? Function() _across, _along;

  /// The part in sight, by the corner of the page.
  final Rect Function() _seen;

  static double _at(ScrollPosition? position) =>
      position != null && position.hasPixels ? position.pixels : 0;
  static double _most(ScrollPosition? position) =>
      position != null && position.hasContentDimensions
      ? position.maxScrollExtent
      : 0;

  @override
  double get x => _at(_across());
  @override
  double get y => _at(_along());
  @override
  double get maxX => _most(_across());
  @override
  double get maxY => _most(_along());
  @override
  double get width => _seen().width;
  @override
  double get height => _seen().height;

  @override
  a.BoxArea get area {
    final Rect seen = _seen();
    return a.BoxArea(seen.left, seen.top, seen.width, seen.height);
  }

  @override
  void moveTo({double? x, double? y, bool smooth = false}) =>
      whenFree(() => _moveTo(x, y, smooth: smooth));

  void _moveTo(double? x, double? y, {required bool smooth}) {
    void move(ScrollPosition? position, double? to) {
      if (position == null || to == null || !position.hasContentDimensions) {
        return;
      }
      final double at = to
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      smooth
          ? unawaited(
              position.animateTo(
                at,
                duration: _smooth,
                curve: Curves.easeInOut,
              ),
            )
          : position.jumpTo(at);
    }

    move(_across(), x);
    move(_along(), y);
  }

  @override
  a.VoidCallback follow(a.VoidCallback onScroll) {
    final List<ScrollPosition> positions = <ScrollPosition>[
      ?_across(),
      ?_along(),
    ];
    for (final ScrollPosition position in positions) {
      position.addListener(onScroll);
    }
    return () {
      for (final ScrollPosition position in positions) {
        position.removeListener(onScroll);
      }
    };
  }
}

class _Step {
  _Step(this.address);
  Uri address;
  double scroll = 0;
}

class _Watch {
  _Watch(this.id, this.onSight);
  final String id;
  final ValueChanged<bool> onSight;
  bool? seen;
}

class _Size {
  _Size(this.id, this.callback);
  final String id;
  final a.VoidCallback callback;
  Size? last;
}

/// The window of a page that Flutter draws.
class NativePage implements a.PageWindow {
  NativePage(this.vsync, this.services, this._changed);
  final TickerProvider vsync;
  final a.PlatformServices services;

  /// Asks the widget of the page to build again.
  final VoidCallback _changed;

  final ScrollController scroller = ScrollController();
  RenderStyledBox? root;
  a.PageRoutes? routes;

  a.RouteHistory _history = a.MemoryHistory();
  StreamSubscription<Uri>? _moves;
  late List<_Step> _steps = <_Step>[_Step(_history.location)];
  int _trip = 0;
  bool _isGone = false;

  /// Follows the history of the app around the page, if it has one.
  void join(a.RouteHistory? history) {
    if (history != null && history != _history || _moves == null) {
      _history = history ?? _history;
      _steps = <_Step>[_Step(_history.location)];
      unawaited(_moves?.cancel());
      _moves = _history.changes.listen(_moved);
    }
  }

  void dispose() {
    _isGone = true;
    unawaited(_moves?.cancel());
    _watches.clear();
    for (final Ticker ticker in _tickers) {
      ticker.dispose();
    }
    scroller.dispose();
  }

  // Addresses

  @override
  Uri get address => _steps.last.address;

  static bool _samePage(Uri a, Uri b) => a.path == b.path && a.query == b.query;

  @override
  void open(String href) {
    final Uri? target = a.linkDestination(href);
    if (target == null) return;
    if (target.hasScheme) {
      _leave(target);
      return;
    }
    final Uri next = address.resolveUri(target);
    if (_samePage(next, address) && next.hasFragment) {
      _record(next);
      _revealPlace(next.fragment, smooth: routes?.smooth ?? false);
      return;
    }
    whenFree(() {
      final a.RouteHistory history = _history;
      if (routes != null) {
        _travel(next, () => _record(next));
      } else if (history is a.MemoryHistory) {
        history.open(next);
      } else {
        history.write(next, replace: false);
      }
    });
  }

  void _leave(Uri target) {
    if (services.supports(a.Operation.open)) {
      unawaited(services.call(a.Operation.open, target));
    }
  }

  void _record(Uri next) {
    if (next == address) return;
    _steps.last.scroll = scroll.y;
    _steps.add(_Step(next));
    _history.write(next, replace: false);
  }

  /// Draws the page at [next], then runs [settle] and goes to its place.
  void _travel(Uri next, VoidCallback settle, {double? scroll}) {
    if (_isGone) return;
    final int trip = ++_trip;
    void arrive(bool isOpen) {
      if (_isGone || trip != _trip) return;
      if (!isOpen) {
        _leave(next);
        return;
      }
      settle();
      afterBuild(() {
        if (scroll == null) {
          _revealPlace(next.fragment, smooth: false);
        } else {
          this.scroll.moveTo(y: scroll);
        }
        if (routes?.focus case final String id) focus(id, scrolls: false);
      });
    }

    final FutureOr<bool> opened = routes!.open(next);
    if (opened is Future<bool>) {
      unawaited(opened.then(arrive));
    } else {
      arrive(opened);
    }
  }

  void _revealPlace(String fragment, {required bool smooth}) {
    if (fragment.isEmpty || fragment == 'top') {
      scroll.moveTo(y: 0, smooth: smooth);
    } else {
      reveal(Uri.decodeComponent(fragment), smooth: smooth);
    }
  }

  /// Follows a step that did not start on this page, such as the way back.
  void _moved(Uri next) {
    if (next == address) return;
    final Uri before = address;
    final double here = scroll.y;
    double? place;
    if (_steps.length > 1 && _steps[_steps.length - 2].address == next) {
      _steps.removeLast();
      place = _steps.last.scroll;
    } else {
      _steps.last.scroll = here;
      _steps.add(_Step(next));
    }
    if (_samePage(before, next)) {
      place == null
          ? _revealPlace(next.fragment, smooth: false)
          : scroll.moveTo(y: place);
    } else if (routes != null) {
      _travel(next, () {}, scroll: place);
    }
  }

  @override
  void rename(String href) {
    final Uri? target = Uri.tryParse(href);
    if (target == null || target.hasScheme) return;
    final Uri next = address.resolveUri(target);
    _steps.last.address = next;
    _history.write(next, replace: true);
  }

  // Size and scroll

  @override
  double get width => root?.look.around.window.width ?? 0;
  @override
  double get height => root?.look.around.window.height ?? 0;
  @override
  bool get hovers =>
      !(root?.look.around.coarsePointer ?? false) ||
      RendererBinding.instance.mouseTracker.mouseIsConnected;

  @override
  bool get isApple => isAppleKeyboard;

  @override
  late final a.PageScroll scroll = _Scroll(
    () => null,
    () => scroller.hasClients ? scroller.position : null,
    () => root?.hasSize ?? false ? Offset.zero & root!.size : Rect.zero,
  );

  RenderStyledBox? find(String id) {
    final RenderStyledBox? page = root;
    if (page == null || !page.attached) return null;
    final RenderStyledBox? box = boxNamed(page, id);
    return box != null && _isShown(box) ? box : null;
  }

  static bool _isShown(RenderStyledBox box) {
    RenderObject? node = box;
    while (node != null) {
      if (node is RenderStyledBox && node.place == null) return false;
      node = node.parent;
    }
    return true;
  }

  @override
  a.PageScroll? scrollOf(String id) {
    final RenderStyledBox? box = find(id);
    return box == null || !box.look.scrolls ? null : _scrollIn(() => find(id));
  }

  _Scroll _scrollIn(RenderStyledBox? Function() box) => _Scroll(
    () => _position(box()?.scrollX),
    () => _position(box()?.scrollY),
    () => switch (box()) {
      final RenderStyledBox box => _areaOf(box) ?? Rect.zero,
      null => Rect.zero,
    },
  );

  @override
  a.PageScroll scrollAround(String id) {
    RenderStyledBox? around = find(id)?.enclosing;
    while (around != null && !around.isPage) {
      final ScrollPosition? along = _position(around.scrollY);
      if (along != null &&
          along.hasContentDimensions &&
          along.maxScrollExtent > 0) {
        final RenderStyledBox box = around;
        return _scrollIn(() => box.attached ? box : null);
      }
      around = around.enclosing;
    }
    return scroll;
  }

  static ScrollPosition? _position(ViewportOffset? offset) =>
      offset is ScrollPosition ? offset : null;

  Rect? _areaOf(RenderStyledBox box) {
    final RenderStyledBox? page = root;
    if (page == null || !box.attached) return null;
    return MatrixUtils.transformRect(box.getTransformTo(page), box.borderBox);
  }

  @override
  a.BoxArea? areaOf(String id) {
    final RenderStyledBox? box = find(id);
    final Rect? area = box == null ? null : _areaOf(box);
    return area == null
        ? null
        : a.BoxArea(area.left, area.top, area.width, area.height);
  }

  @override
  void reveal(String id, {bool smooth = false, bool nearest = false}) =>
      whenFree(() => _reveal(id, smooth: smooth, nearest: nearest));

  void _reveal(String id, {required bool smooth, required bool nearest}) {
    final RenderStyledBox? box = find(id);
    if (box == null) return;
    if (nearest) {
      box.showOnScreen(
        duration: smooth ? _smooth : Duration.zero,
        curve: Curves.easeInOut,
      );
      return;
    }
    RenderStyledBox? around = box.enclosing;
    while (around != null && !around.isPage) {
      if (around.isScroller) {
        revealIn(around, box, null, Duration.zero, Curves.linear);
      }
      around = around.enclosing;
    }
    final Rect? area = _areaOf(box);
    if (area == null) return;
    scroll.moveTo(
      y: scroll.y + area.top - insetAbove(root!, box),
      smooth: smooth,
    );
  }

  bool isHeld = false;

  @override
  void holdScroll(bool held) {
    if (held == isHeld) return;
    isHeld = held;
    whenFree(() {
      if (!_isGone) _changed();
    });
  }

  final List<a.VoidCallback> _resizes = <a.VoidCallback>[];

  @override
  a.VoidCallback onResize(a.VoidCallback callback) {
    _resizes.add(callback);
    return () => _resizes.remove(callback);
  }

  final List<_Size> _sizes = <_Size>[];
  bool _measures = false;

  /// Flutter lays a page out and paints it in one go, so a box is looked at
  /// after the frame.
  @override
  a.VoidCallback onSize(String id, a.VoidCallback callback) {
    final _Size size = _Size(id, callback);
    _sizes.add(size);
    _measureSoon();
    SchedulerBinding.instance.ensureVisualUpdate();
    return () => _sizes.remove(size);
  }

  void _measureSoon() {
    if (_measures) return;
    _measures = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _measures = false;
      if (_isGone || _sizes.isEmpty) return;
      for (final _Size size in _sizes.toList()) {
        final Size? now = find(size.id)?.size;
        if (now == size.last || !_sizes.contains(size)) continue;
        size.last = now;
        size.callback();
      }
      _measureSoon();
    }, debugLabel: 'NativePage.onSize');
  }

  @override
  a.PageFullScreen get fullScreen => const a.NoFullScreen();

  @override
  bool get takesFiles => false;

  @override
  a.VoidCallback onFiles({
    required a.ValueChanged<bool> onHover,
    required a.ValueChanged<List<a.PageFile>> onDrop,
  }) => () {};

  void tellSize() {
    for (final a.VoidCallback callback in _resizes.toList()) {
      callback();
    }
  }

  // Sight

  final List<_Watch> _watches = <_Watch>[];
  bool _looks = false;

  @override
  a.VoidCallback watch(String id, a.ValueChanged<bool> onSight) {
    final _Watch watch = _Watch(id, onSight);
    _watches.add(watch);
    _lookSoon();
    SchedulerBinding.instance.ensureVisualUpdate();
    return () => _watches.remove(watch);
  }

  /// Looks again after every frame, for as long as anyone asks.
  void _lookSoon() {
    if (_looks) return;
    _looks = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _looks = false;
      if (_isGone || _watches.isEmpty) return;
      for (final _Watch watch in _watches.toList()) {
        final RenderStyledBox? box = find(watch.id);
        final Rect? area = box == null ? null : _areaOf(box);
        final Rect window = Offset.zero & Size(width, height);
        final bool seen =
            area != null &&
            area.left <= window.right &&
            area.right >= window.left &&
            area.top <= window.bottom &&
            area.bottom >= window.top;
        if (watch.seen == seen || !_watches.contains(watch)) continue;
        watch.seen = seen;
        watch.onSight(seen);
      }
      _lookSoon();
    }, debugLabel: 'NativePage.watch');
  }

  // Focus

  /// Tells whether a widget of the page has the focus.
  bool Function() isFocused = () => false;

  @override
  bool get hasFocus => isFocused();

  @override
  bool holdsFocus(String id) {
    final RenderStyledBox? page = root;
    if (page == null || !page.attached || !hasFocus) return false;
    final RenderStyledBox? box = boxNamed(page, id);
    RenderObject? node = FocusManager.instance.primaryFocus?.context
        ?.findRenderObject();
    while (node != null && node != box) {
      node = node.parent;
    }
    return node != null;
  }

  @override
  bool get showsFocus => keyboardInUse;

  @override
  void focus(String id, {bool scrolls = true, bool selects = true}) =>
      whenFree(() => _focus(id, scrolls: scrolls, selects: selects));

  void _focus(String id, {required bool scrolls, required bool selects}) {
    final RenderStyledBox? box = find(id);
    final FocusNode? node = box?.focusNode;
    if (box == null || node == null || box.isBlocked) return;
    if (node case BoxFocusNode(:final VoidCallback markText?) when selects) {
      markText();
    }
    if (node case BoxFocusNode(canRequestFocus: false)) {
      node.lend();
    } else {
      node.requestFocus();
    }
    if (scrolls) box.showOnScreen();
  }

  /// What a tap on the label of a control does.
  void press(String id) {
    focus(id);
    final RenderStyledBox? box = find(id);
    // The label of a select does not open its list.
    if (box != null && !box.isSelect) box.onPress?.call();
  }

  @override
  void moveFocus(List<String> ids, int step, {bool wraps = false}) =>
      whenFree(() => _moveFocus(ids, step, wraps: wraps));

  void _moveFocus(List<String> ids, int step, {required bool wraps}) {
    final Set<FocusNode> found = <FocusNode>{};
    void collect(RenderObject from) {
      if (from is RenderStyledBox) {
        final FocusNode? node = from.focusNode;
        if (node != null && node.canRequestFocus) found.add(node);
      }
      from.visitChildren(collect);
    }

    for (final String id in ids) {
      if (find(id) case final RenderStyledBox box) collect(box);
    }
    final List<FocusNode> nodes = PageOrder.sorted(found);
    if (nodes.isEmpty) return;
    final int at = nodes.indexWhere((FocusNode node) => node.hasPrimaryFocus);
    int next;
    if (at < 0) {
      next = step < 0 ? nodes.length - 1 : 0;
    } else if (wraps) {
      next = (at + step) % nodes.length;
    } else {
      next = (at + step).clamp(0, nodes.length - 1);
    }
    nodes[next].requestFocus();
    nodes[next].context?.findRenderObject()?.showOnScreen();
  }

  // Keys

  final List<a.KeyHandler> _keys = <a.KeyHandler>[];

  @override
  a.VoidCallback onKey(a.KeyHandler handler) {
    _keys.add(handler);
    return () => _keys.remove(handler);
  }

  final List<bool Function()> _escapes = <bool Function()>[];

  /// Asks [escape] about an Escape key that nothing on the page has used.
  VoidCallback onEscape(bool Function() escape) {
    _escapes.add(escape);
    return () => _escapes.remove(escape);
  }

  bool escape() =>
      _escapes.reversed.toList().any((bool Function() escape) => escape());

  /// Offers a key to those that follow the page, the last one first.
  bool usesKey(a.KeyPress press) {
    for (final a.KeyHandler handler in _keys.reversed.toList()) {
      if (_keys.contains(handler) && handler(press)) return true;
    }
    return false;
  }

  // Time

  @override
  void afterBuild(a.VoidCallback callback) {
    SchedulerBinding.instance
      ..addPostFrameCallback((Duration _) {
        if (!_isGone) callback();
      }, debugLabel: 'NativePage.afterBuild')
      ..ensureVisualUpdate();
  }

  final Set<Ticker> _tickers = <Ticker>{};

  @override
  a.VoidCallback everyFrame(a.ValueChanged<Duration> onFrame) {
    final Ticker ticker = vsync.createTicker(
      (Duration _) =>
          onFrame(SchedulerBinding.instance.currentSystemFrameTimeStamp),
    );
    _tickers.add(ticker);
    unawaited(ticker.start().orCancel.catchError((Object _) {}));
    return () {
      if (_tickers.remove(ticker)) ticker.dispose();
    };
  }

  // Device

  @override
  Future<bool> copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } on PlatformException {
      return false;
    }
  }

  static final Map<String, String> _kept = <String, String>{};

  @override
  void remember(String name, String? value) {
    value == null ? _kept.remove(name) : _kept[name] = value;
  }

  @override
  String? recall(String name) => _kept[name];
}
