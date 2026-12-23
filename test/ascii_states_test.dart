import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/browsing.dart' show NativeScrollArea;
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void _nothing([Object? _, Object? _]) {}

/// Controls that are words, with the label that shows their states.
final Map<String, (String, a.Widget)> _words = <String, (String, a.Widget)>{
  'breadcrumb': (
    'Guide',
    a.ArcaneBreadcrumbs(
      onItemClick: _nothing,
      items: const <a.BreadcrumbItem>[
        a.BreadcrumbItem(label: 'Guide'),
        a.BreadcrumbItem(label: 'Buttons'),
      ],
    ),
  ),
  'sort header': (
    'Title ↕',
    a.DataTable<String>(
      items: const <String>['Emma'],
      columns: <a.DataColumn<String>>[
        a.DataColumn<String>(
          header: 'Title',
          sortable: true,
          builder: (String item) => a.Text(item),
        ),
      ],
    ),
  ),
  'link button': (
    'Requirements',
    const a.Button.link(label: 'Requirements', onPressed: _nothing),
  ),
  'disclosure': (
    'Notes',
    const a.ArcaneDisclosure(
      summary: a.Text('Notes'),
      child: a.Text('Part one'),
    ),
  ),
  'checkbox': (
    'Walden',
    const a.ArcaneCheckbox(
      label: 'Walden',
      checked: false,
      onChanged: _nothing,
    ),
  ),
  'switch': (
    'Remind me',
    const a.ArcaneToggleSwitch(
      label: 'Remind me',
      value: false,
      onChanged: _nothing,
    ),
  ),
};

