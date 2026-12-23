import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/feedback.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

const List<a.ComboboxOption<int>> _options = <a.ComboboxOption<int>>[
  a.ComboboxOption<int>(value: 1, label: 'Emma'),
  a.ComboboxOption<int>(value: 2, label: 'Dune'),
];

void _nothing([Object? _]) {}

/// Pickers by the value they show.
final Map<String, a.Widget Function({String? error})> _pickers =
    <String, a.Widget Function({String? error})>{
      'Emma': ({String? error}) => a.ArcaneCombobox<int>(
        value: 1,
        error: error,
        options: _options,
        onChanged: _nothing,
      ),
      'Dune': ({String? error}) => a.ArcaneSelectDialog<int>(
        value: 2,
        error: error,
        options: _options,
        onToggle: _nothing,
      ),
      'Apr 24, 2026': ({String? error}) => a.ArcaneDatePicker(
        value: DateTime(2026, 4, 24),
        clearable: false,
        error: error,
        onChanged: _nothing,
      ),
      '08:30 AM': ({String? error}) => a.ArcaneTimePicker(
        value: const a.TimeOfDay(hour: 8, minute: 30),
        error: error,
        onChanged: _nothing,
      ),
    };

void main() {
  for (final MapEntry<String, a.ArcaneTheme> preset in presets.entries) {
    testWidgets('${preset.key} ties a picker to the form field around it', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      for (final MapEntry<String, a.Widget Function({String? error})> picker
          in _pickers.entries) {
        for (final (bool disabled, String? error) in <(bool, String?)>[
          (false, null),
          (true, null),
          (false, 'Gone'),
        ]) {
          final String reason = '${picker.key}, $disabled, $error';
          await show(
            tester,
            preset.value,
            a.ArcaneFormField(
              key: a.ValueKey<String>(reason),
              disabled: disabled,
              children: <a.Widget>[
                const a.ArcaneFieldLabel('Next book'),
                picker.value(error: error),
                const a.ArcaneFieldDescription('Pick one'),
                const a.ArcaneFieldError('Sold out'),
              ],
            ),
          );
          final SemanticsFinder field = find.semantics.byLabel(
            'Next book, ${picker.key}',
          );
          expect(field, findsOne, reason: reason);
          final SemanticsData data = field.evaluate().single.getSemanticsData();
          expect(data.hint.split('\n'), <String>[
            'Pick one',
            'Sold out',
            ?error,
          ], reason: reason);
          expect(
            data.validationResult,
            SemanticsValidationResult.invalid,
            reason: reason,
          );
          expect(
            data.hasAction(SemanticsAction.tap),
            !disabled,
            reason: reason,
          );
          expect(
            tester.widget<StyledField>(find.byType(StyledField)).invalid,
            isTrue,
            reason: reason,
          );
        }
      }
      semantics.dispose();
    });
  }

  testWidgets('the label of a form field focuses its picker', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      for (final MapEntry<String, a.Widget Function({String? error})> picker
          in _pickers.entries) {
        await show(
          tester,
          theme,
          a.ArcaneFormField(
            key: a.ValueKey<String>('${theme.name} ${picker.key}'),
            children: <a.Widget>[
              const a.ArcaneFieldLabel('Next book'),
              picker.value(),
            ],
          ),
        );
        await tester.tap(find.text('Next book'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<FieldTarget>(find.byType(FieldTarget))
              .node
              .hasPrimaryFocus,
          isTrue,
          reason: '${theme.name} ${picker.key}',
        );
      }
    }
  });

  for (final bool dark in <bool>[false, true]) {
    testWidgets('Win95 frames a rejected group, ${dark ? 'dark' : 'light'}', (
      WidgetTester tester,
    ) async {
      final a.ArcaneTheme theme = a.ArcaneTheme.win95.preferences(dark: dark);
      final int alert = FieldSkin(theme, a.ButtonSize.md).alert.toARGB32();
      for (final String? label in <String?>[null, 'Order']) {
        for (final bool wrong in <bool>[false, true]) {
          await show(
            tester,
            theme,
            a.ArcaneFormField(
              children: <a.Widget>[
                const a.ArcaneFieldLabel('Sort by'),
                a.ArcaneRadioGroup<int>(
                  label: label,
                  value: 1,
                  options: const <a.RadioOption<int>>[
                    a.RadioOption<int>(value: 1, label: 'Author'),
                    a.RadioOption<int>(value: 2, label: 'Title'),
                  ],
                  onChanged: _nothing,
                ),
                if (wrong) const a.ArcaneFieldError('Choose an order'),
              ],
            ),
          );
          final Rect box = tester.getRect(find.byType(RadioGroup<int>));
          final Picture picture = await photograph(tester);
          expect(
            picture.colors(
              Rect.fromLTRB(box.left, box.bottom - 2, box.right, box.bottom),
            ),
            wrong ? <int>{alert} : isNot(contains(alert)),
            reason: '$label, $wrong',
          );
        }
      }
    });
  }

  testWidgets('a platform date takes the error of its form field', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.arcane,
      a.ArcaneFormField(
        disabled: true,
        children: <a.Widget>[
          const a.ArcaneFieldLabel('Return by'),
          a.DatePicker(
            value: DateTime(2026, 4, 24),
            label: 'Day',
            onChanged: _nothing,
          ),
          const a.ArcaneFieldError('Too late'),
        ],
      ),
    );
    final StyledField field = tester.widget(find.byType(StyledField));
    expect(field.invalid, isTrue);
    expect(field.enabled, isFalse);
  });

  testWidgets('a select dialog reads its help with its field', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    for (final MapEntry<String, a.ArcaneTheme> preset in presets.entries) {
      await show(
        tester,
        preset.value,
        const a.ArcaneSelectDialog<int>(
          label: 'Targets',
          helperText: 'Pick every target',
          options: _options,
          onToggle: _nothing,
        ),
      );
      final SemanticsData data = find.semantics
          .byLabel('Targets, Select...')
          .evaluate()
          .single
          .getSemanticsData();
      expect(data.hint, 'Pick every target', reason: preset.key);
      expect(data.validationResult, SemanticsValidationResult.none);
    }
    semantics.dispose();
  });
}
