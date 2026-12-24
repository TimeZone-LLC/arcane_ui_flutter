import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

a.StyledBox _tall(double height, {String? id}) => a.StyledBox(
  id: id,
  styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(height))],
);

void main() {
  setUpAll(loadThemeFonts);

  late a.PageWindow window;
  final List<String> notes = <String>[];
  setUp(notes.clear);

  Future<void> show(WidgetTester tester, List<a.Widget> children) =>
      pumpBoxes(tester, <a.Widget>[
        Peek((a.PageWindow found) => window = found),
        ...children,
        _tall(2000),
      ]);

  /// Moves a finger by [way] in small steps and lifts it at rest.
  Future<void> swipe(WidgetTester tester, String id, Offset way) async {
    final TestGesture finger = await tester.startGesture(
      areaOf(tester, id).center,
    );
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await finger.moveBy(way / 10);
    }
    await tester.pump(const Duration(milliseconds: 200));
    await finger.up();
    await tester.pumpAndSettle();
  }

  group('a finger on a box that scrolls', () {
    a.StyledBox list({bool? holds}) => a.StyledBox(
      id: 'list',
      styles: <a.BoxStyle>[
        a.BoxStyle(
          height: const a.Length.px(100),
          overflowY: a.BoxOverflow.auto,
          holdsScrollY: holds,
        ),
      ],
      children: <a.Widget>[_tall(160)],
    );

    testWidgets('moves the page where the box is at its end', (
      WidgetTester tester,
    ) async {
      await show(tester, <a.Widget>[list()]);
      final a.PageScroll inside = window.scrollOf('list')!;
      await swipe(tester, 'list', const Offset(0, -100));
      expect(inside.y, 60);
      expect(window.scroll.y, 0);
      await swipe(tester, 'list', const Offset(0, -60));
      expect(inside.y, 60);
      expect(window.scroll.y, greaterThan(30));
      final double moved = window.scroll.y;
      await swipe(tester, 'list', const Offset(0, 100));
      expect(inside.y, 0);
      expect(window.scroll.y, moved);
      await swipe(tester, 'list', const Offset(0, 100));
      expect(window.scroll.y, 0);
    });

    testWidgets('leaves the page alone where the box holds the scroll', (
      WidgetTester tester,
    ) async {
      await show(tester, <a.Widget>[list(holds: true)]);
      await swipe(tester, 'list', const Offset(0, -100));
      await swipe(tester, 'list', const Offset(0, -100));
      expect(window.scrollOf('list')!.y, 60);
      expect(window.scroll.y, 0);
    });
  });

  testWidgets('a box says which drags the page may have', (
    WidgetTester tester,
  ) async {
    for (final (a.TouchPanning panning, bool moves)
        in const <(a.TouchPanning, bool)>[
          (a.TouchPanning.auto, true),
          (a.TouchPanning.vertical, true),
          (a.TouchPanning.horizontal, false),
          (a.TouchPanning.none, false),
        ]) {
      await show(tester, <a.Widget>[
        a.StyledBox(
          styles: <a.BoxStyle>[a.BoxStyle(touchPanning: panning)],
          children: <a.Widget>[_tall(100, id: 'box')],
        ),
      ]);
      window.scroll.moveTo(y: 0);
      await tester.pump();
      await swipe(tester, 'box', const Offset(0, -80));
      expect(window.scroll.y > 0, moves, reason: '$panning');
    }
  });

  group('a finger that drags a box', () {
    Future<void> showStrip(WidgetTester tester, a.TouchPanning panning) =>
        show(tester, <a.Widget>[
          a.StyledBox(
            drag: a.BoxDrag(
              along: a.Axis.horizontal,
              onPress: (_) => notes.add('press'),
              onMove: (a.PointerSpot spot) {
                if (spot.drags && notes.last != 'drags') notes.add('drags');
              },
              onRelease: (a.PointerSpot? spot) =>
                  notes.add(spot == null ? 'broken off' : 'released'),
            ),
            styles: <a.BoxStyle>[a.BoxStyle(touchPanning: panning)],
            children: <a.Widget>[
              a.StyledBox(
                id: 'strip',
                tag: a.BoxTag.button,
                onTap: () => notes.add('tap'),
                styles: const <a.BoxStyle>[
                  a.BoxStyle(
                    height: a.Length.px(100),
                    width: a.Length.percent(100),
                  ),
                ],
              ),
            ],
          ),
        ]);

    testWidgets('has the axis that the page does not keep', (
      WidgetTester tester,
    ) async {
      await showStrip(tester, a.TouchPanning.vertical);
      await swipe(tester, 'strip', const Offset(-100, -20));
      expect(notes, <String>['press', 'drags', 'released']);
      expect(window.scroll.y, 0);
      notes.clear();
      await swipe(tester, 'strip', const Offset(-20, -100));
      expect(notes.first, 'press');
      expect(notes.last, 'broken off');
      expect(notes, isNot(contains('tap')));
      expect(window.scroll.y, greaterThan(50));
      notes.clear();
      window.scroll.moveTo(y: 0);
      await tester.pump();
      await tester.tapAt(areaOf(tester, 'strip').center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(notes, <String>['press', 'released', 'tap']);
    });

    testWidgets('gives way to the page that keeps every drag', (
      WidgetTester tester,
    ) async {
      await showStrip(tester, a.TouchPanning.auto);
      await swipe(tester, 'strip', const Offset(-10, -100));
      expect(notes.last, 'broken off');
      expect(window.scroll.y, greaterThan(50));
    });

    testWidgets('has both axes where the page keeps none', (
      WidgetTester tester,
    ) async {
      await showStrip(tester, a.TouchPanning.none);
      await swipe(tester, 'strip', const Offset(-20, -100));
      expect(notes, <String>['press', 'drags', 'released']);
      expect(window.scroll.y, 0);
    });

    testWidgets('taps after a move below the slack, and not after more', (
      WidgetTester tester,
    ) async {
      await showStrip(tester, a.TouchPanning.vertical);
      await swipe(tester, 'strip', const Offset(4, 0));
      expect(notes, <String>['press', 'released', 'tap']);
      notes.clear();
      await swipe(tester, 'strip', const Offset(12, 0));
      expect(notes, <String>['press', 'drags', 'released']);
    });

    testWidgets('moves a row that scrolls itself only by its own drag', (
      WidgetTester tester,
    ) async {
      late double from;
      await show(tester, <a.Widget>[
        a.StyledBox(
          id: 'row',
          drag: a.BoxDrag(
            along: a.Axis.horizontal,
            onPress: (_) => from = window.scrollOf('row')!.x,
            onMove: (a.PointerSpot spot) {
              if (spot.drags) window.scrollOf('row')!.moveTo(x: from + 7);
            },
          ),
          styles: const <a.BoxStyle>[
            a.BoxStyle(
              overflowX: a.BoxOverflow.auto,
              holdsScrollX: true,
              touchPanning: a.TouchPanning.vertical,
            ),
          ],
          children: const <a.Widget>[
            a.StyledBox(
              styles: <a.BoxStyle>[
                a.BoxStyle(
                  height: a.Length.px(100),
                  width: a.Length.percent(300),
                ),
              ],
            ),
          ],
        ),
      ]);
      await swipe(tester, 'row', const Offset(-100, 0));
      expect(window.scrollOf('row')!.x, 7);
      await swipe(tester, 'row', const Offset(0, -100));
      expect(window.scrollOf('row')!.x, 7);
      expect(window.scroll.y, greaterThan(50));
    });

    testWidgets('leaves the drag to a box in it, and the scroll to a list', (
      WidgetTester tester,
    ) async {
      a.BoxDrag drag(String name) => a.BoxDrag(
        onRelease: (a.PointerSpot? spot) =>
            notes.add(spot == null ? '$name broken off' : name),
      );
      const List<a.BoxStyle> still = <a.BoxStyle>[
        a.BoxStyle(touchPanning: a.TouchPanning.none),
      ];
      await show(tester, <a.Widget>[
        a.StyledBox(
          drag: drag('outer'),
          styles: still,
          children: <a.Widget>[
            a.StyledBox(
              drag: drag('inner'),
              styles: still,
              children: <a.Widget>[_tall(100, id: 'inner')],
            ),
            a.StyledBox(
              id: 'list',
              styles: const <a.BoxStyle>[
                a.BoxStyle(
                  height: a.Length.px(100),
                  overflowY: a.BoxOverflow.auto,
                ),
              ],
              children: <a.Widget>[_tall(160)],
            ),
          ],
        ),
      ]);
      await swipe(tester, 'inner', const Offset(0, -60));
      expect(notes, <String>['outer broken off', 'inner']);
      notes.clear();
      await swipe(tester, 'list', const Offset(0, -60));
      expect(notes, <String>['outer broken off']);
      expect(window.scrollOf('list')!.y, greaterThan(20));
      expect(window.scroll.y, 0);
    });
  });
}