Rect _box(WidgetTester tester, String words) =>
    tester.getRect(find.text(words).first);

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('commands open without a skin in high contrast', (tester) async {
    await show(
      tester,
      a.ArcaneTheme.ascii.preferences(highContrast: true),
      const a.ArcaneCommand(
        isOpen: true,
        onClose: _nothing,
        groups: <a.CommandGroup>[
          a.CommandGroup(
            heading: 'Lists',
            items: <a.CommandItem>[
              a.CommandItem(label: 'New list', onSelect: _nothing),
            ],
          ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('New list'), findsOneWidget);
  });

  for (final MapEntry<String, a.ArcaneTheme>(
        key: String name,
        value: a.ArcaneTheme theme,
      )
      in presets.entries) {
    if (theme.controls.buttonStyle != a.ButtonStyleId.ascii) continue;
    final a.ThemePalette colors = theme.colors.roles!;

    group(name, () {
      for (final MapEntry<String, (String, a.Widget)>(
            key: String kind,
            value: (String words, a.Widget part),
          )
          in _words.entries) {
        testWidgets('a held $kind is green', (WidgetTester tester) async {
          await show(tester, theme, part);
          final Rect box = _box(tester, words);
          final TestGesture mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: box.center);
          await tester.pumpAndSettle();
          final Set<int> hover = (await photograph(tester)).colors(box);
          expect(hover, isNot(contains(colors.success)));
          await mouse.down(box.center);
          await tester.pumpAndSettle();
          final Set<int> held = (await photograph(tester)).colors(box);
          expect(held, contains(colors.success));
          await mouse.cancel();
        });

        testWidgets('the focus of a $kind keeps clear of its words', (
          WidgetTester tester,
        ) async {
          FocusManager.instance.highlightStrategy =
              FocusHighlightStrategy.alwaysTraditional;
          addTearDown(
            () => FocusManager.instance.highlightStrategy =
                FocusHighlightStrategy.automatic,
          );
          await show(tester, theme, part);
          final Rect box = _box(tester, words);
          final Picture rest = await photograph(tester);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          final Picture focused = await photograph(tester);
          expect(focused.crop(box), rest.crop(box));
          expect(focused, isNot(rest));
        }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
      }

      testWidgets('a toast covers what lies below it', (
        WidgetTester tester,
      ) async {
        await show(
          tester,
          theme,
          const a.Stack(
            children: <a.Widget>[
              a.Container(width: 360, height: 120, color: a.Color(0xffff0000)),
              a.SizedBox(
                width: 360,
                child: a.ArcaneToast(message: 'The list was not saved'),
              ),
            ],
          ),
        );
        final Rect box = _box(tester, 'The list was not saved');
        final Set<int> seen = (await photograph(tester)).colors(box);
        expect(seen, contains(colors.background));
        expect(seen, isNot(contains(0xffff0000)));
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('a sidebar between two pixels shows one rule', (
        WidgetTester tester,
      ) async {
        await show(
          tester,
          theme,
          const a.Padding(
            padding: a.EdgeInsets.only(left: .5),
            child: a.SizedBox(
              width: 240,
              child: a.ArcaneSidebar(
                children: <a.Widget>[
                  a.ArcaneSidebarItem(label: 'Overview', onTap: _nothing),
                ],
              ),
            ),
          ),
        );
        final Picture picture = await photograph(tester);
        final double left = _box(tester, 'Overview').left.floorToDouble();
        expect(picture.colors(Rect.fromLTRB(20, 120, left, 180)), <int>{
          colors.background,
        });
      });

      testWidgets('a thin scrollbar is thinner than the default', (
        WidgetTester tester,
      ) async {
        Future<int> bar(a.ScrollbarStyle style) async {
          await show(
            tester,
            theme,
            a.SizedBox(
              width: 200,
              child: a.ArcaneScrollArea(
                height: 120,
                scrollbar: a.ScrollbarVisibility.always,
                scrollbarStyle: style,
                child: const a.SizedBox(height: 480),
              ),
            ),
          );
          final Picture picture = await photograph(tester);
          final Rect area = tester.getRect(find.byType(NativeScrollArea));
          int wide = 0;
          for (double x = area.right - 20; x < area.right + 1; x++) {
            final Set<int> column = picture.colors(
              Rect.fromLTWH(x.floorToDouble(), area.top + 12, 1, 4),
            );
            if (column.contains(colors.primary)) wide++;
          }
          return wide;
        }

        final int full = await bar(a.ScrollbarStyle.default_);
        final int thin = await bar(a.ScrollbarStyle.thin);
        expect(thin, inInclusiveRange(1, full - 4));
      });

      testWidgets('letters typed on a command go to the search', (
        WidgetTester tester,
      ) async {
        await show(
          tester,
          theme,
          const a.ArcaneCommand(
            isOpen: true,
            groups: <a.CommandGroup>[
              a.CommandGroup(
                heading: 'Lists',
                items: <a.CommandItem>[
                  a.CommandItem(label: 'New list', onSelect: _nothing),
                  a.CommandItem(label: 'Find a book', onSelect: _nothing),
                ],
              ),
            ],
          ),
        );
        EditableText search() =>
            tester.widget<EditableText>(find.byType(EditableText));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(search().focusNode.hasFocus, isFalse);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
        await tester.pumpAndSettle();
        expect(search().focusNode.hasFocus, isTrue);
        expect(search().controller.text, 'f');
        expect(find.text('New list'), findsNothing);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pumpAndSettle();
        expect(search().controller.text, isEmpty);
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

      testWidgets('an open choice is solid and a locked one is dashed', (
        WidgetTester tester,
      ) async {
        await show(
          tester,
          theme,
          const a.ArcaneRadioGroup<int>(
            variant: a.RadioGroupVariant.cards,
            value: 1,
            onChanged: _nothing,
            options: <a.RadioOption<int>>[
              a.RadioOption<int>(value: 1, label: 'Title'),
              a.RadioOption<int>(value: 2, label: 'Author'),
              a.RadioOption<int>(value: 3, label: 'Year', disabled: true),
            ],
          ),
        );
        final Iterable<CellFrame> frames = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .map((DecoratedBox box) => box.decoration)
            .whereType<ShapeDecoration>()
            .map((ShapeDecoration face) => face.shape)
            .whereType<PaperShape>()
            .map((PaperShape shape) => shape.art)
            .whereType<CellArt>()
            .map((CellArt art) => art.frame);
        expect(frames.map((CellFrame frame) => frame.rule), <CellRule>[
          CellRule.single,
          CellRule.single,
          CellRule.dashed,
        ]);
        expect(frames.map((CellFrame frame) => frame.ink), <Color>[
          Color(colors.primary),
          Color(colors.mutedForeground),
          Color(colors.mutedForeground),
        ]);
      });
    });
  }
}
