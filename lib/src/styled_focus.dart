import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_scroll.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The focus of a styled box.
class BoxFocusNode extends FocusNode {
  RenderStyledBox? box;
  int tabIndex = 0;

  /// Marks the text of a field, for when the page gives it the focus.
  VoidCallback? markText;

  static PointerDownEvent? _taken;

  /// The page gives the focus also to a box that takes none by itself, which
  /// has it until it leaves.
  bool _isLent = false;
  void lend() {
    _isLent = true;
    requestFocus();
    addListener(_takeBack);
  }

  void _takeBack() {
    if (hasFocus) return;
    _isLent = false;
    removeListener(_takeBack);
  }

  /// The innermost box under a press takes the focus.
  void touch() {
    final PointerDownEvent? event = BoxPointer.last;
    if (event != null && event == _taken) return;
    _taken = event;
    if (!hasPrimaryFocus && !_isKept) requestFocus();
  }

  bool get _isKept {
    RenderStyledBox? around = box;
    while (around != null && !around.setup.keepsFocus) {
      around = around.enclosing;
    }
    return around != null;
  }

  /// Leaves the focus where it is for the rest of a press.
  static void keep() => _taken = BoxPointer.last;

  static bool isTaken(PointerDownEvent event) =>
      BoxPointer.rawOf(event) == _taken;

  @override
  bool get canRequestFocus {
    if (!_isLent && !super.canRequestFocus) return false;
    final RenderStyledBox? box = this.box;
    return box == null || isReachable(box);
  }
}

/// Whether a box takes part in the page: laid out, in sight and not inert or
/// under a dialog.
bool isReachable(RenderStyledBox box) {
  if (!box.attached || !box.look.text.visible || box.isBlocked) return false;
  RenderObject? node = box;
  while (node != null) {
    if (node is RenderStyledBox && (node.place == null || node.setup.inert)) {
      return false;
    }
    final RenderObject? around = node.parent;
    if (around is RenderStyledBox &&
        node is RenderBox &&
        (RenderStyledBox.placeOf(node) == null || around.isFoldedAway(node))) {
      return false;
    }
    node = around;
  }
  return true;
}

