import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/shares.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void main() {
  test('columns by content share the width as a page does', () {
    const List<Room> rooms = <Room>[
      (least: 40, most: 60),
      (least: 80, most: 260),
    ];
    expect(contentShares(rooms, 640), <double>[120, 520]);
    expect(contentShares(rooms, 220), <double>[50, 170]);
    expect(contentShares(rooms, 100), <double>[40, 80]);
    expect(contentShares(const <Room>[(least: 30, most: 30)], 90), <double>[
      90,
    ]);
    expect(contentShares(const <Room>[(least: 0, most: 0)], 90), <double>[0]);
  });

  test('even columns keep a longer word whole', () {
    expect(evenShares(<double>[50, 50, 200], 300), <double>[50, 50, 200]);
    expect(evenShares(<double>[50, 150, 50], 300), <double>[75, 150, 75]);
  });

  group('on a phone', () {
    setUpAll(loadThemeFonts);
    testWidgets('a short column leaves its room to a long one', (
      WidgetTester tester,
    ) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
        await show(
          tester,
          theme,
          const a.Markdown(
            '| Key | Does |\n| --- | --- |\n'
            '| J | Marks **the next book** on the shelf as read today |',
          ),
        );
        final double first =
            tester
                .getTopLeft(find.textContaining('Marks', findRichText: true))
                .dx -
            tester.getTopLeft(find.textContaining('J', findRichText: true)).dx;
        expect(first, lessThan(120), reason: theme.name);
      }
    });
  });
}
