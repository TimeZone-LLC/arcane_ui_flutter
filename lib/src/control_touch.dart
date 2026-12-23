import 'package:flutter/widgets.dart';

/// Tells the mark of a choice, or the text of a link, how its control is
/// touched. [focused] asks the mark to draw the keyboard ring itself, over the
/// [ground] its row lies on.
class ControlTouch extends InheritedWidget {
  const ControlTouch({
    required super.child,
    this.hover = false,
    this.held = false,
    this.focused = false,
    this.ground,
    super.key,
  });

  final bool hover, held, focused;

  /// Defaults to the page.
  final Color? ground;

  static ControlTouch? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ControlTouch>();

  @override
  bool updateShouldNotify(ControlTouch old) =>
      hover != old.hover ||
      held != old.held ||
      focused != old.focused ||
      ground != old.ground;
}
