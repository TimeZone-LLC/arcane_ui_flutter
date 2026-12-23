import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/meter_face.dart' show MeterFace, PixelArt;
import 'package:arcane_ui_flutter/src/bars.dart' show RingGauge;
import 'package:arcane_ui_flutter/src/fonts.dart' show LucideMark;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/arcane.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

const Color _ink = Color(0xff000000);

/// Paints on a transparent sheet and reports which logical pixels are filled.
Future<bool Function(int x, int y)> _paint(
  WidgetTester tester,
  Size size,
  void Function(Canvas canvas) draw,
) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = picture.toImageSync(
    size.width.toInt(),
    size.height.toInt(),
  );
  final ByteData bytes = (await tester.runAsync<ByteData?>(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final int width = image.width;
  image.dispose();
  picture.dispose();
  return (int x, int y) => bytes.getUint8((y * width + x) * 4 + 3) > 0;
}

/// An author's theme with six colors and its own measures.
const a.ArcaneTheme _harbor = a.ArcaneTheme(
  'Harbor',
  columns: a.ArcaneTheme.grid,
  colors: a.Palette(
    0xfffff1cc,
    0xffffffff,
    0xff101010,
    0xff494949,
    0xffffcf39,
    0xff101010,
  ),
  radius: 5,
  controls: a.ControlConfig(
    heightSm: 30,
    heightMd: 38,
    heightLg: 46,
    paddingX: 17,
    fontSize: 14,
    labelGap: 7,
  ),
);

void main() {
  testWidgets('pixel marks fill the cells they share with the web', (
    WidgetTester tester,
  ) async {
    for (final PixelArt art in <PixelArt>[
      PixelArt.tick,
      PixelArt.dot,
      PixelArt.edge,
      PixelArt.grip,
    ]) {
      const int cell = 3;
      final Size size = Size(art.columns * 3.0, art.rows * 3.0);
      for (final bool mirrored in <bool>[false, true]) {
        final bool Function(int, int) filled = await _paint(
          tester,
          size,
          (Canvas canvas) => paintPixels(
            canvas,
            art,
            Offset.zero & size,
            _ink,
            mirrored: mirrored,
          ),
        );
        for (int row = 0; row < art.rows; row++) {
          for (int column = 0; column < art.columns; column++) {
            final int source = mirrored ? art.columns - 1 - column : column;
            expect(
              filled(column * cell + 1, row * cell + 1),
              art.cells[row].contains(source),
              reason: '$row,$column mirrored: $mirrored',
            );
          }
        }
      }
    }
  });

  testWidgets('a pixel run is solid up to its loose end', (
    WidgetTester tester,
  ) async {
    const Size size = Size(60, 8);
    final bool Function(int, int) filled = await _paint(
      tester,
      size,
      (Canvas canvas) =>
          paintPixelRun(canvas, const Rect.fromLTWH(0, 0, 40, 8), _ink),
    );
    for (int x = 0; x < 32; x++) {
      expect(filled(x, 0) && filled(x, 7), isTrue, reason: '$x');
    }
    expect(filled(35, 1), isFalse);
    expect(filled(37, 1), isTrue);
    for (int x = 40; x < 60; x++) {
      expect(filled(x, 4), isFalse, reason: '$x');
    }
  });

  testWidgets('a narrow run stays inside its bounds', (
    WidgetTester tester,
  ) async {
    final bool Function(int, int) filled = await _paint(
      tester,
      const Size(24, 8),
      (Canvas canvas) => paintPixelRun(
        canvas,
        const Rect.fromLTWH(8, 0, 4, 8),
        _ink,
        start: true,
      ),
    );
    for (int x = 0; x < 24; x++) {
      if (x >= 8 && x < 12) continue;
      for (int y = 0; y < 8; y++) {
        expect(filled(x, y), isFalse, reason: '$x,$y');
      }
    }
  });

  testWidgets('a focus ring clears the control and its lip in whole pixels', (
    WidgetTester tester,
  ) async {
    const Size control = Size(40.3, 20);
    final bool Function(int, int) filled = await _paint(
      tester,
      const Size(56, 40),
      (Canvas canvas) {
        canvas.translate(8, 8);
        FocusRing.around(
          _harbor,
          radius: 6,
          color: _ink,
          lip: 3,
        ).paint(canvas, control);
      },
    );
    List<int> run(int length, bool Function(int at) test) => <int>[
      for (int at = 0; at < length; at++)
        if (test(at)) at,
    ];
    expect(run(56, (int x) => filled(x, 18)), <int>[4, 5, 50, 51]);
    expect(run(40, (int y) => filled(28, y)), <int>[4, 5, 33, 34]);
  });

  test('a theme without a family has the house look and its own measures', () {
    final NativeLook look = NativeLook.of(_harbor);
    expect(look, isA<ArcaneLook>());
    final MenuLook menu = look.menu();
    expect(menu.corners, BorderRadius.circular(5));
    expect(menu.text.fontSize, 14);
    expect(menu.padding.horizontal, 34);
    expect(
      NativeLook.of(_harbor.preferences(highContrast: true)),
      isNot(isA<ArcaneLook>()),
    );
  });

  testWidgets('buttons and fields take the measures of the theme', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      _harbor,
      a.Collection(
        children: <a.Widget>[
          a.Center(
            child: a.Button(label: 'Save', onPressed: () {}),
          ),
          a.TextInput(label: 'Name', onChanged: (String _) {}),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final Finder face = find.descendant(
      of: find.byType(FilledButton),
      matching: find.byType(AnimatedContainer),
    );
    expect(tester.getSize(face).height, 38);
    final BoxDecoration paint =
        tester.widget<AnimatedContainer>(face).decoration! as BoxDecoration;
    expect(paint.borderRadius, BorderRadius.circular(5));
    expect(paint.color, Color(_harbor.colors.accent));
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).style.fontSize,
      14,
    );
  });

  testWidgets('a search field keeps its height around the clear button', (
    WidgetTester tester,
  ) async {
    Rect empty = Rect.zero;
    for (final String query in <String>['', 'emma']) {
      await show(
        tester,
        a.ArcaneTheme.arcane,
        a.Search(label: 'Find a book', value: query, onChanged: (String _) {}),
      );
      await tester.pumpAndSettle();
      final Rect field = tester.getRect(find.byType(TextField));
      if (query.isEmpty) {
        empty = field;
        expect(find.byType(FilledButton), findsNothing);
      } else {
        expect(field, empty);
        final Rect mark = tester.getRect(
          find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(LucideMark),
          ),
        );
        expect(mark.center.dy, closeTo(field.center.dy, 1));
        expect(field.right - mark.center.dx, inInclusiveRange(16, 30));
      }
    }
  });

  testWidgets('a faint accent still marks progress on every surface', (
    WidgetTester tester,
  ) async {
    await show(tester, _harbor, const a.ArcaneCircularProgress(value: .5));
    final RingGauge ring = tester.widget<RingGauge>(find.byType(RingGauge));
    final a.ThemePalette p = _harbor.colors.roles!;
    expect(ring.color, Color(p.mark));
    for (final int surface in <int>[
      ring.track.toARGB32(),
      p.background,
      p.card,
    ]) {
      expect(
        a.contrastRatio(ring.color.toARGB32(), surface),
        greaterThanOrEqualTo(3),
      );
    }
    expect(MeterFace.resolve(_harbor)!.ink, p.mark);
  });
}
