import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:flutter/widgets.dart';

/// Hears Escape for an open popup while the focus is elsewhere on its page,
/// before a drawer under the popup hears it.
class EscapeWatch {
  VoidCallback? _stop;

  /// Asks [onEscape] whether it takes the key, from now until [end].
  void start(BuildContext context, bool Function() onEscape) {
    end();
    _stop = context.getInheritedWidgetOfExactType<PageScope>()?.page.onKey(
      (a.KeyPress press) => press.key == a.BoxKey.escape && onEscape(),
    );
  }

  void end() {
    _stop?.call();
    _stop = null;
  }
}
