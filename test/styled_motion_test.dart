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
}
