import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

a.StyledBox _box(
  a.BoxStyle style, {
  String? id,
  List<a.Widget> children = const <a.Widget>[],
}) => a.StyledBox(id: id, styles: <a.BoxStyle>[style], children: children);

a.StyledBox _gap(double height) =>
    _box(a.BoxStyle(height: a.Length.px(height)));

/// Eight by two pixels.
String _picture(int number) =>
    'data:image/png;number=$number;base64,iVBORw0KGgoAAAANSUhEUgAAAAQAAAACCAIAAADwyuo0AAAAE0lEQVR4nGP4z8AARAz/kRCEAgBrrgf5WS318wAAAABJRU5ErkJggg==';

void main() {
  setUpAll(loadThemeFonts);

  late a.PageWindow window;
  final a.Widget peek = Peek((a.PageWindow found) => window = found);

  /// Decoding takes real time.
  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
  }

  RenderObject pageOf(WidgetTester tester) => tester.renderObject(
    find.byWidgetPredicate((Widget widget) {
      return widget is RenderObjectWidget &&
          '${widget.runtimeType}' == '_PageRender';
    }),
  );

  int paintsOf(WidgetTester tester, Symbol method) {
    final TestRecordingCanvas canvas = TestRecordingCanvas();
    final RenderObject page = pageOf(tester);
    page.paint(TestRecordingPaintingContext(canvas), Offset.zero);
    return canvas.invocations
        .where(
          (RecordedInvocation call) => call.invocation.memberName == method,
        )
        .length;
  }

  group('a page paints only what is near the window', () {
    testWidgets('of its blocks and lines', (WidgetTester tester) async {
      await pumpBoxes(tester, <a.Widget>[
        peek,
        for (int i = 0; i < 200; i++)
          _box(
            const a.BoxStyle(height: a.Length.px(40)),
            children: <a.Widget>[a.TextRun('Row $i')],
          ),
        _box(
          const a.BoxStyle(whiteSpace: a.WhiteSpace.pre),
          children: <a.Widget>[
            a.TextRun(
              <String>[for (int i = 0; i < 300; i++) 'Line $i'].join('\n'),
            ),
          ],
        ),
      ]);
      expect(paintsOf(tester, #drawParagraph), inInclusiveRange(8, 24));
      window.scroll.moveTo(y: 4000);
      await tester.pump();
      expect(paintsOf(tester, #drawParagraph), inInclusiveRange(8, 24));
      window.scroll.moveTo(y: 10000);
      await tester.pump();
      expect(paintsOf(tester, #drawParagraph), inInclusiveRange(12, 32));
    });

    testWidgets('of the boxes that paint apart from the flow', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[
        peek,
        for (int i = 0; i < 100; i++)
          _box(
            const a.BoxStyle(
              position: a.BoxPosition.relative,
              transform: <a.BoxTransform>[a.Zoom(.9)],
              height: a.Length.px(40),
            ),
            children: <a.Widget>[
              _box(
                const a.BoxStyle(
                  position: a.BoxPosition.absolute,
                  left: a.Length.px(20),
                ),
                children: <a.Widget>[a.TextRun('Row $i')],
              ),
            ],
          ),
      ]);
      expect(paintsOf(tester, #drawParagraph), inInclusiveRange(8, 24));
    });
  });

  testWidgets('what reaches into the window from afar is there', (
    WidgetTester tester,
  ) async {
    const a.Color red = a.Color(0xffd02020), blue = a.Color(0xff2040d0);
    final List<a.Widget> children = <a.Widget>[
      peek,
      _gap(700),
      _box(
        const a.BoxStyle(
          height: a.Length.px(20),
          width: a.Length.px(60),
          background: red,
          shadows: <a.Shade>[a.Shade(blue, y: -240, blur: 60, spread: 10)],
        ),
      ),
      _gap(500),
      _box(
        const a.BoxStyle(
          position: a.BoxPosition.relative,
          layer: 1,
          height: a.Length.px(20),
        ),
        children: <a.Widget>[
          _box(
            const a.BoxStyle(
              position: a.BoxPosition.absolute,
              top: a.Length.px(-900),
              left: a.Length.px(80),
              width: a.Length.px(40),
              height: a.Length.px(60),
              background: blue,
            ),
          ),
        ],
      ),
      _box(
        const a.BoxStyle(
          position: a.BoxPosition.relative,
          layer: 1,
          height: a.Length.px(20),
        ),
        children: <a.Widget>[
          _box(
            const a.BoxStyle(
              margin: a.Insets.only(left: a.Length.px(200)),
              transform: <a.BoxTransform>[a.Shift(y: a.Length.px(-1000))],
              width: a.Length.px(40),
              height: a.Length.px(60),
              background: red,
            ),
          ),
        ],
      ),
      _box(
        const a.BoxStyle(height: a.Length.px(20)),
        children: <a.Widget>[
          _box(
            const a.BoxStyle(
              margin: a.Insets.only(top: a.Length.px(-600)),
              width: a.Length.px(30),
              height: a.Length.px(30),
              background: red,
            ),
          ),
        ],
      ),
      _gap(400),
      _box(
        const a.BoxStyle(
          width: a.Length.px(40),
          height: a.Length.px(40),
          background: blue,
          transform: <a.BoxTransform>[
            a.Shift(y: a.Length.px(-700)),
            a.Zoom(4),
            a.Turn(30),
          ],
        ),
      ),
      _box(
        const a.BoxStyle(opacity: .5, height: a.Length.px(20)),
        children: <a.Widget>[
          _box(
            const a.BoxStyle(
              width: a.Length.px(20),
              height: a.Length.px(500),
              background: red,
            ),
          ),
        ],
      ),
      _gap(700),
      _box(
        const a.BoxStyle(
          position: a.BoxPosition.relative,
          overflowY: a.BoxOverflow.hidden,
          height: a.Length.px(100),
        ),
        children: <a.Widget>[
          _box(
            const a.BoxStyle(
              position: a.BoxPosition.absolute,
              bottom: a.Length.px(0),
              right: a.Length.px(0),
              width: a.Length.px(20),
              height: a.Length.px(20),
              background: blue,
            ),
          ),
        ],
      ),
    ];
    await pumpBoxes(tester, children, size: const Size(400, 3000));
    final Pixels all = await pixelsOf(tester);
    await pumpBoxes(tester, children, size: const Size(400, 200));
    final double most = window.scroll.maxY;
    expect(most, greaterThan(1500));
    for (int y = 0; y <= most; y += 173) {
      window.scroll.moveTo(y: y.toDouble());
      await tester.pump();
      final Pixels seen = await pixelsOf(tester);
      int wrong = 0;
      for (int line = 0; line < 200; line++) {
        for (int x = 0; x < 380; x += 3) {
          for (int part = 0; part < 3; part++) {
            final int far =
                seen.channel(x, line, part) - all.channel(x, line + y, part);
            // Blurs differ slightly by where the window cuts them.
            if (far.abs() > 16) wrong++;
          }
        }
      }
      expect(wrong, 0, reason: 'at $y');
    }
  });

  testWidgets('the picture behind a box is there before the box', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      peek,
      _gap(2000),
      _box(
        a.BoxStyle(
          height: const a.Length.px(400),
          fills: <a.BoxFill>[a.PictureFill(_picture(9))],
        ),
      ),
    ]);
    await settle(tester);
    window.scroll.moveTo(y: 2000);
    await tester.pump();
    final Pixels pixels = await pixelsOf(tester);
    expect(pixels.at(0, 100), closeTo8(const Color(0xffff0000)));
  });

  testWidgets('a box that moves by itself comes in from out of sight', (
    WidgetTester tester,
  ) async {
    const a.Color red = a.Color(0xffd02020);
    await pumpBoxes(tester, <a.Widget>[
      _gap(2000),
      _box(
        const a.BoxStyle(position: a.BoxPosition.relative, layer: 1),
        children: <a.Widget>[
          _box(
            const a.BoxStyle(
              height: a.Length.px(50),
              background: red,
              animation: a.BoxAnimation(
                <a.BoxFrame>[
                  a.BoxFrame(
                    1,
                    a.BoxStyle(
                      transform: <a.BoxTransform>[
                        a.Shift(y: a.Length.px(-2000)),
                      ],
                    ),
                  ),
                ],
                duration: Duration(seconds: 1),
                curve: a.BoxCurve.linear,
              ),
            ),
          ),
        ],
      ),
    ]);
    for (int i = 0; i < 59; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final Pixels pixels = await pixelsOf(tester);
    expect(pixels.at(100, 150), closeTo8(const Color(0xffd02020)));
    await pumpBoxes(tester, const <a.Widget>[]);
  });

  testWidgets('a lazy picture waits until the window comes near', (
    WidgetTester tester,
  ) async {
    final List<int> loaded = <int>[];
    a.StyledImage picture(int number) => a.StyledImage(
      _picture(number),
      alt: '',
      width: 4,
      height: 2,
      lazy: true,
      onLoaded: () => loaded.add(number),
      styles: const <a.BoxStyle>[a.BoxStyle(display: a.BoxDisplay.block)],
    );
    await pumpBoxes(tester, <a.Widget>[
      peek,
      picture(0),
      _gap(1300),
      picture(1),
      _gap(1300),
      picture(2),
      _box(
        const a.BoxStyle(display: a.BoxDisplay.none),
        children: <a.Widget>[picture(3)],
      ),
    ]);
    await settle(tester);
    expect(loaded, unorderedEquals(<int>[0, 1]));
    window.scroll.moveTo(y: 900);
    await settle(tester);
    expect(loaded, hasLength(2));
    window.scroll.moveTo(y: 1200);
    await settle(tester);
    expect(loaded, unorderedEquals(<int>[0, 1, 2]));
    await pumpBoxes(tester, const <a.Widget>[]);
  });
}
