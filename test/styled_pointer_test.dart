import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

a.StyledBox _block(
  String id, {
  a.VoidCallback? onTap,
  a.VoidCallback? onTapOutside,
  double height = 40,
  List<a.Widget> children = const <a.Widget>[],
}) => a.StyledBox(
  id: id,
  onTap: onTap,
  onTapOutside: onTapOutside,
  styles: <a.BoxStyle>[a.BoxStyle(minHeight: a.Length.px(height))],
  children: children,
);

void main() {
  setUpAll(loadThemeFonts);

  group('a tap elsewhere', () {
    final List<String> notes = <String>[];
    setUp(notes.clear);

    for (final PointerDeviceKind kind in const <PointerDeviceKind>[
      PointerDeviceKind.touch,
      PointerDeviceKind.mouse,
    ]) {
      testWidgets('is told after the box under it for a ${kind.name}', (
        WidgetTester tester,
      ) async {
        bool shown = true;
        Future<void> show() => pumpBoxes(tester, <a.Widget>[
          _block(
            'menu',
            onTapOutside: () => notes.add('menu'),
            children: <a.Widget>[
              if (shown)
                _block(
                  'item',
                  onTap: () {
                    notes.add('item');
                    shown = false;
                  },
                ),
            ],
          ),
          _block('tip', onTapOutside: () => notes.add('tip')),
          _block('other', onTap: () => notes.add('other')),
        ]);
        await show();
        final TestGesture press = await tester.startGesture(
          areaOf(tester, 'other').center,
          kind: kind,
        );
        await tester.pump();
        expect(notes, isEmpty);
        await press.up();
        await tester.pump();
        expect(notes, <String>['other', 'menu', 'tip']);
        notes.clear();
        // A box that its own tap takes away was still inside.
        await tester.tapAt(areaOf(tester, 'item').center, kind: kind);
        await show();
        expect(notes, <String>['item', 'tip']);
      });
    }

    testWidgets('is none when a finger scrolls or a box is dragged', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[
        _block('menu', onTapOutside: () => notes.add('menu')),
        _block('other', height: 900),
      ]);
      await tester.drag(
        find.byType(Scrollable).first,
        const Offset(0, -80),
        kind: PointerDeviceKind.touch,
      );
      await tester.pumpAndSettle();
      expect(notes, isEmpty);

      await pumpBoxes(tester, <a.Widget>[
        _block('menu', onTapOutside: () => notes.add('menu')),
        a.StyledBox(
          id: 'handle',
          drag: a.BoxDrag(onMove: (a.PointerSpot spot) {}),
          styles: const <a.BoxStyle>[a.BoxStyle(height: a.Length.px(100))],
        ),
      ]);
      await tester.dragFrom(
        areaOf(tester, 'handle').center,
        const Offset(0, 30),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(notes, isEmpty);
    });
  });

  testWidgets('a mouse drags a box that it leaves with its first move', (
    WidgetTester tester,
  ) async {
    final List<String> notes = <String>[];
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        styles: const <a.BoxStyle>[
          a.BoxStyle(width: a.Length.px(100), height: a.Length.px(100)),
        ],
        drag: a.BoxDrag(
          along: a.Axis.horizontal,
          onMove: (a.PointerSpot spot) => notes.add('${spot.x} ${spot.drags}'),
          onRelease: (a.PointerSpot? spot) => notes.add('end ${spot?.drags}'),
        ),
      ),
    ]);
    Future<void> press(List<Offset> steps) async {
      final TestGesture mouse = await tester.startGesture(
        const Offset(50, 50),
        kind: PointerDeviceKind.mouse,
      );
      for (final Offset step in steps) {
        await mouse.moveBy(step);
      }
      await mouse.up();
      await mouse.removePointer();
    }

    await press(const <Offset>[Offset(900, 0), Offset(10, 0)]);
    expect(notes, <String>['950.0 true', '960.0 true', 'end true']);
    notes.clear();
    await press(const <Offset>[Offset(0, 90), Offset(90, 0)]);
    expect(notes, <String>['50.0 false', '140.0 true', 'end true']);
    notes.clear();
    await press(const <Offset>[Offset(0, 90), Offset(2, 0)]);
    expect(notes, <String>['50.0 false', '52.0 false', 'end null']);
  });

  testWidgets('a drag along one axis lets the other one go', (
    WidgetTester tester,
  ) async {
    final List<bool> drags = <bool>[];
    int taps = 0;
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        id: 'handle',
        onTap: () => taps++,
        drag: a.BoxDrag(
          along: a.Axis.vertical,
          onRelease: (a.PointerSpot? spot) => drags.add(spot!.drags),
        ),
        styles: const <a.BoxStyle>[a.BoxStyle(height: a.Length.px(100))],
      ),
    ]);
    final Offset center = areaOf(tester, 'handle').center;
    await tester.dragFrom(
      center,
      const Offset(30, 4),
      kind: PointerDeviceKind.mouse,
    );
    await tester.dragFrom(
      center,
      const Offset(0, 30),
      kind: PointerDeviceKind.mouse,
    );
    expect(drags, <bool>[false, true]);
    expect(taps, 1);
  });

  testWidgets('a box that holds the scroll keeps the page still', (
    WidgetTester tester,
  ) async {
    Future<double> after({required bool holds, required double height}) async {
      await pumpBoxes(tester, <a.Widget>[
        a.StyledBox(
          id: 'box',
          styles: <a.BoxStyle>[
            a.BoxStyle(
              height: const a.Length.px(100),
              overflowY: a.BoxOverflow.auto,
              holdsScrollY: holds,
            ),
          ],
          children: <a.Widget>[_block('content', height: height)],
        ),
        _block('rest', height: 900),
      ]);
      final TestPointer mouse = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(const Offset(20, 20));
      for (int i = 0; i < 2; i++) {
        await tester.sendEventToBinding(mouse.scroll(const Offset(0, 50)));
        await tester.pump();
      }
      final double moved = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      await tester.pumpWidget(const SizedBox());
      return moved;
    }

    expect(await after(holds: false, height: 150), 50);
    expect(await after(holds: true, height: 150), 0);
    expect(await after(holds: false, height: 50), 100);
    expect(await after(holds: true, height: 50), 0);
  });

  group('the wheel over a box', () {
    double zoom = 0;
    final List<a.WheelTurn> turns = <a.WheelTurn>[];
    setUp(() {
      zoom = 0;
      turns.clear();
    });

    Future<ScrollableState> show(
      WidgetTester tester, {
      required bool Function(a.WheelTurn turn) uses,
    }) async {
      await pumpBoxes(tester, <a.Widget>[
        a.StyledBox(
          id: 'map',
          styles: const <a.BoxStyle>[a.BoxStyle(height: a.Length.px(200))],
          onWheel: (a.WheelTurn turn) {
            turns.add(turn);
            if (!uses(turn)) return false;
            zoom -= turn.down;
            return true;
          },
          children: <a.Widget>[_block('mark', onTap: () {})],
        ),
        _block('rest', height: 2000),
      ]);
      return tester.state<ScrollableState>(find.byType(Scrollable).first);
    }

    Future<void> turn(WidgetTester tester, Offset way) async {
      final TestPointer mouse = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(areaOf(tester, 'mark').center);
      await tester.sendEventToBinding(mouse.scroll(way));
      await tester.pump();
    }

    Future<void> pan(
      WidgetTester tester, {
      Offset by = Offset.zero,
      double scale = 1,
    }) async {
      final TestGesture fingers = await tester.createGesture(
        kind: PointerDeviceKind.trackpad,
      );
      await fingers.panZoomStart(areaOf(tester, 'mark').center);
      for (int i = 1; i <= 4; i++) {
        await fingers.panZoomUpdate(
          areaOf(tester, 'mark').center,
          pan: by * (i / 4),
          scale: 1 + (scale - 1) * i / 4,
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await fingers.panZoomEnd();
      await tester.pumpAndSettle();
    }

    testWidgets('keeps the page still once it is used', (
      WidgetTester tester,
    ) async {
      final ScrollableState page = await show(tester, uses: (_) => true);
      await turn(tester, const Offset(0, 60));
      expect((zoom, page.position.pixels), (-60, 0));
      final Offset middle = areaOf(tester, 'mark').center;
      expect((turns.single.x, turns.single.y), (middle.dx, middle.dy));
      await pan(tester, by: const Offset(0, -80));
      expect((zoom, page.position.pixels), (-140, 0));
    });

    testWidgets('scrolls the page where the box has no use for it', (
      WidgetTester tester,
    ) async {
      final ScrollableState page = await show(
        tester,
        uses: (a.WheelTurn turn) => turn.keys.control,
      );
      await turn(tester, const Offset(0, 60));
      expect((zoom, page.position.pixels), (0, 60));
      page.position.jumpTo(0);
      await tester.pump();
      await pan(tester, by: const Offset(0, -80));
      expect(zoom, 0);
      expect(page.position.pixels, greaterThan(30));
      page.position.jumpTo(0);
      await tester.pump();
      await pan(tester, scale: 2);
      expect(zoom, closeTo(100 * 0.693, .1), reason: 'a pinch holds Ctrl');
      expect(page.position.pixels, 0);
    });
  });

  testWidgets('a label presses its button and gives it the focus', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final List<String> notes = <String>[];
    Future<void> show({required bool disabled}) => pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      a.StyledBox(
        id: 'label',
        tag: a.BoxTag.label,
        labelFor: 'switch',
        styles: const <a.BoxStyle>[
          a.BoxStyle(display: a.BoxDisplay.block, height: a.Length.px(30)),
        ],
      ),
      a.StyledBox(
        id: 'switch',
        tag: a.BoxTag.button,
        disabled: disabled,
        onTap: () => notes.add('switch'),
      ),
      a.StyledBox(
        id: 'second',
        tag: a.BoxTag.label,
        labelFor: 'field',
        styles: const <a.BoxStyle>[
          a.BoxStyle(display: a.BoxDisplay.block, height: a.Length.px(30)),
        ],
      ),
      a.StyledField(id: 'field', onTap: () => notes.add('field')),
    ]);
    await show(disabled: false);
    await tester.tapAt(areaOf(tester, 'label').center);
    await tester.pump(const Duration(milliseconds: 400));
    expect(notes, <String>['switch']);
    expect(window.hasFocus, isTrue);
    await tester.tapAt(areaOf(tester, 'second').center);
    await tester.pump(const Duration(milliseconds: 400));
    expect(notes, <String>['switch', 'field']);
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText))
          .focusNode
          .hasPrimaryFocus,
      isTrue,
    );
    await show(disabled: true);
    await tester.tapAt(areaOf(tester, 'label').center);
    await tester.pump(const Duration(milliseconds: 400));
    expect(notes, <String>['switch', 'field']);
  });
}
