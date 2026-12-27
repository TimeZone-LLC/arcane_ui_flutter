import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

const a.Color _red = a.Color(0xffff0000), _blue = a.Color(0xff0000ff);

a.BoxStyle _sized(double width, double height, [a.Color? color]) => a.BoxStyle(
  width: a.Length.px(width),
  height: a.Length.px(height),
  background: color,
);

void main() {
  setUpAll(loadThemeFonts);

  final List<String> notes = <String>[];
  setUp(notes.clear);

  /// A box called `at` in one that scrolls and cuts, with a layer beside it,
  /// and a box after them that would cover it.
  Future<void> show(
    WidgetTester tester, {
    double top = 20,
    double width = 80,
    double height = 40,
    bool spans = false,
    bool passThrough = false,
    a.FloatingPosition position = a.FloatingPosition.bottomStart,
  }) => pumpBoxes(tester, <a.Widget>[
    a.StyledBox(
      id: 'scroller',
      styles: <a.BoxStyle>[
        _sized(200, 100),
        const a.BoxStyle(
          overflowX: a.BoxOverflow.auto,
          overflowY: a.BoxOverflow.auto,
          position: a.BoxPosition.relative,
          layer: 0,
        ),
      ],
      children: <a.Widget>[
        a.StyledBox(styles: <a.BoxStyle>[_sized(10, top)]),
        a.StyledBox(id: 'at', styles: <a.BoxStyle>[_sized(100, 20)]),
        Peek((a.PageWindow window) => _window = window),
        a.AreaLayer(
          area: () => _window.areaOf('at'),
          position: position,
          spans: spans,
          passThrough: passThrough,
          child: a.StyledBox(
            id: 'layer',
            onTap: () => notes.add('layer'),
            styles: <a.BoxStyle>[_sized(width, height, _red)],
          ),
        ),
        a.StyledBox(styles: <a.BoxStyle>[_sized(10, 400)]),
      ],
    ),
    a.StyledBox(
      id: 'after',
      onTap: () => notes.add('after'),
      styles: <a.BoxStyle>[
        _sized(200, 100, _blue),
        const a.BoxStyle(position: a.BoxPosition.relative, layer: 5),
      ],
    ),
  ]);

  testWidgets('lies over the page and follows its place', (
    WidgetTester tester,
  ) async {
    await show(tester, top: 60);
    await tester.pumpAndSettle();
    final Rect at = areaOf(tester, 'at');
    expect(areaOf(tester, 'layer').topLeft, Offset(8, at.bottom + 4));
    // Its lower half reaches out of the box that scrolls, over the next one.
    final Pixels pixels = await pixelsOf(tester);
    expect(pixels.at(20, 115), closeTo8(const Color(0xffff0000)));
    expect(pixels.at(20, 135), closeTo8(const Color(0xff0000ff)));
    await tester.tapAt(const Offset(20, 115));
    expect(notes, <String>['layer']);

    _window.scrollOf('scroller')!.moveTo(y: 30);
    await tester.pumpAndSettle();
    expect(areaOf(tester, 'layer').top, at.bottom + 4 - 30);
  });

  testWidgets('changes sides and never leaves the window', (
    WidgetTester tester,
  ) async {
    await show(tester, position: a.FloatingPosition.topStart, height: 60);
    await tester.pumpAndSettle();
    expect(areaOf(tester, 'layer').top, 44);
    await show(tester, width: 390);
    await tester.pumpAndSettle();
    final Rect wide = areaOf(tester, 'layer');
    expect(wide.left, greaterThanOrEqualTo(8));
    expect(wide.right, lessThanOrEqualTo(400));
  });

  testWidgets('lets the pointer through as a hint', (
    WidgetTester tester,
  ) async {
    await show(tester, top: 60, passThrough: true);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 115));
    expect(notes, <String>['after']);
  });

  testWidgets('hides while its place is out of sight', (
    WidgetTester tester,
  ) async {
    a.BoxArea? area;
    await pumpBoxes(tester, <a.Widget>[
      a.AreaLayer(
        area: () => area,
        child: a.StyledBox(styles: <a.BoxStyle>[_sized(50, 50, _red)]),
      ),
    ]);
    await tester.pumpAndSettle();
    expect((await pixelsOf(tester)).at(20, 20), const Color(0xffffffff));
    area = const a.BoxArea(10, 10, 5, 5);
    tester.binding.scheduleFrame();
    await tester.pumpAndSettle();
    expect((await pixelsOf(tester)).at(20, 30), const Color(0xffff0000));
  });

  for (final PointerDeviceKind kind in <PointerDeviceKind>[
    PointerDeviceKind.mouse,
    PointerDeviceKind.touch,
  ]) {
    testWidgets('keeps the focus in the field under a ${kind.name}', (
      WidgetTester tester,
    ) async {
      final a.CaretControl control = a.CaretControl();
      await pumpBoxes(tester, <a.Widget>[
        a.StyledBox(
          onTapOutside: () => notes.add('outside'),
          children: <a.Widget>[
            a.CaretField(
              control: control,
              text: 'abc',
              autofocus: true,
              onFocus: (bool on) => notes.add('focus $on'),
              styles: <a.BoxStyle>[_sized(200, 30)],
            ),
            a.AreaLayer(
              area: () => control.area,
              keepsFocus: true,
              child: a.StyledBox(
                id: 'row',
                tag: a.BoxTag.button,
                onTap: () => notes.add('row'),
                styles: <a.BoxStyle>[_sized(80, 40, _red)],
              ),
            ),
          ],
        ),
      ]);
      await tester.pumpAndSettle();
      expect(notes, <String>['focus true']);
      notes.clear();
      await tester.tapAt(areaOf(tester, 'row').center, kind: kind);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(notes, <String>['row']);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(control.value!.caret, 1);
      await tester.tapAt(const Offset(300, 250), kind: kind);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(notes, <String>['row', 'focus false', 'outside']);
    });
  }
}

late a.PageWindow _window;
