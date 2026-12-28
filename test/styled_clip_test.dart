import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/services.dart' show SystemMouseCursors;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  final List<String> notes = <String>[];
  setUp(notes.clear);

  a.StyledBox plate(String id, a.BoxStyle style, [List<a.Widget>? children]) =>
      a.StyledBox(
        id: id,
        onTap: () => notes.add(id),
        styles: <a.BoxStyle>[
          const a.BoxStyle(
            position: a.BoxPosition.absolute,
            left: a.Length.zero,
            top: a.Length.zero,
            width: a.Length.px(100),
            height: a.Length.px(100),
          ),
          style,
        ],
        children: children ?? const <a.Widget>[],
      );

  Future<List<String>> tap(WidgetTester tester, double x, double y) async {
    notes.clear();
    await tester.tapAt(Offset(x, y));
    await tester.pump();
    return List<String>.of(notes);
  }

  testWidgets('what a clip cuts off does not take a press', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      plate('under', const a.BoxStyle()),
      plate(
        'triangle',
        const a.BoxStyle(
          clip: a.BoxClip.polygon(<a.Shift>[
            a.Shift(),
            a.Shift(x: a.Length.full),
            a.Shift(y: a.Length.full),
          ]),
        ),
        <a.Widget>[
          plate(
            'inner',
            const a.BoxStyle(left: a.Length.px(50), width: a.Length.px(150)),
          ),
        ],
      ),
    ]);
    expect(await tap(tester, 20, 20), <String>['triangle']);
    expect(await tap(tester, 70, 10), <String>['inner']);
    expect(await tap(tester, 80, 80), <String>['under']);
    expect(await tap(tester, 150, 10), isEmpty);
  });

  testWidgets('a clip that leaves nothing lets every press through', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      plate('under', const a.BoxStyle()),
      plate(
        'gone',
        const a.BoxStyle(
          clip: a.BoxClip.inset(a.Insets.only(right: a.Length.full)),
        ),
      ),
    ]);
    expect(await tap(tester, 50, 50), <String>['under']);
  });

  testWidgets('a later style takes the clip of an earlier one away', (
    WidgetTester tester,
  ) async {
    a.StyledBox shown(List<a.BoxStyle> styles) => a.StyledBox(
      id: 'box',
      onTap: () => notes.add('box'),
      styles: <a.BoxStyle>[
        const a.BoxStyle(width: a.Length.px(50), height: a.Length.px(50)),
        ...styles,
      ],
    );
    await pumpBoxes(tester, <a.Widget>[
      shown(const <a.BoxStyle>[a.BoxStyle(clipped: true)]),
    ]);
    expect(await tap(tester, 25, 25), isEmpty);
    await pumpBoxes(tester, <a.Widget>[
      shown(const <a.BoxStyle>[
        a.BoxStyle(clipped: true),
        a.BoxStyle(clip: a.BoxClip.none),
      ]),
    ]);
    expect(await tap(tester, 25, 25), <String>['box']);
    await pumpBoxes(tester, <a.Widget>[
      shown(<a.BoxStyle>[
        const a.BoxStyle(clip: a.BoxClip.none)
            .under(const a.BoxStyle(clipped: true)),
      ]),
    ]);
    expect(await tap(tester, 25, 25), isEmpty);
  });

  testWidgets('a press on the text of a box without a frame is one on it', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        onTap: () => notes.add('around'),
        children: <a.Widget>[
          a.StyledBox(
            onTap: () => notes.add('words'),
            styles: const <a.BoxStyle>[
              a.BoxStyle(display: a.BoxDisplay.contents),
            ],
            children: const <a.Widget>[a.TextRun('Some words')],
          ),
        ],
      ),
    ]);
    expect(await tap(tester, 20, 12), <String>['words']);
    expect(await tap(tester, 300, 12), <String>['around']);
  });

  testWidgets('a pointer can say that a click makes things smaller', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      plate('box', const a.BoxStyle(cursor: a.BoxCursor.zoomOut)),
    ]);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      pointer: 1,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(50, 50));
    await tester.pump();
    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.zoomOut,
    );
  });
}
