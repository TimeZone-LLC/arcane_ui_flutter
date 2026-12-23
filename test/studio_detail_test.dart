import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/shaped_box.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

final a.ArcaneTheme _light = a.ArcaneTheme.studio;
final a.ArcaneTheme _dark = a.ArcaneTheme.studio.preferences(dark: true);

a.ThemePalette _roles(a.ArcaneTheme theme) => theme.colors.roles!;

/// A window whose logical pixels are device pixels.
void _plainPixels(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(800, 600);
  addTearDown(tester.view.reset);
}

/// Lines, fills and measures of the Studio family, pixel by pixel.
void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a card that cuts its picture keeps its whole edge', (
    WidgetTester tester,
  ) async {
    _plainPixels(tester);
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[_light, _dark]) {
      await show(
        tester,
        theme,
        a.Card(
          clipContent: true,
          padding: a.EdgeInsets.zero,
          child: a.Container(height: 60, color: const a.Color(0xffff0000)),
        ),
      );
      final Rect card = tester.getRect(
        find
            .ancestor(
              of: find
                  .byWidgetPredicate(
                    (Widget part) => part is ColoredBox || part is DecoratedBox,
                  )
                  .last,
              matching: find.byType(ShapedBox),
            )
            .first,
      );
      final Picture picture = await photograph(tester);
      final int x = card.center.dx.round(), y = card.center.dy.round();
      expect(
        <int>[
          picture.at(x, card.top.round()),
          picture.at(x, card.top.round() + 1),
          picture.at(card.left.round(), y),
          picture.at(card.left.round() + 1, y),
        ],
        <int>[
          _roles(theme).border,
          0xffff0000,
          _roles(theme).border,
          0xffff0000,
        ],
      );
    }
  });

  testWidgets('fills and edges end on whole pixels wherever they stand', (
    WidgetTester tester,
  ) async {
    _plainPixels(tester);
    final a.ThemePalette p = _roles(_light);
    final Map<String, a.Widget> parts = <String, a.Widget>{
      'row': a.ArcaneSidebar(
        children: const <a.Widget>[
          a.ArcaneSidebarItem(label: 'Themes', selected: true, href: '/'),
        ],
      ),
      'toggle': a.ArcaneToggleGroup(
        value: 'all',
        items: const <a.ToggleGroupItem>[
          a.ToggleGroupItem(value: 'all', child: a.Text('All')),
        ],
        onChanged: (_) {},
      ),
      'page': a.ArcanePagination(
        currentPage: 1,
        totalPages: 3,
        onPageChange: (_) {},
      ),
      'bar': const a.ArcaneProgressBar(value: .5),
      'busy': const a.ArcaneProgressBar(value: 0, indeterminate: true),
      'chart': const a.ArcaneChart(
        points: <a.ArcaneChartPoint>[
          a.ArcaneChartPoint(label: 'Mon', value: 2),
          a.ArcaneChartPoint(label: 'Tue', value: 4),
        ],
      ),
      'skeleton': const a.ArcaneSkeleton(width: 60, height: 14),
      'values': const a.KeyValueTable(
        rows: <a.KeyValueRow>[
          a.KeyValueRow(key: 'A', value: a.Text('1')),
          a.KeyValueRow(key: 'B', value: a.Text('2')),
          a.KeyValueRow(key: 'C', value: a.Text('3')),
        ],
      ),
    };
    final Map<String, Set<int>> blurred = <String, Set<int>>{};
    for (final MapEntry<String, a.Widget> part in parts.entries) {
      await show(
        tester,
        _light,
        a.Padding(
          padding: const a.EdgeInsets.fromLTRB(20.3, 20.4, 20, 0),
          child: a.Align(
            alignment: a.Alignment.topLeft,
            child: a.SizedBox(width: 300, child: part.value),
          ),
        ),
      );
      final Picture picture = await photograph(tester);
      final Set<int> known = <int>{
        for (final int color in <int>[
          p.background, p.card, p.muted, p.border, p.input, p.ring, p.primary,
          p.secondary, p.accentContainer, p.backgroundSecondary, //
          p.backgroundTertiary, p.accent,
        ])
          color,
      };
      // Down a line that no letter crosses, past the corners.
      final Rect box = tester.getRect(
        find.byWidgetPredicate(
          (Widget part) =>
              part is ConstrainedBox && part.constraints.maxWidth == 300,
        ),
      );
      expect(box.top, isNot(box.top.roundToDouble()));
      final int x = box.left.round() + (part.key == 'row' ? 11 : 5);
      final Set<int> met = <int>{
        for (int y = 0; y < 200; y++) picture.at(x, y),
      };
      final Set<int> odd = met.difference(known);
      if (odd.isNotEmpty) blurred[part.key] = odd;
    }
    expect(blurred, isEmpty);
  });

  /// Rests a mouse on [part], and presses it with [down].
  Future<TestGesture> point(
    WidgetTester tester,
    Offset part, {
    bool down = false,
  }) async {
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(part);
    if (down) await mouse.down(part);
    await tester.pumpAndSettle();
    return mouse;
  }

  testWidgets('an empty box answers the pointer with its edge', (
    WidgetTester tester,
  ) async {
    _plainPixels(tester);
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[_light, _dark]) {
      final a.ThemePalette p = _roles(theme);
      await show(
        tester,
        theme,
        a.Checkbox(value: false, label: 'Index', onChanged: (_) {}),
      );
      final Rect word = tester.getRect(find.text('Index'));
      final int y = word.center.dy.round();
      // Edge and ground of the box, met on the way from the page to the label.
      Future<Set<int>> met() async {
        final Picture picture = await photograph(tester);
        return <int>{for (int x = 0; x < word.left - 2; x++) picture.at(x, y)}
          ..remove(p.background);
      }

      expect(await met(), <int>{p.input});
      final TestGesture mouse = await point(tester, word.center);
      expect(await met(), <int>{p.ring});
      await mouse.down(word.center);
      await tester.pumpAndSettle();
      expect(await met(), <int>{p.ring, p.accentContainer});
      await mouse.up();
      await mouse.removePointer();
    }
  });

  testWidgets('an open field keeps the blue edge under the pointer', (
    WidgetTester tester,
  ) async {
    _plainPixels(tester);
    final a.ThemePalette p = _roles(_light);
    await show(
      tester,
      _light,
      a.ArcaneSelect(
        value: 'a',
        options: const <a.ArcaneSelectOption>[
          a.ArcaneSelectOption(value: 'a', label: 'Dense'),
          a.ArcaneSelectOption(value: 'b', label: 'Roomy'),
        ],
        onChanged: (_) {},
      ),
    );
    final Rect word = tester.getRect(find.text('Dense').first);
    Future<List<int>> edge() async {
      final Picture picture = await photograph(tester);
      final int x = word.center.dx.round();
      int y = word.center.dy.round();
      while (picture.at(x, y) == p.background || y > word.top) {
        y--;
      }
      return <int>[picture.at(x, y - 1), picture.at(x, y)];
    }

    final TestGesture mouse = await point(tester, word.center);
    expect(await edge(), <int>[p.background, p.mutedForeground]);
    await mouse.down(word.center);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(await edge(), <int>[p.background, p.ring]);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(await edge(), <int>[p.ring, p.ring]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a link has one row of whole pixels under it', (
    WidgetTester tester,
  ) async {
    _plainPixels(tester);
    final a.ThemePalette p = _roles(_light);
    await show(
      tester,
      _light,
      const a.Padding(
        padding: a.EdgeInsets.fromLTRB(20.3, 20.4, 0, 0),
        child: a.Text(
          '.   .',
          style: a.TextStyle(
            fontSize: 13,
            height: 18 / 13,
            color: a.Color(0xff2456a9),
            decoration: a.TextDecoration.underline,
          ),
        ),
      ),
    );
    final Rect word = tester.getRect(find.text('.   .'));
    final Picture picture = await photograph(tester);
    final int x = word.left.round() + 8;
    final List<int> rows = <int>[
      for (int y = word.bottom.round() - 6; y < word.bottom.round() + 2; y++)
        if (picture.at(x, y) != p.background) picture.at(x, y),
    ];
    expect(rows, <int>[0xff2456a9]);
  });

  testWidgets('a dashed line keeps its dashes', (WidgetTester tester) async {
    _plainPixels(tester);
    final a.ThemePalette p = _roles(_light);
    await show(
      tester,
      _light,
      const a.Padding(
        padding: a.EdgeInsets.fromLTRB(20, 20, 0, 0),
        child: a.Text(
          '.   .',
          style: a.TextStyle(
            fontSize: 13,
            height: 18 / 13,
            color: a.Color(0xff2456a9),
            decoration: a.TextDecoration.underline,
            decorationStyle: a.TextDecorationStyle.dashed,
          ),
        ),
      ),
    );
    final Rect word = tester.getRect(find.text('.   .'));
    final Picture picture = await photograph(tester);
    final int x = word.left.round();
    final int line = <int>[
      for (int y = word.bottom.round() - 6; y < word.bottom.round() + 2; y++)
        if (picture.at(x + 6, y) != p.background) y,
    ].single;
    expect(
      <bool>[
        for (int i = 0; i < 10; i++) picture.at(x + i, line) != p.background,
      ],
      <bool>[true, true, true, false, false, true, true, true, false, false],
    );
  });
}
