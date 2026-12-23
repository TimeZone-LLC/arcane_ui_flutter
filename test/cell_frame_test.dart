import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const Color _ink = Color(0xff000000);

/// Darkness of each pixel of [frame], by row.
Future<List<List<int>>> _paint(
  CellFrame frame,
  Size size, {
  TextDirection direction = TextDirection.ltr,
}) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  frame.paint(Canvas(recorder), size, textDirection: direction);
  final int width = size.width.toInt(), height = size.height.toInt();
  final ui.Image image = recorder.endRecording().toImageSync(width, height);
  final ByteData pixels = (await image.toByteData())!;
  image.dispose();
  return <List<int>>[
    for (int y = 0; y < height; y++)
      <int>[
        for (int x = 0; x < width; x++)
          pixels.getUint8((y * width + x) * 4 + 3),
      ],
  ];
}

Future<void> _show(
  WidgetTester tester,
  a.Widget child, {
  bool rtl = false,
  double scale = 1,
}) async {
  tester.view
    ..physicalSize = const Size(800, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ArcaneApp(
      services: a.PlatformServices(),
      child: a.Theme(
        data: a.ArcaneTheme.ascii,
        child: a.ArcaneDirection(
          value: rtl ? a.ArcaneDirectionValue.rtl : a.ArcaneDirectionValue.ltr,
          children: <a.Widget>[child],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the sides of a frame meet at every corner', (tester) async {
    const Size size = Size(120, 64);
    for (final CellRule rule in <CellRule>[CellRule.single, CellRule.heavy]) {
      final List<List<int>> image = (await tester.runAsync(
        () => _paint(
          CellFrame(ink: _ink, corner: CellCorner.square, rule: rule),
          size,
        ),
      ))!;
      for (int x = 6; x < 114; x++) {
        expect(image[8][x], greaterThan(150), reason: '$rule top $x');
        expect(image[55][x], greaterThan(150), reason: '$rule bottom $x');
      }
      for (int y = 9; y < 55; y++) {
        expect(image[y][4] + image[y][5], greaterThan(150), reason: '$rule $y');
        expect(image[y][114] + image[y][115], greaterThan(150));
      }
    }
  });

  testWidgets('a sign follows the direction of the page', (tester) async {
    const CellFrame frame = CellFrame(ink: _ink, mark: CellMark.star);
    const Size size = Size(160, 64);
    final List<List<int>> ltr = (await tester.runAsync(
      () => _paint(frame, size),
    ))!;
    final List<List<int>> rtl = (await tester.runAsync(
      () => _paint(frame, size, direction: TextDirection.rtl),
    ))!;
    expect(ltr[8][33], greaterThan(200));
    expect(rtl[8][160 - 33], greaterThan(200));
    // The rule leaves room around the sign.
    expect(ltr[8][23], 0);
    expect(rtl[8][160 - 23], 0);
  });

  testWidgets('a dotted scene frame is drawn in dashed cells', (tester) async {
    const String art = '⠙⠷⣄⡀';
    await _show(
      tester,
      const a.AsciiFrame(
        style: a.AsciiFrameStyle.dotted,
        motif: art,
        child: a.Text('Run'),
      ),
    );
    final Iterable<CellFrame> frames = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((CustomPaint paint) => paint.painter)
        .whereType<CellFramePainter>()
        .map((CellFramePainter painter) => painter.frame);
    expect(frames.single.rule, CellRule.dashed);
    expect(find.text(art), findsNWidgets(2));
    expect(find.text('╮'), findsNothing);
  });

  testWidgets('a field list is as wide as its field and opens its frame', (
    tester,
  ) async {
    await _show(
      tester,
      a.Center(
        child: a.SizedBox(
          width: 640,
          child: a.ArcaneSelect.strings(
            label: 'Guide',
            value: 'Core',
            options: const <String>['Core', 'Themes'],
            onChanged: (_) {},
          ),
        ),
      ),
    );
    CellFrame frame() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((CustomPaint paint) => paint.foregroundPainter)
        .whereType<CellFramePainter>()
        .first
        .frame;
    expect((frame().ends, frame().rule), (true, CellRule.single));
    await tester.tap(find.text('Core'));
    await tester.pumpAndSettle();
    expect(frame().rule, CellRule.twin);
    // A row ends one cell inside the frame.
    final Rect row = tester.getRect(find.byType(MenuItemButton).first);
    expect(row.width, closeTo(640 - 2 * cellWidth, 1));
  });

  testWidgets('popups open from the side a page is read from', (tester) async {
    await _show(
      tester,
      a.ArcaneDatePicker(
        label: 'Return by',
        value: DateTime(2026, 4, 24),
        onChanged: (_) {},
      ),
      rtl: true,
    );
    final Finder trigger = find.text('Apr 24, 2026');
    final double end = tester.getRect(trigger).right;
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    final Rect month = tester.getRect(find.byType(PaperSurface).last);
    expect(month.right, greaterThan(end));
    expect(month.left, greaterThan(200));
  });

  testWidgets('marks and frames grow with the text', (tester) async {
    Future<(Size, Size, Size)> sizes(double scale) async {
      await _show(
        tester,
        a.Collection(
          children: <a.Widget>[
            a.ArcaneCheckbox(checked: true, label: 'Read', onChanged: (_) {}),
            const a.Button.primary(label: 'Save'),
          ],
        ),
        scale: scale,
      );
      return (
        tester.getSize(find.text('×').first),
        tester.getSize(find.text('Save')),
        tester.getSize(
          find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(AnimatedContainer),
          ),
        ),
      );
    }

    final (Size mark, Size word, Size frame) = await sizes(1);
    final (Size wideMark, Size wideWord, Size wideFrame) = await sizes(2);
    expect(wideMark.width, closeTo(mark.width * 2, 1));
    expect(wideWord.height, greaterThan(word.height * 1.8));
    expect(
      wideFrame.height - wideWord.height,
      closeTo(frame.height - word.height, 1),
    );
    expect(tester.takeException(), isNull);
  });
}
