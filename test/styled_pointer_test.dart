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
    expect(notes, <String>['end null']);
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
