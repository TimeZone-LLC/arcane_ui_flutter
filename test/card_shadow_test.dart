import 'dart:ui' show ImageByteFormat;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('family shadows stay outside translucent cards', (tester) async {
    const key = Key('surface');
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ArcaneApp(
          child: a.Theme(
            data: a.ArcaneTheme.neubrutalism,
            child: const a.Container(
              color: a.Color(0xffffffff),
              child: a.Center(
                child: a.SizedBox(
                  width: 100,
                  height: 80,
                  child: a.Card(
                    backgroundColor: a.Color(0x800000ff),
                    child: a.SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(key),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        final pixels = (await image.toByteData(
          format: ImageByteFormat.rawRgba,
        ))!;
        int sample(int dx) => pixels.getUint32(
          ((image.height ~/ 2) * image.width + image.width ~/ 2 + dx) * 4,
        );
        expect(sample(0), 0x7f7fffff);
        expect(sample(52), 0x000000ff);
      } finally {
        image.dispose();
      }
    });
  });

  // The house family draws a theme that names no style.
  const plain = a.ArcaneTheme(
    'Plain',
    columns: a.ArcaneTheme.grid,
    surfaceStyle: a.SurfaceStyle.classic,
    radius: 0,
    elevation: 2,
    colors: a.Palette(
      0xffbcbcbc,
      0xffdedede,
      0xff000000,
      0xff333333,
      0xff000080,
      0xffffffff,
    ),
  );
  testWidgets('elevated shadows stay outside translucent cards', (
    tester,
  ) async {
    const key = Key('surface');
    for (final color in [0x00000000, 0x800000ff]) {
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ArcaneApp(
            child: a.ArcaneThemeProvider(
              theme: plain,
              brightness: a.Brightness.light,
              child: a.Container(
                color: const a.Color(0xffffffff),
                child: a.Center(
                  child: a.SizedBox(
                    width: 100,
                    height: 80,
                    child: a.Card(
                      backgroundColor: a.Color(color),
                      child: const a.SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final pixels = (await image.toByteData(
            format: ImageByteFormat.rawRgba,
          ))!;
          int sample(int dy) => pixels.getUint32(
            ((image.height ~/ 2 + dy) * image.width + image.width ~/ 2) * 4,
          );
          final edge = (plain.borderColor << 8 | 0xff) & 0xffffffff;
          expect(sample(0), color == 0 ? 0xffffffff : 0x7f7fffff);
          expect(sample(39 - plain.borderWidth.toInt()), sample(0));
          expect(sample(40), edge);
          expect(sample(41), edge);
          expect(sample(43), 0xffffffff);
        } finally {
          image.dispose();
        }
      });
    }
  });
}
