import 'dart:io';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_faces.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

ByteData _file(String name) =>
    ByteData.sublistView(File('lib/fonts/$name.ttf').readAsBytesSync());

void main() {
  setUpAll(loadThemeFonts);

  test('a missing weight goes to the one that a browser takes', () {
    List<Face> upright(List<int> weights) => <Face>[
      for (final int weight in weights) (weight: weight, slanted: false),
    ];
    for (final (List<int> has, int wanted, int gets)
        in const <(List<int>, int, int)>[
          (<int>[400, 700], 400, 400),
          (<int>[400, 700], 500, 400),
          (<int>[400, 700], 600, 700),
          (<int>[400, 700], 900, 700),
          (<int>[400, 700], 300, 400),
          (<int>[500, 700], 400, 500),
          (<int>[300, 600], 400, 300),
          (<int>[300, 600], 500, 300),
          (<int>[200, 300, 600], 350, 300),
          (<int>[600, 800], 100, 600),
          (<int>[400], 700, 400),
        ]) {
      final Face got = Faces.nearest(upright(has), (
        weight: wanted,
        slanted: false,
      ));
      expect(got.weight, gets, reason: '$wanted of $has');
    }
  });

  test('a slanted face wins over a nearer weight', () {
    const List<Face> faces = <Face>[
      (weight: 400, slanted: true),
      (weight: 700, slanted: false),
    ];
    expect(Faces.nearest(faces, (weight: 700, slanted: true)), faces[0]);
    expect(Faces.nearest(faces, (weight: 400, slanted: false)), faces[1]);
  });

  test('a file tells its weight and slant', () {
    expect(Faces.faceIn(_file('Inter-600')), (weight: 600, slanted: false));
    expect(Faces.faceIn(_file('SourceSerif4-400Italic')), (
      weight: 400,
      slanted: true,
    ));
  });

  a.StyledPage page(List<String> fonts, {int weight = 400}) => a.StyledPage(
    style: a.BoxStyle(
      fonts: fonts,
      fontSize: const a.Length.px(40),
      weight: weight,
    ),
    child: a.StyledBox.text(
      'Wide words',
      id: 'text',
      styles: const <a.BoxStyle>[a.BoxStyle(background: a.Color(0xffffff00))],
    ),
  );

  testWidgets('no face is thickened to look like a missing one', (
    WidgetTester tester,
  ) async {
    /// How much ink the text takes with [weight].
    Future<int> inkOf(int weight) async {
      await pumpPage(
        tester,
        page(const <String>['Bangers'], weight: weight),
        size: const Size(300, 60),
      );
      await tester.pump();
      final Pixels pixels = await pixelsOf(tester);
      int ink = 0;
      for (int y = 0; y < 60; y++) {
        for (int x = 0; x < 300; x++) {
          ink += 255 - pixels.channel(x, y, 1);
        }
      }
      return ink;
    }

    expect(await inkOf(900), await inkOf(400));
  });

  testWidgets('text is measured again once its face arrives', (
    WidgetTester tester,
  ) async {
    await pumpPage(tester, page(const <String>['Comes late']));
    final double before = areaOf(tester, 'text').width;
    await tester.runAsync(() async {
      final FontLoader loader = FontLoader('Comes late')
        ..addFont(Future<ByteData>.value(_file('Inter-400')));
      await loader.load();
    });
    await tester.pump();
    final double after = areaOf(tester, 'text').width;
    expect(after, isNot(closeTo(before, 1)));
    await pumpPage(tester, page(const <String>['Inter']));
    expect(after, closeTo(areaOf(tester, 'text').width, .01));
  });
}
