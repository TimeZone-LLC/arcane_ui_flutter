import 'dart:ui' show Color, PointerDeviceKind, Rect;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

a.Length _px(double value) => a.Length.px(value);

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a moving box takes its place without a new look', (
    WidgetTester tester,
  ) async {
    for (final double left in <double>[10, 40, 70]) {
      await pumpBoxes(tester, <a.Widget>[
        a.StyledBox(
          id: 'mark',
          styles: <a.BoxStyle>[
            a.BoxStyle(
              position: a.BoxPosition.absolute,
              left: _px(300),
              width: _px(20),
              height: _px(20),
            ),
          ],
          moving: a.BoxStyle(left: _px(left)),
        ),
      ]);
      expect(areaOf(tester, 'mark'), Rect.fromLTWH(left, 0, 20, 20));
    }
  });

  testWidgets('a line starts on the left', (WidgetTester tester) async {
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        styles: <a.BoxStyle>[
          a.BoxStyle(
            width: _px(100),
            padding: a.Insets.symmetric(horizontal: _px(10)),
          ),
          a.BoxStyle(padding: a.Insets.only(start: _px(30))),
        ],
        children: <a.Widget>[
          a.StyledBox(
            id: 'inside',
            styles: <a.BoxStyle>[a.BoxStyle(height: _px(10))],
          ),
        ],
      ),
    ]);
    expect(areaOf(tester, 'inside'), const Rect.fromLTWH(30, 0, 60, 10));
  });

  testWidgets('letters have their shadow', (WidgetTester tester) async {
    Future<int> reds(List<a.Shade>? shades) async {
      await pumpBoxes(tester, <a.Widget>[
        a.StyledBox.text(
          'HHHH',
          styles: <a.BoxStyle>[a.BoxStyle(textShadows: shades)],
        ),
      ]);
      final Pixels pixels = await pixelsOf(tester);
      int found = 0;
      for (int y = 0; y < 60; y++) {
        for (int x = 0; x < 80; x++) {
          if (pixels.at(x, y) == const Color(0xffff0000)) found++;
        }
      }
      return found;
    }

    expect(await reds(null), 0);
    expect(
      await reds(const <a.Shade>[a.Shade(a.Color(0xffff0000), y: 30)]),
      greaterThan(20),
    );
  });

  testWidgets('a box shows where it can be dragged', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        styles: <a.BoxStyle>[
          a.BoxStyle(width: _px(50), height: _px(50), cursor: a.BoxCursor.move),
        ],
      ),
    ]);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: const Offset(20, 20));
    addTearDown(mouse.removePointer);
    await tester.pump();
    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.move,
    );
  });
}
