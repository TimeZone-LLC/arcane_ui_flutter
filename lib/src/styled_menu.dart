import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_scroll.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Asks a styled box for its menu with a right press or a long one.
class BoxAsk {
  LongPressGestureRecognizer? _hold;
  EagerGestureRecognizer? _press;
  static PointerDownEvent? _taken;

  void handle(
    PointerDownEvent event,
    a.ValueChanged<a.PointerSpot> onMenu,
    RenderStyledBox box,
  ) {
    final PointerDownEvent press = BoxPointer.rawOf(event);
    if (press == _taken || RenderStyledBox.hitsText) return;
    if (FingerPans.isFinger(event)) {
      _taken = press;
      (_hold ??= LongPressGestureRecognizer(debugOwner: box))
        ..onLongPress = (() => onMenu(_spotOf(press)))
        ..addPointer(event);
    } else if (event.buttons == kSecondaryButton) {
      _taken = press;
      // The text of the page would select a word and open a menu of its own.
      (_press ??= EagerGestureRecognizer(
        allowedButtonsFilter: (int buttons) => buttons == kSecondaryButton,
      )).addPointer(event);
      onMenu(_spotOf(press));
    }
  }

  static a.PointerSpot _spotOf(PointerEvent press) => a.PointerSpot(
    press.position.dx,
    press.position.dy,
    at: press.timeStamp,
    touch: FingerPans.isFinger(press),
  );

  void dispose() {
    _hold?.dispose();
    _press?.dispose();
  }
}

/// Where the keys ask for the menu of [box]: at what has the focus in it, or
/// null if [event] does not ask or something over the page has the focus.
a.PointerSpot? menuSpotOf(
  KeyEvent event,
  RenderStyledBox box,
  TextDirection direction,
) {
  final LogicalKeyboardKey key = event.logicalKey;
  final bool asks =
      key == LogicalKeyboardKey.contextMenu ||
      key == LogicalKeyboardKey.f10 && HardwareKeyboard.instance.isShiftPressed;
  if (!asks || event is! KeyDownEvent || isTyping) return null;
  final RenderObject? control = FocusManager.instance.primaryFocus?.context
      ?.findRenderObject();
  RenderObject? node = control;
  while (node != null && node != box) {
    node = node.parent;
  }
  if (node == null || control is! RenderBox) return null;
  final Offset at = control.localToGlobal(
    direction == TextDirection.rtl
        ? control.size.bottomRight(Offset.zero)
        : control.size.bottomLeft(Offset.zero),
  );
  return a.PointerSpot(at.dx, at.dy, at: event.timeStamp);
}