/// Goes through the controls in the order of the page, those with a number of
/// their own first.
class PageOrder extends FocusTraversalPolicy
    with DirectionalFocusTraversalPolicyMixin {
  PageOrder() : super(requestFocusCallback: _show);

  static void _show(
    FocusNode node, {
    ScrollPositionAlignmentPolicy? alignmentPolicy,
    double? alignment,
    Duration? duration,
    Curve? curve,
  }) {
    node.requestFocus();
    node.context?.findRenderObject()?.showOnScreen();
  }

  static List<int> _path(FocusNode node) {
    final List<int> path = <int>[];
    RenderObject? child = node is BoxFocusNode
        ? node.box
        : node.context?.findRenderObject();
    while (child?.parent != null) {
      final RenderObject parent = child!.parent!;
      int index = 0, found = 0;
      parent.visitChildren((RenderObject other) {
        if (other == child) found = index;
        index++;
      });
      path.add(found);
      child = parent;
    }
    return path.reversed.toList();
  }

  static int _compare(List<int> a, List<int> b) {
    for (int i = 0; i < a.length && i < b.length; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return a.length.compareTo(b.length);
  }

  /// [nodes] in the order in which the Tab key visits them.
  static List<FocusNode> sorted(Iterable<FocusNode> nodes) {
    final List<(int, List<int>, FocusNode)> keyed =
        <(int, List<int>, FocusNode)>[
          for (final FocusNode node in nodes)
            (node is BoxFocusNode ? node.tabIndex : 0, _path(node), node),
        ]..sort(((int, List<int>, FocusNode) a, (int, List<int>, FocusNode) b) {
          final int one = a.$1 > 0 ? a.$1 : 1 << 30;
          final int other = b.$1 > 0 ? b.$1 : 1 << 30;
          return one != other ? one.compareTo(other) : _compare(a.$2, b.$2);
        });
    return <FocusNode>[
      for (final (int, List<int>, FocusNode) item in keyed) item.$3,
    ];
  }

  static bool _isPassed(FocusNode node) {
    RenderObject? around = node.context?.findRenderObject();
    if (node is BoxFocusNode) around = node.box?.parent;
    while (around != null) {
      if (around is RenderStyledBox && around.setup.tabPasses) return true;
      around = around.parent;
    }
    return false;
  }

  @override
  Iterable<FocusNode> sortDescendants(
    Iterable<FocusNode> descendants,
    FocusNode currentNode,
  ) => sorted(
    descendants.where((node) => node == currentNode || !_isPassed(node)),
  );
}

/// A key as the widgets of the core see it.
a.KeyPress pressOf(KeyEvent event) {
  final HardwareKeyboard keyboard = HardwareKeyboard.instance;
  final LogicalKeyboardKey key = event.logicalKey;
  final String? character = event.character;
  return a.KeyPress(
    _keys[key] ?? a.BoxKey.other,
    character: character != null && character.runes.length == 1
        ? character
        : null,
    place: _placeOf(event),
    shift: keyboard.isShiftPressed,
    control: keyboard.isControlPressed,
    alt: keyboard.isAltPressed,
    meta: keyboard.isMetaPressed,
    apple: isAppleKeyboard,
    typing: isTyping,
  );
}

bool get isAppleKeyboard => switch (defaultTargetPlatform) {
  TargetPlatform.macOS || TargetPlatform.iOS => true,
  _ => false,
};

/// Whether the focus is in a field that takes text.
bool get isTyping {
  final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
  return focused?.widget is EditableText ||
      focused?.findAncestorStateOfType<EditableTextState>() != null;
}

/// See [a.KeyPress.place]. The keyboard numbers its letters, digits and
/// function keys in a row.
String? _placeOf(KeyEvent event) {
  final int key = event.physicalKey.usbHidUsage - 0x00070000;
  return switch (key) {
    >= 0x04 && <= 0x1d => String.fromCharCode(0x61 + key - 0x04),
    >= 0x1e && <= 0x27 => '${(key - 0x1d) % 10}',
    >= 0x3a && <= 0x45 => 'f${key - 0x39}',
    _ => _named[event.logicalKey],
  };
}

final Map<LogicalKeyboardKey, String> _named = <LogicalKeyboardKey, String>{
  LogicalKeyboardKey.delete: 'delete',
  LogicalKeyboardKey.backspace: 'backspace',
  LogicalKeyboardKey.insert: 'insert',
};

final Map<LogicalKeyboardKey, a.BoxKey> _keys = <LogicalKeyboardKey, a.BoxKey>{
  LogicalKeyboardKey.arrowUp: a.BoxKey.arrowUp,
  LogicalKeyboardKey.arrowDown: a.BoxKey.arrowDown,
  LogicalKeyboardKey.arrowLeft: a.BoxKey.arrowLeft,
  LogicalKeyboardKey.arrowRight: a.BoxKey.arrowRight,
  LogicalKeyboardKey.home: a.BoxKey.home,
  LogicalKeyboardKey.end: a.BoxKey.end,
  LogicalKeyboardKey.pageUp: a.BoxKey.pageUp,
  LogicalKeyboardKey.pageDown: a.BoxKey.pageDown,
  LogicalKeyboardKey.enter: a.BoxKey.enter,
  LogicalKeyboardKey.numpadEnter: a.BoxKey.enter,
  LogicalKeyboardKey.space: a.BoxKey.space,
  LogicalKeyboardKey.escape: a.BoxKey.escape,
  LogicalKeyboardKey.tab: a.BoxKey.tab,
  LogicalKeyboardKey.delete: a.BoxKey.delete,
  LogicalKeyboardKey.backspace: a.BoxKey.backspace,
  LogicalKeyboardKey.f2: a.BoxKey.f2,
  LogicalKeyboardKey.contextMenu: a.BoxKey.contextMenu,
};

/// The keys that change what a tap does.
a.HeldKeys get heldKeys {
  final HardwareKeyboard keyboard = HardwareKeyboard.instance;
  return a.HeldKeys(
    shift: keyboard.isShiftPressed,
    control: keyboard.isControlPressed,
    alt: keyboard.isAltPressed,
    meta: keyboard.isMetaPressed,
  );
}

/// Follows presses outside of a box and drags that start on it.
class BoxPointer {
  /// The last press on a box, as the window has reported it.
  static PointerDownEvent? last;
  static PointerDownEvent rawOf(PointerDownEvent event) =>
      (event.original ?? event) as PointerDownEvent;

  /// The pointer that last dragged something.
  static int? dragged;

  VoidCallback? _outside;
  RenderStyledBox? Function()? _box;

  /// The pointer that last went down on the box itself.
  int? _pressed;

  /// The one that went down beside it.
  PointerDownEvent? _beside;
  bool _listens = false;
  _DragRecognizer? _drags;

  void watch(a.StyledBox box, RenderStyledBox? Function() render) {
    _outside = box.onTapOutside;
    _box = render;
    final bool listens = _outside != null;
    if (listens == _listens) return;
    _listens = listens;
    final PointerRouter router = GestureBinding.instance.pointerRouter;
    listens ? router.addGlobalRoute(_route) : router.removeGlobalRoute(_route);
  }

  /// Runs after the boxes under the pointer have seen the event.
  void _route(PointerEvent event) {
    if (event is PointerDownEvent) {
      if (event.pointer != _pressed) _beside = event;
      return;
    }
    final PointerDownEvent? down = _beside;
    if (down == null || event.pointer != down.pointer) return;
    if (event is PointerUpEvent) {
      _beside = null;
      final bool isHeld =
          event.kind != PointerDeviceKind.mouse &&
          event.timeStamp - down.timeStamp >= kLongPressTimeout;
      if (!isHeld && event.pointer != dragged) scheduleMicrotask(_tellOutside);
    } else if (event is PointerCancelEvent || _isScroll(event, down)) {
      _beside = null;
    }
  }

  static bool _isScroll(PointerEvent event, PointerDownEvent down) =>
      event.kind != PointerDeviceKind.mouse &&
      (event.position - down.position).distance > kTouchSlop;

  void _tellOutside() {
    if (_box?.call()?.attached ?? false) _outside?.call();
  }

  void handle(PointerEvent event, a.StyledBox box, RenderStyledBox render) {
    if (event is! PointerDownEvent) return;
    _pressed = event.pointer;
    final a.BoxDrag? drag = box.drag;
    if (drag == null || box.disabled || event.buttons != kPrimaryButton) {
      return;
    }
    (_drags ??= _DragRecognizer())
      ..drag = drag
      ..box = render
      ..addPointer(event);
  }

  void dispose() {
    if (_listens) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_route);
    }
    _drags?.dispose();
  }
}

