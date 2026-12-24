import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

a.StyledBox _tall(double height, {String? id}) => a.StyledBox(
  id: id,
  styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(height))],
);

void main() {
  setUpAll(loadThemeFonts);

  for (final a.BoxDisplay display in const <a.BoxDisplay>[
    a.BoxDisplay.block,
    a.BoxDisplay.grid,
    a.BoxDisplay.flex,
  ]) {
    testWidgets('a sticky box moves through the whole ${display.css} box', (
      WidgetTester tester,
    ) async {
      late a.PageWindow window;
      await pumpBoxes(tester, <a.Widget>[
        Peek((a.PageWindow found) => window = found),
        a.StyledBox(
          styles: <a.BoxStyle>[
            a.BoxStyle(
              display: display,
              direction: a.FlexDirection.column,
              padding: const a.Insets.symmetric(vertical: a.Length.px(10)),
            ),
          ],
          children: <a.Widget>[
            const a.StyledBox(
              id: 'sticky',
              styles: <a.BoxStyle>[
                a.BoxStyle(
                  position: a.BoxPosition.sticky,
                  top: a.Length.px(64),
                  height: a.Length.px(44),
                ),
              ],
            ),
            _tall(3056),
          ],
        ),
        _tall(2000),
      ], size: const Size(400, 800));
      double topAt(double scroll) {
        window.scroll.moveTo(y: scroll);
        return window.areaOf('sticky')!.top;
      }

      expect(
        <double>[
          for (final double at in const <double>[0, 100, 1000, 2900, 3100])
            topAt(at),
        ],
        <double>[64, 64, 64, 64, -34],
      );
    });
  }

  testWidgets('a sticky box stays in sight in a box that scrolls', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      a.StyledBox(
        id: 'box',
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            height: a.Length.px(226),
            overflowY: a.BoxOverflow.auto,
            padding: a.Insets.symmetric(vertical: a.Length.px(10)),
            border: a.BoxLines.all(a.BoxLine(3, a.Color(0xff000000))),
          ),
        ],
        children: <a.Widget>[
          const a.StyledBox(
            id: 'sticky',
            styles: <a.BoxStyle>[
              a.BoxStyle(
                position: a.BoxPosition.sticky,
                top: a.Length.px(20),
                height: a.Length.px(44),
              ),
            ],
          ),
          _tall(956),
        ],
      ),
    ]);
    double topAt(double scroll) {
      window.scrollOf('box')!.moveTo(y: scroll);
      return window.areaOf('sticky')!.top;
    }

    expect(
      <double>[
        for (final double at in const <double>[0, 100, 500, 2000]) topAt(at),
      ],
      <double>[33, 33, 33, 33],
    );
  });
}
