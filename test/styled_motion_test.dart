import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' show Color;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

const a.Color _black = a.Color(0xff000000);

Duration _ms(int value) => Duration(milliseconds: value);

a.BoxTransition _move({
  a.BoxCurve curve = a.BoxCurve.linear,
  int delay = 0,
  List<a.BoxChange> of = const <a.BoxChange>[a.BoxChange.width],
}) => a.BoxTransition(of, duration: _ms(200), delay: _ms(delay), curve: curve);

a.BoxStyle _wide(double width) => a.BoxStyle(width: a.Length.px(width));

void main() {
  setUpAll(loadThemeFonts);

  Future<void> show(WidgetTester tester, List<a.BoxStyle> styles) =>
      pumpBoxes(tester, <a.Widget>[
        a.StyledBox(
          id: 'box',
          styles: <a.BoxStyle>[
            const a.BoxStyle(height: a.Length.px(20)),
            ...styles,
          ],
        ),
      ]);

  double width(WidgetTester tester) => areaOf(tester, 'box').width;

  Future<List<double>> widthsAt(WidgetTester tester, List<int> times) async {
    final List<double> found = <double>[];
    int now = 0;
    for (final int time in times) {
      await tester.pump(_ms(time - now));
      now = time;
      found.add(width(tester));
    }
    return found;
  }

  Matcher about(List<double> values) =>
      pairwiseCompare<double, double>(values, (double wanted, double got) {
        return (wanted - got).abs() < .1;
      }, 'close to');

  testWidgets('a transition takes the width over in time', (
    WidgetTester tester,
  ) async {
    Future<void> at(double width) => show(tester, <a.BoxStyle>[
      _wide(width),
      a.BoxStyle(transitions: <a.BoxTransition>[_move()]),
    ]);
    await at(100);
    expect(width(tester), 100);
    await at(200);
    expect(
      await widthsAt(tester, <int>[0, 50, 150, 200, 300]),
      about(<double>[100, 125, 175, 200, 200]),
    );
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
  });

  testWidgets('a transition that turns around takes as long as it has run', (
    WidgetTester tester,
  ) async {
    Future<void> at(double width) => show(tester, <a.BoxStyle>[
      _wide(width),
      a.BoxStyle(transitions: <a.BoxTransition>[_move()]),
    ]);
    await at(100);
    await at(200);
    await tester.pump(_ms(100));
    expect(width(tester), closeTo(150, .1));
    await at(100);
    expect(
      await widthsAt(tester, <int>[50, 75, 100]),
      about(<double>[125, 112.5, 100]),
    );
  });

  testWidgets('a transition to a third value starts from where it is', (
    WidgetTester tester,
  ) async {
    Future<void> at(double width) => show(tester, <a.BoxStyle>[
      _wide(width),
      a.BoxStyle(transitions: <a.BoxTransition>[_move()]),
    ]);
    await at(100);
    await at(200);
    await tester.pump(_ms(100));
    await at(50);
    expect(await widthsAt(tester, <int>[100, 200]), about(<double>[100, 50]));
  });

  testWidgets('a transition waits for its delay and follows its curve', (
    WidgetTester tester,
  ) async {
    Future<void> at(double width) => show(tester, <a.BoxStyle>[
      _wide(width),
      a.BoxStyle(
        transitions: <a.BoxTransition>[
          _move(curve: a.BoxCurve.ease, delay: 100),
        ],
      ),
    ]);
    await at(100);
    await at(200);
    expect(
      await widthsAt(tester, <int>[50, 100, 150, 200, 300]),
      about(<double>[100, 100, 140.85, 180.24, 200]),
    );
  });

  testWidgets('only what a transition names takes time', (
    WidgetTester tester,
  ) async {
    Future<void> at(a.BoxStyle style) => show(tester, <a.BoxStyle>[
      style,
      a.BoxStyle(
        transitions: <a.BoxTransition>[
          _move(of: const <a.BoxChange>[a.BoxChange.opacity]),
        ],
      ),
    ]);
    await at(
      const a.BoxStyle(width: a.Length.px(100), background: _black, opacity: 1),
    );
    await at(
      const a.BoxStyle(width: a.Length.px(200), background: _black, opacity: 0),
    );
    expect(width(tester), 200);
    await tester.pump(_ms(100));
    expect(
      (await pixelsOf(tester)).at(10, 10),
      closeTo8(const Color(0xff808080)),
    );
    await tester.pump(_ms(100));
    expect(
      (await pixelsOf(tester)).at(10, 10),
      closeTo8(const Color(0xffffffff)),
    );
  });

  testWidgets('a color goes to another one through the ones between', (
    WidgetTester tester,
  ) async {
    Future<void> at(a.Color color) => show(tester, <a.BoxStyle>[
      a.BoxStyle(
        background: color,
        transitions: <a.BoxTransition>[
          _move(of: const <a.BoxChange>[a.BoxChange.all]),
        ],
      ),
    ]);
    await at(const a.Color(0x00ff0000));
    await at(const a.Color(0xff0000ff));
    await tester.pump(_ms(100));
    // Half of a color that covers nothing adds nothing of its own.
    expect(
      (await pixelsOf(tester)).at(10, 10),
      closeTo8(const Color(0xff8080ff)),
    );
  });

  final List<a.BoxFrame> frames = <a.BoxFrame>[
    a.BoxFrame(0, _wide(100)),
    a.BoxFrame(.5, _wide(200)),
    a.BoxFrame(1, _wide(120)),
  ];

  testWidgets('an animation runs through its frames and ends', (
    WidgetTester tester,
  ) async {
    await show(tester, <a.BoxStyle>[
      _wide(40),
      a.BoxStyle(
        animation: a.BoxAnimation(
          frames,
          duration: _ms(200),
          curve: a.BoxCurve.linear,
        ),
      ),
    ]);
    expect(
      await widthsAt(tester, <int>[50, 100, 150, 200, 250]),
      about(<double>[150, 200, 160, 40, 40]),
    );
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
  });

  testWidgets('an animation holds its ends and goes back and forth', (
    WidgetTester tester,
  ) async {
    await show(tester, <a.BoxStyle>[
      _wide(40),
      a.BoxStyle(
        animation: a.BoxAnimation(
          frames,
          duration: _ms(200),
          delay: _ms(100),
          curve: a.BoxCurve.linear,
          count: 2,
          alternates: true,
          holdsStart: true,
          holdsEnd: true,
        ),
      ),
    ]);
    expect(
      await widthsAt(tester, <int>[50, 150, 250, 300, 350, 400, 450, 600]),
      about(<double>[100, 150, 160, 120, 160, 200, 150, 100]),
    );
  });

  testWidgets('the curve of an animation runs between each two frames', (
    WidgetTester tester,
  ) async {
    await show(tester, <a.BoxStyle>[
      a.BoxStyle(
        animation: a.BoxAnimation(
          <a.BoxFrame>[
            a.BoxFrame(0, _wide(100)),
            a.BoxFrame(.5, _wide(200)),
            a.BoxFrame(1, _wide(100)),
          ],
          duration: _ms(400),
          count: null,
        ),
      ),
    ]);
    expect(
      await widthsAt(tester, <int>[100, 200, 300, 500]),
      about(<double>[180.24, 200, 119.76, 180.24]),
    );
    await show(tester, const <a.BoxStyle>[]);
  });

  testWidgets('a reader who wants less motion gets the calm layer', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await show(tester, <a.BoxStyle>[
      _wide(40),
      a.BoxStyle(
        animation: a.BoxAnimation(
          frames,
          duration: _ms(200),
          curve: a.BoxCurve.linear,
        ),
        on: const <a.BoxOn>[
          a.BoxOn(
            a.BoxWhen.reducedMotion,
            a.BoxStyle(animation: a.BoxAnimation.none),
          ),
        ],
      ),
    ]);
    expect(await widthsAt(tester, <int>[50, 100]), <double>[40, 40]);
  });

  testWidgets('an entry follows the scroll', (WidgetTester tester) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      const a.StyledBox(
        styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(400))],
      ),
      a.StyledBox(
        id: 'box',
        styles: <a.BoxStyle>[
          const a.BoxStyle(height: a.Length.px(100)),
          a.BoxStyle(
            animation: a.BoxAnimation(
              <a.BoxFrame>[
                a.BoxFrame(0, _wide(100)),
                a.BoxFrame(1, _wide(300)),
              ],
              curve: a.BoxCurve.linear,
              holdsStart: true,
              holdsEnd: true,
              entry: const a.EntryRange(0, .5),
            ),
          ),
        ],
      ),
      const a.StyledBox(
        styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(400))],
      ),
    ]);
    // The window is 300 high, so the box comes in between 100 and 200.
    Future<double> widthAt(double scroll) async {
      window.scroll.moveTo(y: scroll);
      await tester.pump();
      await tester.pump();
      return width(tester);
    }

    expect(await widthAt(0), 100);
    expect(await widthAt(125), closeTo(200, .5));
    expect(await widthAt(150), 300);
    expect(await widthAt(200), 300);
    expect(await widthAt(110), closeTo(140, .5));
  });

  testWidgets('a line grows and shrinks in time', (WidgetTester tester) async {
    Future<void> at(a.BoxStyle style) => pumpBoxes(tester, <a.Widget>[
      a.StyledBox(
        id: 'text',
        styles: <a.BoxStyle>[
          const a.BoxStyle(fontSize: a.Length.px(20)),
          style,
          a.BoxStyle(
            transitions: <a.BoxTransition>[
              _move(of: const <a.BoxChange>[a.BoxChange.all]),
            ],
          ),
        ],
        children: const <a.Widget>[a.TextRun('Line')],
      ),
    ]);
    double height() => areaOf(tester, 'text').height;
    await at(const a.BoxStyle(leading: 1));
    expect(height(), 20);
    await at(const a.BoxStyle(leading: 2));
    await tester.pump(_ms(100));
    expect(height(), closeTo(30, .1));
    await tester.pump(_ms(100));
    expect(height(), 40);
    // A factor and a length have nothing between them.
    await at(const a.BoxStyle(lineHeight: a.Length.px(60)));
    expect(height(), 60);
    await at(const a.BoxStyle(lineHeight: a.Length.em(1)));
    await tester.pump(_ms(100));
    expect(height(), closeTo(40, .1));
    await at(
      a.BoxStyle(
        animation: a.BoxAnimation(
          const <a.BoxFrame>[
            a.BoxFrame(0, a.BoxStyle(lineHeight: a.Length.px(20))),
            a.BoxFrame(1, a.BoxStyle(lineHeight: a.Length.px(80))),
          ],
          duration: _ms(200),
          curve: a.BoxCurve.linear,
        ),
      ),
    );
    await tester.pump(_ms(100));
    expect(height(), closeTo(50, .1));
  });

  testWidgets('a place and a clip take their time as well', (
    WidgetTester tester,
  ) async {
    Future<void> at(double left, a.BoxClip clip) =>
        pumpBoxes(tester, <a.Widget>[
          a.StyledBox(
            id: 'box',
            styles: <a.BoxStyle>[
              a.BoxStyle(
                position: a.BoxPosition.absolute,
                left: a.Length.px(left),
                top: a.Length.zero,
                width: const a.Length.px(100),
                height: const a.Length.px(20),
                background: _black,
                clip: clip,
                transitions: <a.BoxTransition>[
                  _move(
                    of: const <a.BoxChange>[a.BoxChange.left, a.BoxChange.clip],
                  ),
                ],
              ),
            ],
          ),
        ]);

    /// The first and the last dark pixel of the line [y].
    Future<(int, int)> inkAt(int y) async {
      final Pixels pixels = await pixelsOf(tester);
      final List<int> dark = <int>[
        for (int x = 0; x < 400; x++)
          if (pixels.at(x, y).computeLuminance() < .5) x,
      ];
      return dark.isEmpty ? (-1, -1) : (dark.first, dark.last);
    }

    a.BoxClip cut(double right) =>
        a.BoxClip.inset(a.Insets.only(right: a.Length.percent(right)));
    await at(0, cut(100));
    expect(await inkAt(10), (-1, -1));
    await at(200, cut(0));
    await tester.pump(_ms(50));
    expect(areaOf(tester, 'box').left, closeTo(50, .1));
    expect(await inkAt(10), (50, 74));
    await tester.pump(_ms(150));
    expect(await inkAt(10), (200, 299));

    // The corners of a shape go straight to their new places.
    a.BoxClip shape(double x) => a.BoxClip.polygon(<a.Shift>[
      const a.Shift(),
      a.Shift(x: a.Length.px(x)),
      a.Shift(x: a.Length.px(x), y: a.Length.full),
      const a.Shift(y: a.Length.full),
    ]);
    await at(200, shape(20));
    expect(await inkAt(10), (200, 219));
    await at(200, shape(60));
    await tester.pump(_ms(100));
    expect(await inkAt(10), (200, 239));
    await tester.pump(_ms(100));
    expect(await inkAt(10), (200, 259));
  });

  testWidgets('a page spares motion for a reader who asks for less', (
    WidgetTester tester,
  ) async {
    Future<void> at(double width) => pumpPage(
      tester,
      a.StyledPage(
        style: plainStyle,
        sparesMotion: true,
        child: a.StyledBox(
          id: 'box',
          styles: <a.BoxStyle>[
            _wide(width),
            a.BoxStyle(transitions: <a.BoxTransition>[_move()]),
          ],
        ),
      ),
    );
    await at(100);
    await at(200);
    expect(width(tester), 100);
    await tester.pumpAndSettle();
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await at(100);
    expect(width(tester), 100);
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
  });
}
