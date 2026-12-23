import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/field_feedback.dart' show FieldFeedback;
import 'package:flutter/material.dart' show RadioListTile;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void _change([Object? _]) {}

final Map<String, a.Widget> _states = <String, a.Widget>{
  'check box off': const a.ArcaneCheckbox(
    label: 'Read',
    checked: false,
    onChanged: _change,
  ),
  'check box on': const a.ArcaneCheckbox(
    label: 'Read',
    checked: true,
    onChanged: _change,
  ),
  'check box locked off': const a.ArcaneCheckbox(
    label: 'Read',
    checked: false,
    disabled: true,
  ),
  'check box locked on': const a.ArcaneCheckbox(
    label: 'Read',
    checked: true,
    disabled: true,
  ),
  'switch off': const a.ArcaneToggleSwitch(
    label: 'Read',
    value: false,
    onChanged: _change,
  ),
  'switch on': const a.ArcaneToggleSwitch(
    label: 'Read',
    value: true,
    onChanged: _change,
  ),
  'switch invalid': const a.ArcaneToggleSwitch(
    label: 'Read',
    value: false,
    invalid: true,
    onChanged: _change,
  ),
  'switch locked on': const a.ArcaneToggleSwitch(
    label: 'Read',
    value: true,
    disabled: true,
  ),
  'switch locked off': const a.ArcaneToggleSwitch(
    label: 'Read',
    value: false,
    disabled: true,
  ),
  'radio off': const a.ArcaneRadio(
    label: 'Read',
    selected: false,
    onSelected: _change,
  ),
  'radio on': const a.ArcaneRadio(
    label: 'Read',
    selected: true,
    onSelected: _change,
  ),
  'radio locked on': const a.ArcaneRadio(
    label: 'Read',
    selected: true,
    disabled: true,
  ),
};

