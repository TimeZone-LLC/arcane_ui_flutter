import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderEditable, SemanticsData;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

const a.BoxStyle _box = a.BoxStyle(
  width: a.Length.px(240),
  padding: a.Insets.all(a.Length.px(6)),
  fonts: <String>['Hack'],
  fontSize: a.Length.px(13),
  leading: 1.5,
);
const a.BoxStyle _tall = a.BoxStyle(height: a.Length.px(120));

const a.Color _red = a.Color(0xffff0000);

EditableTextState _editor(WidgetTester tester) =>
    tester.state<EditableTextState>(find.byType(EditableText));
RenderEditable _letters(WidgetTester tester) => _editor(tester).renderEditable;

/// The letters that have a look of their own, in order.
List<(String, TextStyle)> _looks(WidgetTester tester) {
  final List<(String, TextStyle)> found = <(String, TextStyle)>[];
  _letters(tester).text!.visitChildren((InlineSpan span) {
    if (span case TextSpan(:final String text, :final TextStyle style)) {
      found.add((text, style));
    }
    return true;
  });
  return found;
}

Future<void> _key(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool shift = false,
}) async {
  if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key);
  if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.pumpAndSettle();
}

a.Widget _reading(a.ArcaneDirectionValue direction, a.Widget child) =>
    a.ArcaneDirection(value: direction, children: <a.Widget>[child]);

/// Keeps the text that its field reports, as an app does.
class _Bench extends a.StatefulWidget {
  const _Bench(this.first, this.build);
  final String first;
  final a.Widget Function(String text, a.ValueChanged<String> set) build;

  @override
  a.State<_Bench> createState() => _BenchState();
}

class _BenchState extends a.State<_Bench> {
  late String _text = widget.first;

  @override
  a.Widget build(a.BuildContext context) =>
      widget.build(_text, (String next) => setState(() => _text = next));
}

