import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui_flutter/src/command.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/neon_code.dart';
import 'package:arcane_ui_flutter/src/shaped_box.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

const TargetPlatformVariant touchAndPointer = TargetPlatformVariant(
  <TargetPlatform>{TargetPlatform.android, TargetPlatform.macOS},
);

void main() {
  final a.ArcaneTheme neon = presets['Neon dark']!;
  final MeterFace meter = MeterFace.resolve(neon)!;

  for (final bool rtl in <bool>[false, true]) {
    testWidgets(
      'a bar lights whole segments from the ${rtl ? 'right' : 'left'}',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          Center(
            child: CustomPaint(
              size: const Size(18, 8),
              painter: SegmentRow(meter, 0, .5, rtl: rtl),
            ),
          ),
        );
        Rect segment(double x) =>
            Rect.fromLTWH(rtl ? 18 - x - MeterFace.tick : x, 0, 3, 8);
        final Color lit = Color(meter.ink), unlit = Color(meter.unlit);
        expect(
          find.byType(CustomPaint),
          paints
            ..clipRect()
            ..rect(rect: segment(0), color: lit)
            ..rect(rect: segment(5), color: lit)
            ..rect(rect: segment(10), color: unlit)
            ..rect(rect: segment(15), color: unlit),
        );
      },
    );
  }

  testWidgets('a locked field and an invalid picker look their part', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      neon,
      const a.Column(
        children: <a.Widget>[
          a.TextInput(label: 'Key', value: 'A-1', readOnly: true),
          a.ArcaneCombobox<int>(options: [], error: 'Required'),
          a.ArcaneCombobox<int>(options: []),
        ],
      ),
    );
    final List<StyledField> fields = tester
        .widgetList<StyledField>(find.byType(StyledField))
        .toList();
    expect(fields, hasLength(3));
    final Finder surface = find.descendant(
      of: find.byType(StyledField).first,
      matching: find.byType(DecoratedBox),
    );
    final BoxDecoration locked =
        tester.widget<DecoratedBox>(surface.first).decoration as BoxDecoration;
    expect(locked.color, fields[0].skin.locked);
    expect(locked.color, isNot(fields[0].skin.fill));
    expect(fields[1].invalid, isTrue);
    expect(fields[2].invalid, isFalse);
  });

  testWidgets('a badge icon takes the color of its label', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      neon,
      a.ArcaneStatusBadge.outline('Draft', icon: a.ArcaneIcon.pencil()),
    );
    Color? ink(String text) => tester
        .renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        )
        .text
        .style
        ?.color;
    expect(ink(a.ArcaneIcon.pencil().character), ink('DRAFT'));
  });

  testWidgets('radio rows sit close with a pointer and widen for fingers', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      neon,
      a.ArcaneRadioGroup<int>(
        value: 1,
        onChanged: (_) {},
        options: const <a.RadioOption<int>>[
          a.RadioOption<int>(value: 1, label: 'Fast'),
          a.RadioOption<int>(value: 2, label: 'Slow'),
        ],
      ),
    );
    final double height = tester
        .getSize(find.byType(RadioListTile<int>).first)
        .height;
    expect(height, defaultTargetPlatform == TargetPlatform.macOS ? 21 : 44);
  }, variant: touchAndPointer);

  testWidgets('choices in a row are as wide as their labels', (
    WidgetTester tester,
  ) async {
    for (final a.RadioGroupVariant variant in <a.RadioGroupVariant>[
      a.RadioGroupVariant.standard,
      a.RadioGroupVariant.buttons,
    ]) {
      await show(
        tester,
        neon,
        a.ArcaneRadioGroup<int>(
          value: 1,
          variant: variant,
          layout: a.RadioGroupLayout.horizontal,
          onChanged: (_) {},
          options: const <a.RadioOption<int>>[
            a.RadioOption<int>(value: 1, label: 'Fast'),
            a.RadioOption<int>(value: 2, label: 'Slower'),
          ],
        ),
      );
      final Rect first = tester.getRect(find.byType(RadioListTile<int>).first);
      final Rect last = tester.getRect(find.byType(RadioListTile<int>).last);
      expect(last.top, first.top, reason: variant.name);
      expect(first.width, lessThan(last.width), reason: variant.name);
      expect(last.right, lessThan(400), reason: variant.name);
    }
  });

  testWidgets('a disabled tab is dimmed and stays put', (
    WidgetTester tester,
  ) async {
    final List<int> chosen = <int>[];
    await show(
      tester,
      neon,
      a.ArcaneTabs(
        onChanged: chosen.add,
        tabs: const <a.ArcaneTabItem>[
          a.ArcaneTabItem(label: 'Signal', content: a.Text('One')),
          a.ArcaneTabItem(
            label: 'Archive',
            content: a.Text('Two'),
            disabled: true,
          ),
        ],
      ),
    );
    double dimmed(String label) => tester
        .widgetList<Opacity>(
          find.ancestor(of: find.text(label), matching: find.byType(Opacity)),
        )
        .fold(1, (double all, Opacity one) => all * one.opacity);
    expect(dimmed('Signal'), 1);
    expect(dimmed('Archive'), .6);
    await tester.tap(find.text('Archive'), warnIfMissed: false);
    expect(chosen, isEmpty);
  });

  testWidgets('each digit of a code stands in the middle of its window', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      neon,
      const a.ArcaneOtpInput(label: 'Code', value: '271828'),
    );
    final Finder windows = find.byWidgetPredicate(
      (Widget w) => w is CustomPaint && w.painter is CodeWindows,
    );
    final Rect row = tester.getRect(windows);
    final NeonCode cells =
        (tester.widget<CustomPaint>(windows).painter! as CodeWindows).cells;
    final double width = cells.cell(row.width);
    final Picture picture = await photograph(tester);
    for (int i = 0; i < cells.length; i++) {
      final Rect window = Rect.fromLTWH(
        row.left + i * (width + cells.face.digitGap),
        row.top,
        width,
        row.height,
      ).deflate(2);
      final List<Offset> ink = <Offset>[
        for (double y = window.top; y < window.bottom; y++)
          for (double x = window.left; x < window.right; x++)
            if (picture.at(x.floor(), y.floor()) == cells.face.ink)
              Offset(x + .5, y + .5),
      ];
      final Iterable<double> across = ink.map((Offset dot) => dot.dx);
      expect(
        (across.reduce(math.min) + across.reduce(math.max)) / 2,
        closeTo(window.center.dx, 1),
        reason: 'digit $i',
      );
    }
  });

  testWidgets('a frame of joined keys closes around the painted key', (
    WidgetTester tester,
  ) async {
    final a.ThemePalette roles = neon.colors.roles!;
    for (final a.ToggleGroupSize size in a.ToggleGroupSize.values) {
      await show(
        tester,
        neon,
        a.ArcaneToggleGroup(
          items: <a.ToggleGroupItem>[
            a.ToggleGroupItem.text('left', label: 'Left'),
            a.ToggleGroupItem.text('right', label: 'Right'),
          ],
          value: 'left',
          size: size,
          joined: true,
          onChanged: (_) {},
        ),
      );
      final Picture picture = await photograph(tester);
      final int x = tester.getRect(find.text('Left')).left.round();
      final List<int> column = <int>[
        for (int y = 0; y < picture.height; y++) picture.at(x, y),
      ];
      final int top = column.indexOf(roles.controlLine);
      final int bottom = column.lastIndexOf(roles.controlLine);
      expect(top, greaterThanOrEqualTo(0), reason: size.name);
      final Iterable<int> gaps =
          <Iterable<int>>[
            column.skip(top + 1),
            column.take(bottom).toList().reversed,
          ].map(
            (Iterable<int> way) =>
                way.takeWhile((int c) => c == roles.bed).length,
          );
      expect(gaps, <int>[3, 3], reason: size.name);
    }
  }, variant: touchAndPointer);

  testWidgets('a popover has more room beside its words than above', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      neon,
      const a.ArcanePopover(
        isOpen: true,
        trigger: a.Text('Width'),
        content: a.Text('Narrow'),
      ),
    );
    final Finder words = find.text('Narrow');
    final Rect sheet = tester.getRect(
      find.ancestor(of: words, matching: find.byType(ShapedBox)).first,
    );
    // The edge takes one pixel of it.
    expect(
      tester.getTopLeft(words) - sheet.topLeft,
      const Offset(14 + 1, 12 + 1),
    );
  });

  testWidgets('a palette reads from its search row down to its hints', (
    WidgetTester tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    int closed = 0;
    await show(
      tester,
      neon,
      a.ArcaneCommand(
        isOpen: true,
        onClose: () => closed++,
        groups: <a.CommandGroup>[
          a.CommandGroup(
            heading: 'Go to',
            items: <a.CommandItem>[
              a.CommandItem(label: 'Open shelf', onSelect: () {}),
            ],
          ),
        ],
      ),
    );
    final Rect search = tester.getRect(find.byType(SearchRow));
    final Rect row = tester.getRect(find.text('Open shelf'));
    final Rect close = tester.getRect(find.text('Close'));
    expect(search.width, inInclusiveRange(668, 672));
    expect(row.top, greaterThan(search.bottom));
    expect(close.top, greaterThan(row.bottom));
    expect(close.right, lessThan(search.right));
    await tester.tap(find.text('Close'));
    expect(closed, 1);
  });

  testWidgets('the sign of a prompt warns only before a loss', (
    WidgetTester tester,
  ) async {
    Future<Color> sign({required bool destructive}) async {
      await show(
        tester,
        neon,
        a.ArcaneConfirmDialog(
          isOpen: true,
          title: 'Close the list?',
          message: 'Five books',
          icon: a.ArcaneIcon.triangleAlert(),
          destructive: destructive,
          onConfirm: () {},
          onCancel: () {},
        ),
      );
      final Finder mark = find.text(a.ArcaneIcon.triangleAlert().character);
      return tester
          .renderObject<RenderParagraph>(
            find.descendant(of: mark, matching: find.byType(RichText)),
          )
          .text
          .style!
          .color!;
    }

    expect(
      await sign(destructive: true),
      Color(neon.colors.roles!.destructive),
    );
    expect(await sign(destructive: false), Color(neon.colors.roles!.glow));
  });

  for (final String mode in <String>['light', 'dark']) {
    testWidgets('$mode words read on a control that is held', (
      WidgetTester tester,
    ) async {
      void none([Object? _, Object? _]) {}
      final Map<String, (a.Widget, List<String>)>
      held = <String, (a.Widget, List<String>)>{
        'tabs': (
          a.ArcaneTabBar(
            selectedIndex: 0,
            onChanged: none,
            tabs: const <a.ArcaneTabBarItem>[
              a.ArcaneTabBarItem(label: 'Open'),
              a.ArcaneTabBarItem(label: 'Closed'),
            ],
          ),
          <String>['Open', 'Closed'],
        ),
        'pages': (
          a.ArcanePagination(currentPage: 2, totalPages: 5, onPageChange: none),
          <String>['3'],
        ),
        'month': (
          a.ArcaneCalendar(
            month: DateTime(2026, 5),
            mode: a.CalendarMode.range,
            selectedRange: a.DateRange(
              start: DateTime(2026, 5, 11),
              end: DateTime(2026, 5, 14),
            ),
            onRangeSelect: none,
          ),
          <String>['11', '12', '20', '30'],
        ),
        'sidebar': (
          a.ArcaneSidebar(
            children: <a.Widget>[
              a.ArcaneSidebarItem(
                label: 'Themes',
                detail: '9',
                selected: true,
                onTap: none,
              ),
              a.ArcaneSidebarItem(label: 'Guides', detail: '7', onTap: none),
            ],
          ),
          <String>['Themes', '9', 'Guides', '7'],
        ),
        'column title': (
          a.DataTable<String>(
            items: const <String>['Emma'],
            rowLabel: (String book) => book,
            columns: <a.DataColumn<String>>[
              a.DataColumn<String>(
                header: 'Title',
                sortable: true,
                builder: (String book) => a.Text(book),
              ),
            ],
          ),
          <String>['TITLE ↕'],
        ),
        'row': (
          a.Tile(
            titleText: 'Emma',
            subtitleText: 'Jane Austen',
            onPressed: none,
          ),
          <String>['Emma', 'Jane Austen'],
        ),
      };
      for (final MapEntry<String, (a.Widget, List<String>)>(
            key: String part,
            value: (a.Widget widget, List<String> labels),
          )
          in held.entries) {
        await show(tester, presets['Neon $mode']!, widget);
        for (final String label in labels) {
          final Finder words = find.text(label).last;
          final Rect key = tester.getRect(
            find
                .ancestor(
                  of: words,
                  matching: find.bySubtype<ButtonStyleButton>(),
                )
                .first,
          );
          final TestGesture finger = await tester.startGesture(
            tester.getCenter(words),
          );
          await tester.pumpAndSettle();
          final Picture picture = (await photograph(tester)).crop(key);
          final Map<int, int> tones = <int, int>{};
          for (int y = 0; y < picture.height; y++) {
            for (int x = 0; x < picture.width; x++) {
              tones.update(
                picture.at(x, y),
                (int count) => count + 1,
                ifAbsent: () => 1,
              );
            }
          }
          final int fill = tones.entries
              .reduce(
                (MapEntry<int, int> one, MapEntry<int, int> two) =>
                    two.value > one.value ? two : one,
              )
              .key;
          final int ink = tester
              .renderObject<RenderParagraph>(
                find.descendant(of: words, matching: find.byType(RichText)),
              )
              .text
              .style!
              .color!
              .toARGB32();
          expect(
            a.contrastRatio(ink, fill),
            greaterThanOrEqualTo(4.5),
            reason: '$part $label',
          );
          await finger.cancel();
          await tester.pumpAndSettle();
        }
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }

  testWidgets('a trigger stays lit while its menu is open', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      neon,
      a.Column(
        children: <a.Widget>[
          const a.SizedBox(height: 300),
          a.OutlineButtonMenu(
            label: 'Sort',
            items: <a.ArcaneMenuItem>[
              a.MenuItemAction(label: 'Title', onSelect: () {}),
            ],
          ),
        ],
      ),
    );
    Future<int> face() async {
      final Offset spot =
          tester.getRect(find.text('Sort')).topLeft - const Offset(4, 0);
      return (await photograph(tester)).at(spot.dx.round(), spot.dy.round());
    }

    final int rest = await face();
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Sort')));
    await tester.pumpAndSettle();
    final int hover = await face();
    expect(hover, isNot(rest));
    await mouse.down(tester.getCenter(find.text('Sort')));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.text('Title'), findsOneWidget);
    await mouse.moveTo(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(await face(), hover);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(await face(), rest);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a carousel on a phone counts instead of breaking its pager', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final double width in <double>[390, 800]) {
      tester.view.physicalSize = Size(width, 800);
      await show(
        tester,
        neon,
        a.Padding(
          padding: const a.EdgeInsets.all(16),
          child: a.ArcaneNavigableCarousel(
            children: <a.Widget>[
              for (int i = 0; i < 5; i++) a.Card(child: a.Text('Card $i')),
            ],
          ),
        ),
      );
      expect(
        find.text('1 of 5'),
        width == 390 ? findsOneWidget : findsNothing,
        reason: '$width',
      );
    }
  });
}
