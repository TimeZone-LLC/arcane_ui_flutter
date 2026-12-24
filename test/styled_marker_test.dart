import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/widgets.dart' show Rect;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

a.BoxStyle _high(double height) => a.BoxStyle(height: a.Length.px(height));

const a.BoxStyle _small = a.BoxStyle(fontSize: a.Length.px(12), leading: 1);

/// The heights are those of Chromium with Inter at 16 px and a line of 24.
void main() {
  setUpAll(loadThemeFonts);

  Future<Rect> show(
    WidgetTester tester,
    List<a.Widget> children, {
    List<a.BoxStyle> styles = const <a.BoxStyle>[],
  }) async {
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        tag: a.BoxTag.ul,
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            marker: a.BoxMarker.disc,
            padding: a.Insets.only(left: a.Length.px(40)),
          ),
        ],
        children: <a.Widget>[
          a.StyledBox(
            id: 'item',
            tag: a.BoxTag.li,
            styles: styles,
            children: children,
          ),
        ],
      ),
    ]);
    return areaOf(tester, 'item');
  }

  testWidgets('a mark gives an item without text the height of a line', (
    WidgetTester tester,
  ) async {
    expect((await show(tester, const <a.Widget>[])).height, 24);
    expect(
      (await show(
        tester,
        const <a.Widget>[],
        styles: const <a.BoxStyle>[
          a.BoxStyle(padding: a.Insets.all(a.Length.px(5))),
        ],
      )).height,
      34,
    );
    expect(
      (await show(tester, <a.Widget>[
        a.StyledBox(styles: <a.BoxStyle>[_high(10)]),
      ])).height,
      24,
    );
    expect(
      (await show(tester, <a.Widget>[
        a.StyledBox(styles: <a.BoxStyle>[_high(50)]),
      ])).height,
      50,
    );
  });

  testWidgets('an item without a mark is as high as what is in it', (
    WidgetTester tester,
  ) async {
    expect(
      (await show(
        tester,
        const <a.Widget>[],
        styles: const <a.BoxStyle>[a.BoxStyle(marker: a.BoxMarker.none)],
      )).height,
      0,
    );
    expect(
      (await show(
        tester,
        const <a.Widget>[],
        styles: const <a.BoxStyle>[a.BoxStyle(display: a.BoxDisplay.flex)],
      )).height,
      0,
    );
  });

  testWidgets('the first line stands on the baseline of the mark', (
    WidgetTester tester,
  ) async {
    final a.StyledBox title = a.StyledBox.text(
      'Title',
      id: 'title',
      tag: a.BoxTag.h2,
      styles: const <a.BoxStyle>[_small],
    );
    final Rect item = await show(tester, <a.Widget>[title]);
    expect(item.height, 20);
    expect(areaOf(tester, 'title').top - item.top, 8);

    final Rect large = await show(
      tester,
      <a.Widget>[title],
      styles: const <a.BoxStyle>[a.BoxStyle(fontSize: a.Length.px(30))],
    );
    expect(large.height, 35);
    expect(areaOf(tester, 'title').top - large.top, 23);
  });

  testWidgets('numbers count on, and start anew where a box says so', (
    WidgetTester tester,
  ) async {
    a.StyledBox item(String id, {int? number}) => a.StyledBox(
      id: id,
      tag: a.BoxTag.li,
      number: number,
      children: <a.Widget>[a.TextRun(id)],
    );
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        tag: a.BoxTag.ol,
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            marker: a.BoxMarker.number,
            markerColor: a.Color(0xffff0000),
            padding: a.Insets.only(left: a.Length.px(40)),
          ),
        ],
        children: <a.Widget>[item('a'), item('b', number: 11), item('c')],
      ),
    ]);
    final Pixels pixels = await pixelsOf(tester);
    double startOf(String id) {
      final Rect box = areaOf(tester, id);
      for (double x = 0; x < 40; x++) {
        for (double y = box.top; y < box.bottom; y++) {
          final double green = pixels.at(x, y).g;
          if (green < .6) return x;
        }
      }
      return 40;
    }

    // Two digits begin about nine pixels further left than one.
    expect(startOf('b'), lessThan(startOf('a') - 4));
    expect(startOf('c'), lessThan(startOf('a') - 4));
  });
}