/// The click of a mouse on a box. It takes the pointer at once, so that a hand
/// that moves a little does not begin to select text.
class BoxPress extends OneSequenceGestureRecognizer {
  BoxPress(this.box, this.onPress);
  final RenderStyledBox box;
  final VoidCallback onPress;

  static PointerDownEvent? _claimed;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    final PointerDownEvent press = BoxPointer.rawOf(event);
    if (_claimed == press) return;
    _claimed = press;
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent &&
        event.pointer != BoxPointer.dragged &&
        box.attached &&
        box.borderBox.contains(box.globalToLocal(event.position))) {
      onPress();
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'box press';
}

/// Takes the pointer from the taps of a box once it has moved far enough.
class _DragRecognizer extends OneSequenceGestureRecognizer {
  late a.BoxDrag drag;
  late RenderStyledBox box;
  Offset _from = Offset.zero;
  bool _drags = false, _runs = false;

  /// Whether a finger is still too near to its start to tell a drag of the box
  /// from one of the page.
  bool _waits = false;
  Set<Axis> _open = const <Axis>{};
  int _pointer = 0;
  static final Set<_DragRecognizer> _running = <_DragRecognizer>{};

  a.PointerSpot _spot(PointerEvent event) => a.PointerSpot(
    event.position.dx,
    event.position.dy,
    at: event.timeStamp,
    drags: _drags,
    touch: FingerPans.isFinger(event),
  );

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_runs) return;
    super.addAllowedPointer(event);
    _from = event.position;
    _pointer = event.pointer;
    _drags = false;
    _runs = true;
    _waits = FingerPans.isFinger(event);
    _open = FingerPans.of(event);
    _running.add(this);
    if (!_waits) resolve(GestureDisposition.accepted);
    drag.onPress?.call(_spot(event));
  }

  @override
  void handleEvent(PointerEvent event) {
    if (!_runs) return;
    switch (event) {
      case PointerMoveEvent():
        if (_waits && _isOfPage(event)) {
          _finish(null);
          return;
        }
        if (!_drags && _wayOf(event) >= drag.slack) {
          _drags = true;
          BoxPointer.dragged = event.pointer;
          for (final _DragRecognizer other in _running.toList()) {
            if (other != this && other._pointer == _pointer) {
              other._finish(null);
            }
          }
        }
        drag.onMove?.call(_spot(event));
      case PointerUpEvent():
        _finish(_drags || _keeps(event) ? _spot(event) : null);
      case PointerCancelEvent():
        _finish(null);
      case _:
    }
  }

  double _wayOf(PointerEvent event) {
    final Offset way = event.position - _from;
    return switch (drag.along) {
      a.Axis.horizontal => way.dx.abs(),
      a.Axis.vertical => way.dy.abs(),
      null => way.distance,
    };
  }

  /// Decides once the finger has gone far enough for it. The page has the
  /// first claim on the directions that it keeps.
  bool _isOfPage(PointerEvent event) {
    final Offset way = event.position - _from;
    if (way.distance <= kTouchSlop) return false;
    if (_open.contains(
      way.dx.abs() > way.dy.abs() ? Axis.horizontal : Axis.vertical,
    )) {
      return true;
    }
    _waits = false;
    resolve(GestureDisposition.accepted);
    return false;
  }

  /// A finger belongs to the box that it went down on.
  bool _keeps(PointerEvent event) =>
      FingerPans.isFinger(event) ||
      box.attached &&
          (Offset.zero & box.size).contains(box.globalToLocal(event.position));

  void _finish(a.PointerSpot? spot) {
    if (!_runs) return;
    _runs = false;
    _running.remove(this);
    drag.onRelease?.call(spot);
    resolve(
      _drags && spot != null
          ? GestureDisposition.accepted
          : GestureDisposition.rejected,
    );
    stopTrackingPointer(_pointer);
  }

  @override
  void rejectGesture(int pointer) {
    // A box still follows the press of a mouse that turns out to be a tap.
    if (_waits) _finish(null);
  }

  @override
  void dispose() {
    _running.remove(this);
    super.dispose();
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'box drag';
}

