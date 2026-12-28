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

  testWidgets('the page leaves room above and below what it goes to', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpPage(
      tester,
      a.StyledPage(
        scrollInset: 10,
        style: plainStyle.under(
          const a.BoxStyle(
            scrollPadding: a.Insets.only(
              top: a.Length.px(40),
              bottom: a.Length.px(30),
            ),
          ),
        ),
        child: a.StyledBox(
          children: <a.Widget>[
            Peek((a.PageWindow found) => window = found),
            _tall(1000),
            _tall(50, id: 'target'),
            _tall(1000),
          ],
        ),
      ),
    );
    window.reveal('target');
    await tester.pumpAndSettle();
    expect(window.areaOf('target')!.top, 40);
    window.scroll.moveTo(y: 0);
    window.reveal('target', nearest: true);
    await tester.pumpAndSettle();
    expect(window.areaOf('target')!.top, 300 - 30 - 50);
  });

  testWidgets('a box fades at its end until that is in sight', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      a.StyledBox(
        id: 'box',
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            height: a.Length.px(100),
            overflowY: a.BoxOverflow.auto,
            scrollFade: a.ScrollFade(40),
          ),
        ],
        children: const <a.Widget>[
          a.StyledBox(
            styles: <a.BoxStyle>[
              a.BoxStyle(
                height: a.Length.px(300),
                background: a.Color(0xff000000),
              ),
            ],
          ),
        ],
      ),
    ]);
    Future<double> lightAt(double scroll) async {
      window.scrollOf('box')!.moveTo(y: scroll);
      await tester.pump();
      return (await pixelsOf(tester)).at(50, 98).r;
    }

    final double start = await lightAt(0);
    expect(start, greaterThan(.7));
    expect(await lightAt(100), closeTo(start, .02));
    // It goes away over the last part of the way.
    expect(await lightAt(180), inExclusiveRange(.05, start - .1));
    expect(await lightAt(200), 0);
  });

  testWidgets('a mask takes the place of an earlier fade', (
    WidgetTester tester,
  ) async {
    a.LinearFill whole(int color) => a.LinearFill(0, <a.ColorStop>[
      a.ColorStop(a.Color(color)),
      a.ColorStop(a.Color(color)),
    ]);
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        styles: <a.BoxStyle>[
          const a.BoxStyle(
            height: a.Length.px(100),
            background: a.Color(0xff000000),
            scrollFade: a.ScrollFade(40),
          ),
          a.BoxStyle(mask: <a.BoxFill>[whole(0x00000000)]),
        ],
      ),
    ]);
    expect((await pixelsOf(tester)).at(50, 20).r, 1);
  });
}
