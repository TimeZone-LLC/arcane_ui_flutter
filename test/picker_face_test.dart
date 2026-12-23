import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

void main() {
  testWidgets('styled pickers keep separate dialog and clear actions', (
    tester,
  ) async {
    for (final style in a.ButtonStyleId.values) {
      final actions = <String>[];
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
        controls: a.ControlConfig(buttonStyle: style),
      );
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.Container(
                width: 600,
                child: a.Collection(
                  children: [
                    a.ArcaneSelectDialog<String>(
                      label: 'Location',
                      placeholder: 'Choose',
                      options: const [],
                      onToggle: () => actions.add('location'),
                    ),
                    a.ArcaneDatePicker.controlled(
                      value: DateTime(2026, 1, 1),
                      label: 'Date',
                      displayText: 'Jan 1',
                      onClear: () => actions.add('clear'),
                      onToggle: () => actions.add('date'),
                    ),
                    const a.ArcaneFormField(
                      orientation: a.FieldOrientation.responsive,
                      children: [
                        a.ArcaneFieldLabel('Email'),
                        a.ArcaneFieldContent(
                          children: [
                            a.TextInput(fullWidth: true),
                            a.ArcaneFieldDescription('For notices'),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: style.name);
      final picker = a.PickerFace.resolve(theme, a.ButtonSize.md, 'Location')!;
      // The icon has the ink of the face, which the picture must not fade.
      expect(
        find.text(picker.glyph),
        // Win95 draws its arrow on a raised button.
        style == a.ButtonStyleId.win95 ? findsNothing : findsOneWidget,
        reason: style.name,
      );
      expect(
        find.ancestor(
          of: find.text(picker.glyph),
          matching: find.byWidgetPredicate(
            (w) => w is Opacity && w.opacity < 1,
          ),
        ),
        findsNothing,
        reason: style.name,
      );
      if (style == a.ButtonStyleId.minimalism) {
        expect(picker.iconInk, theme.colors.roles!.foreground);
      }
      if (style == a.ButtonStyleId.neucomic ||
          style == a.ButtonStyleId.shadcn) {
        expect(picker.iconInk, theme.colors.roles!.mutedForeground);
      }
      final label = find.text('Email');
      expect(
        tester.getSize(find.byType(TextField)).width,
        closeTo((600 - 12 - tester.getSize(label).width) / 2, .1),
      );
      final help = tester.widget<Text>(find.text('For notices'));
      expect(
        help.style?.fontSize,
        theme.fieldFace(a.ButtonSize.md)!.descriptionSize,
      );
      await tester.tap(find.text('Choose'));
      await tester.tap(find.text('Jan 1'));
      await tester.tap(find.bySemanticsLabel('Clear date'));
      await tester.pumpAndSettle();
      expect(actions, ['location', 'date', 'clear'], reason: style.name);
    }
  });

  for (final MapEntry<String, a.ArcaneTheme> preset in presets.entries) {
    testWidgets('${preset.key} asks for a choice in the ink of a hint', (
      WidgetTester tester,
    ) async {
      await show(
        tester,
        preset.value,
        a.SizedBox(
          width: 320,
          child: a.Collection(
            children: <a.Widget>[
              const a.TextInput(placeholder: 'Your name', fullWidth: true),
              a.ArcaneSelect(
                placeholder: 'Pick a theme',
                options: const <a.ArcaneSelectOption>[
                  a.ArcaneSelectOption(value: 'light', label: 'Light'),
                ],
                onChanged: (_) {},
              ),
              a.ArcaneCombobox<int>(
                label: 'Book',
                value: null,
                placeholder: 'Pick a book',
                options: const <a.ComboboxOption<int>>[
                  a.ComboboxOption<int>(value: 1, label: 'Emma'),
                ],
                onChanged: (_) {},
              ),
              a.ArcaneDatePicker(
                label: 'Date',
                placeholder: 'Pick a date',
                onChanged: (_) {},
              ),
              a.ArcaneTimePicker(
                label: 'Time',
                placeholder: 'Pick a time',
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      );
      (Color?, FontWeight?) ink(String words) {
        final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(words),
            matching: find.byType(RichText),
          ),
        );
        return (drawn.text.style?.color, drawn.text.style?.fontWeight);
      }

      final (Color?, FontWeight?) hint = ink('Your name');
      expect(hint.$1, isNotNull);
      for (final String kind in <String>['theme', 'book', 'date', 'time']) {
        expect(ink('Pick a $kind'), hint, reason: kind);
      }
    });
  }
}