/// The words that a browser shows next to a pointer that rests on a box.
class TitleTip {
  Timer? _timer;
  OverlayEntry? _entry;

  void show(BuildContext context, String title) {
    hide();
    _timer = Timer(const Duration(milliseconds: 600), () {
      if (!context.mounted) return;
      final OverlayState? overlay = Overlay.maybeOf(context);
      final RenderObject? box = context.findRenderObject();
      final RenderObject? around = overlay?.context.findRenderObject();
      if (overlay == null || box is! RenderBox || around is! RenderBox) return;
      final Offset at = around.globalToLocal(
        box.localToGlobal(box.size.bottomLeft(Offset.zero)),
      );
      _entry = OverlayEntry(
        builder: (BuildContext context) => Positioned.fill(
          child: IgnorePointer(
            child: CustomSingleChildLayout(
              delegate: _TipPlace(at + const Offset(8, 6)),
              child: ExcludeSemantics(child: _tip(title)),
            ),
          ),
        ),
      );
      overlay.insert(_entry!);
    });
  }

  static Widget _tip(String title) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xff2b2b2b),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xfff2f2f2),
          fontFamily: 'Inter',
          fontFamilyFallback: <String>['packages/arcane_ui_flutter/Inter'],
          fontSize: 12,
          height: 1.3,
          fontWeight: FontWeight.w400,
          decoration: TextDecoration.none,
        ),
      ),
    ),
  );

  void hide() {
    _timer?.cancel();
    _timer = null;
    _entry
      ?..remove()
      ..dispose();
    _entry = null;
  }
}

/// Shows its [title] next to a mouse that rests on it, until the mouse presses.
class TitledRegion extends StatefulWidget {
  const TitledRegion({
    required this.title,
    required this.child,
    this.onlyCut = false,
    super.key,
  });
  final String title;
  final Widget child;

  /// Leaves the title away while the text inside has all its words.
  final bool onlyCut;

  @override
  State<TitledRegion> createState() => _TitledRegionState();
}

class _TitledRegionState extends State<TitledRegion> {
  final TitleTip _tip = TitleTip();

  @override
  void dispose() {
    _tip.hide();
    super.dispose();
  }

  static bool _isCut(RenderObject part) {
    if (part is RenderParagraph) return part.didExceedMaxLines;
    bool cut = false;
    part.visitChildren((RenderObject child) => cut = cut || _isCut(child));
    return cut;
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) {
      if (widget.onlyCut && !_isCut(context.findRenderObject()!)) return;
      _tip.show(context, widget.title);
    },
    onExit: (_) => _tip.hide(),
    child: Listener(onPointerDown: (_) => _tip.hide(), child: widget.child),
  );
}

/// One line that ends in an ellipsis where the room does. The whole [text], or
/// [title] in its place, stands next to a mouse that rests on a cut line.
class OneLine extends StatelessWidget {
  const OneLine(
    this.text, {
    this.title,
    this.style,
    this.textAlign,
    this.textDirection,
    super.key,
  });
  final String text;
  final String? title;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) => TitledRegion(
    title: title ?? text,
    onlyCut: true,
    child: Text(
      text,
      style: style,
      textAlign: textAlign,
      textDirection: textDirection,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  );
}

class _TipPlace extends SingleChildLayoutDelegate {
  const _TipPlace(this.at);
  final Offset at;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: constraints.maxWidth < 320 ? constraints.maxWidth : 320,
        maxHeight: constraints.maxHeight,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    at.dx.clamp(0, (size.width - childSize.width).clamp(0, size.width)),
    at.dy + childSize.height > size.height
        ? (at.dy - childSize.height - 32).clamp(0, size.height)
        : at.dy,
  );

  @override
  bool shouldRelayout(_TipPlace oldDelegate) => at != oldDelegate.at;
}
