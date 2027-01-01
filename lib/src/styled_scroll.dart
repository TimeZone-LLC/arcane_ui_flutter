import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' hide Flow;

/// Moves the content of a box that scrolls inside of a page.
class BoxScroll implements ScrollContext {
  BoxScroll(this.axis, this._context, this._vsync, ScrollPhysics physics) {
    position = ScrollPositionWithSingleContext(physics: physics, context: this);
  }
  final Axis axis;
  final BuildContext Function() _context;
  final TickerProvider _vsync;
  late final ScrollPositionWithSingleContext position;

  late final DragGestureRecognizer _recognizer = _makeRecognizer();
  bool _canDrag = false;
  bool get moves => _canDrag;
  Drag? _drag;
  ScrollHoldController? _hold;

  /// Whether a drag that has nothing left to move here stays with the box.
  bool _holds = false;

  /// A drag that starts at the end of the content belongs to a box around.
  bool _canFollow(double way) =>
      _holds ||
      (way > 0
          ? position.pixels > position.minScrollExtent + .5
          : position.pixels < position.maxScrollExtent - .5);

  DragGestureRecognizer _makeRecognizer() {
    final DragGestureRecognizer recognizer = axis == Axis.vertical
        ? _UprightDrag(_canFollow)
        : _LevelDrag(_canFollow);
    return recognizer
      ..onDown = (DragDownDetails details) {
        _hold = position.hold(() => _hold = null);
      }
      ..onStart = (DragStartDetails details) {
        _drag = position.drag(details, () => _drag = null);
      }
      ..onUpdate = (DragUpdateDetails details) {
        _drag?.update(details);
      }
      ..onEnd = (DragEndDetails details) {
        _drag?.end(details);
      }
      ..onCancel = () {
        _hold?.cancel();
        _drag?.cancel();
      };
  }

  static const Set<PointerDeviceKind> _fingers = <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.trackpad,
  };

  void handle(PointerEvent event, {required bool holds}) {
    _holds = holds;
    switch (event) {
      case PointerDownEvent():
        if (_canDrag) _recognizer.addPointer(event);
      case PointerPanZoomStartEvent():
        if (_canDrag) _recognizer.addPointerPanZoom(event);
      case PointerScrollEvent(:final Offset scrollDelta):
        final double delta = axis == Axis.vertical
            ? scrollDelta.dy
            : scrollDelta.dx;
        if (delta == 0 || !_canDrag) return;
        final double target = (position.pixels + delta).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
        if (target == position.pixels && !holds) return;
        GestureBinding.instance.pointerSignalResolver.register(
          event,
          (PointerSignalEvent _) => position.pointerScroll(delta),
        );
      case _:
    }
  }

  void dispose() {
    _recognizer.dispose();
    position.dispose();
  }

  @override
  BuildContext? get notificationContext => _context();
  @override
  BuildContext get storageContext => _context();
  @override
  TickerProvider get vsync => _vsync;
  @override
  AxisDirection get axisDirection =>
      axis == Axis.vertical ? AxisDirection.down : AxisDirection.right;
  @override
  double get devicePixelRatio => View.of(_context()).devicePixelRatio;
  @override
  void setIgnorePointer(bool value) {}
  @override
  void setCanDrag(bool value) => _canDrag = value;
  @override
  void setSemanticsActions(Set<SemanticsAction> actions) {}
  @override
  void saveOffset(double offset) {}
}

/// The scroll positions of one box, and the pointers that move them.
class BoxScrolls {
  BoxScrolls(this._context, this._vsync);
  final BuildContext Function() _context;
  final TickerProvider _vsync;
  final Map<Axis, BoxScroll> _scrolls = <Axis, BoxScroll>{};
  HeldScroll? _held;

  ViewportOffset make(Axis axis) => (_scrolls[axis] ??= BoxScroll(
    axis,
    _context,
    _vsync,
    ScrollConfiguration.of(_context()).getScrollPhysics(_context()),
  )).position;

  void handle(PointerEvent event, RenderStyledBox render) {
    Set<Axis> open = Axis.values.toSet();
    if (event is PointerDownEvent) {
      for (final Axis axis in FingerPans.begin(event, render)) {
        (_held ??= HeldScroll()).handle(event, axis);
      }
      open = FingerPans.of(event);
    }
    for (final Axis axis in open) {
      final bool isLevel = axis == Axis.horizontal;
      final Look look = render.look;
      final bool holds =
          (isLevel ? look.style.holdsScrollX : look.style.holdsScrollY) ??
          false;
      final BoxScroll? scroll = _scrolls[axis];
      if (scroll != null && scroll.moves) {
        scroll.handle(event, holds: holds);
      } else if (holds &&
          (isLevel ? look.overflowX : look.overflowY) !=
              a.BoxOverflow.visible) {
        (_held ??= HeldScroll()).handle(event, axis);
      }
    }
  }

