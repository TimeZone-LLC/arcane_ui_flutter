import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/field_face.dart' show StyledField;
import 'package:arcane_ui_flutter/src/looks/comic_art.dart' show InkBox;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

Future<void> mount(
  WidgetTester tester,
  a.Widget child, {
  a.ButtonStyleId style = a.ButtonStyleId.shadcn,
  bool bottom = false,
}) async {
  await tester.pumpWidget(
    ArcaneApp(
      services: a.PlatformServices(),
      child: a.Theme(
        data: a.ArcaneTheme(
          style.name,
          columns: a.ArcaneTheme.grid,
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
          controls: a.ControlConfig(buttonStyle: style),
        ),
        child: a.Align(
          alignment: bottom ? a.Alignment.bottomCenter : a.Alignment.topCenter,
          child: a.SizedBox(width: 280, child: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> key(WidgetTester tester, LogicalKeyboardKey value) async {
  await tester.sendKeyEvent(value);
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

a.ArcaneCombobox<int> colors(List<int?> selected) => a.ArcaneCombobox<int>(
  placeholder: 'Color',
  options: const [
    a.ComboboxOption(value: 1, label: 'Red'),
    a.ComboboxOption(value: 2, label: 'Blue', disabled: true),
    a.ComboboxOption(value: 3, label: 'Green'),
    a.ComboboxOption(value: 4, label: 'Black'),
  ],
  onChanged: selected.add,
);

void main() {
  testWidgets('anchored combobox filters choices and rejects disabled rows', (
    tester,
  ) async {
    final selected = <int?>[];
    await mount(tester, colors(selected));
    await tap(tester, 'Color');
    final field = find.byType(EditableText);
    expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);
    await tester.enterText(field, 'absent');
    await tester.pumpAndSettle();
    expect(find.text('No results found'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, isEmpty);
    await tester.enterText(field, 'bl');
    await tester.pumpAndSettle();
    expect(find.text('Red'), findsNothing);
    expect(find.text('Black'), findsOneWidget);
    await tap(tester, 'Blue');
    expect(selected, isEmpty);
    expect(field, findsOneWidget);
    await tester.tap(field);
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, [4]);
    expect(field, findsNothing);
  });

  testWidgets('anchored combobox ignores stale search results', (tester) async {
    final selected = <int?>[];
    final searches = <String>[];
    late void Function(String) publish;
    await mount(
      tester,
      a.ArcaneFormProvider(
        builder: (form) {
          publish = (query) => form.setValue('query', query);
          final term = form.values['query'] as String? ?? '';
          return a.ArcaneCombobox<int>(
            placeholder: 'Color',
            externalFilter: true,
            resultsQuery: term,
            onSearch: searches.add,
            onChanged: selected.add,
            options: [
              if (term == 'blu')
                const a.ComboboxOption(value: 1, label: 'Blue')
              else
                const a.ComboboxOption(value: 2, label: 'Black'),
            ],
          );
        },
      ),
    );
    await tap(tester, 'Color');
    final editor = find.byType(EditableText);
    await tester.enterText(editor, 'b');
    await tester.pumpAndSettle();
    await tester.enterText(editor, 'blu');
    publish('b');
    await tester.pumpAndSettle();
    expect(find.text('Loading...'), findsOneWidget);
    expect(find.text('Black'), findsNothing);
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, isEmpty);
    publish('blu');
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editor).controller.text, 'blu');
    expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, [1]);
    expect(searches, ['b', 'blu', '']);
  });

  testWidgets('anchored combobox skips disabled choices and restores focus', (
    tester,
  ) async {
    final selected = <int?>[];
    await mount(tester, colors(selected), style: a.ButtonStyleId.ascii);
    void checkTrigger(CellRule rule) {
      final trigger = find.widgetWithText(InkWell, 'Color');
      expect(
        find.descendant(of: trigger, matching: find.text('⌄')),
        findsOneWidget,
      );
      final frame = tester
          .widgetList<CustomPaint>(
            find.ancestor(of: trigger, matching: find.byType(CustomPaint)),
          )
          .map((paint) => paint.foregroundPainter)
          .whereType<CellFramePainter>()
          .first
          .frame;
      expect((frame.rule, frame.ends), (rule, true));
    }

    checkTrigger(CellRule.single);
    await key(tester, LogicalKeyboardKey.tab);
    final trigger = FocusManager.instance.primaryFocus;
    await key(tester, LogicalKeyboardKey.enter);
    expect(find.byType(EditableText), findsOneWidget);
    checkTrigger(CellRule.twin);
    await key(tester, LogicalKeyboardKey.escape);
    checkTrigger(CellRule.twin);
    expect(find.byType(EditableText), findsNothing);
    expect(FocusManager.instance.primaryFocus, same(trigger));
    expect(selected, isEmpty);

    for (final (steps, expected) in [
      ([LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.arrowDown], 3),
      ([LogicalKeyboardKey.arrowUp], 4),
      ([LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.end], 4),
      ([LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.home], 1),
    ]) {
      await key(tester, LogicalKeyboardKey.enter);
      for (final step in steps) {
        await key(tester, step);
      }
      await key(tester, LogicalKeyboardKey.enter);
      expect(selected, [expected], reason: steps.toString());
      expect(find.byType(EditableText), findsNothing);
      expect(FocusManager.instance.primaryFocus, same(trigger));
      selected.clear();
    }
  });

  testWidgets('anchored date opens on the selected day for keyboard users', (
    tester,
  ) async {
    final selected = <DateTime?>[];
    final date = DateTime(2026, 4, 24);
    await mount(
      tester,
      a.ArcaneDatePicker(value: date, onChanged: selected.add),
    );
    await key(tester, LogicalKeyboardKey.tab);
    final trigger = FocusManager.instance.primaryFocus;
    await key(tester, LogicalKeyboardKey.enter);
    expect(find.text('April 2026'), findsOneWidget);
    expect(
      Focus.of(tester.element(find.text('24'))).hasFocus,
      isTrue,
      reason: FocusManager.instance.primaryFocus.toString(),
    );
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, [date]);
    expect(find.text('April 2026'), findsNothing);
    expect(FocusManager.instance.primaryFocus, same(trigger));
  });

  testWidgets('anchored date without a close action allows route pop', (
    tester,
  ) async {
    await mount(
      tester,
      a.ArcaneDatePicker.controlled(
        isOpen: true,
        value: DateTime(2026, 4, 24),
        displayText: 'April',
      ),
    );
    expect(find.text('April 2026'), findsOneWidget);
    final route = ModalRoute.of(tester.element(find.text('April')))!;
    expect(route.popDisposition, isNot(RoutePopDisposition.doNotPop));
  });

  testWidgets('anchored date range stays open until both dates are chosen', (
    tester,
  ) async {
    final selected = <a.DateRange?>[];
    DateTime april(int day) => DateTime(2026, 4, day);
    await mount(
      tester,
      a.ArcaneDatePicker.range(
        rangeValue: a.DateRange(start: april(20), end: april(21)),
        formatDate: (date) => 'Apr ${date.day}',
        disabledDates: (date) => date.day == 10,
        onRangeChanged: selected.add,
      ),
    );
    await key(tester, LogicalKeyboardKey.tab);
    final trigger = FocusManager.instance.primaryFocus;
    await key(tester, LogicalKeyboardKey.enter);
    final month = find.text('April 2026');
    expect(month, findsOneWidget);
    await key(tester, LogicalKeyboardKey.escape);
    expect(month, findsNothing);
    expect(FocusManager.instance.primaryFocus, same(trigger));
    await key(tester, LogicalKeyboardKey.enter);
    await tap(tester, '10');
    await tap(tester, '17');
    expect(month, findsOneWidget);
    expect(selected, isEmpty);
    await tap(tester, '12');
    expect(selected.single!.start, april(12));
    expect(selected.single!.end, april(17));
    expect(month, findsNothing);
    expect(FocusManager.instance.primaryFocus, same(trigger));
  });

  testWidgets('NeuComic dots the chosen option of a combobox as in a select', (
    WidgetTester tester,
  ) async {
    final List<double> labels = <double>[];
    for (final a.Widget picker in <a.Widget>[
      a.ArcaneCombobox<String>(
        value: 'red',
        options: const <a.ComboboxOption<String>>[
          a.ComboboxOption<String>(value: 'red', label: 'Red'),
          a.ComboboxOption<String>(value: 'green', label: 'Green'),
        ],
        onChanged: (_) {},
      ),
      a.ArcaneSelect(
        value: 'red',
        options: const <a.ArcaneSelectOption>[
          a.ArcaneSelectOption(value: 'red', label: 'Red'),
          a.ArcaneSelectOption(value: 'green', label: 'Green'),
        ],
        onChanged: (_) {},
      ),
    ]) {
      await mount(tester, picker, style: a.ButtonStyleId.neucomic);
      await tap(tester, 'Red');
      final Rect row = tester.getRect(find.widgetWithText(TextButton, 'Green'));
      for (final (String name, int dots) in <(String, int)>[
        ('Red', 1),
        ('Green', 0),
      ]) {
        final Finder option = find.widgetWithText(TextButton, name).last;
        expect(
          find.descendant(
            of: option,
            matching: find.byWidgetPredicate(
              (Widget part) =>
                  part is Container &&
                  part.decoration is BoxDecoration &&
                  (part.decoration! as BoxDecoration).shape == BoxShape.circle,
            ),
          ),
          findsNWidgets(dots),
          reason: name,
        );
        labels.add(tester.getTopLeft(find.text(name).last).dx - row.left);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
    expect(labels.toSet(), hasLength(1));
  });

  testWidgets('a combobox keeps its search editor when the focus changes', (
    WidgetTester tester,
  ) async {
    for (final a.ButtonStyleId style in a.ButtonStyleId.values) {
      await tester.pumpWidget(const SizedBox.shrink());
      await mount(tester, colors(<int?>[]), style: style);
      await tap(tester, 'Color');
      final Finder field = find.byType(EditableText);
      final State<StatefulWidget> editor = tester.state(field);
      tester.widget<EditableText>(field).focusNode.unfocus();
      await tester.pumpAndSettle();
      expect(tester.state(field), same(editor), reason: style.name);
    }
  });

  for (final style in a.ButtonStyleId.values) {
    testWidgets('${style.name} anchored pickers fit and dismiss outside', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final selected = <int?>[];
      final dates = <DateTime?>[];
      for (final bottom in [false, true]) {
        await mount(
          tester,
          bottom
              ? a.ArcaneDatePicker(
                  value: DateTime(2026, 4, 24),
                  onChanged: dates.add,
                )
              : colors(selected),
          style: style,
          bottom: bottom,
        );
        final label = bottom ? 'Apr 24, 2026' : 'Color';
        final trigger = tester.getRect(find.text(label));
        await tap(tester, label);
        final content = bottom
            ? find.text('April 2026')
            : find.byType(EditableText);
        final box = tester.getRect(content);
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(320));
        if (bottom) {
          expect(box.top, greaterThanOrEqualTo(0));
          final lastDay = tester.getRect(find.byType(TextButton).last);
          expect(trigger.top - lastDay.bottom, inInclusiveRange(0, 72));
        } else {
          expect(box.top - trigger.bottom, inInclusiveRange(0, 72));
        }
        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();
        expect(content, findsNothing);
        if (bottom) {
          expect(dates, isEmpty);
          await tap(tester, label);
          await tap(tester, '12');
          expect(dates, [DateTime(2026, 4, 12)]);
          expect(content, findsNothing);
        }
        expect(tester.takeException(), isNull);
      }
      expect(selected, isEmpty);
    });
  }

  for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
    a.ArcaneTheme.arcane,
    a.ArcaneTheme.minimalism,
    a.ArcaneTheme.neon,
  ]) {
    testWidgets('${theme.name} marks the row in use by its fill', (
      WidgetTester tester,
    ) async {
      await show(
        tester,
        theme,
        a.SizedBox(
          width: 280,
          child: a.ArcaneCombobox<int>(
            label: 'Book',
            value: 3,
            options: const <a.ComboboxOption<int>>[
              a.ComboboxOption<int>(value: 1, label: 'Walden'),
              a.ComboboxOption<int>(value: 2, label: 'Dracula'),
              a.ComboboxOption<int>(value: 3, label: 'Emma'),
            ],
            onChanged: (_) {},
          ),
        ),
      );
      await key(tester, LogicalKeyboardKey.tab);
      await key(tester, LogicalKeyboardKey.enter);
      await key(tester, LogicalKeyboardKey.arrowDown);
      await key(tester, LogicalKeyboardKey.arrowDown);
      final Rect row = tester.getRect(
        find.widgetWithText(TextButton, 'Dracula'),
      );
      final Picture picture = await photograph(tester);
      // Right of the words, where the row above has nothing to show.
      final Rect above = Rect.fromLTWH(row.right - 60, row.top - 4, 40, 3);
      expect(picture.colors(above), hasLength(1));
      expect(
        picture.colors(above.translate(0, 6)),
        isNot(picture.colors(above)),
      );
    });
  }

  testWidgets('a list of choices takes the height of its theme', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (a.ButtonStyleId style, double height)
        in <(a.ButtonStyleId, double)>[
          (a.ButtonStyleId.shadcn, 320),
          (a.ButtonStyleId.knowledgeBase, 400),
        ]) {
      await mount(
        tester,
        a.ArcaneCombobox<int>(
          placeholder: 'Shelf',
          options: <a.ComboboxOption<int>>[
            for (int i = 1; i < 60; i++)
              a.ComboboxOption<int>(value: i, label: 'Shelf $i'),
          ],
          onChanged: (_) {},
        ),
        style: style,
      );
      await tap(tester, 'Shelf');
      final Finder popup = find
          .ancestor(
            of: find.text('Shelf 1'),
            matching: find.byType(CustomSingleChildLayout),
          )
          .first;
      final RenderShiftedBox place = tester.renderObject(popup);
      expect(place.child!.size.height, height, reason: style.name);
      await key(tester, LogicalKeyboardKey.escape);
    }
  });

  testWidgets('a dialog opened by a pointer rings its first list', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      a.ArcaneTheme.arcane,
      a.ArcaneTheme.neuComic,
      a.ArcaneTheme.knowledgeBase,
    ]) {
      for (final PointerDeviceKind kind in <PointerDeviceKind>[
        PointerDeviceKind.mouse,
        PointerDeviceKind.touch,
      ]) {
        final String reason = '${theme.name} ${kind.name}';
        await tester.pumpWidget(const SizedBox.shrink());
        await show(
          tester,
          theme,
          a.ArcaneTimePicker(
            value: const a.TimeOfDay(hour: 20, minute: 30),
            onChanged: (_) {},
          ),
        );
        // The rings reach into the space below the fields.
        Future<Picture> under(Finder field) async {
          final Rect box = tester.getRect(field);
          return (await photograph(tester))
              .crop(box.bottomLeft & Size(box.width, 8));
        }

        Future<Picture> below(String label) =>
            under(find.widgetWithText(StyledField, label));
        final Finder page = find.byType(StyledField);
        final Picture bare = await under(page);
        await tester.tap(page, kind: kind);
        await tester.pumpAndSettle();
        final Picture rest = await below('Minute');
        expect(await below('Hour'), isNot(rest), reason: reason);
        for (int i = 0; i < 2; i++) {
          await tester.tap(find.text('08').last, kind: kind);
          await tester.pumpAndSettle();
        }
        expect(await below('Hour'), rest, reason: reason);
        await tester.tap(find.text('Cancel'), kind: kind);
        await tester.pumpAndSettle();
        expect(await under(page), bare, reason: reason);
      }
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('the search of a NeuComic list wears a ring', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.neuComic,
      a.ArcaneCombobox<int>(
        placeholder: 'Shelf',
        options: const <a.ComboboxOption<int>>[
          a.ComboboxOption<int>(value: 1, label: 'Fiction'),
        ],
        onChanged: (_) {},
      ),
    );
    await tap(tester, 'Shelf');
    final Rect search = tester.getRect(
      find
          .ancestor(
            of: find.byType(EditableText),
            matching: find.byWidgetPredicate(
              (Widget w) => w is Container && w.decoration is InkBox,
            ),
          )
          .first,
    );
    final Picture picture = await photograph(tester);
    final int middle = search.center.dy.round(), left = search.left.round();
    final a.ThemePalette p = a.ArcaneTheme.neuComic.colors.roles!;
    expect(picture.at(left - 1, middle), p.popover);
    expect(picture.at(left - 2, middle), p.ring);
    expect(picture.at(left - 3, middle), p.ring);
  });

  testWidgets('a list that a pointer closed leaves no ring on its field', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      a.ArcaneTheme.arcane,
      a.ArcaneTheme.neuComic,
      a.ArcaneTheme.knowledgeBase,
    ]) {
      Future<Picture> below(Future<void> Function() act) async {
        await tester.pumpWidget(const SizedBox.shrink());
        await show(
          tester,
          theme,
          a.Padding(
            padding: const a.EdgeInsets.all(40),
            child: a.ArcaneSelect.strings(
              label: 'Color',
              value: 'Red',
              options: const <String>['Red', 'Green'],
              onChanged: (_) {},
            ),
          ),
        );
        await act();
        await tester.pumpAndSettle();
        final Rect field = tester.getRect(find.byType(StyledField));
        return (await photograph(tester))
            .crop(field.bottomLeft & Size(field.width, 8));
      }

      Future<void> press() =>
          tester.tap(find.text('Red').last, kind: PointerDeviceKind.mouse);
      final Picture tapped = await below(() async {
        await press();
        await tester.pumpAndSettle();
        await press();
      });
      final Picture named = await below(
        () => tester.tap(find.text('Color'), kind: PointerDeviceKind.mouse),
      );
      final Picture tabbed = await below(
        () => tester.sendKeyEvent(LogicalKeyboardKey.tab),
      );
      final Picture rest = await below(() async {});
      expect(tapped, rest, reason: theme.name);
      expect(named, rest, reason: theme.name);
      expect(tabbed, isNot(rest), reason: theme.name);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a field shows that its list or calendar is open', (
    WidgetTester tester,
  ) async {
    final Map<String, a.Widget> fields = <String, a.Widget>{
      'date': a.ArcaneDatePicker(placeholder: 'Pick', onChanged: (_) {}),
      'combobox': a.ArcaneCombobox<int>(
        placeholder: 'Pick',
        options: const <a.ComboboxOption<int>>[
          a.ComboboxOption<int>(value: 1, label: 'Red'),
        ],
        onChanged: (_) {},
      ),
      'select': a.ArcaneSelect(
        placeholder: 'Pick',
        options: const <a.ArcaneSelectOption>[
          a.ArcaneSelectOption(value: 'red', label: 'Red'),
        ],
        onChanged: (_) {},
      ),
    };
    for (final (a.ButtonStyleId style, List<String> marked)
        in <(a.ButtonStyleId, List<String>)>[
          (a.ButtonStyleId.neon, <String>['date', 'combobox', 'select']),
          (a.ButtonStyleId.shadcn, <String>['date', 'combobox', 'select']),
          (a.ButtonStyleId.neucomic, <String>['date', 'combobox']),
        ]) {
      for (final String name in marked) {
        await show(
          tester,
          bare(style),
          a.Padding(
            padding: const a.EdgeInsets.all(40),
            child: a.SizedBox(width: 240, child: fields[name]),
          ),
        );
        final Finder frame = find.byType(StyledField);
        final Rect box = tester.getRect(frame);
        final Picture shut = await photograph(tester);
        await tester.tap(find.text('Pick'));
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final Picture open = await photograph(tester);
        final String reason = '$name in ${style.name}';
        if (style == a.ButtonStyleId.neucomic) {
          final int x = box.left.round() + 8, y = box.top.round() + 8;
          expect(
            open.at(x, y),
            a.ComicPrint.of(bare(style))!.hover,
            reason: reason,
          );
          expect(shut.at(x, y), isNot(open.at(x, y)), reason: reason);
        } else {
          final int x = box.left.round(), y = box.center.dy.round();
          expect(
            open.at(x, y),
            bare(style).fieldFace(a.ButtonSize.md)!.focusBorder,
            reason: reason,
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });
}
