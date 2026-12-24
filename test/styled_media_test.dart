import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_path.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

/// Four by two pixels, red on the left and green on the right.
const String _halves =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAQAAAACCAIAAADwyuo0AAAAE0lEQVR4nGP4z8AARAz/kRCEAgBrrgf5WS318wAAAABJRU5ErkJggg==';

/// Two by two blue pixels.
const String _blue =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAD0lEQVR4nGNgYPgPRmAKABf2A/1+6zfzAAAAAElFTkSuQmCC';

const Color _red = Color(0xffff0000);
const Color _green = Color(0xff00ff00);
const Color _white = Color(0xffffffff);

void main() {
  setUpAll(loadThemeFonts);

  /// Decoding takes real time.
  Future<void> load(WidgetTester tester) async {
    for (int i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
  }

  testWidgets('a picture keeps its place and tells when it is there', (
    WidgetTester tester,
  ) async {
    int loads = 0;
    await pumpBoxes(tester, <a.Widget>[
      a.StyledImage(
        _halves,
        alt: '',
        width: 4,
        height: 2,
        onLoaded: () => loads++,
        styles: const <a.BoxStyle>[
          a.BoxStyle(display: a.BoxDisplay.block, width: a.Length.px(80)),
        ],
      ),
      const a.StyledBox(id: 'after'),
    ]);
    expect(areaOf(tester, 'after').top, 40);
    await load(tester);
    expect(loads, 1);
    expect(areaOf(tester, 'after').top, 40);
    final Pixels pixels = await pixelsOf(tester);
    expect(pixels.at(10, 20), closeTo8(_red));
    expect(pixels.at(70, 20), closeTo8(_green));
    await pumpBoxes(tester, const <a.Widget>[]);
  });

  testWidgets('a picture without a size takes the one of its file', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, const <a.Widget>[
      a.StyledImage(
        _halves,
        alt: '',
        styles: <a.BoxStyle>[a.BoxStyle(display: a.BoxDisplay.block)],
      ),
      a.StyledBox(id: 'after'),
    ]);
    expect(areaOf(tester, 'after').top, 0);
    await load(tester);
    expect(areaOf(tester, 'after').top, 2);
    await pumpBoxes(tester, const <a.Widget>[]);
  });

  testWidgets('a picture fits its box the way its style says', (
    WidgetTester tester,
  ) async {
    Future<Pixels> show(a.BoxFit fit, {a.BoxStyle? more}) async {
      await pumpBoxes(tester, <a.Widget>[
        a.StyledImage(
          _halves,
          alt: '',
          width: 4,
          height: 2,
          styles: <a.BoxStyle>[
            a.BoxStyle(
              display: a.BoxDisplay.block,
              width: const a.Length.px(80),
              height: const a.Length.px(80),
              fit: fit,
            ),
            ?more,
          ],
        ),
      ]);
      await load(tester);
      return pixelsOf(tester);
    }

    final Pixels whole = await show(a.BoxFit.contain);
    expect(whole.at(10, 10), closeTo8(_white));
    expect(whole.at(10, 40), closeTo8(_red));
    expect(whole.at(10, 70), closeTo8(_white));
    final Pixels full = await show(a.BoxFit.cover);
    expect(full.at(5, 5), closeTo8(_red));
    expect(full.at(75, 75), closeTo8(_green));
    final Pixels stretched = await show(a.BoxFit.fill);
    expect(stretched.at(5, 5), closeTo8(_red));
    expect(stretched.at(75, 75), closeTo8(_green));
  });

  testWidgets('a sharp screen gets the sharper file', (
    WidgetTester tester,
  ) async {
    a.Widget page() => const a.StyledPage(
      style: plainStyle,
      child: a.StyledImage(
        _halves,
        alt: '',
        width: 40,
        height: 20,
        densities: <a.ImageDensity>[a.ImageDensity(2, _blue)],
        styles: <a.BoxStyle>[a.BoxStyle(display: a.BoxDisplay.block)],
      ),
    );
    await pumpPage(tester, page());
    await load(tester);
    expect((await pixelsOf(tester)).at(5, 10), closeTo8(_red));
    tester.view.devicePixelRatio = 2;
    await tester.pump();
    await load(tester);
    expect(
      (await pixelsOf(tester)).at(5, 10),
      closeTo8(const Color(0xff0000ff)),
    );
  });

  testWidgets('a title shows beside a pointer that rests on the box', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, const <a.Widget>[
      a.StyledBox(
        id: 'box',
        title: 'What it does',
        styles: <a.BoxStyle>[
          a.BoxStyle(width: a.Length.px(50), height: a.Length.px(50)),
        ],
      ),
    ]);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: const Offset(300, 200));
    await mouse.moveTo(areaOf(tester, 'box').center);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('What it does'), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('What it does'), findsOneWidget);
    await mouse.moveTo(const Offset(300, 200));
    await tester.pump();
    expect(find.text('What it does'), findsNothing);
    await mouse.removePointer();
  });

  group('the notation of a path', () {
    Rect boundsOf(String text) => pathOf(text).getBounds();

    test('knows lines, both ways to give a place, and closing', () {
      expect(boundsOf('M10 10H30V40Z'), const Rect.fromLTRB(10, 10, 30, 40));
      expect(boundsOf('m10 10h20v30z'), const Rect.fromLTRB(10, 10, 30, 40));
      // More pairs after a move are lines.
      expect(boundsOf('m1 1 2 0 0 2'), const Rect.fromLTRB(1, 1, 3, 3));
      // After closing, the next line starts where the shape did.
      expect(boundsOf('M5 5h5v5zl-5-5'), const Rect.fromLTRB(0, 0, 10, 10));
    });

    test('reads numbers without space between them', () {
      expect(
        boundsOf('M.5.5L-1.5-1.5'),
        const Rect.fromLTRB(-1.5, -1.5, .5, .5),
      );
      expect(boundsOf('M1e1 0L2E+1,5'), const Rect.fromLTRB(10, 0, 20, 5));
      expect(boundsOf('M0 0a5 5 0 0110 0'), boundsOf('M0 0 a5,5 0 0,1 10,0'));
    });

    test('draws arcs, also where the radius is too small', () {
      final Path half = pathOf('M0 10A10 10 0 0 1 20 10');
      expect(half.getBounds().top, closeTo(0, .01));
      expect(half.contains(const Offset(10, 1)), isTrue);
      expect(half.contains(const Offset(10, 11)), isFalse);
      final Path grown = pathOf('M0 10A1 1 0 0 1 20 10');
      expect(grown.getBounds().top, closeTo(0, .01));
      final Path other = pathOf('M0 10A10 10 0 0 0 20 10');
      expect(other.contains(const Offset(10, 19)), isTrue);
    });

    test('mirrors the handle of the curve before', () {
      double topOf(String text) {
        final Path path = pathOf(text);
        return path.computeMetrics().first.extractPath(0, 1e6).getBounds().top;
      }

      expect(
        topOf('M0 0C0 10 10 10 10 0S20-10 20 0'),
        closeTo(topOf('M0 0C0 10 10 10 10 0C10-10 20-10 20 0'), .01),
      );
      expect(
        topOf('M0 0Q5 10 10 0T20 0'),
        closeTo(topOf('M0 0Q5 10 10 0Q15-10 20 0'), .01),
      );
    });

    test('keeps what came before a mistake', () {
      expect(boundsOf('M0 0L10 10L20 x'), const Rect.fromLTRB(0, 0, 10, 10));
      expect(boundsOf(''), Rect.zero);
    });
  });
}
