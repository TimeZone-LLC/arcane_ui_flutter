import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/shaped_box.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void _noop([Object? _]) {}

final a.ArcaneTheme _light = presets['Knowledge base light']!;
final a.ArcaneTheme _dark = presets['Knowledge base dark']!;

TextStyle _written(WidgetTester tester, String text) => tester
    .renderObject<RenderParagraph>(
      find
          .descendant(
            of: find.text(text),
            matching: find.byType(RichText),
            matchRoot: true,
          )
          .first,
    )
    .text
    .style!;

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('bar menus open without a skin in high contrast', (tester) async {
    for (final a.ArcaneTheme preset in a.ArcaneTheme.presets) {
      await show(
        tester,
        preset.preferences(highContrast: true),
        const a.Collection(
          children: <a.Widget>[
            a.ArcaneMenubar(
              menus: <a.ArcaneMenubarMenu>[
                a.ArcaneMenubarMenu(
                  label: 'File',
                  items: <a.ArcaneMenuItem>[
                    a.MenuItemAction(label: 'Save', onSelect: _noop),
                  ],
                ),
              ],
            ),
            a.ArcaneNavDropdown(
              label: 'Guides',
              width: 200,
              content: a.Text('Themes'),
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull, reason: preset.name);
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsOneWidget, reason: preset.name);
    }
  });

  testWidgets('bare text in a button takes the type of the button', (
    tester,
  ) async {
    for (final MapEntry<String, a.ArcaneTheme>(key: name, value: theme)
        in presets.entries) {
      await show(
        tester,
        theme,
        const a.Collection(
          children: <a.Widget>[
            a.Button.primary(onPressed: _noop, child: a.Text('Shelf')),
            a.Button.primary(label: 'Label', onPressed: _noop),
          ],
        ),
      );
      final TextStyle bare = _written(tester, 'Shelf');
      final TextStyle label = _written(tester, 'Label');
      expect(bare.fontSize, label.fontSize, reason: name);
      expect(bare.fontFamily, label.fontFamily, reason: name);
      expect(bare.fontWeight, label.fontWeight, reason: name);
      expect(bare.color, label.color, reason: name);
    }
  });

  testWidgets('the open index tab rises from the row with a ribbon on it', (
    tester,
  ) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[_light, _dark]) {
      await show(
        tester,
        theme,
        const a.ArcaneTabBar(
          selectedIndex: 0,
          tabs: <a.ArcaneTabItem>[
            a.ArcaneTabItem(label: 'Chapters', content: a.Text('Economy')),
            a.ArcaneTabItem(label: 'Notes', content: a.Text('None')),
            a.ArcaneTabItem(
              label: 'Reviews',
              content: a.Text('None'),
              disabled: true,
            ),
          ],
          onChanged: _noop,
        ),
      );
      final Rect open = tester.getRect(
        find.widgetWithText(OutlinedButton, 'Chapters'),
      );
      final Rect behind = tester.getRect(
        find.widgetWithText(OutlinedButton, 'Notes'),
      );
      expect(open.height, 41);
      expect(behind.height, 36);
      expect(open.bottom, behind.bottom);
      final Picture picture = await photograph(tester);
      final int ribbon = theme.colors.roles!.primary;
      // The ribbon starts above its tab.
      expect(
        picture.colors(
          Rect.fromLTRB(open.right - 14, open.top - 2, open.right, open.top),
        ),
        contains(ribbon),
      );
      expect(
        picture.colors(
          Rect.fromLTRB(
            behind.right - 14,
            open.top,
            behind.right,
            open.top + 9,
          ),
        ),
        isNot(contains(ribbon)),
      );
      expect(
        _written(tester, 'Reviews').color!.a,
        lessThan(_written(tester, 'Notes').color!.a),
      );
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('joined toggles share a seam and keep both ends', (tester) async {
    await show(
      tester,
      _light,
      a.ArcaneToggleGroup(
        joined: true,
        value: 'left',
        items: const <a.ToggleGroupItem>[
          a.ToggleGroupItem(value: 'left', child: a.Text('Left')),
          a.ToggleGroupItem(value: 'center', child: a.Text('Center')),
          a.ToggleGroupItem(value: 'right', child: a.Text('Right')),
        ],
        onChanged: _noop,
      ),
    );
    final Iterable<PaperSlip> slips = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .expand(
          (paint) => <CustomPainter?>[paint.painter, paint.foregroundPainter],
        )
        .whereType<PaperSlip>();
    expect(slips, hasLength(3));
    expect(slips.map((slip) => slip.joined), everyElement(isTrue));
  });

  testWidgets('a day that cannot be chosen is struck through', (tester) async {
    await show(
      tester,
      _light,
      a.ArcaneCalendar.controlled(
        month: DateTime(2026, 4),
        disabledDates: (day) => day.day == 9,
        onSelectDate: _noop,
      ),
    );
    expect(_written(tester, '9').decoration, TextDecoration.lineThrough);
    expect(
      _written(tester, '10').decoration ?? TextDecoration.none,
      TextDecoration.none,
    );
  });

  testWidgets('nested pages are indented from the reading edge', (
    tester,
  ) async {
    for (final a.ArcaneDirectionValue direction
        in a.ArcaneDirectionValue.values) {
      await show(
        tester,
        _light,
        a.ArcaneDirection(
          key: a.ValueKey<String>(direction.name),
          value: direction,
          children: const <a.Widget>[
            a.ArcaneSidebar(
              children: <a.Widget>[
                a.ArcaneSidebarItem(label: 'Overview'),
                a.ArcaneSidebarSubMenu(
                  label: 'Parts',
                  defaultOpen: true,
                  children: <a.Widget>[a.ArcaneSidebarItem(label: 'Actions')],
                ),
              ],
            ),
          ],
        ),
      );
      final Rect outer = tester.getRect(
        find.widgetWithText(TextButton, 'Overview'),
      );
      final Rect inner = tester.getRect(
        find.widgetWithText(TextButton, 'Actions'),
      );
      final bool rtl = direction == a.ArcaneDirectionValue.rtl;
      expect(rtl ? outer.right - inner.right : inner.left - outer.left, 24);
      expect(rtl ? inner.left : inner.right, rtl ? outer.left : outer.right);
    }
  });

  testWidgets('a card lies on the edge of a second card', (tester) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[_light, _dark]) {
      await show(
        tester,
        theme,
        const a.Padding(
          padding: a.EdgeInsets.all(20),
          child: a.Card.elevated(child: a.Text('Walden')),
        ),
      );
      final Rect card = tester.getRect(
        find
            .ancestor(of: find.text('Walden'), matching: find.byType(ShapedBox))
            .first,
      );
      final Picture picture = await photograph(tester);
      final int y = card.center.dy.round();
      final int right = card.right.round();
      expect(picture.at(right + 1, y), theme.colors.roles!.muted);
      expect(
        picture.at(right + 3, y),
        isNot(anyOf(theme.colors.roles!.muted, theme.colors.background)),
      );
      expect(picture.at(right + 5, y), theme.colors.background);
    }
  });

  testWidgets('writing lines follow the text of a text area', (tester) async {
    await show(
      tester,
      _light,
      const a.TextArea(label: 'Notes', value: 'Economy', onChanged: _noop),
    );
    final Rect area = tester.getRect(find.byType(EditableText));
    final Picture picture = await photograph(tester);
    final int x = area.right.round() - 8;
    final int paper = _light.colors.roles!.popover;
    final List<int> lines = <int>[
      for (int y = area.top.round(); y < area.bottom.round(); y++)
        if (picture.at(x, y) != paper) y,
    ];
    expect(lines.length, greaterThanOrEqualTo(2));
    final Set<int> steps = <int>{
      for (int i = 1; i < lines.length; i++) lines[i] - lines[i - 1],
    };
    expect(steps.where((step) => step > 1), isNotEmpty);
  });

  testWidgets('a pressed button sinks by one pixel', (tester) async {
    await show(
      tester,
      _light,
      const a.Button.primary(label: 'Save', onPressed: _noop),
    );
    final Rect rest = tester.getRect(find.text('Save'));
    final TestGesture hold = await tester.startGesture(
      rest.center,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Save')), rest.translate(0, 1));
    await hold.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Save')), rest);
  });

  testWidgets('the focus ring stands outside the button', (tester) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[_light, _dark]) {
      await show(
        tester,
        theme,
        const a.Padding(
          padding: a.EdgeInsets.all(20),
          child: a.Button.primary(label: 'Save', onPressed: _noop),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final Rect button = tester.getRect(find.byType(FilledButton));
      final Picture picture = await photograph(tester);
      final int x = button.center.dx.round();
      final List<int> column = <int>[
        for (int y = button.top.round() - 1; y < button.top + 6; y++)
          picture.at(x, y),
      ];
      final int page = theme.colors.background, ring = theme.colors.focusRing;
      expect(column, <int>[
        ring,
        ring,
        ring,
        page,
        page,
        page,
        theme.colors.roles!.primary,
      ]);
    }
  });

  testWidgets('the pointer changes the box of a choice, not its words', (
    tester,
  ) async {
    await show(
      tester,
      _light,
      const a.Padding(
        padding: a.EdgeInsets.all(20),
        child: a.ArcaneCheckbox(
          checked: false,
          label: 'Read',
          onChanged: _noop,
        ),
      ),
    );
    final Picture rest = await photograph(tester);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: tester.getCenter(find.text('Read')));
    await tester.pumpAndSettle();
    final Picture hover = await photograph(tester);
    final Rect words = tester.getRect(find.text('Read'));
    final Rect box = Rect.fromLTRB(0, words.top, words.left - 1, words.bottom);
    expect(hover.colors(words.inflate(4)), rest.colors(words.inflate(4)));
    expect(hover.colors(box), isNot(rest.colors(box)));
  });

  testWidgets('labels of a menu line up past its marks', (tester) async {
    await show(
      tester,
      _light,
      a.ArcaneDropdownMenu(
        trigger: const a.Text('Shelf'),
        items: <a.ArcaneMenuItem>[
          a.MenuItemAction(
            label: 'New shelf',
            icon: a.ArcaneIcon.plus(),
            onSelect: _noop,
          ),
          const a.MenuItemAction(label: 'Rename', onSelect: _noop),
          const a.MenuItemCheckbox(
            label: 'Covers',
            checked: true,
            onChanged: _noop,
          ),
        ],
      ),
    );
    await tester.tap(find.text('Shelf'));
    await tester.pumpAndSettle();
    final double edge = tester.getTopLeft(find.text('New shelf')).dx;
    expect(tester.getTopLeft(find.text('Rename')).dx, edge);
    expect(tester.getTopLeft(find.text('Covers')).dx, edge);
  });

  testWidgets('a narrow table keeps its words whole', (tester) async {
    tester.view
      ..physicalSize = const Size(252, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(
      tester,
      _light,
      const a.StaticTable(
        headers: <String>['Package', 'Purpose'],
        rows: <List<a.Widget>>[
          <a.Widget>[
            a.Text('arcane_ui_platform', role: a.TextRole.code),
            a.Text('Core framework'),
          ],
        ],
      ),
    );
    for (final String words in <String>[
      'arcane_ui_platform',
      'Core framework',
    ]) {
      final RenderParagraph cell = tester.renderObject<RenderParagraph>(
        find
            .descendant(
              of: find.text(words),
              matching: find.byType(RichText),
              matchRoot: true,
            )
            .first,
      );
      expect(
        cell.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(cell.size.width),
        reason: words,
      );
    }
  });

  testWidgets('a picker tells a prompt from a value and shows an error', (
    tester,
  ) async {
    await show(
      tester,
      _light,
      a.Collection(
        children: <a.Widget>[
          a.ArcaneDatePicker(
            value: DateTime(2026, 4, 24),
            onChanged: (DateTime? _) {},
          ),
          a.ArcaneDatePicker(
            placeholder: 'Any day',
            error: 'Choose a day',
            onChanged: (DateTime? _) {},
          ),
        ],
      ),
    );
    final a.ThemePalette colors = _light.colors.roles!;
    expect(_written(tester, 'Any day').color, Color(colors.mutedForeground));
    expect(
      _written(tester, 'Apr 24, 2026').color,
      isNot(Color(colors.mutedForeground)),
    );
    final Finder prompt = find.text('Any day');
    final Rect field = tester.getRect(
      find.ancestor(of: prompt, matching: find.byType(InkWell)).first,
    );
    final Picture picture = await photograph(tester);
    expect(
      picture.colors(field.topLeft & Size(field.width, 2)),
      contains(colors.destructive),
    );
  });

  testWidgets('a value that cannot be edited lies on a tinted leaf', (
    tester,
  ) async {
    await show(
      tester,
      _light,
      const a.Collection(
        children: <a.Widget>[
          a.TextInput(label: 'Owner', value: 'Ada'),
          a.TextInput(label: 'Package', value: 'Core', readOnly: true),
        ],
      ),
    );
    final Picture picture = await photograph(tester);
    Color leaf(int index) {
      final Rect field = tester.getRect(find.byType(EditableText).at(index));
      return Color(picture.colors(field.topLeft & const Size(1, 1)).single);
    }

    final a.ThemePalette colors = _light.colors.roles!;
    expect(leaf(1), Color(colors.muted));
    expect(leaf(0), isNot(leaf(1)));
  });

  testWidgets('the trigger of a popover is as wide as its label', (
    tester,
  ) async {
    await show(
      tester,
      _light,
      const a.Column(
        crossAxisAlignment: a.CrossAxisAlignment.stretch,
        children: <a.Widget>[
          a.ArcanePopover(
            trigger: a.Button.outline(label: 'Width', onPressed: _noop),
            content: a.Text('Narrow'),
          ),
        ],
      ),
    );
    expect(tester.getSize(find.byType(FilledButton)).width, lessThan(200));
  });

  test('an outline around square corners stays square', () {
    final RRect square = RRect.fromLTRBR(0, 0, 10, 10, Radius.zero);
    expect(growShape(square, 3).tlRadius, Radius.zero);
    expect(growShape(square, 3).outerRect, const Rect.fromLTRB(-3, -3, 13, 13));
    final RRect round = RRect.fromLTRBR(0, 0, 10, 10, const Radius.circular(4));
    expect(growShape(round, 3).tlRadius, const Radius.circular(7));
  });

  testWidgets('a star tells its value without a ground', (tester) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[_light, _dark]) {
      await show(
        tester,
        theme,
        const a.RatingStars(
          rating: 2,
          interactive: true,
          onRatingChanged: _noop,
        ),
      );
      final Picture picture = await photograph(tester);
      final Rect star = tester.getRect(find.text('★').last);
      expect(
        picture.at(star.left.round() - 6, star.center.dy.round()),
        theme.colors.background,
      );
    }
  });
}