  void dispose() {
    _held?.dispose();
    for (final BoxScroll scroll in _scrolls.values) {
      scroll.dispose();
    }
  }
}

class _UprightDrag extends VerticalDragGestureRecognizer {
  _UprightDrag(this.canFollow) : super(supportedDevices: BoxScroll._fingers);
  final bool Function(double way) canFollow;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      super.hasSufficientGlobalDistanceToAccept(
        pointerDeviceKind,
        deviceTouchSlop,
      ) &&
      canFollow(globalDistanceMoved);
}

class _LevelDrag extends HorizontalDragGestureRecognizer {
  _LevelDrag(this.canFollow) : super(supportedDevices: BoxScroll._fingers);
  final bool Function(double way) canFollow;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      super.hasSufficientGlobalDistanceToAccept(
        pointerDeviceKind,
        deviceTouchSlop,
      ) &&
      canFollow(globalDistanceMoved);
}

/// The directions in which a finger may move the page.
abstract final class FingerPans {
  static PointerDownEvent? _press;
  static Set<Axis> _open = Axis.values.toSet();

  /// Whether a box around the last finger follows it.
  static bool _drags = false;

  static bool isFinger(PointerEvent event) => switch (event.kind) {
    PointerDeviceKind.touch ||
    PointerDeviceKind.stylus ||
    PointerDeviceKind.invertedStylus => true,
    _ => false,
  };

  /// What the boxes from the innermost one to the next that scrolls agree on.
  static Set<Axis> of(PointerDownEvent event) =>
      isFinger(event) ? _open : Axis.values.toSet();

  /// Reads the boxes around [box], the innermost one under a finger. Returns
  /// the directions that nothing else keeps from the page.
  static Set<Axis> begin(PointerDownEvent event, RenderStyledBox box) {
    final PointerDownEvent press = BoxPointer.rawOf(event);
    if (!isFinger(event) || identical(press, _press)) return const <Axis>{};
    _press = press;
    _open = Axis.values.toSet();
    _drags = false;
    bool isWithin = true;
    for (RenderObject? at = box; at != null; at = at.parent) {
      if (at is! RenderStyledBox) continue;
      _drags = _drags || at.followsDrags;
      if (!isWithin) continue;
      final Look look = at.look;
      if (look.flow != Flow.inline) {
        switch (look.style.touchPanning ?? a.TouchPanning.auto) {
          case a.TouchPanning.auto:
            break;
          case a.TouchPanning.vertical:
            _open.remove(Axis.horizontal);
          case a.TouchPanning.horizontal:
            _open.remove(Axis.vertical);
          case a.TouchPanning.none:
            _open.clear();
        }
      }
      isWithin = !_scrolls(look.overflowX) && !_scrolls(look.overflowY);
    }
    return _drags ? const <Axis>{} : Axis.values.toSet().difference(_open);
  }

  static bool _scrolls(a.BoxOverflow overflow) =>
      overflow == a.BoxOverflow.auto || overflow == a.BoxOverflow.scroll;
}

/// Keeps a scroll from reaching the page over a box that holds it and has
/// nothing to scroll itself.
class HeldScroll {
  final Map<Axis, DragGestureRecognizer> _drags =
      <Axis, DragGestureRecognizer>{};

  DragGestureRecognizer _dragOf(Axis axis) => _drags[axis] ??=
      (axis == Axis.vertical
            ? VerticalDragGestureRecognizer(
                supportedDevices: BoxScroll._fingers,
              )
            : HorizontalDragGestureRecognizer(
                supportedDevices: BoxScroll._fingers,
              ))
        ..onStart = (DragStartDetails details) {};

  void handle(PointerEvent event, Axis axis) {
    switch (event) {
      case PointerDownEvent():
        _dragOf(axis).addPointer(event);
      case PointerPanZoomStartEvent():
        _dragOf(axis).addPointerPanZoom(event);
      case PointerScrollEvent(:final Offset scrollDelta):
        if ((axis == Axis.vertical ? scrollDelta.dy : scrollDelta.dx) == 0) {
          return;
        }
        GestureBinding.instance.pointerSignalResolver.register(
          event,
          (PointerSignalEvent _) {},
        );
      case _:
    }
  }

  void dispose() {
    for (final DragGestureRecognizer drag in _drags.values) {
      drag.dispose();
    }
  }
}

