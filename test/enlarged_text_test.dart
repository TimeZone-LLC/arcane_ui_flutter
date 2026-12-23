import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/fonts.dart' show LucideMark;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

/// Pages under text at twice its size, in every theme.
void main() {
  setUpAll(loadThemeFonts);

  Future<void> enlarged(
    WidgetTester tester,
    a.ArcaneTheme theme,
    a.Widget child, {
    double scale = 2,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await show(tester, theme, child);
  }

  testWidgets('a link in a paragraph is as large as the words around it', (
    WidgetTester tester,
  ) async {
    final Finder link = find.text('the guide');
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      Future<double> height(double scale) async {
        await enlarged(
          tester,
          theme,
          a.Markdown('Read [the guide](/guide) and `code` first.'),
          scale: scale,
        );
        return tester.getRect(link).height;
      }

      final double plain = await height(1);
      expect(
        await height(2),
        closeTo(plain * 2, plain * .2),
        reason: theme.name,
      );
    }
  });

  testWidgets('a mark stands beside the first line of its label', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      Future<double> drop(double scale) async {
        await enlarged(
          tester,
          theme,
          a.ArcaneCheckbox(
            checked: true,
            label: 'Remind me',
            description: 'Two days before the book is due',
            onChanged: (_) {},
          ),
          scale: scale,
        );
        final Rect label = tester.getRect(find.text('Remind me'));
        final Rect mark = tester.getRect(
          find
              .descendant(
                of: find.byType(PositionedDirectional),
                matching: find.byType(Opacity),
              )
              .last,
        );
        return mark.center.dy - label.center.dy;
      }

      final double plain = await drop(1);
      expect(await drop(2), closeTo(plain, 3), reason: theme.name);
    }
  });

  testWidgets('the names of a chart have the room their size needs', (
    WidgetTester tester,
  ) async {
    const List<a.ArcaneChartPoint> books = <a.ArcaneChartPoint>[
      a.ArcaneChartPoint(label: 'Walden', value: 18),
      a.ArcaneChartPoint(label: 'Prejudice', value: 61),
    ];
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      Future<double> lines(double scale) async {
        await enlarged(
          tester,
          theme,
          const a.ArcaneChart(points: books),
          scale: scale,
        );
        return tester.getSize(find.text('Prejudice')).height;
      }

      final double plain = await lines(1);
      expect(
        await lines(2),
        closeTo(plain * 2, plain * .3),
        reason: theme.name,
      );
    }
  });

  testWidgets('marks in a field and a month grow with their words', (
    WidgetTester tester,
  ) async {
    final Map<String, a.Widget> parts = <String, a.Widget>{
      'field': a.TextInput(
        value: 'Dracula',
        label: 'Search',
        prefix: a.ArcaneIcon.search(),
        onChanged: (_) {},
      ),
      'select': a.ArcaneSelect(
        value: 'dracula',
        options: const <a.ArcaneSelectOption>[
          a.ArcaneSelectOption(value: 'dracula', label: 'Dracula'),
        ],
        onChanged: (_) {},
      ),
      'date': a.ArcaneDatePicker(
        value: DateTime(2026, 7, 9),
        onChanged: (_) {},
      ),
      'month': a.ArcaneCalendar(
        selected: DateTime(2026, 7, 9),
        onSelect: (_) {},
      ),
    };
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      for (final MapEntry<String, a.Widget>(
            key: String name,
            value: a.Widget part,
          )
          in parts.entries) {
        Future<List<double>> marks(double scale) async {
          await enlarged(
            tester,
            theme,
            a.SizedBox(width: 640, child: part),
            scale: scale,
          );
          final Finder drawn = find.byWidgetPredicate(
            (Widget mark) =>
                mark is LucideMark ||
                mark is Text &&
                    (mark.style?.fontFamily?.endsWith('ArcaneLucide') ?? false),
          );
          return <double>[
            for (final Element mark in drawn.evaluate()) mark.size!.height,
          ];
        }

        final List<double> plain = await marks(1);
        final List<double> grown = await marks(2);
        expect(grown, hasLength(plain.length));
        for (int i = 0; i < plain.length; i++) {
          expect(
            grown[i],
            closeTo(plain[i] * 2, 1),
            reason: '${theme.name} $name',
          );
        }
      }
    }
  });

  testWidgets('words in a ring keep their distance to it', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      ...a.ArcaneTheme.presets,
      a.ArcaneTheme.arcane.preferences(highContrast: true),
    ]) {
      for (final String? label in <String?>[null, 'Read']) {
        Future<(Rect ring, Rect words)> parts(double scale) async {
          await enlarged(
            tester,
            theme,
            a.Align(
              alignment: a.Alignment.center,
              child: a.ArcaneCircularProgress(value: .5, label: label),
            ),
            scale: scale,
          );
          final Finder words = find.textContaining('50%');
          final Finder ring = find.ancestor(
            of: words,
            matching: find.byType(Semantics),
          );
          return (tester.getRect(ring.first), tester.getRect(words));
        }

        final (Rect ring, Rect words) = await parts(1);
        final (Rect grownRing, Rect grownWords) = await parts(2);
        final String reason = '${theme.name} $label';
        expect(grownWords.width, closeTo(words.width * 2, 2), reason: reason);
        // The pie of Win95 has its words below.
        if (theme.controls.buttonStyle == a.ButtonStyleId.win95) continue;
        expect(
          grownWords.width / grownRing.width,
          closeTo(words.width / ring.width, .05),
          reason: reason,
        );
      }
    }
  });

  testWidgets('a ring without words inside keeps its size', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      Future<Size> ring(double scale) async {
        await enlarged(
          tester,
          theme,
          const a.Align(
            alignment: a.Alignment.center,
            child: a.ArcaneCircularProgress(value: .5, showPercentage: false),
          ),
          scale: scale,
        );
        return tester.getSize(
          find
              .descendant(
                of: find.bySemanticsLabel('Progress'),
                matching: find.byType(CustomPaint),
              )
              .first,
        );
      }

      if (theme.controls.buttonStyle == a.ButtonStyleId.ascii) continue;
      expect(await ring(2), await ring(1), reason: theme.name);
    }
  });

  group('in Studio', () {
    const a.ArcaneTheme studio = a.ArcaneTheme.studio;

    testWidgets('icons grow with the line beside them', (
      WidgetTester tester,
    ) async {
      final Finder mark = find.text(a.ArcaneIcon.info().character);
      Future<double> drop(double scale) async {
        await enlarged(
          tester,
          studio,
          const a.ArcaneAlert.info(message: 'Three notes were imported.'),
          scale: scale,
        );
        return tester.getCenter(mark).dy -
            tester.getTopLeft(find.text('Three notes were imported.')).dy;
      }

      final double plain = await drop(1);
      expect(await drop(2), closeTo(plain * 2, 2));
      expect(tester.getSize(mark).width, closeTo(32, .01));
      expect(tester.getSize(mark).height, closeTo(32, .01));
    });

    testWidgets('tabs of equal width stay in one row while they fit', (
      WidgetTester tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 800);
      addTearDown(tester.view.reset);
      Future<double> step(List<String> names) async {
        await enlarged(
          tester,
          studio,
          a.ArcaneTabBar(
            fill: true,
            selectedIndex: 0,
            onChanged: (_) {},
            tabs: <a.ArcaneTabBarItem>[
              for (final String name in names) a.ArcaneTabBarItem(label: name),
            ],
          ),
        );
        return tester.getTopLeft(find.text(names.last)).dy -
            tester.getTopLeft(find.text(names.first)).dy;
      }

      expect(await step(<String>['Open', 'Finished']), 0);
      expect(
        await step(<String>['Open and waiting', 'Finished last month']),
        greaterThan(20),
      );
    });
  });
}
