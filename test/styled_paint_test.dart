import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_paint_scenes.dart';
import 'styled_pump.dart';
import 'theme_fonts.dart';

const int _width = 240, _height = 160;

/// Pixels that may differ. Dashes along a round line start a part of a pixel
/// earlier or later than in Chromium, which rounds their way in a rougher grid.
const Map<String, int> _slack = <String, int>{
  'border_dashes': 40,
  'outlines': 60,
  'border_mixes': 180,
  'sized_fills': 24,
};

/// How far a pixel of [one] is from the nearest one of [other] next to it.
/// The edge of a shape may lie a part of a pixel further on.
int _distance(Pixels one, Pixels other, int x, int y) {
  int best = 255;
  for (int dy = -1; dy <= 1; dy++) {
    for (int dx = -1; dx <= 1; dx++) {
      final int nx = x + dx, ny = y + dy;
      if (nx < 0 || ny < 0 || nx >= _width || ny >= _height) continue;
      int far = 0;
      for (int channel = 0; channel < 3; channel++) {
        far = math.max(
          far,
          (one.channel(x, y, channel) - other.channel(nx, ny, channel)).abs(),
        );
      }
      best = math.min(best, far);
    }
  }
  return best;
}

void main() {
  setUpAll(loadThemeFonts);

  for (final String name in paintScenes.keys) {
    testWidgets('$name looks as in Chromium', (WidgetTester tester) async {
      await pumpPage(
        tester,
        paintPage(name),
        size: Size(_width.toDouble(), _height.toDouble()),
      );
      final Pixels got = await pixelsOf(tester);
      final Pixels wanted = (await tester.runAsync(() async {
        final ui.Codec codec = await ui.instantiateImageCodec(
          File('test/goldens/styled/$name.png').readAsBytesSync(),
        );
        return Pixels.of((await codec.getNextFrame()).image);
      }))!;
      final List<String> wrong = <String>[];
      for (int y = 0; y < _height; y++) {
        for (int x = 0; x < _width; x++) {
          if (_distance(got, wanted, x, y) > 24 ||
              _distance(wanted, got, x, y) > 24) {
            wrong.add('($x, $y) ${got.at(x, y)} for ${wanted.at(x, y)}');
          }
        }
      }
      expect(
        wrong.length,
        lessThanOrEqualTo(_slack[name] ?? 6),
        reason: wrong.take(12).join('\n'),
      );
    });
  }

  testWidgets('a color with two values follows the page', (
    WidgetTester tester,
  ) async {
    const a.DuoColor ground = a.DuoColor(0xfff0f0f0, 0xff101010);
    a.StyledPage page({required bool dark}) => a.StyledPage(
      style: plainStyle.under(const a.BoxStyle(background: ground)),
      dark: dark,
      child: const a.StyledBox(
        styles: <a.BoxStyle>[
          a.BoxStyle(
            width: a.Length.px(40),
            height: a.Length.px(40),
            fills: <a.BoxFill>[
              a.LinearFill(90, <a.ColorStop>[
                a.ColorStop(a.DuoColor(0xff336699, 0xff99ccff)),
                a.ColorStop(a.DuoColor(0xff336699, 0xff99ccff)),
              ]),
            ],
          ),
        ],
      ),
    );
    await pumpPage(tester, page(dark: false));
    Pixels seen = await pixelsOf(tester);
    expect(seen.at(20, 20), const Color(0xff336699));
    expect(seen.at(200, 200), const Color(0xfff0f0f0));
    await pumpPage(tester, page(dark: true));
    seen = await pixelsOf(tester);
    expect(seen.at(20, 20), const Color(0xff99ccff));
    expect(seen.at(200, 200), const Color(0xff101010));
  });
}
