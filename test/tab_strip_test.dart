import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

const List<String> _chapters = <String>[
  'Economy',
  'Reading',
  'Sounds',
  'Solitude',
  'Visitors',
  'The village',
];

a.Widget _strip(int index) => a.ArcaneTabBar(
  tabs: <a.ArcaneTabBarItem>[
    for (final String label in _chapters) a.ArcaneTabBarItem(label: label),
  ],
  selectedIndex: index,
  onChanged: (_) {},
);

void main() {
  testWidgets('a tab in sight leaves its strip in place', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 568);
    addTearDown(tester.view.reset);
    Rect tab(int index) =>
        tester.getRect(find.bySemanticsLabel(_chapters[index]).first);
    await show(tester, a.ArcaneTheme.neuComic, _strip(0));
    final Rect first = tab(0), second = tab(1);
    expect(second.right, lessThan(480));
    await show(tester, a.ArcaneTheme.neuComic, _strip(1));
    expect(tab(0), first);
    await show(tester, a.ArcaneTheme.neuComic, _strip(4));
    expect(tab(4).center.dx, closeTo(240, 20));
    await show(tester, a.ArcaneTheme.neuComic, _strip(5));
    final Rect last = tab(5);
    await show(tester, a.ArcaneTheme.neuComic, _strip(4));
    expect(tab(5), last);
    // A phone that is turned sideways and back.
    for (final Size window in const <Size>[Size(1200, 568), Size(480, 568)]) {
      tester.view.physicalSize = window;
      await tester.pumpAndSettle();
    }
    expect(tab(4).left, greaterThanOrEqualTo(0));
    expect(tab(4).right, lessThanOrEqualTo(480));
  });

  for (final MapEntry<String, a.ArcaneTheme>(:String key, :a.ArcaneTheme value)
      in presets.entries) {
    testWidgets('$key brings the selected tab into view', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      for (final int index in <int>[_chapters.length - 1, 0]) {
        await show(tester, value, _strip(index));
        await tester.pumpAndSettle();
        final Rect tab = tester.getRect(
          find.bySemanticsLabel(_chapters[index]).first,
        );
        expect(tab.left, greaterThanOrEqualTo(0));
        expect(tab.right, lessThanOrEqualTo(320));
      }
    });
  }
}
