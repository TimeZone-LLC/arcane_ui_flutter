import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  late a.PageWindow window;
  int taps = 0;

  Future<void> show(WidgetTester tester) {
    taps = 0;
    return pumpPage(
      tester,
      a.StyledPage(
        style: plainStyle,
        selection: const a.BoxStyle(
          background: a.Color(0xff00ff00),
          color: a.Color(0xff0000ff),
        ),
        child: a.StyledBox(
          children: <a.Widget>[
            Peek((a.PageWindow found) => window = found),
            a.StyledBox(
              id: 'one',
              tag: a.BoxTag.p,
              children: <a.Widget>[
                const a.TextRun('Alpha beta '),
                a.StyledBox.text('gamma', id: 'part'),
                const a.TextRun(' delta'),
              ],
            ),
            a.StyledBox.text(
              'never this',
              id: 'none',
              tag: a.BoxTag.p,
              styles: const <a.BoxStyle>[
                a.BoxStyle(textPicking: a.TextPicking.none),
              ],
            ),
            a.StyledBox(
              tag: a.BoxTag.button,
              children: const <a.Widget>[a.TextRun('Press')],
              onTap: () => taps++,
            ),
            a.StyledBox.text(
              'one two three',
              id: 'all',
              tag: a.BoxTag.p,
              styles: const <a.BoxStyle>[
                a.BoxStyle(textPicking: a.TextPicking.all),
              ],
            ),
            a.StyledBox.text(
              'a link here',
              id: 'link',
              tag: a.BoxTag.a,
              href: '#one',
              onTap: () => taps++,
            ),
            a.StyledBox.text('Last words', id: 'last', tag: a.BoxTag.p),
          ],
        ),
      ),
    );
  }

  /// What the copy keys put on the clipboard.
  Future<String?> copied(WidgetTester tester) async {
    String? text;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          text = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    final LogicalKeyboardKey hold =
        debugDefaultTargetPlatformOverride == TargetPlatform.macOS
        ? LogicalKeyboardKey.metaLeft
        : LogicalKeyboardKey.controlLeft;
    await tester.sendKeyDownEvent(hold);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(hold);
    await tester.pump();
    return text;
  }

  Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
    final TestGesture hand = await tester.startGesture(
      from,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(milliseconds: 20));
    await hand.moveTo(Offset.lerp(from, to, .5)!);
    await tester.pump(const Duration(milliseconds: 20));
    await hand.moveTo(to);
    await tester.pump(const Duration(milliseconds: 20));
    await hand.up();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('a mouse drag selects the letters under it', (
    WidgetTester tester,
  ) async {
    await show(tester);
    final Rect part = areaOf(tester, 'part');
    await drag(tester, part.centerLeft, part.centerRight);
    expect(await copied(tester), 'gamma');
    final Pixels pixels = await pixelsOf(tester);
    final Color inside = pixels.at(part.left + 1, part.top + 1);
    expect(inside, closeTo8(const Color(0xff00ff00)));
    expect(
      pixels.at(part.left - 3, part.top + 1),
      closeTo8(const Color(0xffffffff)),
    );
  });

  testWidgets('a drag over the page leaves out what cannot be selected', (
    WidgetTester tester,
  ) async {
    await show(tester);
    final Rect one = areaOf(tester, 'one'), last = areaOf(tester, 'last');
    await drag(tester, one.centerLeft, last.centerLeft + const Offset(300, 0));
    final String text = (await copied(tester))!;
    expect(text, startsWith('Alpha beta gamma delta\n'));
    expect(text, contains('one two three'));
    expect(text, contains('a link here'));
    expect(text, endsWith('Last words'));
    expect(text, isNot(contains('never')));
    expect(text, isNot(contains('Press')));
    expect(taps, 0);
  });

  testWidgets('two clicks take a word, three the paragraph', (
    WidgetTester tester,
  ) async {
    await show(tester);
    final Offset at = areaOf(tester, 'part').center;
    Future<void> click() async {
      await tester.tapAt(at, kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(milliseconds: 40));
    }

    await click();
    await click();
    expect(await copied(tester), 'gamma');
    await click();
    expect((await copied(tester))!.trim(), 'Alpha beta gamma delta');
  });

  testWidgets('a click on text that is picked as a whole takes all of it', (
    WidgetTester tester,
  ) async {
    await show(tester);
    await tester.tapAt(
      areaOf(tester, 'all').centerLeft + const Offset(20, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect((await copied(tester))?.trim(), 'one two three');
  });

  testWidgets('a click on a link still follows it and selects nothing', (
    WidgetTester tester,
  ) async {
    await show(tester);
    final Rect link = areaOf(tester, 'link');
    await tester.tapAt(
      link.centerLeft + const Offset(10, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(taps, 1);
    expect(window.address.fragment, 'one');
    expect(await copied(tester), isNull);
  });

  testWidgets('a click beside it lets the selection go', (
    WidgetTester tester,
  ) async {
    await show(tester);
    final Rect part = areaOf(tester, 'part');
    await drag(tester, part.centerLeft, part.centerRight);
    await tester.tapAt(const Offset(300, 280), kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      (await pixelsOf(tester)).at(part.left + 1, part.top + 1),
      closeTo8(const Color(0xffffffff)),
    );
  });
}
