import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);
  for (final TextDirection direction in TextDirection.values) {
    testWidgets('chevrons follow a ${direction.name} page', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: Column(
            children: <Widget>[
              LucideMark(a.ArcaneIcon.chevronRight()),
              LucideMark(a.ArcaneIcon.save()),
            ],
          ),
        ),
      );
      expect(
        find.byType(Transform),
        direction == TextDirection.rtl ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets(
    'ASCII keeps the full 58-cell heading at phone and desktop widths',
    (tester) async {
      for (final width in [283.0, 338.0, 672.0]) {
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Center(
              child: a.SizedBox(
                width: width,
                child: const a.AsciiHeading(
                  'ASCII',
                  showcase: true,
                  palette: a.AsciiPalette.deepSpace,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final title = find.byType(NativeArt);
        final art = tester.widget<NativeArt>(title).art;
        final lettering = art.lettering!;
        expect(lettering.columns, 58);
        expect(lettering.rows, hasLength(8));
        expect(lettering.rows.every((row) => row.join().length == 58), isTrue);
        expect(lettering.rows.first.first, '  ██████  ');
        expect(lettering.rows.last.last, '  ▀▀▀▀▀▀▀▀▀▀');
        expect(lettering.inks.toSet(), hasLength(5));
        expect(
          tester.getSize(title).height,
          closeTo(width * 1.5 / 58 * .93 * 8, .1),
        );
        expect(find.bySemanticsLabel('ASCII'), findsOneWidget);
      }
    },
  );

  testWidgets('the steps of a short trail share a row of a small phone', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await show(
        tester,
        theme,
        a.ArcanePagination.simple(
          currentPage: 2,
          totalPages: 9,
          onPageChange: (int _) {},
        ),
      );
      final Rect back = tester.getRect(find.textContaining('Previous'));
      final Rect on = tester.getRect(find.textContaining('Next'));
      expect(on.center.dy, closeTo(back.center.dy, .1), reason: theme.name);
      expect(on.height, back.height, reason: theme.name);
      expect(
        DefaultTextStyle.of(tester.element(find.textContaining('Next')))
            .style
            .fontFeatures,
        contains(const FontFeature.tabularFigures()),
        reason: theme.name,
      );
      if (theme != a.ArcaneTheme.shadcn && theme != a.ArcaneTheme.win95) {
        continue;
      }
      final Rect count = tester.getRect(find.textContaining('Page 2'));
      expect(count.center.dy, closeTo(back.center.dy, 3), reason: theme.name);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final style in a.ButtonStyleId.values) {
    testWidgets(
      '${style.name} page controls activate by page number without splash',
      (tester) async {
        final events = <int>[];
        final theme = a.ArcaneTheme(
          style.name,
          columns: a.ArcaneTheme.grid,
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
          controls: a.ControlConfig(buttonStyle: style),
        );
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: theme,
              child: a.Center(
                child: a.SizedBox(
                  width: 280,
                  child: a.ArcanePagination(
                    currentPage: 2,
                    totalPages: 8,
                    onPageChange: events.add,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final buttons = find.byType(TextButton);
        expect(buttons, findsNWidgets(10));
        for (final button in tester.widgetList<TextButton>(buttons)) {
          expect(button.style!.splashFactory, NoSplash.splashFactory);
        }
        await tester.tap(find.text('3'));
        await tester.pumpAndSettle();
        expect(events, [3]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
