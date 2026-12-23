import 'package:arcane_ui/calendar_face.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The month a key asked for: its day, the way past days that cannot be
/// chosen, and how many months may still turn on the way.
typedef _Goal = ({DateTime day, int step, int turns});

/// A month takes one tab stop. The arrows, Home, End and the Page keys move
/// between its days and turn to the next month at its edge.
class MonthFocus extends StatefulWidget {
  final Widget child;
  const MonthFocus({required this.child, super.key});

  @override
  State<MonthFocus> createState() => _MonthFocusState();
}

class _MonthFocusState extends State<MonthFocus> {
  final Set<_MonthCellState> _cells = <_MonthCellState>{};

  /// The day that had the focus last, until another day is chosen.
  DateTime? _last;
  DateTime? _chosen;
  _Goal? _goal;

  /// The cell of a [day] in this month.
  _MonthCellState? _cell(DateTime day) => _cells
      .where((_MonthCellState cell) => cell.inside && cell.button.date == day)
      .firstOrNull;

  bool _stops(_MonthCellState cell) {
    final DateTime? last = _last;
    final bool kept = last != null && _cell(last)?.widget.press != null;
    return cell.inside && cell.button.date == (kept ? last : _chosen);
  }

  void _settle(_MonthCellState cell) {
    if (cell.button.tabStop && cell.button.date != _chosen) {
      _chosen = cell.button.date;
      _last = null;
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final HardwareKeyboard keys = HardwareKeyboard.instance;
    if (event is KeyUpEvent ||
        keys.isAltPressed ||
        keys.isControlPressed ||
        keys.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    final MonthButton? focused = _cells
        .where(
          (_MonthCellState cell) =>
              cell.button.day && cell._node.hasPrimaryFocus,
        )
        .firstOrNull
        ?.button;
    final DateTime? from = focused?.date;
    if (focused == null || from == null) return KeyEventResult.ignored;
    final int column = focused.column;
    final int right = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    DateTime on(int days) => from.add(Duration(days: days));
    DateTime turned(int months) => DateTime.utc(
      from.year,
      from.month + months,
      from.day.clamp(
        1,
        DateTime.utc(from.year, from.month + months + 1, 0).day,
      ),
    );
    final (DateTime, int)? move = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => (on(-right), -right),
      LogicalKeyboardKey.arrowRight => (on(right), right),
      LogicalKeyboardKey.arrowUp => (on(-7), -7),
      LogicalKeyboardKey.arrowDown => (on(7), 7),
      LogicalKeyboardKey.home => (on(-column), 1),
      LogicalKeyboardKey.end => (on(6 - column), -1),
      LogicalKeyboardKey.pageUp => (turned(-1), -1),
      LogicalKeyboardKey.pageDown => (turned(1), 1),
      _ => null,
    };
    if (move == null) return KeyEventResult.ignored;
    _goal = null;
    _seek((day: move.$1, step: move.$2, turns: 2));
    return KeyEventResult.handled;
  }

  void _seek(_Goal goal) {
    DateTime day = goal.day;
    _MonthCellState? found = _cell(day);
    while (found != null && found.widget.press == null) {
      day = day.add(Duration(days: goal.step));
      found = _cell(day);
    }
    if (found != null) return found._node.requestFocus();
    final DateTime shown = _cells
        .firstWhere((_MonthCellState cell) => cell.inside)
        .button
        .date!;
    final int turn = day.isBefore(shown) ? -1 : 1;
    final _MonthCellState? arrow = _cells
        .where((_MonthCellState cell) => cell.button.turn == turn)
        .firstOrNull;
    if (arrow == null || arrow.widget.press == null) return;
    if (goal.turns == 0) return arrow._node.requestFocus();
    _goal = (day: day, step: goal.step, turns: goal.turns - 1);
    arrow.widget.press!();
  }

  /// The owner may answer a turned month after a few frames.
  void _turned() {
    final _Goal? goal = _goal;
    if (goal == null) return;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted || !identical(goal, _goal)) return;
      _goal = null;
      final FocusNode? now = FocusManager.instance.primaryFocus;
      if (now is FocusScopeNode || now is _CellNode) _seek(goal);
    });
  }

  /// A new theme may build the days anew while one of them has the focus.
  void _replaced() =>
      WidgetsBinding.instance.addPostFrameCallback((Duration _) {
        final DateTime? last = _last;
        if (mounted && last != null) _cell(last)?._node.requestFocus();
      });

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: _key,
    child: _MonthScope(this, child: widget.child),
  );
}

class _MonthScope extends InheritedWidget {
  final _MonthFocusState month;
  const _MonthScope(this.month, {required super.child});

  @override
  bool updateShouldNotify(_MonthScope old) => month != old.month;
}

class _CellNode extends FocusNode {
  final _MonthCellState cell;
  _CellNode(this.cell);

  @override
  bool get skipTraversal => super.skipTraversal || cell.skipped;

  // Focus writes back what it reads here, which would hold the first answer.
  @override
  set skipTraversal(bool _) {}
}

/// A day or an arrow of a [MonthFocus].
class MonthCell extends StatefulWidget {
  final MonthButton button;
  final VoidCallback? press;
  final Widget Function(FocusNode node) builder;
  const MonthCell(this.button, this.press, this.builder, {super.key});

  @override
  State<MonthCell> createState() => _MonthCellState();
}

class _MonthCellState extends State<MonthCell> {
  late final FocusNode _node = _CellNode(this)..addListener(_focused);
  _MonthFocusState? _month;

  MonthButton get button => widget.button;

  /// A day of the month on show, not one of its neighbors.
  bool get inside => button.day && !button.outside;
  bool get skipped => button.day && _month != null && !_month!._stops(this);

  void _focused() {
    if (button.day && _node.hasPrimaryFocus) _month?._last = button.date;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _month?._cells.remove(this);
    _month = context.dependOnInheritedWidgetOfExactType<_MonthScope>()?.month
      ?.._cells.add(this)
      .._settle(this);
  }

  @override
  void didUpdateWidget(MonthCell old) {
    super.didUpdateWidget(old);
    _month?._settle(this);
    if (button.date != old.button.date) _month?._turned();
  }

  @override
  void deactivate() {
    if (button.day && _node.hasPrimaryFocus) _month?._replaced();
    super.deactivate();
  }

  @override
  void dispose() {
    _month?._cells.remove(this);
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_node);
}
