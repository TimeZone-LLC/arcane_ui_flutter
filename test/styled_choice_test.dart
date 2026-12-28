import 'dart:ui' show Tristate;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart' show TextButton;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

const List<a.SelectItem> _plans = <a.SelectItem>[
  a.SelectItem('s', text: 'Small'),
  a.SelectItem('m', text: 'Medium'),
  a.SelectItem('g', text: 'Gone', disabled: true),
  a.SelectItem('mx', text: 'Maximum'),
  a.SelectItem('Own'),
];

/// Holds what the reader has chosen.
class _Plans extends a.StatefulWidget {
  const _Plans(this.notes, {this.value, this.disabled = false, this.top = 0});
  final List<String> notes;
  final String? value;
  final bool disabled;
  final double top;

  @override
  a.State<_Plans> createState() => _PlansState();
}

class _PlansState extends a.State<_Plans> {
  late String? _value = widget.value;

  @override
  a.Widget build(a.BuildContext context) => a.StyledSelect(
    id: 'plans',
    items: _plans,
    value: _value,
    placeholder: 'Pick a plan',
    disabled: widget.disabled,
    semantics: const a.BoxSemantics(label: 'Plan'),
    onChanged: (String value) {
      widget.notes.add(value);
      setState(() => _value = value);
    },
    onFocus: (bool has) => widget.notes.add(has ? 'in' : 'out'),
    styles: <a.BoxStyle>[
      a.BoxStyle(
        display: a.BoxDisplay.block,
        width: const a.Length.px(160),
        height: const a.Length.px(30),
        margin: a.Insets.only(top: a.Length.px(widget.top)),
      ),
    ],
  );
}

void main() {
  setUpAll(loadThemeFonts);

  final List<String> notes = <String>[];
  setUp(notes.clear);

  Future<void> click(WidgetTester tester, Offset at) async {
    await tester.tapAt(at, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) =>
      click(tester, areaOf(tester, 'plans').center);

  Finder row(String text) => find.widgetWithText(TextButton, text);

  /// The row that the arrow keys have reached.
  String? marked(WidgetTester tester) => <String>[
    for (final TextButton button in tester.widgetList<TextButton>(
      find.byType(TextButton),
    ))
      if (button.focusNode!.hasPrimaryFocus)
        tester
            .widgetList<Text>(
              find.descendant(
                of: find.byWidget(button),
                matching: find.byType(Text),
              ),
            )
            .first
            .data!,
  ].firstOrNull;

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  testWidgets('a click opens the list and another one chooses', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[_Plans(notes, value: 'm')]);
    await open(tester);
    expect(find.byType(TextButton), findsNWidgets(5));
    expect(marked(tester), 'Medium');
    final Rect list = tester.getRect(row('Small'));
    expect(list.top, greaterThan(areaOf(tester, 'plans').bottom));
    await click(tester, tester.getCenter(row('Gone')));
    expect(find.byType(TextButton), findsNWidgets(5));
    await click(tester, tester.getCenter(row('Maximum')));
    expect(find.byType(TextButton), findsNothing);
    expect(notes, <String>['in', 'mx']);
  });

  testWidgets('a click beside the list closes it', (WidgetTester tester) async {
    await pumpBoxes(tester, <a.Widget>[_Plans(notes, value: 'm')]);
    await open(tester);
    await click(tester, const Offset(390, 10));
    expect(find.byType(TextButton), findsNothing);
    expect(notes, <String>['in']);
  });

  testWidgets('the list opens upwards where there is more room', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[_Plans(notes, value: 'm', top: 240)]);
    await open(tester);
    expect(
      tester.getRect(row('Own')).bottom,
      lessThan(areaOf(tester, 'plans').top),
    );
  });

  testWidgets('the keys open the list, walk through it and choose', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      _Plans(notes, value: 'm'),
    ]);
    window.focus('plans');
    await tester.pump();
    await press(tester, LogicalKeyboardKey.space);
    expect(marked(tester), 'Medium');
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(marked(tester), 'Maximum');
    await press(tester, LogicalKeyboardKey.end);
    expect(marked(tester), 'Own');
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(marked(tester), 'Own');
    await press(tester, LogicalKeyboardKey.home);
    expect(marked(tester), 'Small');
    await press(tester, LogicalKeyboardKey.keyM);
    expect(marked(tester), 'Medium');
    await press(tester, LogicalKeyboardKey.keyM);
    expect(marked(tester), 'Maximum');
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(TextButton), findsNothing);
    expect(notes, <String>['in']);
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.arrowUp);
    await press(tester, LogicalKeyboardKey.enter);
    expect(notes, <String>['in', 's']);
    // Letters choose also while the list is closed.
    await press(tester, LogicalKeyboardKey.keyO);
    expect(find.byType(TextButton), findsNothing);
    expect(notes, <String>['in', 's', 'Own']);
  });

  testWidgets('one without a value shows its placeholder', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    SemanticsData told() =>
        find.semantics.byLabel('Plan').evaluate().single.getSemanticsData();
    await pumpBoxes(tester, <a.Widget>[_Plans(notes)]);
    expect(told().value, 'Pick a plan');
    expect(told().flagsCollection.isButton, isTrue);
    expect(told().flagsCollection.isExpanded, Tristate.isFalse);
    await open(tester);
    expect(marked(tester), 'Small');
    await press(tester, LogicalKeyboardKey.enter);
    expect(told().value, 'Small');
    handle.dispose();
  });

  testWidgets('a disabled one stays closed', (WidgetTester tester) async {
    await pumpBoxes(tester, <a.Widget>[
      _Plans(notes, value: 'm', disabled: true),
    ]);
    await open(tester);
    expect(find.byType(TextButton), findsNothing);
    expect(notes, isEmpty);
  });

  testWidgets('its label takes the focus there', (WidgetTester tester) async {
    await pumpBoxes(tester, <a.Widget>[
      const a.StyledBox(
        id: 'label',
        labelFor: 'plans',
        children: <a.Widget>[a.TextRun('Plan')],
      ),
      _Plans(notes, value: 'm'),
    ]);
    await click(tester, areaOf(tester, 'label').center);
    expect(find.byType(TextButton), findsNothing);
    expect(notes, <String>['in']);
  });

  testWidgets('Escape in the list leaves the dialog around it open', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        tag: a.BoxTag.dialog,
        onDismiss: () => notes.add('dismiss'),
        children: <a.Widget>[_Plans(notes, value: 'm')],
      ),
    ]);
    expect(notes, <String>['in']);
    await open(tester);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(TextButton), findsNothing);
    expect(notes, <String>['in']);
    await press(tester, LogicalKeyboardKey.escape);
    expect(notes, <String>['in', 'dismiss']);
  });

  testWidgets('the list is dark on a dark page', (WidgetTester tester) async {
    for (final bool dark in const <bool>[false, true]) {
      await pumpPage(
        tester,
        a.StyledPage(
          style: plainStyle,
          dark: dark,
          child: _Plans(notes, value: 'm'),
        ),
      );
      await open(tester);
      final Pixels pixels = await pixelsOf(tester);
      final Offset end = tester.getRect(row('Small')).centerRight;
      final double light = pixels.at(end.dx - 12, end.dy).computeLuminance();
      expect(light, dark ? lessThan(.1) : greaterThan(.9));
      await press(tester, LogicalKeyboardKey.escape);
    }
  });
}
