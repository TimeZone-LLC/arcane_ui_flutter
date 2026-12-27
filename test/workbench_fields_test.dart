import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart';
import 'package:arcane_ui_flutter/testing.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart'
    show EditableText, EditableTextState, RichText, SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

final a.ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// Keeps a value that its control changes.
class _Kept<T> extends a.StatefulWidget {
  const _Kept(this.first, this.build);
  final T first;
  final a.Widget Function(T value, a.ValueChanged<T> set) build;

  @override
  a.State<_Kept<T>> createState() => _KeptState<T>();
}

class _KeptState<T> extends a.State<_Kept<T>> {
  late T _value = widget.first;

  @override
  a.Widget build(a.BuildContext context) =>
      widget.build(_value, (T next) => setState(() => _value = next));
}

Future<void> _show(WidgetTester tester, a.Widget child) async {
  await pumpPage(
    tester,
    WorkPage(
      theme: _theme,
      child: a.StyledBox(
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            display: a.BoxDisplay.flex,
            direction: a.FlexDirection.column,
            height: a.Length.px(600),
            padding: a.Insets.all(a.Length.px(20)),
          ),
        ],
        children: <a.Widget>[child],
      ),
    ),
    size: const Size(1000, 600),
  );
  await tester.pumpAndSettle();
}

