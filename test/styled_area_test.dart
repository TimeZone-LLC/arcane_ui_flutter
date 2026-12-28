import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  final List<String> notes = <String>[];
  setUp(notes.clear);

  a.StyledField area({
    String? value,
    int lines = 3,
    int? maxLength,
    a.BoxStyle style = const a.BoxStyle(),
  }) => a.StyledField(
    id: 'area',
    lines: lines,
    value: value,
    maxLength: maxLength,
    placeholder: 'What is it\nabout?',
    onChanged: notes.add,
    onSubmitted: (String text) => notes.add('sent $text'),
    styles: <a.BoxStyle>[
      const a.BoxStyle(width: a.Length.px(200)),
      style,
    ],
    placeholderStyle: const a.BoxStyle(color: a.Color(0xffff0000)),
  );

  EditableTextState editor(WidgetTester tester) =>
      tester.state<EditableTextState>(find.byType(EditableText));

  String shown(WidgetTester tester) => editor(tester).textEditingValue.text;

  Future<void> take(WidgetTester tester) async {
    await tester.tapAt(areaOf(tester, 'area').center);
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('a text on several lines stays as high as it asks', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[area()]);
    expect(areaOf(tester, 'area').size, const Size(200, 72));
    await tester.enterText(find.byType(EditableText), '1\n2\n3\n4\n5');
    await tester.pump();
    expect(areaOf(tester, 'area').size, const Size(200, 72));
    expect(notes, <String>['1\n2\n3\n4\n5']);
  });

  testWidgets('enter begins a new line and sends nothing', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[area(value: 'one')]);
    await take(tester);
    expect(editor(tester).widget.textInputAction, TextInputAction.newline);
    expect(editor(tester).widget.keyboardType, TextInputType.multiline);
    await tester.testTextInput.receiveAction(TextInputAction.newline);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(notes, isEmpty);
  });

  testWidgets('code gives it the focus and leaves the caret alone', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      area(value: 'one\ntwo'),
    ]);
    window.focus('area');
    await tester.pump();
    final TextEditingValue text = editor(tester).textEditingValue;
    expect(editor(tester).widget.focusNode.hasFocus, isTrue);
    expect(text.selection.isCollapsed, isTrue);
  });

  testWidgets('the box scrolls to the line that the reader types in', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      area(value: '1\n2\n3\n4\n5\n6'),
    ]);
    final a.PageScroll scroll = window.scrollOf('area')!;
    expect(scroll.maxY, 72);
    await take(tester);
    editor(tester).updateEditingValue(
      const TextEditingValue(
        text: '1\n2\n3\n4\n5\n6\n7',
        selection: TextSelection.collapsed(offset: 13),
      ),
    );
    await tester.pumpAndSettle();
    expect(scroll.maxY, 96);
    expect(scroll.y, 96);
    expect(window.scroll.y, 0);
  });

  testWidgets('long words of a line go on below it', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      area(
        lines: 2,
        value: 'Each plan runs on its own machine, so nothing slows it down',
        style: const a.BoxStyle(padding: a.Insets.all(a.Length.px(10))),
      ),
    ]);
    expect(areaOf(tester, 'area').height, 68);
    expect(window.scrollOf('area')!.maxY, 24);
  });

  testWidgets('the placeholder shows on its lines while there is no text', (
    WidgetTester tester,
  ) async {
    Future<bool> isRed(Rect area) async {
      final Pixels pixels = await pixelsOf(tester);
      for (double y = area.top; y < area.bottom; y++) {
        for (double x = area.left; x < area.right; x++) {
          final Color color = pixels.at(x, y);
          if (color.r > .9 && color.g < .5) return true;
        }
      }
      return false;
    }

    await pumpBoxes(tester, <a.Widget>[area()]);
    expect(await isRed(const Rect.fromLTWH(0, 0, 200, 24)), isTrue);
    expect(await isRed(const Rect.fromLTWH(0, 24, 200, 24)), isTrue);
    expect(await isRed(const Rect.fromLTWH(0, 48, 200, 24)), isFalse);
    await tester.enterText(find.byType(EditableText), 'x');
    await tester.pump();
    expect(await isRed(const Rect.fromLTWH(0, 0, 200, 72)), isFalse);
  });

  testWidgets('a field takes no more letters than it may have', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[area(value: 'abcd', maxLength: 6)]);
    await take(tester);
    void type(String text, int caret) => editor(tester).updateEditingValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: caret),
      ),
    );
    // Only what has just come in is cut, wherever it came in.
    type('abXYZcd', 5);
    await tester.pump();
    expect(shown(tester), 'abXYcd');
    expect(editor(tester).textEditingValue.selection.baseOffset, 4);
    type('abXYcd!', 7);
    await tester.pump();
    expect(shown(tester), 'abXYcd');
    // A longer text of the app stays and can become shorter.
    await pumpBoxes(tester, <a.Widget>[
      area(value: 'much too long', maxLength: 6),
    ]);
    expect(shown(tester), 'much too long');
    type('much too lon', 12);
    await tester.pump();
    expect(shown(tester), 'much too lon');
  });

  testWidgets('a field for an address asks for the keys of one', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, const <a.Widget>[
      a.StyledField(id: 'site', keypad: a.FieldKeypad.address),
    ]);
    expect(editor(tester).widget.keyboardType, TextInputType.url);
  });
}
