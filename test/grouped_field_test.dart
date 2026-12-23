import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart' show bare;
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('narrow input groups shrink the editor beside the action', (
    tester,
  ) async {
    for (final style in a.ButtonStyleId.values) {
      final theme = a.ArcaneTheme(
        'Compact search',
        columns: const a.Adaptive(compact: 1),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
        controls: a.ControlConfig(buttonStyle: style),
      );
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: const a.Center(
              child: a.SizedBox(
                width: 180,
                child: a.ArcaneInputGroup(
                  children: [
                    a.TextInput(placeholder: 'Search', fullWidth: true),
                    a.Button.primary(label: 'Go'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byType(TextField));
      final label = tester.getRect(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget is Semantics && widget.properties.button == true,
            )
            .first,
      );
      expect(field.width, greaterThan(0));
      expect(
        field.width,
        lessThan(theme.fieldFace(a.ButtonSize.md)!.groupedWidth),
      );
      expect(label.left, greaterThan(field.right));
      expect(label.top, lessThan(field.bottom));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'a grouped button is centered on its editor',
    (WidgetTester tester) async {
      final Finder control = find.byWidgetPredicate(
        (Widget part) => part is ButtonStyleButton,
      );
      for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
        bare(null),
        ...a.ArcaneTheme.presets,
      ]) {
        for (final a.TextInput field in const <a.TextInput>[
          a.TextInput(placeholder: 'gothic'),
          a.TextInput(label: 'Tag', fullWidth: true),
          a.TextInput(
            label: 'Tag',
            error: 'Enter a tag',
            helperText: 'One word',
          ),
        ]) {
          await tester.pumpWidget(
            ArcaneApp(
              key: UniqueKey(),
              services: a.PlatformServices(),
              child: a.Theme(
                data: theme,
                child: a.Center(
                  child: a.SizedBox(
                    width: 288,
                    child: a.ArcaneInputGroup(
                      children: <a.Widget>[
                        field,
                        a.Button.secondary(label: 'Clear', onPressed: () {}),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final Rect editor = tester.getRect(find.byType(TextField));
          final Rect button = tester.getRect(control);
          final String reason = '${theme.name} ${field.label} ${field.error}';
          expect(tester.takeException(), isNull, reason: reason);
          expect(
            button.center.dy,
            closeTo(editor.center.dy, .51),
            reason: reason,
          );
          expect(button.left, greaterThanOrEqualTo(editor.right));
          expect(editor.width, greaterThan(100), reason: reason);
        }
      }
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('a clear button is centered on the search field', (tester) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await tester.pumpWidget(
        ArcaneApp(
          key: UniqueKey(),
          services: a.PlatformServices(),
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.SizedBox(
                width: 288,
                child: a.Search(value: 'emma', onChanged: (_) {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Rect editor = tester.getRect(find.byType(TextField));
      final Rect clear = tester.getRect(
        find
            .byWidgetPredicate(
              (Widget part) =>
                  part is Semantics && part.properties.label == 'Clear search',
            )
            .first,
      );
      expect(
        clear.center.dy,
        closeTo(editor.center.dy, .75),
        reason: theme.name,
      );
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('grouped inputs and indexed digits retain stylesheet widths', (
    tester,
  ) async {
    for (final style in a.ButtonStyleId.values) {
      final theme = a.ArcaneTheme(
        'Grouped fields',
        columns: const a.Adaptive(compact: 1),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
        controls: a.ControlConfig(buttonStyle: style),
      );
      final face = theme.fieldFace(a.ButtonSize.md)!;
      List<String>? edited;
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.Collection(
                fillWidth: false,
                children: [
                  const a.ArcaneInputGroup(
                    children: [
                      a.TextInput(placeholder: 'Search', fullWidth: true),
                      a.Button.primary(label: 'Go'),
                    ],
                  ),
                  a.ArcaneOtpInput.indexed(
                    digits: '123456'.split(''),
                    onDigitsChanged: (digits) => edited = digits,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(7));
      expect(
        tester.getSize(fields.first).width,
        closeTo(face.groupedWidth, .01),
      );
      final first = tester.getRect(fields.at(1));
      expect(first.width, closeTo(face.digitWidth, .01));
      expect(
        tester.getRect(fields.at(2)).left - first.right,
        closeTo(face.digitGap, .01),
      );
      await tester.enterText(fields.at(1), '098-765');
      await tester.pump();
      expect(edited, '098765'.split(''));
      expect(tester.takeException(), isNull);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