void main() {
  setUpAll(loadThemeFonts);

  final List<String> notes = <String>[];
  setUp(notes.clear);

  testWidgets('keeps what is typed over an older text of the app', (
    WidgetTester tester,
  ) async {
    Future<void> show(String text) => pumpBoxes(tester, <a.Widget>[
      a.CaretField(id: 'field', text: text, onChanged: (a.CaretText _) {}),
    ]);
    await show('a');
    await tester.enterText(find.byType(EditableText), 'ab');
    await tester.enterText(find.byType(EditableText), 'abc');
    await show('a');
    expect(_editor(tester).textEditingValue.text, 'abc');
    await show('ab');
    expect(_editor(tester).textEditingValue.text, 'abc');
    await show('Undone');
    expect(_editor(tester).textEditingValue.text, 'Undone');
  });

  testWidgets('reports the caret after each change and move, with its place', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    a.BoxArea? last;
    await pumpBoxes(tester, <a.Widget>[
      a.CaretField(
        id: 'field',
        control: control,
        text: 'say',
        onChanged: (a.CaretText now) => notes.add('text ${now.text}'),
        onCaret: (a.CaretText now, a.BoxArea? area) {
          notes.add('caret ${now.anchor}-${now.caret}');
          last = area;
        },
        styles: const <a.BoxStyle>[_box],
      ),
    ]);
    control.select(3);
    await tester.pumpAndSettle();
    expect(notes, <String>['caret 3-3']);
    final Rect box = areaOf(tester, 'field');
    final double letter = (last!.left - box.left - 6) / 3;
    expect(last!.top, closeTo(box.top + 6, 1));
    expect(last!.height, 20);

    notes.clear();
    await tester.enterText(find.byType(EditableText), 'say hi');
    await tester.pumpAndSettle();
    expect(notes, <String>['text say hi', 'caret 6-6']);
    expect(last!.left, closeTo(box.left + 6 + letter * 6, 1.5));

    notes.clear();
    await _key(tester, LogicalKeyboardKey.arrowLeft, shift: true);
    expect(notes, <String>['caret 6-5']);
    expect(control.value!.selected, 'i');
    expect(control.area!.left, last!.left);
  });

  testWidgets('writes a text and its selection in one step', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    await pumpBoxes(tester, <a.Widget>[
      _Bench(
        'make it bold',
        (String text, a.ValueChanged<String> set) => a.CaretField(
          control: control,
          text: text,
          onChanged: (a.CaretText now) {
            notes.add('text ${now.text}');
            set(now.text);
          },
          onCaret: (a.CaretText now, _) =>
              notes.add('caret ${now.anchor}-${now.caret}'),
          styles: const <a.BoxStyle>[_box],
        ),
      ),
    ]);
    control.select(8, caret: 12);
    await tester.pumpAndSettle();
    notes.clear();
    control.edit(control.value!.wrap('<b>', '</b>'));
    await tester.pumpAndSettle();
    expect(notes, <String>['text make it <b>bold</b>', 'caret 11-15']);
    expect(_editor(tester).widget.focusNode.hasFocus, isTrue);
    expect(control.value!.selected, 'bold');
  });

  testWidgets('colors the letters without moving them', (
    WidgetTester tester,
  ) async {
    const String text = 'AVAV fi To';
    final a.CaretControl control = a.CaretControl();
    List<double> places() => <double>[
      for (int i = 0; i <= text.length; i++) control.areaAt(i)!.left,
    ];
    a.CaretField field(List<a.CaretInk> inks, List<a.CaretMark> marks) =>
        a.CaretField(
          control: control,
          text: text,
          inks: inks,
          marks: marks,
          styles: const <a.BoxStyle>[
            _box,
            a.BoxStyle(fonts: <String>['Inter']),
          ],
        );
    await pumpBoxes(tester, <a.Widget>[
      field(const <a.CaretInk>[], const <a.CaretMark>[]),
    ]);
    final List<double> before = places();
    await pumpBoxes(tester, <a.Widget>[
      field(
        const <a.CaretInk>[
          a.CaretInk(1, 3, color: _red, strong: true),
          a.CaretInk(6, 7, ground: a.Color(0xff00ff00)),
        ],
        const <a.CaretMark>[a.CaretMark(8, 10, 'Not a word', tone: _red)],
      ),
    ]);
    expect(places(), before);
    final List<(String, TextStyle)> looks = _looks(tester);
    expect(looks.map(((String, TextStyle) it) => it.$1), <String>[
      'VA',
      'i',
      'To',
    ]);
    expect(looks[0].$2.color, const Color(0xffff0000));
    expect(looks[0].$2.shadows, hasLength(1));
    expect(looks[1].$2.background!.color, const Color(0xff00ff00));
    expect(looks[2].$2.decorationStyle, TextDecorationStyle.wavy);
  });

  testWidgets('puts a tab on the stops of a browser', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    await pumpBoxes(tester, <a.Widget>[
      a.CaretField(
        control: control,
        text: '\tx\nab\tx\nabcd\tx\n        x',
        multiline: true,
        styles: const <a.BoxStyle>[_box],
      ),
    ]);
    double at(int offset) => control.areaAt(offset)!.left;
    // Eight spaces stand where two tabs lead to.
    final double start = at(0), eight = at(23);
    expect(at(1), closeTo(start + (eight - start) / 2, 1));
    expect(at(6), closeTo(start + (eight - start) / 2, 1));
    expect(at(13), closeTo(eight, 1));
  });

  testWidgets('ends its lines the same way for every file', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    await pumpBoxes(tester, <a.Widget>[
      _Bench(
        'one\r\ntwo',
        (String text, a.ValueChanged<String> set) => a.CaretField(
          control: control,
          text: text,
          multiline: true,
          onChanged: (a.CaretText now) {
            notes.add(now.text);
            set(now.text);
          },
          styles: const <a.BoxStyle>[_box],
        ),
      ),
    ]);
    expect(control.value!.text, 'one\ntwo');
    await tester.enterText(find.byType(EditableText), 'one\r\ntwo\r\nthree');
    await tester.pumpAndSettle();
    expect(notes, <String>['one\ntwo\nthree']);
  });

  testWidgets('hands each key to the app first', (WidgetTester tester) async {
    await pumpBoxes(tester, <a.Widget>[
      a.CaretField(
        text: 'ab',
        autofocus: true,
        onKey: (a.KeyPress press) {
          notes.add(press.key.name);
          return press.key == a.BoxKey.arrowRight;
        },
        onSubmitted: (String text) => notes.add('sent $text'),
        styles: const <a.BoxStyle>[_box],
      ),
    ]);
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(_editor(tester).textEditingValue.selection.extentOffset, 0);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(notes, <String>['arrowRight', 'enter', 'sent ab']);
  });

  testWidgets('keeps out of what an input method puts together', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      _Bench(
        '',
        (String text, a.ValueChanged<String> set) => a.CaretField(
          text: text.toUpperCase(),
          autofocus: true,
          onKey: (a.KeyPress press) {
            notes.add(press.key.name);
            return true;
          },
          onChanged: (a.CaretText now) => set(now.text),
          styles: const <a.BoxStyle>[_box],
        ),
      ),
    ]);
    await tester.pumpAndSettle();
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'ni',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      ),
    );
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.enter);
    expect(notes, isEmpty);
    expect(_editor(tester).textEditingValue.text, 'ni');
    expect(_looks(tester).single.$2.decoration, TextDecoration.underline);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'ni!',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    await tester.pumpAndSettle();
    expect(_editor(tester).textEditingValue.text, 'NI!');
  });

  testWidgets('takes typed words and those of the app back again', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    await pumpBoxes(tester, <a.Widget>[
      _Bench(
        'one',
        (String text, a.ValueChanged<String> set) => a.CaretField(
          control: control,
          text: text,
          onChanged: (a.CaretText now) => set(now.text),
          styles: const <a.BoxStyle>[_box],
        ),
      ),
    ]);
    control.select(3);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    control.edit(control.value!.insert(' two'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(control.value!.text, 'one two');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await _key(tester, LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(control.value!.text, 'one');
  });

  testWidgets('goes to a line before the field is on screen', (
    WidgetTester tester,
  ) async {
    final String text = <String>[
      for (int i = 1; i <= 200; i++) 'line $i ${'x' * 80}',
    ].join('\n');
    final a.CaretControl control = a.CaretControl()..goTo(120, column: 6);
    await pumpBoxes(tester, <a.Widget>[
      a.CaretField(
        id: 'code',
        control: control,
        text: text,
        multiline: true,
        wraps: false,
        gutter: const a.CaretGutter(
          ink: a.Color(0xff808080),
          active: a.Color(0xff000000),
          ground: a.Color(0xffeeeeee),
          flags: <int, a.Color>{119: _red},
        ),
        styles: const <a.BoxStyle>[_box, _tall],
      ),
    ]);
    await tester.pumpAndSettle();
    expect(control.value!.line, 119);
    final Rect box = areaOf(tester, 'code');
    final a.BoxArea area = control.area!;
    expect(area.top + area.height / 2, closeTo(box.center.dy, 12));
    expect(box.height, 120);
    // The dot of the line stands beside it.
    final Pixels pixels = await pixelsOf(tester);
    expect(
      pixels.at(box.left + 6 + 9.5, area.top + area.height / 2),
      closeTo8(const Color(0xffff0000)),
    );
    // The end of a long line comes into sight, the start leaves it.
    control.select(control.value!.caret + 80);
    await tester.pumpAndSettle();
    expect(control.area!.left, lessThan(box.right));
    expect(control.areaAt(control.value!.caret - 80), isNull);
  });

  for (final a.ArcaneDirectionValue direction
      in a.ArcaneDirectionValue.values) {
    testWidgets('draws the lines in sight in their colors, ${direction.name}', (
      WidgetTester tester,
    ) async {
      final a.CaretControl control = a.CaretControl();
      final String long = List<String>.filled(30, 'ab').join(' ');
      await pumpBoxes(tester, <a.Widget>[
        _reading(
          direction,
          a.CaretField(
            id: 'code',
            control: control,
            text: 'ab\n\t$long ab\nab',
            multiline: true,
            wraps: false,
            lineInks: (int line, String text) => <a.CaretInk>[
              if (line == 1) a.CaretInk(0, text.length, color: _red),
            ],
            styles: const <a.BoxStyle>[_box, _tall],
          ),
        ),
      ]);
      final Rect box = areaOf(tester, 'code');
      Future<Set<int>> redLines() async {
        final Pixels pixels = await pixelsOf(tester);
        return <int>{
          for (double y = box.top + 6; y < box.top + 66; y++)
            for (double x = box.left + 6; x < box.right - 6; x++)
              if (pixels.at(x, y) case final Color ink
                  when ink.r > .8 && ink.g < .4)
                (y - box.top - 6) ~/ 20,
        };
      }

      expect(await redLines(), <int>{1});
      // The last word of the longest line stays in its line.
      control.select(4 + long.length + 3);
      await tester.pumpAndSettle();
      expect(await redLines(), <int>{1});
      final a.BoxArea end = control.area!;
      final Pixels pixels = await pixelsOf(tester);
      expect(<double>[
        for (double x = end.left - 16; x < end.left + 16; x += .5)
          pixels.at(x.clamp(box.left, box.right - 1), end.top + 12).g,
      ], contains(lessThan(.4)));
    });
  }

  testWidgets('grows from its least to its most lines', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    a.CaretField field(String text) => a.CaretField(
      id: 'field',
      control: control,
      text: text,
      multiline: true,
      minLines: 2,
      maxLines: 4,
      styles: const <a.BoxStyle>[_box],
    );
    for (final (String text, int lines) in <(String, int)>[
      ('a', 2),
      ('a\nb\nc', 3),
      ('a\nb\nc\nd\ne\nf', 4),
    ]) {
      await pumpBoxes(tester, <a.Widget>[field(text)]);
      expect(
        areaOf(tester, 'field').height,
        12 + lines * 20,
        reason: '$lines lines',
      );
    }
  });

  testWidgets('finds the letter under a pointer', (WidgetTester tester) async {
    await pumpBoxes(tester, <a.Widget>[
      a.CaretField(
        id: 'field',
        text: 'abc',
        onPoint: (int? at, a.BoxArea? area) => notes.add('$at'),
        styles: const <a.BoxStyle>[_box],
      ),
    ]);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    final Rect box = areaOf(tester, 'field');
    await mouse.addPointer(location: box.centerLeft + const Offset(10, 0));
    await mouse.moveTo(box.centerLeft + const Offset(18, 0));
    await tester.pump();
    await mouse.moveTo(box.centerRight - const Offset(20, 0));
    await tester.pump();
    expect(notes, <String>['0', '1', 'null']);
  });

  testWidgets('says what is wrong at the caret', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final a.CaretControl control = a.CaretControl();
    await pumpBoxes(tester, <a.Widget>[
      a.CaretField(
        control: control,
        text: 'a b',
        semantics: const a.BoxSemantics(label: 'Rule'),
        marks: const <a.CaretMark>[a.CaretMark(2, 3, 'No such b', tone: _red)],
        styles: const <a.BoxStyle>[_box],
      ),
    ]);
    control.select(3);
    await tester.pumpAndSettle();
    SemanticsData said() =>
        tester.getSemantics(find.byType(EditableText)).getSemanticsData();
    final SemanticsData field = said();
    expect(field.label, 'Rule');
    expect(field.hint, 'No such b');
    expect(field.value, 'a b');
    control.select(0);
    await tester.pumpAndSettle();
    expect(said().hint, '');
    handle.dispose();
  });

  testWidgets('keeps the order of code on a page from right to left', (
    WidgetTester tester,
  ) async {
    final a.CaretControl control = a.CaretControl();
    await pumpBoxes(tester, <a.Widget>[
      _reading(
        a.ArcaneDirectionValue.rtl,
        a.CaretField(
          id: 'field',
          control: control,
          text: '#ff',
          reading: a.BoxReading.leftToRight,
          styles: const <a.BoxStyle>[_box],
        ),
      ),
    ]);
    expect(control.areaAt(0)!.left, lessThan(control.areaAt(3)!.left));
    expect(
      control.areaAt(3)!.left,
      closeTo(areaOf(tester, 'field').right - 6, 3),
    );
    expect(_editor(tester).widget.textDirection, TextDirection.ltr);
  });

  testWidgets('reads a text from the side of its first letter', (
    WidgetTester tester,
  ) async {
    for (final (String text, bool mirrored) in const <(String, bool)>[
      ('12 שלום!', false),
      ('abc!', true),
    ]) {
      final a.CaretControl control = a.CaretControl();
      await pumpBoxes(tester, <a.Widget>[
        _reading(
          mirrored ? a.ArcaneDirectionValue.rtl : a.ArcaneDirectionValue.ltr,
          a.CaretField(
            id: 'field',
            control: control,
            text: text,
            reading: a.BoxReading.ofText,
            styles: const <a.BoxStyle>[_box],
          ),
        ),
      ]);
      expect(
        _editor(tester).widget.textDirection,
        mirrored ? TextDirection.ltr : TextDirection.rtl,
      );
      // It stands at the side where the page begins.
      final Rect frame = areaOf(tester, 'field');
      final double start = control.areaAt(0)!.left;
      final double end = control.areaAt(text.length)!.left;
      expect(end, closeTo(mirrored ? frame.right - 6 : frame.left + 6, 3));
      expect(start < end, mirrored);
    }
  });
}
