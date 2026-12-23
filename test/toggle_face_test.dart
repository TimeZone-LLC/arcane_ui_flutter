import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void main() {
  for (final style in a.ButtonStyleId.values) {
    testWidgets('${style.name} toggles activate once on release without ink', (
      tester,
    ) async {
      final events = <String>[];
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
            child: a.Collection(
              fillWidth: false,
              children: [
                a.ArcaneToggleButton(
                  label: 'Bold',
                  value: true,
                  onChanged: (v) => events.add('bold $v'),
                ),
                a.ArcaneToggleGroup(
                  ariaLabel: 'Alignment',
                  value: 'left',
                  items: [
                    a.ToggleGroupItem.text('left', label: 'Left'),
                    a.ToggleGroupItem.text('right', label: 'Right'),
                  ],
                  onChanged: (v) => events.add('align $v'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final toggles = find.byType(TextButton);
      expect(toggles, findsNWidgets(3));
      for (final control in tester.widgetList<TextButton>(toggles)) {
        expect(control.style!.splashFactory, NoSplash.splashFactory);
        expect(
          control.style!.overlayColor!.resolve({WidgetState.pressed}),
          Colors.transparent,
        );
      }
      final press = await tester.startGesture(tester.getCenter(toggles.first));
      await tester.pump(const Duration(milliseconds: 800));
      expect(events, isEmpty);
      await press.up();
      await tester.pumpAndSettle();
      await tester.tap(toggles.last);
      await tester.pumpAndSettle();
      expect(events, ['bold false', 'align right']);
    });
  }

  group('with the faces of the themes', () {
    setUpAll(loadThemeFonts);

    testWidgets('a chosen toggle that is out of use keeps a readable label', (
      WidgetTester tester,
    ) async {
      for (final MapEntry<String, a.ArcaneTheme> preset in presets.entries) {
        for (final bool high in <bool>[false, true]) {
          await show(
            tester,
            high ? preset.value.preferences(highContrast: true) : preset.value,
            a.Collection(
              children: <a.Widget>[
                const a.ArcaneToggleButton(
                  label: 'Bold',
                  value: true,
                  disabled: true,
                ),
                a.ArcaneToggleGroup(
                  value: 'left',
                  disabled: true,
                  items: <a.ToggleGroupItem>[
                    a.ToggleGroupItem.text('left', label: 'Left'),
                    a.ToggleGroupItem.text('right', label: 'Right'),
                  ],
                  onChanged: (_) {},
                ),
              ],
            ),
          );
          final Picture picture = await photograph(tester);
          for (final String label in <String>['Bold', 'Left']) {
            final Picture words = picture.crop(
              tester.getRect(find.text(label)),
            );
            final Map<int, int> shades = <int, int>{};
            for (int y = 0; y < words.height; y++) {
              for (int x = 0; x < words.width; x++) {
                shades.update(
                  words.at(x, y),
                  (int n) => n + 1,
                  ifAbsent: () => 1,
                );
              }
            }
            final int ground = shades.entries
                .reduce(
                  (MapEntry<int, int> a, MapEntry<int, int> b) =>
                      b.value > a.value ? b : a,
                )
                .key;
            expect(
              shades.keys
                  .map((int ink) => a.contrastRatio(ink, ground))
                  .reduce(math.max),
              greaterThan(2),
              reason: '${preset.key} $label, high contrast $high',
            );
          }
        }
      }
    });
  });
}
