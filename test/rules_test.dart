import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/rules.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

/// Colors of the row [above] the lower edge of [area].
Set<int> _row(Picture picture, Rect area, double above) => picture.colors(
  Rect.fromLTWH(area.left, area.bottom - above - 1, area.width, 1),
);

void main() {
  setUpAll(loadThemeFonts);

  for (final String mode in <String>['light', 'dark']) {
    final a.ArcaneTheme theme = presets['Minimalism $mode']!;
    final a.ThemePalette colors = theme.colors.roles!;

    testWidgets('$mode fields stand on a rule that turns to ink on focus', (
      tester,
    ) async {
      await show(
        tester,
        theme,
        a.TextInput(label: 'Title', value: 'Walden', onChanged: (_) {}),
      );
      final Finder field = find.byType(RuledFrame);
      expect(tester.widget<RuledFrame>(field).open, isFalse);
      // Clear of the uprights, and of the handle that hangs from the caret.
      final Rect area = tester.getRect(field);
      final Rect box = Rect.fromLTRB(
        area.center.dx,
        area.top,
        area.right - 12,
        area.bottom,
      );
      expect(_row(await photograph(tester), box, 0), <int>{colors.input});

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(tester.widget<RuledFrame>(field).open, isTrue);
      final Picture focused = await photograph(tester);
      expect(_row(focused, box, 0), <int>{colors.foreground});
      expect(_row(focused, box, 1), <int>{colors.foreground});
    });

    testWidgets('$mode select adds no frame to its rule', (tester) async {
      await show(
        tester,
        theme,
        a.SizedBox(
          width: 600,
          child: a.ArcaneSelect(
            label: 'Guide',
            value: 'core',
            options: const <a.ArcaneSelectOption>[
              a.ArcaneSelectOption(label: 'Core framework', value: 'core'),
              a.ArcaneSelectOption(label: 'Themes', value: 'themes'),
            ],
            onChanged: (_) {},
          ),
        ),
      );
      final Finder field = find.byType(RuledFrame);
      final Finder action = find.descendant(
        of: field,
        matching: find.byType(SurfaceAction),
      );
      expect(tester.widget<SurfaceAction>(action).face, isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(tester.widget<RuledFrame>(field).open, isTrue);

      // The list hangs from the rule, across all of it.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.widgetWithText(MenuItemButton, 'Themes')).width,
        closeTo(tester.getSize(field).width, 3),
      );
    });

    testWidgets('$mode buttons that are off break their outline', (
      tester,
    ) async {
      Future<Set<int>> top(VoidCallback? press) async {
        await show(
          tester,
          theme,
          a.Center(
            child: a.Button.outline(label: 'Save', onPressed: press),
          ),
        );
        final Rect button = tester.getRect(
          find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(AnimatedContainer),
          ),
        );
        return (await photograph(tester)).colors(
          Rect.fromLTWH(
            button.left + 2,
            button.top.roundToDouble(),
            button.width - 4,
            1,
          ),
        );
      }

      expect(await top(() {}), hasLength(1));
      expect((await top(null)).length, greaterThan(1));
    });

    testWidgets('$mode range joins the days between its ends', (tester) async {
      await show(
        tester,
        theme,
        a.Center(
          child: a.ArcaneCalendar(
            month: DateTime(2026, 4),
            mode: a.CalendarMode.range,
            selectedRange: a.DateRange(
              start: DateTime(2026, 4, 6),
              end: DateTime(2026, 4, 10),
            ),
            onRangeSelect: (_) {},
          ),
        ),
      );
      Rect day(String label) =>
          tester.getRect(find.widgetWithText(TextButton, label).first);
      final Picture picture = await photograph(tester);
      final Rect first = day('7'), last = day('9');
      expect(
        picture.colors(
          Rect.fromLTRB(
            first.left + 4,
            first.top + 3,
            last.right - 4,
            first.top + 4,
          ),
        ),
        <int>{colors.accentHover},
      );
    });

    testWidgets('$mode menu lights one row at a time', (tester) async {
      await show(
        tester,
        theme,
        a.ArcaneContextMenu(
          items: <a.ArcaneMenuItem>[
            for (final String label in <String>['Edit', 'Copy', 'Remove'])
              a.MenuItemAction(label: label, onSelect: () {}),
          ],
          trigger: const a.Card.outlined(
            fillWidth: true,
            child: a.Text('Walden'),
          ),
        ),
      );
      final Offset at = tester.getCenter(find.text('Walden'));
      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryButton,
      );
      await mouse.addPointer(location: at);
      addTearDown(mouse.removePointer);
      await mouse.down(at);
      await mouse.up();
      await tester.pumpAndSettle();
      final Finder rows = find.byType(MenuItemButton);
      expect(tester.getRect(rows.first).contains(at), isFalse);

      int lit() => tester
          .widgetList<Material>(
            find.descendant(of: rows, matching: find.byType(Material)),
          )
          .where((Material row) => row.color!.a == 1)
          .length;
      await mouse.moveTo(tester.getCenter(find.text('Copy')));
      await tester.pumpAndSettle();
      expect(lit(), 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(lit(), 1);
    });

    testWidgets('$mode radios in a row share a line and a height', (
      tester,
    ) async {
      await show(
        tester,
        theme,
        a.ArcaneRadioGroup<int>(
          layout: a.RadioGroupLayout.horizontal,
          value: 0,
          options: const <a.RadioOption<int>>[
            a.RadioOption<int>(value: 0, label: 'Day'),
            a.RadioOption<int>(value: 1, label: 'Week'),
            a.RadioOption<int>(value: 2, label: 'Month', disabled: true),
          ],
          onChanged: (_) {},
        ),
      );
      final List<Rect> tiles = <Rect>[
        for (final Element tile in find.byType(RadioListTile<int>).evaluate())
          tester.getRect(find.byWidget(tile.widget)),
      ];
      expect(tiles.map((Rect tile) => tile.top).toSet(), hasLength(1));
      expect(tiles.map((Rect tile) => tile.height).toSet(), hasLength(1));
      expect(tiles.last.right, lessThan(400));
    });
  }
}
