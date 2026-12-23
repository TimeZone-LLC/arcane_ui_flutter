import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/month_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(
  WidgetTester tester,
  a.ArcaneTheme theme, {
  bool rtl = false,
  DateTime? min,
  a.ArcaneCalendar? calendar,
}) async {
  final a.Widget month =
      calendar ??
      a.ArcaneCalendar(
        selected: DateTime(2026, 4, 24),
        disabledDates: (DateTime day) => day.day == 10,
        minDate: min,
        onSelect: (DateTime _) {},
      );
  await tester.pumpWidget(
    ArcaneApp(
      key: UniqueKey(),
      services: a.PlatformServices(),
      child: a.Theme(
        data: theme,
        child: rtl
            ? a.ArcaneDirection(
                value: a.ArcaneDirectionValue.rtl,
                children: <a.Widget>[month],
              )
            : month,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The day with the focus, or the month arrow as its turn.
Object? _focused() {
  final MonthButton? button = FocusManager.instance.primaryFocus?.context
      ?.findAncestorWidgetOfExactType<MonthCell>()
      ?.button;
  if (button == null) return null;
  return button.day ? '${button.date!.month}/${button.date!.day}' : button.turn;
}

Future<Object?> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
  return _focused();
}

/// Tab steps from before the month until the focus leaves it.
Future<List<Object>> _tabbed(WidgetTester tester) async {
  final List<Object> met = <Object>[];
  for (int i = 0; i < 12; i++) {
    final Object? at = await _press(tester, LogicalKeyboardKey.tab);
    if (at == null && met.isNotEmpty || met.contains(at)) break;
    if (at != null) met.add(at);
  }
  return met;
}

Future<void> _enter(WidgetTester tester) async {
  for (int i = 0; i < 12 && _focused() is! String; i++) {
    await _press(tester, LogicalKeyboardKey.tab);
  }
}

void main() {
  for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
    testWidgets('a month in ${theme.name} takes one tab stop for its days', (
      WidgetTester tester,
    ) async {
      await _show(tester, theme);
      final List<Object> met = await _tabbed(tester);
      expect(met.whereType<String>(), <String>['4/24']);
      expect(met, containsAll(<int>[-1, 1]));
    });
  }

  testWidgets('keys move between the days and turn the month', (
    WidgetTester tester,
  ) async {
    await _show(tester, a.ArcaneTheme.studio);
    await _enter(tester);
    expect(_focused(), '4/24');
    const LogicalKeyboardKey left = LogicalKeyboardKey.arrowLeft;
    const LogicalKeyboardKey right = LogicalKeyboardKey.arrowRight;
    expect(await _press(tester, left), '4/23');
    expect(await _press(tester, right), '4/24');
    expect(await _press(tester, LogicalKeyboardKey.arrowUp), '4/17');
    expect(
      await _press(tester, LogicalKeyboardKey.arrowUp),
      '4/3',
      reason: 'a day that cannot be chosen is stepped over',
    );
    expect(await _press(tester, LogicalKeyboardKey.home), '3/29');
    expect(find.text('March 2026'), findsOneWidget);
    expect(await _press(tester, LogicalKeyboardKey.pageDown), '4/29');
    expect(find.text('April 2026'), findsOneWidget);
    expect(await _press(tester, LogicalKeyboardKey.home), '4/26');
    expect(await _press(tester, LogicalKeyboardKey.end), '5/2');
    expect(await _press(tester, LogicalKeyboardKey.pageUp), '4/2');
    expect(await _press(tester, LogicalKeyboardKey.arrowDown), '4/9');
  });

  testWidgets('a day keeps the focus in a new theme', (
    WidgetTester tester,
  ) async {
    final a.PlatformServices services = a.PlatformServices();
    Future<void> put(a.ArcaneTheme theme) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Theme(
            data: theme,
            child: a.ArcaneCalendar(
              selected: DateTime(2026, 4, 24),
              onSelect: (DateTime _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await put(a.ArcaneTheme.knowledgeBase);
    await _enter(tester);
    await _press(tester, LogicalKeyboardKey.arrowLeft);
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await put(theme);
      expect(_focused(), '4/23', reason: theme.name);
    }
  });

  testWidgets('a month without a family takes the same keys', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      a.ArcaneTheme.studio.preferences(highContrast: true),
      calendar: a.ArcaneCalendar(
        selected: DateTime(2026, 4, 24),
        showToday: false,
        onSelect: (DateTime _) {},
      ),
    );
    final List<Object> met = await _tabbed(tester);
    expect(met.whereType<String>(), <String>['4/24']);
    expect(met, containsAll(<int>[-1, 1]));
    await _enter(tester);
    expect(_focused(), '4/24');
    expect(await _press(tester, LogicalKeyboardKey.arrowUp), '4/17');
    expect(await _press(tester, LogicalKeyboardKey.home), '4/12');
    expect(await _press(tester, LogicalKeyboardKey.end), '4/18');
    expect(await _press(tester, LogicalKeyboardKey.arrowUp), '4/11');
    expect(await _press(tester, LogicalKeyboardKey.arrowUp), '4/4');
    expect(await _press(tester, LogicalKeyboardKey.home), '3/29');
    expect(await _press(tester, LogicalKeyboardKey.pageDown), '4/29');
  });

  testWidgets('the days run the other way from right to left', (
    WidgetTester tester,
  ) async {
    await _show(tester, a.ArcaneTheme.studio, rtl: true);
    await _enter(tester);
    expect(await _press(tester, LogicalKeyboardKey.arrowLeft), '4/25');
    expect(await _press(tester, LogicalKeyboardKey.arrowRight), '4/24');
  });

  testWidgets('a month without a free day hands the focus to its arrow', (
    WidgetTester tester,
  ) async {
    await _show(tester, a.ArcaneTheme.studio, min: DateTime(2026, 4, 20));
    await _enter(tester);
    expect(await _press(tester, LogicalKeyboardKey.pageUp), -1);
  });

  testWidgets('the stop follows the focus and then a new choice', (
    WidgetTester tester,
  ) async {
    Future<void> select(DateTime day) => tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Theme(
          data: a.ArcaneTheme.studio,
          child: a.ArcaneCalendar(selected: day, onSelect: (DateTime _) {}),
        ),
      ),
    );
    await select(DateTime(2026, 4, 24));
    await _enter(tester);
    await _press(tester, LogicalKeyboardKey.arrowLeft);
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    await _enter(tester);
    expect(_focused(), '4/23');
    FocusManager.instance.primaryFocus!.unfocus();
    await select(DateTime(2026, 4, 8));
    await tester.pumpAndSettle();
    await _enter(tester);
    expect(_focused(), '4/8');
  });
}
