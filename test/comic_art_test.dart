import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

const a.ArcaneTheme _theme = a.ArcaneTheme.neuComic;

/// Colors that differ between two pictures of one stage.
Set<int> _changes(Picture before, Picture after) => <int>{
  for (int i = 0; i < before.pixels.length; i++)
    if (before.pixels[i] != after.pixels[i])
      after.at(i % after.width, i ~/ after.width),
};

void main() {
  setUpAll(loadThemeFonts);

  InkBox box(ComicEdge edge) =>
      InkBox(fill: Colors.white, line: Colors.black, edge: edge);

  test('keeps the content clear of the line on every side', () {
    expect(
      box(ComicEdge.control).padding,
      const EdgeInsets.fromLTRB(2, 2, 3, 3),
    );
    expect(box(ComicEdge.panel).padding, const EdgeInsets.all(2));
    expect(box(ComicEdge.none).padding, EdgeInsets.zero);
  });

  test('picks a focus ring that reads on any paper of a theme', () {
    for (final a.ArcaneTheme preset in a.ArcaneTheme.presets) {
      for (final bool dark in <bool>[false, true]) {
        final a.Palette colors = preset.preferences(dark: dark).colors;
        for (final int paper in <int>[
          colors.surface,
          colors.background,
          colors.ink,
        ]) {
          expect(
            a.contrastRatio(focusInk(colors, Color(paper)).toARGB32(), paper),
            greaterThanOrEqualTo(3),
            reason: '${preset.name} dark: $dark',
          );
        }
      }
    }
  });

  testWidgets('a choice colors its mark while the pointer is on the label', (
    WidgetTester tester,
  ) async {
    const a.ArcaneTheme theme = a.ArcaneTheme.neuComic;
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: a.ArcaneRadioGroup<String>(
            options: const <a.RadioOption<String>>[
              a.RadioOption<String>(label: 'Walden', value: 'walden'),
              a.RadioOption<String>(label: 'Emma', value: 'emma'),
            ],
            value: 'walden',
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    List<Color> papers() => <Color>[
      for (final Container mark in tester.widgetList<Container>(
        find.byType(Container),
      ))
        if (mark.decoration case InkBox(:final Color fill)) fill,
    ];
    final Color card = Color(theme.colors.roles!.card);
    expect(papers(), <Color>[card, card]);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Emma')));
    await tester.pumpAndSettle();
    expect(papers(), <Color>[card, Color(a.ComicPrint.of(theme)!.hover)]);
  });

  test('tints a part for the pointer and the finger, never while disabled', () {
    final a.ComicPrint print = a.ComicPrint.of(_theme)!;
    const Set<WidgetState> over = <WidgetState>{WidgetState.hovered};
    const Set<WidgetState> held = <WidgetState>{
      WidgetState.hovered,
      WidgetState.pressed,
    };
    expect(comicTint(print, const <WidgetState>{}), isNull);
    expect(
      comicTint(print, const <WidgetState>{
        WidgetState.hovered,
        WidgetState.disabled,
      }),
      isNull,
    );
    final ComicTint lit = comicTint(print, over, chosen: true)!;
    expect(lit.dots, isTrue);
    expect(comicTint(print, held, chosen: true)!.dots, isFalse);
    expect(comicTint(print, over, bold: true)!.fill, Color(print.caption));
    for (final bool dark in <bool>[false, true]) {
      final a.ComicPrint paper = a.ComicPrint.of(
        _theme.preferences(dark: dark),
      )!;
      for (final Set<WidgetState> states in <Set<WidgetState>>[over, held]) {
        for (final bool bold in <bool>[false, true]) {
          final ComicTint tint = comicTint(paper, states, bold: bold)!;
          expect(
            a.contrastRatio(tint.ink.toARGB32(), tint.fill.toARGB32()),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
    }
  });

  testWidgets('a disabled part fades with its label', (
    WidgetTester tester,
  ) async {
    a.Widget group(bool on, a.Widget child) =>
        a.ArcaneFieldSet(disabled: !on, children: <a.Widget>[child]);
    final Map<String, a.Widget Function(bool)> parts =
        <String, a.Widget Function(bool)>{
          'toggle': (bool on) => a.ArcaneToggleButton(
            label: 'Bold',
            value: false,
            disabled: !on,
            onChanged: (_) {},
          ),
          'tab': (bool on) => a.ArcaneTabBar(
            tabs: <a.ArcaneTabBarItem>[
              const a.ArcaneTabBarItem(label: 'Chapters'),
              a.ArcaneTabBarItem(label: 'Bold', disabled: !on),
            ],
            selectedIndex: 0,
            onChanged: (_) {},
          ),
          'disclosure': (bool on) => group(
            on,
            const a.ArcaneDisclosure(
              summary: a.Text('Bold'),
              child: a.Text('Walden'),
            ),
          ),
          'menu': (bool on) => group(
            on,
            a.ArcaneMenubar(
              menus: <a.ArcaneMenubarMenu>[
                a.ArcaneMenubarMenu(
                  label: 'Bold',
                  items: <a.ArcaneMenuItem>[
                    a.MenuItemAction(label: 'Undo', onSelect: () {}),
                  ],
                ),
              ],
            ),
          ),
          'clear': (bool on) => group(
            on,
            a.ArcaneDatePicker(
              label: 'Return by',
              value: DateTime(2026, 4, 24),
              onChanged: (_) {},
            ),
          ),
        };
    for (final bool dark in <bool>[false, true]) {
      final a.ArcaneTheme theme = _theme.preferences(dark: dark);
      final a.ThemePalette p = theme.colors.roles!;
      for (final MapEntry<String, a.Widget Function(bool)> part
          in parts.entries) {
        Future<Set<int>> inks(bool on) async {
          await show(tester, theme, part.value(on));
          final Rect area = tester
              .getRect(
                part.key == 'clear'
                    ? find.bySemanticsLabel('Clear date')
                    : find.text('Bold'),
              )
              .deflate(4);
          return (await photograph(tester, scale: 4))
              .colors(area.topLeft * 4 & area.size * 4)
              .intersection(<int>{p.foreground, p.mutedForeground});
        }

        expect(await inks(true), isNotEmpty, reason: part.key);
        expect(await inks(false), isEmpty, reason: part.key);
      }
    }
  });

  testWidgets('a star keeps its colors under the pointer', (
    WidgetTester tester,
  ) async {
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    for (final bool dark in <bool>[false, true]) {
      final a.ArcaneTheme theme = _theme.preferences(dark: dark);
      final a.ThemePalette p = theme.colors.roles!;
      await show(
        tester,
        theme,
        a.RatingStars(rating: 1, interactive: true, onRatingChanged: (_) {}),
      );
      for (final (int star, int paper) in <(int, int)>[
        (1, p.warning),
        (2, p.card),
      ]) {
        final Offset middle = tester.getCenter(
          find.bySemanticsLabel('Rate $star out of 5'),
        );
        final List<int> plates = <int>[];
        Future<void> look() async {
          await tester.pumpAndSettle();
          final Picture shown = await photograph(tester);
          final int x = middle.dx.round(), y = middle.dy.round();
          expect(shown.at(x, y), paper);
          final int plate = shown.at(x - 14, y);
          expect(
            a.contrastRatio(dark ? p.warning : p.border, plate),
            greaterThanOrEqualTo(3),
          );
          plates.add(plate);
        }

        await mouse.moveTo(Offset.zero);
        await look();
        await mouse.moveTo(middle);
        await look();
        await mouse.down(middle);
        await look();
        expect(plates.toSet(), hasLength(3));
        await mouse.moveTo(Offset.zero);
        await mouse.up();
      }
    }
  });

  testWidgets('a focused field is framed outside its own line', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      _theme,
      a.TextInput(label: 'List', value: 'Summer', onChanged: (_) {}),
    );
    final Rect field = tester.getRect(find.byType(TextField));
    final Picture rest = await photograph(tester);
    await tester.showKeyboard(find.byType(TextField));
    await tester.pumpAndSettle();
    final Picture focused = await photograph(tester);
    final int y = field.center.dy.round();
    final int ring = _theme.colors.focusRing;
    expect(focused.at(field.left.round() - 5, y), ring);
    expect(rest.at(field.left.round() - 5, y), isNot(ring));
    expect(
      focused.at(field.left.round() - 2, y),
      rest.at(field.left.round() - 2, y),
    );
  });

  testWidgets('the mark that clears a date answers the pointer', (
    WidgetTester tester,
  ) async {
    final List<DateTime?> picked = <DateTime?>[];
    await show(
      tester,
      _theme,
      a.ArcaneDatePicker(
        label: 'Return by',
        value: DateTime(2026, 4, 24),
        onChanged: picked.add,
      ),
    );
    final Finder clear = find.bySemanticsLabel('Clear date');
    final Picture rest = await photograph(tester);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(clear));
    await tester.pumpAndSettle();
    expect(
      _changes(rest, await photograph(tester)),
      contains(a.ComicPrint.of(_theme)!.caption),
    );
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(picked, <DateTime?>[null]);
  });

  testWidgets('tabs keep one row on a phone', (WidgetTester tester) async {
    await show(
      tester,
      _theme,
      a.SizedBox(
        width: 288,
        child: a.ArcaneTabBar(
          tabs: const <a.ArcaneTabBarItem>[
            a.ArcaneTabBarItem(label: 'Chapters'),
            a.ArcaneTabBarItem(label: 'Notes and quotes'),
            a.ArcaneTabBarItem(label: 'Reviews by readers'),
          ],
          selectedIndex: 0,
          onChanged: (_) {},
        ),
      ),
    );
    expect(<double>{
      for (final String label in <String>[
        'Chapters',
        'Notes and quotes',
        'Reviews by readers',
      ])
        tester.getCenter(find.text(label)).dy.roundToDouble(),
    }, hasLength(1));
  });

  testWidgets('six digits of a code share one line of a small phone', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      _theme,
      a.SizedBox(
        width: 288,
        child: a.ArcaneOtpInput.sixDigit(value: '2718', onChanged: (_) {}),
      ),
    );
    final Finder digits = find.byType(EditableText);
    expect(digits, findsNWidgets(6));
    expect(<double>{
      for (int i = 0; i < 6; i++) tester.getCenter(digits.at(i)).dy,
    }, hasLength(1));
  });

  testWidgets('an empty picker shows a hint and clears from its edge', (
    WidgetTester tester,
  ) async {
    a.Widget picker(int? value) => a.SizedBox(
      width: 288,
      child: a.ArcaneCombobox<int>(
        label: 'Book',
        value: value,
        placeholder: 'Choose a book',
        clearable: true,
        options: const <a.ComboboxOption<int>>[
          a.ComboboxOption<int>(value: 1, label: 'Emma'),
        ],
        onChanged: (_) {},
      ),
    );
    Color ink(String words) =>
        tester.widget<Text>(find.text(words)).style!.color!;
    final a.FieldFace face = _theme.fieldFace(a.ButtonSize.md)!;
    await show(tester, _theme, picker(null));
    expect(ink('Choose a book'), Color(face.hint));
    await show(tester, _theme, picker(1));
    expect(ink('Emma'), Color(face.ink));
    expect(
      tester.getTopLeft(find.text('Clear')).dx,
      closeTo(tester.getTopLeft(find.text('Emma')).dx, 4),
    );
  });

  testWidgets('the head of a table keeps its box and its focus in sight', (
    WidgetTester tester,
  ) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    for (final bool dark in <bool>[false, true]) {
      final a.ArcaneTheme theme = _theme.preferences(dark: dark);
      final int head = a.ComicPrint.of(theme)!.line;
      final int card = theme.colors.roles!.card;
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
              sortable: true,
              builder: (String item) => a.Text(item),
            ),
          ],
        ),
      );
      final Picture rest = await photograph(tester);
      final Offset box = tester.getCenter(find.byType(Checkbox).first);
      expect(rest.at(box.dx.round(), box.dy.round()), head);
      expect(
        rest.colors(Rect.fromCenter(center: box, width: 24, height: 24)),
        contains(card),
      );
      for (int stop = 0; stop < 2; stop++) {
        final Picture before = await photograph(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(
          _changes(
            before,
            await photograph(tester),
          ).any((int color) => a.contrastRatio(color, head) >= 3),
          isTrue,
          reason: 'stop $stop, dark: $dark',
        );
      }
    }
  });
}
