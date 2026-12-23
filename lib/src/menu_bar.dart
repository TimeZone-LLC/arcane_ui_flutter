import 'package:flutter/widgets.dart';

/// The triggers of a menu bar, so that the left and right arrows go from one
/// menu to the next.
class MenuBarKeys extends StatefulWidget {
  final Widget child;
  const MenuBarKeys({required this.child, super.key});

  static MenuBarKeysState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BarScope>()?.bar;

  @override
  State<MenuBarKeys> createState() => MenuBarKeysState();
}

class MenuBarKeysState extends State<MenuBarKeys> {
  /// How each trigger opens its menu.
  final Map<FocusNode, VoidCallback> menus = <FocusNode, VoidCallback>{};

  /// Focuses the trigger [step] places from the one at [from], around the ends
  /// of the bar, and [open]s its menu.
  void turn(FocusNode from, int step, {required bool open}) {
    final List<FocusNode> triggers = ReadingOrderTraversalPolicy()
        .sortDescendants(<FocusNode>[
          for (final FocusNode node in menus.keys)
            if (node.canRequestFocus) node,
        ], from)
        .toList();
    final FocusNode next =
        triggers[(triggers.indexOf(from) + step) % triggers.length];
    next.requestFocus();
    if (open) menus[next]!();
  }

  @override
  Widget build(BuildContext context) => _BarScope(this, child: widget.child);
}

class _BarScope extends InheritedWidget {
  final MenuBarKeysState bar;
  const _BarScope(this.bar, {required super.child});

  @override
  bool updateShouldNotify(_BarScope old) => bar != old.bar;
}
