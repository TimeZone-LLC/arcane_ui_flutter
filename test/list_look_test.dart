import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/scrollbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart' show bare;

void main() {
  final List<a.ArcaneTheme> themes = <a.ArcaneTheme>[
    bare(null),
    ...a.ArcaneTheme.presets,
  ];

  /// Shows [child] in [theme] below another one.
  Future<void> show(
    WidgetTester tester,
    a.ArcaneTheme theme,
    a.Widget child,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        key: UniqueKey(),
        services: a.PlatformServices(),
        child: a.Theme(
          data: theme == themes.last ? themes.first : themes.last,
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.SizedBox(width: 300, height: 240, child: child),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('long and lazy lists have the scrollbar of the theme', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in themes) {
      for (final a.Widget list in <a.Widget>[
        a.ArcaneVirtualScroll<int>(
          items: List<int>.generate(100, (int i) => i),
          height: 240,
          itemHeight: 40,
          itemBuilder: (_, int item, _) => a.Text('Row $item'),
        ),
        a.ListView.builder(
          height: 240,
          itemCount: 100,
          itemExtent: 40,
          itemBuilder: (_, int i) => a.Text('Row $i'),
        ),
      ]) {
        await show(tester, theme, list);
        final Finder bar = find.byType(LookScrollbar);
        expect(bar, findsOneWidget, reason: theme.name);
        final ScrollbarLook look = NativeLook.of(theme).scrollbar;
        final RawScrollbar painted = tester.widget(
          find.byWidgetPredicate((Widget part) => part is RawScrollbar),
        );
        expect(painted.thickness, look.thickness, reason: theme.name);
        expect(painted.thumbColor, look.thumb, reason: theme.name);
      }
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('the default scrollbar is the widest', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in themes) {
      Future<double> strip(a.ScrollbarStyle style) async {
        await show(
          tester,
          theme,
          a.ArcaneScrollArea(
            height: 120,
            scrollbar: a.ScrollbarVisibility.always,
            scrollbarStyle: style,
            child: const a.SizedBox(height: 480),
          ),
        );
        final RawScrollbar bar = tester.widget(
          find.byWidgetPredicate((Widget part) => part is RawScrollbar),
        );
        return bar.thickness! + 2 * bar.crossAxisMargin;
      }

      final double full = await strip(a.ScrollbarStyle.default_);
      final double thin = await strip(a.ScrollbarStyle.thin);
      expect(full, greaterThanOrEqualTo(thin), reason: theme.name);
      expect(
        thin,
        greaterThanOrEqualTo(await strip(a.ScrollbarStyle.minimal)),
        reason: theme.name,
      );
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a sideways area keeps the width of its children', (
    WidgetTester tester,
  ) async {
    const a.Widget shelf = a.Row(
      mainAxisSize: a.MainAxisSize.min,
      children: <a.Widget>[
        a.Badge(label: 'Transcendentalism'),
        a.Button(label: 'Middlemarch and other novels'),
        a.SizedBox(width: 260, child: a.Text('Emma')),
      ],
    );
    for (final a.ArcaneTheme theme in themes) {
      List<double> widths() => <double>[
        for (final String text in <String>[
          'Transcendentalism',
          'Middlemarch and other novels',
        ])
          tester
              .getSize(find.textContaining(RegExp(text, caseSensitive: false)))
              .width,
      ];
      await show(
        tester,
        theme,
        const a.SingleChildScrollView(
          scrollDirection: a.Axis.horizontal,
          child: shelf,
        ),
      );
      final List<double> natural = widths();
      await show(
        tester,
        theme,
        const a.ArcaneScrollArea.horizontal(width: 300, child: shelf),
      );
      expect(widths(), natural, reason: theme.name);
      expect(tester.takeException(), isNull, reason: theme.name);
    }
  });

  testWidgets('selected text has the color of the theme', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in themes) {
      await show(
        tester,
        theme,
        const a.Collection(
          children: <a.Widget>[
            a.Text.pageTitle('Emma'),
            a.Text('Eighteen chapters'),
            a.RichText(
              children: <a.Widget>[a.Text('Read '), a.Text.link('Persuasion')],
            ),
            a.TextInput(value: 'Sybil'),
          ],
        ),
      );
      final CaretLook caret = NativeLook.of(theme).caret;
      final Iterable<RichText> prose = tester
          .widgetList<RichText>(find.byType(RichText))
          .where((RichText text) => text.selectionRegistrar != null);
      expect(prose.length, greaterThan(2), reason: theme.name);
      for (final RichText text in prose) {
        expect(
          text.selectionColor,
          caret.selection,
          reason: '${theme.name} ${text.text.toPlainText()}',
        );
      }
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).selectionColor,
        caret.marked ?? caret.selection,
        reason: theme.name,
      );
    }
  });
}
