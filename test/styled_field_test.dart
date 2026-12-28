import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

const a.BoxStyle _frame = a.BoxStyle(
  display: a.BoxDisplay.block,
  width: a.Length.px(200),
  padding: a.Insets.all(a.Length.px(10)),
);

String _shown(WidgetTester tester) => tester
    .state<EditableTextState>(find.byType(EditableText))
    .textEditingValue
    .text;

bool _hasFocus(WidgetTester tester) => tester
    .state<EditableTextState>(find.byType(EditableText))
    .widget
    .focusNode
    .hasFocus;

/// Takes digits and nothing else.
class _Digits extends a.StatefulWidget {
  const _Digits();
  @override
  a.State<_Digits> createState() => _DigitsState();
}

class _DigitsState extends a.State<_Digits> {
  String _text = '12';
  @override
  a.Widget build(a.BuildContext context) => a.StyledField(
    id: 'field',
    value: _text,
    onChanged: (String next) =>
        setState(() => _text = next.replaceAll(RegExp('[^0-9]'), '')),
  );
}

void main() {
  setUpAll(loadThemeFonts);

  group('the clear button', () {
    final List<String> told = <String>[];
    setUp(told.clear);

    a.StyledField field({bool clearable = true, String value = 'abc'}) =>
        a.StyledField(
          id: 'field',
          type: a.TextInputType.search,
          clearable: clearable,
          value: value,
          onChanged: told.add,
          styles: const <a.BoxStyle>[_frame],
        );

    /// Whether anything is drawn at the end of the field.
    Future<bool> shows(WidgetTester tester) async {
      final Pixels pixels = await pixelsOf(tester);
      final Rect box = areaOf(tester, 'field');
      for (double x = box.right - 20; x < box.right - 10; x++) {
        for (double y = box.top + 6; y < box.bottom - 6; y++) {
          if (pixels.at(x, y) != const Color(0xffffffff)) return true;
        }
      }
      return false;
    }

    testWidgets('shows with the focus while there is text', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[field()]);
      expect(await shows(tester), isFalse);
      await tester.tapAt(
        areaOf(tester, 'field').centerLeft + const Offset(14, 0),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(await shows(tester), isTrue);
      await tester.enterText(find.byType(EditableText), '');
      await tester.pump();
      expect(await shows(tester), isFalse);
    });

    testWidgets('shows under a pointer', (WidgetTester tester) async {
      await pumpBoxes(tester, <a.Widget>[field()]);
      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: const Offset(300, 200));
      await mouse.moveTo(areaOf(tester, 'field').center);
      await tester.pump();
      expect(await shows(tester), isTrue);
      await mouse.moveTo(const Offset(300, 200));
      await tester.pump();
      expect(await shows(tester), isFalse);
    });

    testWidgets('empties the field and keeps the focus', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[field()]);
      final Rect box = areaOf(tester, 'field');
      await tester.tapAt(box.centerLeft + const Offset(14, 0));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tapAt(box.centerRight - const Offset(15, 0));
      await tester.pump();
      expect(told, <String>['']);
      expect(_shown(tester), '');
      expect(_hasFocus(tester), isTrue);
      expect(areaOf(tester, 'field'), box);
      // With no text the end of the field belongs to the text again.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tapAt(box.centerRight - const Offset(15, 0));
      await tester.pump();
      expect(told, <String>['']);
    });

    testWidgets('leaves the box and the start of the text alone', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[field(clearable: false)]);
      final Rect box = areaOf(tester, 'field');
      final Offset text = tester.getTopLeft(find.byType(EditableText));
      await tester.tapAt(box.centerRight - const Offset(15, 0));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(await shows(tester), isFalse);
      expect(told, isEmpty);
      await pumpBoxes(tester, <a.Widget>[field()]);
      expect(areaOf(tester, 'field'), box);
      expect(tester.getTopLeft(find.byType(EditableText)), text);
    });
  });

  group('a field', () {
    final List<String> notes = <String>[];
    setUp(notes.clear);

    a.StyledField field({
      String? value,
      bool readOnly = false,
      bool disabled = false,
      bool autofocus = false,
      a.TextInputType type = a.TextInputType.text,
      a.KeyHandler? onKey,
    }) => a.StyledField(
      id: 'field',
      value: value,
      type: type,
      placeholder: 'Your name',
      readOnly: readOnly,
      disabled: disabled,
      autofocus: autofocus,
      onChanged: (String text) => notes.add('changed $text'),
      onSubmitted: (String text) => notes.add('sent $text'),
      onFocus: (bool has) => notes.add('focus $has'),
      onKey: onKey,
      styles: const <a.BoxStyle>[_frame],
      placeholderStyle: const a.BoxStyle(color: a.Color(0xffff0000)),
    );

    testWidgets('keeps what the reader types and sends it on enter', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[field()]);
      await tester.enterText(find.byType(EditableText), 'Ada');
      expect(notes, <String>['focus true', 'changed Ada']);
      await pumpBoxes(tester, <a.Widget>[field()]);
      expect(_shown(tester), 'Ada');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(notes.last, 'sent Ada');
    });

    testWidgets('has its text selected by the focus, or keeps the caret', (
      WidgetTester tester,
    ) async {
      late a.PageWindow window;
      await pumpBoxes(tester, <a.Widget>[
        Peek((a.PageWindow found) => window = found),
        field(value: 'Ada'),
      ]);
      TextEditingValue shown() => tester
          .widget<EditableText>(find.byType(EditableText))
          .controller
          .value;
      Future<void> focus({required bool selects}) async {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        window.focus('field', selects: selects);
        await tester.pump();
      }

      await focus(selects: true);
      expect(shown().selection.textInside('Ada'), 'Ada');
      tester
          .widget<EditableText>(find.byType(EditableText))
          .controller
          .selection = const TextSelection.collapsed(
        offset: 1,
      );
      await focus(selects: false);
      expect(shown().selection, const TextSelection.collapsed(offset: 1));
      expect(notes.last, 'focus true');
    });

    testWidgets('keeps what is typed over an older text of the app', (
      WidgetTester tester,
    ) async {
      Future<void> show(String text) => pumpBoxes(tester, <a.Widget>[
        a.StyledField(id: 'field', value: text, onChanged: (String _) {}),
      ]);
      await show('a');
      await tester.enterText(find.byType(EditableText), 'ab');
      await tester.enterText(find.byType(EditableText), 'abc');
      await show('a');
      expect(_shown(tester), 'abc');
      await show('ab');
      expect(_shown(tester), 'abc');
      await show('Undone');
      expect(_shown(tester), 'Undone');
    });

    testWidgets('shows what the app makes of a text', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, const <a.Widget>[_Digits()]);
      await tester.enterText(find.byType(EditableText), '123x');
      await tester.pump();
      expect(_shown(tester), '123');
    });

    testWidgets('drops a text that the app refuses once it is left', (
      WidgetTester tester,
    ) async {
      Future<void> show() => pumpBoxes(tester, <a.Widget>[
        a.StyledField(id: 'field', value: '12', onChanged: (String _) {}),
      ]);
      await show();
      await tester.enterText(find.byType(EditableText), '12x');
      await show();
      expect(_shown(tester), '12x');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      await show();
      expect(_shown(tester), '12');
    });

    testWidgets('shows the text it is given', (WidgetTester tester) async {
      await pumpBoxes(tester, <a.Widget>[field(value: 'one')]);
      expect(_shown(tester), 'one');
      await pumpBoxes(tester, <a.Widget>[field(value: 'two')]);
      expect(_shown(tester), 'two');
      expect(notes, isEmpty);
    });

    testWidgets('offers its keys before it uses them', (
      WidgetTester tester,
    ) async {
      bool uses = true;
      await pumpBoxes(tester, <a.Widget>[
        field(
          value: 'x',
          onKey: (a.KeyPress press) {
            notes.add('key ${press.key.name}');
            return uses;
          },
        ),
      ]);
      await tester.tapAt(areaOf(tester, 'field').center);
      await tester.pump(const Duration(milliseconds: 400));
      notes.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(notes, <String>['key enter']);
      uses = false;
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(notes, <String>['key enter', 'key enter', 'sent x']);
    });

    testWidgets('takes no text when it is off or only to be read', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[field(value: 'a', disabled: true)]);
      await tester.tapAt(areaOf(tester, 'field').center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(notes, isEmpty);
      expect(_hasFocus(tester), isFalse);
      await pumpBoxes(tester, <a.Widget>[field(value: 'a', readOnly: true)]);
      await tester.tapAt(areaOf(tester, 'field').center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(notes, <String>['focus true']);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).readOnly,
        isTrue,
      );
    });

    testWidgets('takes the focus at once if it asks for it', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[field(autofocus: true)]);
      await tester.pump();
      expect(_hasFocus(tester), isTrue);
    });

    testWidgets('shows its hint in its own look until there is text', (
      WidgetTester tester,
    ) async {
      Future<bool> hasRed() async {
        final Pixels pixels = await pixelsOf(tester);
        final Rect box = areaOf(tester, 'field');
        for (double x = box.left; x < box.right; x++) {
          for (double y = box.top; y < box.bottom; y++) {
            final Color color = pixels.at(x, y);
            if (color.r > .9 && color.g < .3) return true;
          }
        }
        return false;
      }

      await pumpBoxes(tester, <a.Widget>[field()]);
      expect(await hasRed(), isTrue);
      await tester.enterText(find.byType(EditableText), 'Ada');
      await tester.pump();
      expect(await hasRed(), isFalse);
    });

    testWidgets('hides a password', (WidgetTester tester) async {
      await pumpBoxes(tester, <a.Widget>[
        field(value: 'secret', type: a.TextInputType.password),
      ]);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).obscureText,
        isTrue,
      );
    });
  });

  group('Up and Down on a page with words to select', () {
    /// Presses both keys in the field in the middle of [page].
    Future<(int, int)> press(WidgetTester tester, a.Widget page) async {
      await pumpBoxes(tester, <a.Widget>[
        const a.TextRun('Words to select'),
        page,
      ]);
      final EditableTextState editor = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      editor.widget.focusNode.requestFocus();
      await tester.pump();
      editor.userUpdateTextEditingValue(
        editor.textEditingValue.copyWith(
          selection: const TextSelection.collapsed(offset: 1),
        ),
        SelectionChangedCause.keyboard,
      );
      await tester.pump();
      int caret() => editor.textEditingValue.selection.extentOffset;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(tester.takeException(), isNull);
      final int below = caret();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(tester.takeException(), isNull);
      return (below, caret());
    }

    testWidgets('go to the ends of a line', (WidgetTester tester) async {
      expect(await press(tester, const a.StyledField(value: 'abc')), (3, 0));
    });

    testWidgets('go to the lines beside it', (WidgetTester tester) async {
      final (int below, int above) = await press(
        tester,
        a.CaretField(
          id: 'code',
          text: 'abc\nabc',
          multiline: true,
          onChanged: (a.CaretText _) {},
        ),
      );
      expect((below, above), (5, 1));
    });

    testWidgets('go through the fields of a theme', (
      WidgetTester tester,
    ) async {
      final (int below, int above) = await press(
        tester,
        const a.TextArea(value: 'abc\nabc'),
      );
      expect((below, above), (5, 1));
    });
  });
}