Future<void> _key(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  LogicalKeyboardKey? held,
}) async {
  if (held != null) await tester.sendKeyDownEvent(held);
  await tester.sendKeyEvent(key);
  if (held != null) await tester.sendKeyUpEvent(held);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadThemeFonts);

  /// Runs with the small controls of a desktop.
  void testDesk(String name, WidgetTesterCallback body) =>
      testWidgets(name, (WidgetTester tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        try {
          await body(tester);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });

  testDesk('a number steps with the arrow keys', (WidgetTester tester) async {
    double? value;
    await _show(
      tester,
      _Kept<double?>(
        4,
        (double? now, a.ValueChanged<double?> set) => WorkNumber(
          id: 'n',
          label: 'Height',
          value: now,
          max: 20,
          onChanged: (double? next) {
            value = next;
            set(next);
          },
        ),
      ),
    );
    await tester.tapAt(areaOf(tester, 'n').center);
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(value, 5);
    await _key(
      tester,
      LogicalKeyboardKey.arrowUp,
      held: LogicalKeyboardKey.shiftLeft,
    );
    expect(value, 15);
    await tester.enterText(find.byType(EditableText), '2,5');
    await tester.pumpAndSettle();
    expect(value, 2.5);
  });

  testDesk('a choice moves with the arrow keys', (WidgetTester tester) async {
    final List<String> chosen = <String>[];
    await _show(
      tester,
      _Kept<String>(
        'x',
        (String now, a.ValueChanged<String> set) => WorkChoice<String>(
          id: 'axis',
          label: 'Axis',
          value: now,
          options: const <WorkOption<String>>[
            WorkOption<String>('x', 'X'),
            WorkOption<String>('y', 'Y'),
          ],
          onChanged: (String next) {
            chosen.add(next);
            set(next);
          },
        ),
      ),
    );
    final Rect all = areaOf(tester, 'axis');
    expect(all.height, 28);
    await tester.tapAt(all.centerLeft + const Offset(12, 0));
    await _key(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(chosen, <String>['y', 'x']);
  });

  testDesk('a color is picked in a panel at its swatch', (
    WidgetTester tester,
  ) async {
    a.Color? color;
    await _show(
      tester,
      _Kept<a.Color?>(
        const a.Color(0xff00ff00),
        (a.Color? now, a.ValueChanged<a.Color?> set) => WorkColor(
          id: 'c',
          label: 'Tint',
          value: now,
          alpha: true,
          swatches: const <WorkSwatch>[WorkSwatch(a.Color(0xff123456))],
          onChanged: (a.Color? next) {
            color = next;
            set(next);
          },
        ),
      ),
    );
    final Rect field = areaOf(tester, 'c');
    await tester.tapAt(field.centerLeft - const Offset(12, 0));
    await tester.pumpAndSettle();
    expect(find.byType(EditableText), findsNWidgets(2));
    // The focus is on the area, whose arrow keys change the color at once.
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(color, isNotNull);
    expect(color, isNot(const a.Color(0xff00ff00)));
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(EditableText), findsOneWidget);
  });

  testDesk('a suggestion takes the place of the word', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    String text = '';
    await _show(
      tester,
      _Kept<String>('a + no', (String now, a.ValueChanged<String> set) {
        text = now;
        final String word = now.split(' ').last;
        return WorkSuggest<String>(
          label: 'Names',
          word: word,
          at: () => control.area,
          matches: <WorkMatch<String>>[
            for (final String name in const <String>['noise', 'normal'])
              if (name.startsWith(word)) WorkMatch<String>(name, name),
          ],
          onChosen: (String name) {
            final a.CaretText at = control.value!;
            control.edit(at.replace(at.caret - word.length, at.caret, name));
          },
          builder: (a.KeyHandler onKey, a.BoxSemantics semantics) => WorkText(
            label: 'Rule',
            value: now,
            control: control,
            autofocus: true,
            onKey: onKey,
            semantics: semantics,
            onChanged: set,
          ),
        );
      }),
    );
    await tester.enterText(find.byType(EditableText), 'a + no');
    control.select(6);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'a + nor');
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.enter);
    expect(text, 'a + normal');
    expect(control.value!.caret, text.length);
  });

  testDesk('code indents, finds, and lets the focus go', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    String text = '';
    await _show(
      tester,
      _Kept<String>('one\ntwo\none', (String now, a.ValueChanged<String> set) {
        text = now;
        return WorkCode(
          label: 'Script',
          control: control,
          text: now,
          autofocus: true,
          onChanged: set,
        );
      }),
    );
    await _key(tester, LogicalKeyboardKey.tab);
    expect(text, '  one\ntwo\none');
    await _key(
      tester,
      LogicalKeyboardKey.keyF,
      held: LogicalKeyboardKey.controlLeft,
    );
    expect(find.byType(EditableText), findsNWidgets(2));
    await tester.enterText(
      find.byWidgetPredicate(
        (Object it) => it is EditableText && it.focusNode.hasFocus,
      ),
      'one',
    );
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.enter);
    expect(control.value!.selected, 'one');
    await _key(tester, LogicalKeyboardKey.escape);
    final EditableTextState code = tester.state<EditableTextState>(
      find.byType(EditableText),
    );
    expect(code.widget.focusNode.hasFocus, isTrue);
  });

  testWidgets('a value that arrives later leaves the letters in their order', (
    WidgetTester tester,
  ) async {
    final Map<String, a.Widget Function(String, a.ValueChanged<String>)>
    fields = <String, a.Widget Function(String, a.ValueChanged<String>)>{
      'words': (String text, a.ValueChanged<String> hear) =>
          WorkText(value: text, onChanged: hear),
      'search': (String text, a.ValueChanged<String> hear) =>
          WorkSearch(label: 'Search', value: text, onChanged: hear),
      'input': (String text, a.ValueChanged<String> hear) =>
          a.TextInput(value: text, onChanged: hear),
    };
    for (final MapEntry<
          String,
          a.Widget Function(String, a.ValueChanged<String>)
        >(
          :String key,
          :value,
        )
        in fields.entries) {
      final List<String> waits = <String>[];
      late a.ValueChanged<(int, String)> set;
      await _show(
        tester,
        _Kept<(int, String)>((0, 'a'), (
          (int, String) now,
          a.ValueChanged<(int, String)> hand,
        ) {
          set = hand;
          return a.StyledBox(
            children: <a.Widget>[
              value(now.$2, (String next) {
                waits.add(next);
                hand((now.$1 + 1, now.$2));
              }),
            ],
          );
        }),
      );
      EditableTextState editor() =>
          tester.state<EditableTextState>(find.byType(EditableText));
      await tester.showKeyboard(find.byType(EditableText));
      for (final String text in <String>['ab', 'abc', 'abcd']) {
        tester.testTextInput.enterText(text);
        await tester.pump();
        expect(editor().textEditingValue.text, text, reason: key);
      }
      for (final String stored in waits.toList()) {
        set((9, stored));
        await tester.pump();
        expect(editor().textEditingValue.text, 'abcd', reason: key);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('controls of one row have the same letters under a finger', (
    WidgetTester tester,
  ) async {
    void nothing([Object? _]) {}
    final Map<String, a.Widget> controls = <String, a.Widget>{
      'button': a.Button(
        label: 'Preset',
        size: a.ButtonSize.sm,
        onPressed: nothing,
      ),
      'select': a.ArcaneSelect(
        options: const <a.ArcaneSelectOption>[
          a.ArcaneSelectOption(label: 'All', value: 'all'),
        ],
        value: 'all',
        onChanged: nothing,
      ),
      'combobox': a.ArcaneCombobox<int>(
        options: const <a.ComboboxOption<int>>[
          a.ComboboxOption<int>(value: 0, label: 'English'),
        ],
        value: 0,
        onChanged: nothing,
      ),
      'date': a.ArcaneDatePicker(onChanged: nothing),
      'text': a.TextInput(value: 'Text', onChanged: nothing),
      'switch': a.ToggleSwitch(value: true, label: '', onChanged: nothing),
      'toggles': a.ArcaneToggleGroup(
        items: <a.ToggleGroupItem>[a.ToggleGroupItem.text('a', label: 'Low')],
        value: 'a',
        onChanged: nothing,
      ),
      'message': a.ArcaneAlert.info(
        action: a.Button(
          label: 'Show',
          size: a.ButtonSize.sm,
          onPressed: nothing,
        ),
      ),
      'foot': a.StyledBox(
        tag: a.BoxTag.footer,
        children: <a.Widget>[
          a.Button(
            label: 'Problems',
            size: a.ButtonSize.sm,
            onPressed: nothing,
          ),
        ],
      ),
    };
    for (final MapEntry<String, a.Widget>(:String key, :a.Widget value)
        in controls.entries) {
      await _show(tester, value);
      final Set<double?> sizes = <double?>{
        for (final RichText text in tester.widgetList<RichText>(
          find.byType(RichText),
        ))
          if (text.text.toPlainText().contains(RegExp('[A-Za-z]{2}')))
            text.text.style?.fontSize,
        for (final EditableText text in tester.widgetList<EditableText>(
          find.byType(EditableText),
        ))
          text.style.fontSize,
      };
      // The foot of a page and a message have the type of their words.
      final double letters = switch (key) {
        'foot' => 12,
        'message' => 13,
        _ => 16,
      };
      expect(sizes, <double?>{letters}, reason: key);
    }
  });

  testDesk('the name of a setting keeps its words whole', (
    WidgetTester tester,
  ) async {
    Future<(Rect, Rect, Rect, Rect)> row(double width, String label) async {
      await _show(
        tester,
        a.StyledBox(
          styles: <a.BoxStyle>[a.BoxStyle(width: a.Length.px(width))],
          children: <a.Widget>[
            WorkProperties(
              children: <a.Widget>[
                WorkProperty(
                  id: 'row',
                  label: label,
                  tip: 'How large it is.',
                  onReset: () {},
                  control: const a.StyledBox(
                    id: 'control',
                    styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(120))],
                  ),
                  tools: const <a.Widget>[
                    a.StyledBox(
                      id: 'tool',
                      styles: <a.BoxStyle>[
                        a.BoxStyle(
                          width: a.Length.px(20),
                          height: a.Length.px(20),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
      return (
        areaOf(tester, 'row'),
        styledBoxesIn(tester.binding.rootElement!)
            .firstWhere((PlacedBox box) => box.text == label)
            .rect!,
        areaOf(tester, 'control'),
        areaOf(tester, 'tool'),
      );
    }

    var (Rect whole, Rect name, Rect control, Rect tool) = await row(
      700,
      'Text size',
    );
    final double line = name.height;
    expect(
      control.left - whole.left,
      closeTo(12 + (whole.width - 34) * .4 + 10, 1),
    );
    // The tools stand beside the first line of a tall control.
    expect(tool.center.dy - control.top, closeTo(14, .6));

    (whole, name, control, tool) = await row(360, 'Schaltflächenbeschriftung');
    expect(name.height, closeTo(line, 1));
    expect(control.width, greaterThan(110));
    expect(control.right, lessThanOrEqualTo(whole.right));

    (whole, name, control, tool) = await row(
      330,
      'Hauptmenüschaltflächenbeschriftung',
    );
    expect(name.height, closeTo(line, 1));
    expect(name.right, lessThanOrEqualTo(whole.right));
    expect(control.top, greaterThanOrEqualTo(name.bottom));

    (whole, name, control, tool) = await row(330, 'Hauptmenü' * 6);
    expect(name.height, greaterThan(line * 1.5));
    expect(name.right, lessThanOrEqualTo(whole.right));
  });

  testWidgets('a long name in a select stays in one line and has a tip', (
    WidgetTester tester,
  ) async {
    const String long = 'Mining and building in the northern mountains';
    await _show(
      tester,
      a.StyledBox(
        styles: const <a.BoxStyle>[a.BoxStyle(width: a.Length.px(160))],
        children: <a.Widget>[
          a.ArcaneSelect(
            ariaLabel: 'Preset',
            fullWidth: true,
            value: long,
            options: const <a.ArcaneSelectOption>[
              a.ArcaneSelectOption(label: long, value: long),
            ],
            onChanged: (_) {},
          ),
          a.ArcaneCombobox<String>(
            ariaLabel: 'Preset',
            value: long,
            options: const <a.ComboboxOption<String>>[
              a.ComboboxOption<String>(label: long, value: long),
            ],
            onChanged: (_) {},
          ),
          a.ArcaneCombobox<String>(
            ariaLabel: 'Preset',
            placeholder: 'Choose what the players do',
            options: const <a.ComboboxOption<String>>[],
            onChanged: (_) {},
          ),
          a.ArcaneSelect(
            ariaLabel: 'Preset',
            fullWidth: true,
            value: 'Short',
            options: const <a.ArcaneSelectOption>[
              a.ArcaneSelectOption(label: 'Short', value: 'Short'),
            ],
            onChanged: (_) {},
          ),
        ],
      ),
    );
    final double line = tester.getSize(find.text('Short')).height;
    // No list has the words of a prompt, so it shows them all.
    expect(
      tester.getSize(find.text('Choose what the players do')).height,
      greaterThan(line * 1.5),
    );
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: const Offset(700, 500));
    addTearDown(mouse.removePointer);
    expect(find.text(long), findsNWidgets(2));
    for (int i = 0; i < 2; i++) {
      final Finder words = find.text(long).at(i);
      expect(tester.getSize(words).height, lessThan(line * 1.5));
      await mouse.moveTo(tester.getCenter(words));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text(long), findsNWidgets(3));
      await mouse.moveTo(const Offset(700, 500));
      await tester.pump();
      expect(find.text(long), findsNWidgets(2));
    }
    await mouse.moveTo(tester.getCenter(find.text('Short')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Short'), findsOneWidget);
  });
}
