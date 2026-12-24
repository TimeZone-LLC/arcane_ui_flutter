import 'dart:io';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

/// Hanken Grotesk, which rises by 1 em and hangs down by .303 em, with a line
/// gap of .2 em.
Future<void> _loadGapped() async {
  final Uint8List bytes = File('lib/fonts/HankenGrotesk-400.ttf')
      .readAsBytesSync();
  final ByteData data = ByteData.sublistView(bytes);
  final int tables = data.getUint16(4);
  for (int entry = 12; entry < 12 + tables * 16; entry += 16) {
    final String name = String.fromCharCodes(bytes, entry, entry + 4);
    final int at = data.getUint32(entry + 8);
    if (name == 'hhea') data.setInt16(at + 8, 200);
    if (name == 'OS/2') data.setInt16(at + 72, 200);
  }
  final FontLoader loader = FontLoader('Gapped')
    ..addFont(Future<ByteData>.value(data));
  await loader.load();
}

void main() {
  setUpAll(() async {
    await loadThemeFonts();
    await _loadGapped();
  });

  testWidgets('the gap between lines is no part of an inline box', (
    WidgetTester tester,
  ) async {
    for (final (
          double size,
          double? leading,
          double line,
          double top,
          double high,
        )
        in <(double, double?, double, double, double)>[
          (13, null, 20, 1, 17),
          (13, 1.5, 19.5, 1, 17),
          (20, null, 30, 2, 26),
          (20, 1.5, 30, 2, 26),
          (33, null, 50, 3, 43),
          (33, 1.5, 49.5, 3, 43),
        ]) {
      await pumpPage(
        tester,
        a.StyledPage(
          style: a.BoxStyle(
            fonts: const <String>['Gapped'],
            fontSize: a.Length.px(size),
            leading: leading,
          ),
          child: const a.StyledBox(
            id: 'around',
            children: <a.Widget>[
              a.StyledBox(
                id: 'inline',
                tag: a.BoxTag.span,
                styles: <a.BoxStyle>[
                  a.BoxStyle(background: a.Color(0xffff0000)),
                ],
                children: <a.Widget>[a.TextRun('Words')],
              ),
            ],
          ),
        ),
      );
      final Rect inline = areaOf(tester, 'inline');
      expect(
        (areaOf(tester, 'around').height, inline.top, inline.height),
        (line, top, high),
        reason: '$size $leading',
      );
    }
  });

  testWidgets('an absolute box without a side stays where its line starts', (
    WidgetTester tester,
  ) async {
    const a.BoxStyle loose = a.BoxStyle(
      position: a.BoxPosition.absolute,
      width: a.Length.px(10),
      height: a.Length.px(10),
    );
    for (final (a.TextAlign align, a.BoxTag tag, double left)
        in const <(a.TextAlign, a.BoxTag, double)>[
          (a.TextAlign.start, a.BoxTag.span, 0),
          (a.TextAlign.center, a.BoxTag.span, 100),
          (a.TextAlign.right, a.BoxTag.span, 200),
          (a.TextAlign.center, a.BoxTag.div, 0),
        ]) {
      for (final bool isBetween in const <bool>[false, true]) {
        final List<a.Widget> beside = <a.Widget>[
          if (isBetween)
            const a.StyledBox(children: <a.Widget>[a.TextRun('a')]),
        ];
        await pumpBoxes(tester, <a.Widget>[
          a.StyledBox(
            styles: <a.BoxStyle>[
              a.BoxStyle(width: const a.Length.px(200), textAlign: align),
            ],
            children: <a.Widget>[
              ...beside,
              a.StyledBox(
                id: 'loose',
                tag: tag,
                styles: const <a.BoxStyle>[loose],
              ),
              ...beside,
            ],
          ),
        ]);
        expect(areaOf(tester, 'loose').left, left, reason: '$align $tag');
      }
    }
  });
}