void main() {
  setUpAll(loadThemeFonts);

  for (final MapEntry<String, a.ArcaneTheme>(key: name, value: theme)
      in presets.entries) {
    testWidgets('$name draws every state of a choice', (tester) async {
      final Map<Picture, String> seen = <Picture, String>{};
      for (final MapEntry<String, a.Widget>(key: state, value: child)
          in _states.entries) {
        // Windows 95 has no switch, so it is a check box there.
        if (theme.surfaceStyle == a.SurfaceStyle.classic &&
            state == 'switch off') {
          seen.clear();
        }
        await show(tester, theme, child);
        final Picture picture = await photograph(tester);
        expect(seen[picture], isNull, reason: '$state looks like it');
        seen[picture] = state;
      }
    });

    testWidgets('$name marks a partly selected table', (tester) async {
      await show(
        tester,
        theme,
        a.DataTable<String>(
          items: const <String>['Walden', 'Emma'],
          selectable: true,
          rowLabel: (String item) => item,
          columns: <a.DataColumn<String>>[
            a.DataColumn<String>(
              header: 'Title',
              builder: (String item) => a.Text(item),
            ),
          ],
        ),
      );
      Rect mark(String label) =>
          tester.getRect(find.bySemanticsLabel(label)).inflate(1);
      final Rect all = mark('Select all');
      final Picture none = await photograph(tester);
      await tester.tap(find.bySemanticsLabel('Select Walden'));
      await tester.pumpAndSettle();
      final Picture some = await photograph(tester);
      await tester.tap(find.bySemanticsLabel('Select Emma'));
      await tester.pumpAndSettle();
      final Picture every = await photograph(tester);
      final Set<Picture> marks = <Picture>{
        for (final Picture picture in <Picture>[none, some, every])
          picture.crop(all),
      };
      expect(marks, hasLength(3));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the mark of a radio card stands beside its first line', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await show(
        tester,
        theme,
        a.ArcaneRadioGroup<int>(
          variant: a.RadioGroupVariant.cards,
          value: 1,
          options: const <a.RadioOption<int>>[
            a.RadioOption<int>(value: 1, label: 'Title', description: 'A to Z'),
          ],
          onChanged: (_) {},
        ),
      );
      final Finder mark = find.byWidgetPredicate(
        (Widget w) => w is ExcludeSemantics && w.child is IgnorePointer,
      );
      expect(
        tester.getCenter(mark).dy,
        closeTo(wordBox(tester, 'Title').center.dy, 1),
        reason: theme.name,
      );
    }
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('the edge of a radio card fades with its words', (
    WidgetTester tester,
  ) async {
    for (final String name in presets.keys) {
      final a.ArcaneTheme theme = presets[name]!;
      // These two mark a locked card with broken lines and engraved words.
      if (theme.controls.buttonStyle
          case a.ButtonStyleId.ascii || a.ButtonStyleId.win95) {
        continue;
      }
      final bool slab =
          theme.controls.buttonStyle == a.ButtonStyleId.neubrutalism;
      // The dark line of a slab is lost against the fill of a chosen card.
      for (final int? value in <int?>[null, if (!slab) 1]) {
        Future<double> edge({required bool disabled}) async {
          await show(
            tester,
            theme,
            a.Padding(
              padding: const a.EdgeInsets.all(24),
              child: a.ArcaneRadioGroup<int>(
                variant: a.RadioGroupVariant.cards,
                value: value,
                options: <a.RadioOption<int>>[
                  a.RadioOption<int>(
                    value: 1,
                    label: 'Title',
                    disabled: disabled,
                  ),
                ],
                onChanged: (_) {},
              ),
            ),
          );
          final Rect card = tester.getRect(find.byType(RadioListTile<int>));
          final Picture picture = await photograph(tester);
          final int page = picture.at(4, 4);
          // The rule below a Minimalism card is its only edge.
          return <double>[
            for (int y = 0; y < 4; y++)
              a.contrastRatio(
                picture.at(card.center.dx.round(), card.bottom.floor() - 1 - y),
                page,
              ),
          ].reduce(math.max);
        }

        final double open = await edge(disabled: false);
        expect(
          await edge(disabled: true),
          lessThan(1 + (open - 1) * .75),
          reason: '$name $value',
        );
      }
    }
  });

  testWidgets('three short radio buttons share the row of a phone', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const List<String> spans = <String>['Day', 'Week', 'Month'];
    // Their marks, edges and type take more, and Month goes to a second row.
    final List<a.ArcaneTheme> broad = <a.ArcaneTheme>[
      a.ArcaneTheme.ascii,
      a.ArcaneTheme.neubrutalism,
      a.ArcaneTheme.neuComic,
    ];
    List<Rect> cards() => <Rect>[
      for (int i = 0; i < 3; i++)
        tester.getRect(find.byType(FieldFeedback).at(i)),
    ];
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      Future<List<Rect>> chosen(int span) async {
        await show(
          tester,
          theme,
          a.ArcaneRadioGroup<int>(
            layout: a.RadioGroupLayout.horizontal,
            variant: a.RadioGroupVariant.buttons,
            value: span,
            options: <a.RadioOption<int>>[
              for (final (int i, String name) in spans.indexed)
                a.RadioOption<int>(value: i, label: name),
            ],
            onChanged: (int _) {},
          ),
        );
        return cards();
      }

      final List<Rect> first = await chosen(0);
      if (!broad.contains(theme)) {
        expect(first.last.top, first.first.top, reason: theme.name);
      }
      for (final Rect card in first) {
        expect(card.height, inInclusiveRange(43.9, 50), reason: theme.name);
      }
      for (final (int i, Rect card) in (await chosen(2)).indexed) {
        expect(
          card.width,
          // Minimalism sets the chosen word in a heavier type.
          closeTo(first[i].width, 1),
          reason: '${spans[i]} in ${theme.name}',
        );
      }
    }
  });

  testWidgets('radios in a row stand 16 apart', (WidgetTester tester) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      a.ArcaneTheme.arcane,
      a.ArcaneTheme.shadcn,
    ]) {
      await show(
        tester,
        theme,
        a.ArcaneRadioGroup<int>(
          layout: a.RadioGroupLayout.horizontal,
          value: 0,
          options: const <a.RadioOption<int>>[
            a.RadioOption<int>(value: 0, label: 'Open'),
            a.RadioOption<int>(value: 1, label: 'Closed'),
          ],
          onChanged: (int _) {},
        ),
      );
      final Finder rows = find.byType(FieldFeedback);
      expect(
        tester.getRect(rows.at(1)).left - tester.getRect(rows.first).right,
        closeTo(16, .1),
        reason: theme.name,
      );
    }
  });
}
