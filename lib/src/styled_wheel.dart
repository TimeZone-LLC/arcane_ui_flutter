import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';

/// Offers the turns of a wheel to the boxes around the pointer, from the
/// innermost one outward, before anything there scrolls.
abstract final class WheelTurns {
  static PointerEvent? _seen;

  /// Meant for the first box that sees [event]. The others change nothing.
  static void offer(PointerEvent event, RenderStyledBox box) {
    if (event is! PointerScrollEvent && event is! PointerPanZoomStartEvent) {
      return;
    }
    final PointerEvent raw = event.original ?? event;
    if (identical(raw, _seen)) return;
    _seen = raw;
    if (event is PointerPanZoomStartEvent) {
      if (_follows(box)) _WheelPan(box).addPointerPanZoom(event);
    } else if (event is PointerScrollEvent &&
        _tell(box, event, event.scrollDelta)) {
      GestureBinding.instance.pointerSignalResolver.register(
        event,
        (PointerSignalEvent _) {},
      );
    }
  }

  static Iterable<a.WheelHandler> _handlersAround(RenderStyledBox box) sync* {
    for (RenderObject? at = box; at != null; at = at.parent) {
      if (at is RenderStyledBox && at.onWheel != null) yield at.onWheel!;
    }
  }

  static bool _follows(RenderStyledBox box) => _handlersAround(box).isNotEmpty;

  static bool _tell(
    RenderStyledBox box,
    PointerEvent event,
    Offset way, {
    bool pinches = false,
  }) {
    if (!box.attached || way == Offset.zero) return false;
    final a.HeldKeys held = heldKeys;
    final a.WheelTurn turn = a.WheelTurn(
      x: event.position.dx,
      y: event.position.dy,
      across: way.dx,
      down: way.dy,
      keys: a.HeldKeys(
        shift: held.shift,
        control: held.control || pinches,
        alt: held.alt,
        meta: held.meta,
      ),
    );
    return _handlersAround(box).any((a.WheelHandler tell) => tell(turn));
  }
}

/// Two fingers on a trackpad. Who uses their first step has all of them, and
/// else the page scrolls.
class _WheelPan extends OneSequenceGestureRecognizer {
  _WheelPan(this.box)
    : super(
        supportedDevices: const <PointerDeviceKind>{PointerDeviceKind.trackpad},
      );
  final RenderStyledBox box;
  double _scale = 1;
  bool _isMine = false;

  @override
  void addAllowedPointerPanZoom(PointerPanZoomStartEvent event) {
    super.addAllowedPointerPanZoom(event);
    startTrackingPointer(event.pointer, event.transform);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerPanZoomEndEvent) {
      if (!_isMine) resolve(GestureDisposition.rejected);
      stopTrackingPointer(event.pointer);
      return;
    }
    if (event is! PointerPanZoomUpdateEvent) return;
    final bool pinches = event.scale != _scale;
    // As far as a browser makes it.
    final Offset way = pinches
        ? Offset(0, -100 * math.log(event.scale / _scale))
        : -event.panDelta;
    if (way == Offset.zero) return;
    _scale = event.scale;
    final bool used = WheelTurns._tell(box, event, way, pinches: pinches);
    if (_isMine) return;
    _isMine = used;
    resolve(used ? GestureDisposition.accepted : GestureDisposition.rejected);
    if (!used) stopTrackingPointer(event.pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) => dispose();

  @override
  String get debugDescription => 'wheel over a box';
}
