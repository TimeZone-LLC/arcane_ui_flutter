import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_ui_flutter/src/gap_before.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a hairline between two pixels takes one of them whole', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const Color ink = Color(0xff101014), paper = Color(0xfff2f1ee);
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder)
      ..drawColor(paper, BlendMode.src)
      ..translate(0, .4);
    const PixelBorder(bottom: BorderSide(color: ink))
        .paint(canvas, const Rect.fromLTWH(0, 0, 4, 10));
    final Set<int> rows = (await tester.runAsync(() async {
      final ui.Image image = await recorder.endRecording().toImage(4, 12);
      final Uint32List pixels = (await image.toByteData())!.buffer
          .asUint32List();
      image.dispose();
      return <int>{for (int y = 0; y < 12; y++) pixels[y * 4 + 2]};
    }))!;
    expect(rows, hasLength(2));
  });

  testWidgets('an anchor starts on a whole pixel in a layer that does not', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const Key sheet = ValueKey<String>('sheet');
    const Key block = ValueKey<String>('block');
    const EdgeInsets nudge = EdgeInsets.only(left: 2.3, top: 3.4);
    await tester.pumpWidget(
      const Align(
        alignment: Alignment.topLeft,
        child: RepaintBoundary(
          key: sheet,
          child: Padding(
            padding: nudge,
            child: Opacity(
              opacity: .5,
              child: PixelAnchor(
                child: Padding(
                  padding: nudge,
                  child: PixelAnchor(
                    child: ColoredBox(
                      key: block,
                      color: Color(0xff101014),
                      child: SizedBox.square(dimension: 4),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getTopLeft(find.byKey(block)), const Offset(4, 6));
    final RenderRepaintBoundary boundary = tester.renderObject(
      find.byKey(sheet),
    );
    final Set<int> shades = (await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage();
      final Uint32List pixels = (await image.toByteData())!.buffer
          .asUint32List();
      image.dispose();
      return pixels.toSet();
    }))!;
    expect(shades, hasLength(2));
  });

  testWidgets('a child without a height takes no gap', (
    WidgetTester tester,
  ) async {
    Future<double> height(double child) async {
      await tester.pumpWidget(
        Align(
          alignment: Alignment.topLeft,
          child: GapBefore(12, child: SizedBox(width: 20, height: child)),
        ),
      );
      return tester.getSize(find.byType(GapBefore)).height;
    }

    expect(await height(0), 0);
    expect(await height(20), 32);
  });
}
