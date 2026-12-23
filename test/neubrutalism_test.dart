import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/command_slab.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart'
    show FocusRing, SlabFace, TapLine;
import 'package:arcane_ui_flutter/src/floating.dart' show LabelWidth;
import 'package:arcane_ui_flutter/src/paper.dart' show PaperShape;
import 'package:arcane_ui_flutter/src/picker.dart' show NativePicker;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderEditable;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void _noop([Object? _]) {}

final a.ArcaneTheme _theme = a.ArcaneTheme.neubrutalism;
final TargetPlatformVariant _hands = TargetPlatformVariant(<TargetPlatform>{
  TargetPlatform.macOS,
  TargetPlatform.android,
});

/// Outline and hard shadow of the smallest slab around [finder].
Rect _slabRound(WidgetTester tester, Finder finder) => tester.getRect(
  find
      .ancestor(
        of: finder,
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              ((widget.decoration! as BoxDecoration).boxShadow?.isNotEmpty ??
                  false),
        ),
      )
      .first,
);

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a toggle that is on rests in its slab and a held one joins it', (
    tester,
  ) async {
    await show(
      tester,
      _theme,
      const a.Row(
        children: <a.Widget>[
          a.ArcaneToggleButton(label: 'Bold', value: true, onChanged: _noop),
          a.ArcaneToggleButton(label: 'Italic', value: false, onChanged: _noop),
        ],
      ),
      still: false,
    );
    SlabFace slab(String label) => tester.widget<SlabFace>(
      find.ancestor(of: find.text(label), matching: find.byType(SlabFace)),
    );
    expect(slab('Bold').sunk, isTrue);
    expect(slab('Italic').sunk, isFalse);

    final Offset rest = tester.getTopLeft(find.text('Italic'));
    final TestGesture press = await tester.startGesture(
      tester.getCenter(find.text('Italic')),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Italic')) - rest,
      Offset(slab('Italic').depth, slab('Italic').depth),
    );
    await press.up();
  });

  testWidgets('a framed toggle group keeps its height under a finger', (
    tester,
  ) async {
    await show(
      tester,
      _theme,
      a.ArcaneToggleGroup(
        value: 'left',
        onChanged: _noop,
        items: <a.ToggleGroupItem>[
          a.ToggleGroupItem.text('left', label: 'Left'),
          a.ToggleGroupItem.text('right', label: 'Right'),
        ],
      ),
    );
    expect(
      _slabRound(tester, find.text('Left')).height,
      debugDefaultTargetPlatformOverride == TargetPlatform.android ? 54 : 52,
    );
  }, variant: _hands);

  testWidgets('rules of a menu bar run from edge to edge', (tester) async {
    await show(
      tester,
      _theme,
      const a.ArcaneMenubar(
        menus: <a.ArcaneMenubarMenu>[
          a.ArcaneMenubarMenu(label: 'File', items: <a.ArcaneMenuItem>[]),
          a.ArcaneMenubarMenu(label: 'Edit', items: <a.ArcaneMenuItem>[]),
        ],
      ),
    );
    final Rect bar = _slabRound(tester, find.text('File'));
    final Rect trigger = tester.getRect(
      find.ancestor(of: find.text('File'), matching: find.byType(TextButton)),
    );
    expect(trigger.height, 44);
    expect(bar.height, trigger.height + 6);
  }, variant: _hands);

  testWidgets('commands show their keys apart from the caption', (
    tester,
  ) async {
    final List<String> ran = <String>[];
    await show(
      tester,
      _theme,
      a.ArcaneCommand(
        isOpen: true,
        onClose: _noop,
        groups: <a.CommandGroup>[
          a.CommandGroup(
            heading: 'Go to',
            items: <a.CommandItem>[
              a.CommandItem(
                label: 'Search shelf',
                shortcut: 'S',
                onSelect: () => ran.add('shelf'),
              ),
            ],
          ),
        ],
      ),
    );
    expect(find.byType(SlabCommands), findsOneWidget);
    final Finder search = find.byType(TextField);
    expect(
      tester
          .getCenter(
            find.descendant(of: search, matching: find.byType(EditableText)),
          )
          .dy,
      closeTo(tester.getCenter(search).dy, .5),
    );
    expect(find.text('Search shelf'), findsOneWidget);
    expect(find.text('S'), findsOneWidget);
    await tester.tap(find.text('Search shelf'));
    await tester.pumpAndSettle();
    expect(ran, <String>['shelf']);
  });

  testWidgets('a slab leaves no hairline inside a pixel', (tester) async {
    const Color fill = Color(0xffffee88), ink = Color(0xff000000);
    await tester.pumpWidget(
      const RepaintBoundary(
        key: stage,
        child: ColoredBox(
          color: Color(0xffffffff),
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(left: 10.4, top: 10.4),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Material(
                  color: fill,
                  shape: PaperShape(
                    side: BorderSide(color: ink, width: 3),
                    shadows: <BoxShadow>[
                      BoxShadow(color: ink, offset: Offset(5, 5)),
                    ],
                    slab: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final Picture picture = await photograph(tester);
    // From the first whole pixel of the outline to the last of the shadow.
    for (int along = 48; along < 55; along++) {
      expect(picture.at(along, 30), ink.toARGB32(), reason: 'right $along');
      expect(picture.at(30, along), ink.toARGB32(), reason: 'bottom $along');
    }
    for (int inside = 14; inside < 47; inside++) {
      expect(picture.at(inside, 30), fill.toARGB32());
    }
  });

  testWidgets('tabs stand on one ledge that a disabled tab keeps', (
    tester,
  ) async {
    await show(
      tester,
      _theme,
      a.ArcaneTabs(
        tabs: <a.ArcaneTabItem>[
          for (final String label in <String>['Shelf', 'Loans', 'Archive'])
            a.ArcaneTabItem(
              label: label,
              disabled: label == 'Archive',
              content: a.Text('$label panel'),
            ),
        ],
      ),
    );
    Rect tab(String label) =>
        tester.getRect(find.widgetWithText(OutlinedButton, label));
    final double floor = tab('Archive').bottom;
    expect(tab('Shelf').bottom, floor);
    final Set<int> ledge = (await photograph(tester)).colors(
      Rect.fromLTRB(tab('Shelf').left, floor - 3, tab('Archive').right, floor),
    );
    expect(ledge, <int>{_theme.colors.ink});
  });

  testWidgets('a key press rings the mark on every device', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      _theme,
      const a.ArcaneCheckbox(
        checked: false,
        label: 'Unread only',
        onChanged: _noop,
      ),
    );
    final Finder ring = find.byWidgetPredicate(
      (Widget widget) =>
          widget is CustomPaint && widget.foregroundPainter is FocusRing,
    );
    expect(ring, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring, findsOneWidget);
  }, variant: _hands);

  testWidgets('a trigger keeps its hover fill while the menu is open', (
    tester,
  ) async {
    await show(
      tester,
      _theme,
      const a.ArcaneDropdownMenu(
        trigger: a.Button.secondary(label: 'Shelf'),
        items: <a.ArcaneMenuItem>[
          a.MenuItemAction(label: 'New shelf', onSelect: _noop),
        ],
      ),
    );
    final Offset inside =
        tester.getTopLeft(find.text('Shelf')) - const Offset(6, 0);
    Future<int> face() async =>
        (await photograph(tester)).at(inside.dx.round(), inside.dy.round());
    final int rest = await face();
    // From the keyboard, so that no pointer rests on the trigger.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('New shelf'), findsOneWidget);
    expect(await face(), isNot(rest));
  });

  testWidgets('Tab enters the panel of an open navigation menu', (
    tester,
  ) async {
    await show(
      tester,
      _theme,
      const a.Column(
        children: <a.Widget>[
          a.ArcaneNavDropdown(
            label: 'Products',
            width: 200,
            content: a.Button(label: 'Catalog', onPressed: _noop),
          ),
          a.Button(label: 'After', onPressed: _noop),
        ],
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(find.text('Catalog'))).hasFocus, isTrue);
  });

  testWidgets('the note of a dropdown entry lines up with its label', (
    tester,
  ) async {
    await show(
      tester,
      _theme,
      a.ArcaneDropdownItem(
        label: 'Themes',
        description: 'Palettes and controls',
        href: '#themes',
        icon: a.ArcaneIcon.palette(),
      ),
    );
    expect(
      tester.getTopLeft(find.text('Palettes and controls')).dx,
      closeTo(tester.getTopLeft(find.text('Themes')).dx, 1),
    );
  });

  testWidgets('plain content answers a pointer with a line', (tester) async {
    await show(
      tester,
      _theme,
      const a.OnGesture.press(action: _noop, child: a.Text('Ada')),
    );
    Iterable<TapLine> lines() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((CustomPaint paint) => paint.painter)
        .whereType<TapLine>();
    final Offset rest = tester.getTopLeft(find.text('Ada'));
    expect(lines(), isEmpty);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Ada')));
    await tester.pumpAndSettle();
    expect(lines().single.width, 3);
    await mouse.down(tester.getCenter(find.text('Ada')));
    await tester.pumpAndSettle();
    expect(lines().single.width, 5);
    expect(tester.getTopLeft(find.text('Ada')), rest);
    await mouse.up();
  });

  testWidgets('an empty table keeps its headings', (tester) async {
    await show(
      tester,
      _theme,
      a.DataTable<int>(
        items: const <int>[],
        selectable: true,
        emptyMessage: 'No scores yet',
        columns: <a.DataColumn<int>>[
          for (final String header in <String>['Name', 'Score'])
            a.DataColumn<int>(
              header: header,
              builder: (int value) => a.Text('$value'),
            ),
        ],
      ),
    );
    expect(find.text('Score'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('No scores yet')).dy,
      greaterThan(tester.getBottomLeft(find.text('Score')).dy),
    );
  });

  testWidgets('a code stays on one line of a phone', (tester) async {
    addTearDown(tester.view.reset);
    for (final (double width, a.OtpInputSize size, double gap)
        in <(double, a.OtpInputSize, double)>[
          (320, a.OtpInputSize.md, 4),
          (375, a.OtpInputSize.md, 10),
          (375, a.OtpInputSize.lg, 10),
          (414, a.OtpInputSize.md, 10),
        ]) {
      tester.view
        ..physicalSize = Size(width, 800)
        ..devicePixelRatio = 1;
      await show(
        tester,
        _theme,
        a.ArcaneOtpInput(
          label: 'Code',
          value: '2718',
          separator: '-',
          size: size,
          onChanged: _noop,
        ),
      );
      final List<Rect> slots = <Rect>[
        for (int i = 0; i < 6; i++)
          tester.getRect(find.byKey(ValueKey<int>(i))),
      ];
      expect(slots.map((Rect slot) => slot.top).toSet(), hasLength(1));
      expect(slots.last.right, lessThanOrEqualTo(width - 16));
      expect(slots[1].left - slots[0].right, closeTo(gap, .7));
      for (final Rect slot in slots) {
        expect(slot.width, greaterThanOrEqualTo(width < 360 ? 41.5 : 44));
      }
    }
  });

  testWidgets('a digit stands in the middle of its slab', (tester) async {
    await show(
      tester,
      _theme,
      a.ArcaneOtpInput(label: 'Code', value: '271', onChanged: _noop),
    );
    for (int i = 0; i < 3; i++) {
      final Finder slot = find.byKey(ValueKey<int>(i));
      final RenderEditable digit = tester
          .state<EditableTextState>(
            find.descendant(of: slot, matching: find.byType(EditableText)),
          )
          .renderEditable;
      final TextBox glyph = digit
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 1),
          )
          .single;
      final double middle = digit
          .localToGlobal(Offset((glyph.left + glyph.right) / 2, 0))
          .dx;
      expect(middle, closeTo(tester.getCenter(slot).dx, .5));
    }
  });

  testWidgets('the slabs over a month share one edge', (tester) async {
    await show(
      tester,
      _theme,
      a.ArcaneCalendar(
        month: DateTime(2026, 4),
        selected: DateTime(2026, 4, 24),
        onSelect: _noop,
      ),
    );
    final Finder slabs = find.byType(SlabFace);
    final Rect back = tester.getRect(slabs.first);
    final Rect today = tester.getRect(
      find.ancestor(of: find.text('Today'), matching: slabs),
    );
    expect(back.left, today.left);
    if (defaultTargetPlatform == TargetPlatform.android) {
      expect(back.size, const Size(44, 44));
      expect(today.height, 44);
    }
  }, variant: _hands);

  testWidgets('days inside a range join into one band', (tester) async {
    await show(
      tester,
      _theme,
      a.ArcaneCalendar(
        month: DateTime(2026, 4),
        mode: a.CalendarMode.range,
        selectedRange: a.DateRange(
          start: DateTime(2026, 4, 14),
          end: DateTime(2026, 4, 17),
        ),
        onRangeSelect: _noop,
      ),
    );
    final Rect first = tester.getRect(find.text('15'));
    final Rect last = tester.getRect(find.text('16'));
    // A strip above the numbers, from the middle of one day to the next.
    final Set<int> band = (await photograph(tester)).colors(
      Rect.fromLTRB(
        first.center.dx,
        first.top - 4,
        last.center.dx,
        first.top - 2,
      ),
    );
    expect(band, hasLength(1));
    expect(band.single, isNot(_theme.colors.roles!.card));
  });

  testWidgets('a note under a picker clears its slab', (tester) async {
    Future<double> gap(Finder below, {int? value, String? error}) async {
      await show(
        tester,
        _theme,
        a.ArcaneCombobox<int>(
          id: 'colors',
          value: value,
          error: error,
          clearable: true,
          options: const <a.ComboboxOption<int>>[
            a.ComboboxOption<int>(value: 1, label: 'Red'),
          ],
          onChanged: (_) {},
        ),
      );
      return tester.getRect(below).top -
          tester.getRect(find.byType(NativePicker)).bottom;
    }

    expect(await gap(find.text('Pick a color'), error: 'Pick a color'), 10);
    expect(await gap(find.byType(LabelWidth), value: 1), 6);
  });

  testWidgets('an avatar keeps the embedded picture it decoded', (
    tester,
  ) async {
    const String pixel =
        'data:image/png;base64,'
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUB'
        'AScY42YAAAAASUVORK5CYII=';
    Future<ImageProvider> picture(String initials) async {
      await show(
        tester,
        _theme,
        a.ArcaneAvatar(imageUrl: pixel, initials: initials),
      );
      final Image image = tester.widget(find.byType(Image));
      return (image.image as ResizeImage).imageProvider;
    }

    final ImageProvider decoded = await picture('AL');
    expect(await picture('AM'), same(decoded));
  });
}
