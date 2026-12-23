import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

/// Every ink of the part between two bare edges, from the top down and from
/// the left to the right.
typedef Lines = ({List<int> down, List<int> across});

Future<Lines> _lines(
  WidgetTester tester,
  a.Widget part,
  Offset at, {
  double ratio = 1,
}) async {
  tester.view
    ..physicalSize = const Size(400, 300) * ratio
    ..devicePixelRatio = ratio;
  addTearDown(tester.view.reset);
  await show(
    tester,
    a.ArcaneTheme.ascii,
    a.Padding(
      padding: a.EdgeInsets.only(left: 20 + at.dx, top: 20 + at.dy),
      child: a.Align(
        alignment: a.Alignment.topLeft,
        child: a.SizedBox(width: 320, child: part),
      ),
    ),
  );
  final Picture picture = await photograph(tester, scale: ratio);
  final int paper = picture.at(2, 2);
  int ink(int x, int y) => picture.at(x, y);
  final int column = (293 * ratio).round();
  final List<int> down = <int>[
    for (int y = 0; y < picture.height; y++)
      if (ink(column, y) != paper) ink(column, y),
  ];
  // The row under the last words, above the lower rule.
  final int foot = <int>[
    for (int y = 0; y < picture.height; y++)
      if (ink(column, y) != paper) y,
  ].last;
  final int row = foot - (4 * ratio).round();
  return (
    down: down,
    across: <int>[
      for (int x = 0; x < picture.width; x++)
        if (ink(x, row) != paper) ink(x, row),
    ],
  );
}

void main() {
  setUpAll(loadThemeFonts);

  final Map<String, a.Widget> ruled = <String, a.Widget>{
    'app bar': const a.Bar(titleText: 'Shelf'),
    'menu bar': a.ArcaneMenubar(
      menus: const <a.ArcaneMenubarMenu>[
        a.ArcaneMenubarMenu(label: 'File', items: <a.ArcaneMenuItem>[]),
      ],
    ),
    'separator': const a.ArcaneSeparator(),
    'dashed separator': const a.ArcaneSeparator(dashed: true),
  };
  final Map<String, a.Widget> framed = <String, a.Widget>{
    'card': const a.Card(child: a.Text('Walden')),
    'field': a.TextInput(label: 'Title', value: 'Walden', onChanged: (_) {}),
    'button': a.Button(label: 'Open', fullWidth: true, onPressed: () {}),
  };

  for (final MapEntry<String, a.Widget> part in <String, a.Widget>{
    ...ruled,
    ...framed,
  }.entries) {
    testWidgets('the lines of a ${part.key} look the same everywhere', (
      WidgetTester tester,
    ) async {
      final Lines whole = await _lines(tester, part.value, Offset.zero);
      expect(whole.down, isNotEmpty);
      for (final double by in <double>[.25, .5, .7]) {
        final Lines moved = await _lines(tester, part.value, Offset(by, by));
        String shades(List<int> row) =>
            row.map((int c) => c.toRadixString(16)).join(' ');
        expect(shades(moved.down), shades(whole.down), reason: '$by down');
        expect(shades(moved.across), shades(whole.across), reason: '$by row');
      }
    });
  }

  for (final MapEntry<String, a.Widget> part in ruled.entries) {
    testWidgets('a ${part.key} has whole lines on a 1x screen', (
      WidgetTester tester,
    ) async {
      final Lines lines = await _lines(
        tester,
        part.value,
        const Offset(.5, .5),
      );
      expect(lines.down.toSet(), hasLength(1));
    });
  }
}