/// Scrolls [box] just as far as [target] needs to be seen.
void revealIn(
  RenderStyledBox box,
  RenderObject target,
  Rect? rect,
  Duration duration,
  Curve curve,
) {
  final Fragment fragment = box.fragment!;
  final Rect own = MatrixUtils.transformRect(
    target.getTransformTo(box),
    rect ?? target.paintBounds,
  );
  final Rect frame = Rect.fromLTRB(
    fragment.border.left,
    fragment.border.top,
    fragment.width - fragment.border.right,
    fragment.height - fragment.border.bottom,
  );
  final Rect seen = _within(
    frame,
    box.look,
    box.look.style.scrollPadding,
    frame.size,
  );
  final Rect wanted = target is RenderStyledBox
      ? _around(own, target.look, target.look.style.scrollMargin)
      : own;
  double step(double low, double high, double from, double to) {
    if (low >= from && high <= to) return 0;
    if (high - low > to - from) return low - from;
    return low < from ? low - from : high - to;
  }

  void move(ViewportOffset? offset, double by) {
    if (offset == null || by == 0) return;
    final double reach = switch (offset) {
      final ScrollPosition position => position.maxScrollExtent,
      _ => double.infinity,
    };
    offset.moveTo(
      (offset.pixels + by).clamp(0, reach),
      duration: duration,
      curve: curve,
    );
  }

  move(box.scrollX, step(wanted.left, wanted.right, seen.left, seen.right));
  move(box.scrollY, step(wanted.top, wanted.bottom, seen.top, seen.bottom));
}

Rect _within(Rect rect, Look look, a.Insets? insets, Size whole) =>
    insets == null
    ? rect
    : Rect.fromLTRB(
        rect.left + look.lengthOr(insets.left, whole.width),
        rect.top + look.lengthOr(insets.top, whole.height),
        rect.right - look.lengthOr(insets.right, whole.width),
        rect.bottom - look.lengthOr(insets.bottom, whole.height),
      );

Rect _around(Rect rect, Look look, a.Insets? insets) => insets == null
    ? rect
    : Rect.fromLTRB(
        rect.left - look.lengthOr(insets.left, null),
        rect.top - look.lengthOr(insets.top, null),
        rect.right + look.lengthOr(insets.right, null),
        rect.bottom + look.lengthOr(insets.bottom, null),
      );

/// Space that a box and its page keep free above a place that a link leads to.
double insetAbove(RenderStyledBox page, RenderObject target) =>
    page.look.lengthOr(page.look.style.scrollPadding?.top, page.size.height) +
    (target is RenderStyledBox
        ? target.look.lengthOr(target.look.style.scrollMargin?.top, null)
        : 0);

/// The same below one that comes into sight from there.
double insetBelow(RenderStyledBox page, RenderObject target) =>
    page.look.lengthOr(
      page.look.style.scrollPadding?.bottom,
      page.size.height,
    ) +
    (target is RenderStyledBox
        ? target.look.lengthOr(target.look.style.scrollMargin?.bottom, null)
        : 0);

const a.PageScrollbar _plainBars = a.PageScrollbar(thumb: a.Color(0x80808080));

/// Draws where a box inside a page has scrolled to.
void paintBars(RenderStyledBox box, Canvas canvas, Offset at) {
  if (!box.isScroller || box.isPage || box.look.around.coarsePointer) return;
  if (box.look.style.scrollbars == false) return;
  final Fragment fragment = box.fragment!;
  RenderStyledBox root = box;
  while (root.enclosing != null) {
    root = root.enclosing!;
  }
  final a.PageScrollbar bars = root.setup.bars ?? _plainBars;
  final double wide = bars.thin ? 8 : 12;
  final Rect frame = Rect.fromLTRB(
    at.dx + fragment.border.left,
    at.dy + fragment.border.top,
    at.dx + fragment.width - fragment.border.right,
    at.dy + fragment.height - fragment.border.bottom,
  );
  void paint(ViewportOffset? offset, {required bool isAcross}) {
    if (offset is! ScrollPosition || offset.maxScrollExtent <= 0) return;
    final Rect track = isAcross
        ? Rect.fromLTRB(
            frame.left,
            frame.bottom - wide,
            frame.right,
            frame.bottom,
          )
        : Rect.fromLTRB(
            frame.right - wide,
            frame.top,
            frame.right,
            frame.bottom,
          );
    final double room = isAcross ? track.width : track.height;
    final double whole = offset.maxScrollExtent + offset.viewportDimension;
    final double length = math.max(18, room * offset.viewportDimension / whole);
    final double start =
        (room - length) * (offset.pixels / offset.maxScrollExtent).clamp(0, 1);
    final Rect thumb = isAcross
        ? Rect.fromLTWH(track.left + start, track.top, length, wide)
        : Rect.fromLTWH(track.left, track.top + start, wide, length);
    Color ink(a.Color color) =>
        inkOf(color.lit(dark: box.look.around.night), box.look.text.color);
    final Color behind = ink(bars.track);
    if (behind.a > 0) canvas.drawRect(track, Paint()..color = behind);
    canvas.drawRRect(
      RRect.fromRectAndRadius(thumb.deflate(2), const Radius.circular(4)),
      Paint()..color = ink(bars.thumb),
    );
  }

  paint(box.scrollY, isAcross: false);
  paint(box.scrollX, isAcross: true);
}
