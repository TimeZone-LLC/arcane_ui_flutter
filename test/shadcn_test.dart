import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart' show FocusRing;
import 'package:arcane_ui_flutter/src/fonts.dart' show LucideMark;
import 'package:arcane_ui_flutter/src/menu.dart' show NativeMenu;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

final Finder _rings = find.byWidgetPredicate(
  (Widget part) => part is CustomPaint && part.foregroundPainter is FocusRing,
);

void _phone(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 700);
  addTearDown(tester.view.reset);
}

Future<TestGesture> _rest(WidgetTester tester, Finder on) async {
  final TestGesture mouse = await tester.createGesture(
    kind: PointerDeviceKind.mouse,
  );
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  await mouse.moveTo(tester.getCenter(on));
  await tester.pumpAndSettle();
  return mouse;
}

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('badges keep their icons at one size', (
    WidgetTester tester,
  ) async {
    for (final a.IconSize size in a.IconSize.values) {
      await show(
        tester,
        a.ArcaneTheme.shadcn,
        a.ArcaneStatusBadge.outline(
          'Draft',
          icon: a.ArcaneIcon.pencil(size: size),
        ),
      );
      final Finder icon = find.text(a.ArcaneIcon.pencil().character);
      expect(tester.widget<Text>(icon).style!.fontSize, 12, reason: size.name);
    }
  });

  testWidgets('a day of the next month stays quiet under the pointer', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.ArcaneCalendar(selected: DateTime(2026, 5, 15), onSelect: (_) {}),
    );
    Color? ink(Finder day) =>
        DefaultTextStyle.of(tester.element(day)).style.color;
    final Finder june = find.text('2').last;
    final Color? quiet = ink(june);
    expect(quiet, isNot(ink(find.text('12'))));
    await _rest(tester, june);
    expect(ink(june), quiet);
  });

  testWidgets('a finger does not push stacked actions apart', (
    WidgetTester tester,
  ) async {
    _phone(tester, 390);
    int pressed = 0;
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.Collection(
        gap: 12,
        children: <a.Widget>[
          const a.Text('Sessions'),
          a.Button.primary(label: 'Add', onPressed: () => pressed++),
          a.Button.outline(label: 'Reset', onPressed: () {}),
          a.Button.outline(label: 'Save', onPressed: () {}),
        ],
      ),
    );
    final double add = tester.getCenter(find.text('Add')).dy;
    final double reset = tester.getCenter(find.text('Reset')).dy;
    final double save = tester.getCenter(find.text('Save')).dy;
    expect(reset - add, 36 + 12);
    expect(save - reset, 36 + 12);
    await tester.tapAt(Offset(195, add - 25));
    expect(pressed, 1, reason: 'the gap above belongs to the button');
  });

  testWidgets('icon buttons share the gaps of their row with a finger', (
    WidgetTester tester,
  ) async {
    _phone(tester, 360);
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <a.Widget>[
          for (int i = 1; i <= 7; i++)
            a.Button.outline(
              size: a.ButtonSize.icon,
              label: '$i',
              onPressed: () {},
            ),
        ],
      ),
    );
    final Offset first = tester.getCenter(find.text('1'));
    expect(first.dx, 16 + 18, reason: 'the first face stays on the edge');
    for (int i = 2; i <= 7; i++) {
      final Offset next = tester.getCenter(find.text('$i'));
      expect(next.dy, first.dy);
      expect(next.dx, first.dx + 44 * (i - 1));
    }
  });

  testWidgets('focus shows a ring for the keyboard and none for a tap', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.Button.outline(label: 'Lend', onPressed: () {}),
    );
    await tester.tap(find.text('Lend'));
    await tester.pumpAndSettle();
    expect(_rings, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final FocusRing ring =
        tester.widget<CustomPaint>(_rings).foregroundPainter! as FocusRing;
    expect(ring.color, Color(a.ArcaneTheme.shadcn.colors.focusRing));
    expect(ring.width, 2);
    expect(ring.inset, -4);
  });

  testWidgets('a crumb under the pointer changes its ink alone', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.ArcaneBreadcrumbs(
        onNavigate: (Uri _) {},
        items: const <a.BreadcrumbItem>[
          a.BreadcrumbItem(label: 'Guide', href: '/guide'),
          a.BreadcrumbItem(label: 'Buttons'),
        ],
      ),
    );
    await _rest(tester, find.text('Guide'));
    expect(find.byType(TextButton), findsOneWidget);
    final Finder outlines = find.descendant(
      of: find.byType(TextButton),
      matching: find.byWidgetPredicate(
        (Widget part) => part is CustomPaint && part.foregroundPainter != null,
      ),
    );
    expect(outlines, findsNothing);
  });

  testWidgets('a held segment is darker than one under the pointer', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.ArcaneToggleGroup(
        items: const <a.ToggleGroupItem>[
          a.ToggleGroupItem(value: 'day', child: a.Text('Day')),
          a.ToggleGroupItem(value: 'week', child: a.Text('Week')),
        ],
        value: 'week',
        onChanged: (String? _) {},
      ),
    );
    final TestGesture mouse = await _rest(tester, find.text('Day'));
    final Offset corner =
        tester.getTopLeft(find.text('Day')) - const Offset(4, 0);
    int fill(Picture page) => page.at(corner.dx.round(), corner.dy.round());
    final int hovered = fill(await photograph(tester));
    await mouse.down(tester.getCenter(find.text('Day')));
    await tester.pumpAndSettle();
    final int held = fill(await photograph(tester));
    await mouse.up();
    expect(
      Color(held).computeLuminance(),
      lessThan(Color(hovered).computeLuminance()),
    );
  });

  testWidgets('the mark ahead of a field has the size of the other marks', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.Collection(
        children: <a.Widget>[
          a.TextInput(label: 'Page', prefix: a.ArcaneIcon.book()),
          a.TextInput(
            label: 'Shelf',
            prefix: a.ArcaneIcon.search(size: a.IconSize.lg),
          ),
        ],
      ),
    );
    double size(a.ArcaneGlyph mark) =>
        tester.widget<Text>(find.text(mark.character)).style!.fontSize!;
    expect(size(a.ArcaneIcon.book()), 16);
    expect(size(a.ArcaneIcon.search()), 24);
  });

  testWidgets('a navigation panel keeps off the side of a phone', (
    WidgetTester tester,
  ) async {
    _phone(tester, 390);
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.Padding(
        padding: const a.EdgeInsets.only(left: 150),
        child: a.ArcaneNavDropdown(
          label: 'Guides',
          width: 280,
          content: const a.SizedBox(width: 280, child: a.Text('Testing')),
        ),
      ),
    );
    await tester.tap(find.text('Guides'));
    await tester.pumpAndSettle();
    final Rect panel = tester.getRect(
      find
          .ancestor(of: find.text('Testing'), matching: find.byType(FocusScope))
          .first,
    );
    expect(panel.right, lessThanOrEqualTo(390 - 12));
  });

  testWidgets('toggles that wrap start on the edge of their column', (
    WidgetTester tester,
  ) async {
    _phone(tester, 320);
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.ArcaneToggleGroup.multiple(
        variant: a.ToggleGroupVariant.outline,
        items: <a.ToggleGroupItem>[
          for (final String name in <String>[
            'Knowledge base',
            'Neubrutalism',
            'Win95',
          ])
            a.ToggleGroupItem.text(name),
        ],
        onMultiChanged: (_) {},
      ),
    );
    expect(
      tester.getTopLeft(find.text('Win95')).dy,
      greaterThan(tester.getTopLeft(find.text('Knowledge base')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Win95')).dx,
      tester.getTopLeft(find.text('Knowledge base')).dx,
    );
  });

  testWidgets('a package name in a table stays on one line', (
    WidgetTester tester,
  ) async {
    _phone(tester, 320);
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      const a.StaticTable(
        headers: <String>['Package', 'Purpose'],
        rows: <List<a.Widget>>[
          <a.Widget>[a.Text.code('arcane_ui'), a.Text('Core')],
          <a.Widget>[a.Text.code('arcane_ui_platform'), a.Text('Services')],
        ],
      ),
    );
    expect(
      tester.getSize(find.text('arcane_ui_platform')).height,
      tester.getSize(find.text('arcane_ui')).height,
    );
  });

  testWidgets('a check follows the chosen option of a field', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.ArcaneSelect.strings(
        label: 'Guide',
        options: const <String>['Themes', 'Core'],
        value: 'Themes',
        onChanged: (_) {},
      ),
    );
    await tester.tap(find.byType(NativeMenu));
    await tester.pumpAndSettle();
    final Finder check = find.byWidgetPredicate(
      (Widget part) =>
          part is LucideMark &&
          part.icon.character == a.ArcaneIcon.check().character,
    );
    expect(check, findsOne);
    expect(
      tester.getCenter(check).dy,
      closeTo(tester.getCenter(find.text('Themes').last).dy, 1),
    );
  });

  testWidgets('the current page casts no shadow through its frame', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.ArcanePagination(
        currentPage: 2,
        totalPages: 3,
        variant: a.PaginationStyle.outline,
        onPageChange: (_) {},
      ),
    );
    final Iterable<BoxDecoration> faces = tester
        .widgetList<DecoratedBox>(
          find.ancestor(
            of: find.text('2'),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((DecoratedBox box) => box.decoration)
        .whereType<BoxDecoration>();
    expect(faces, isNotEmpty);
    for (final BoxDecoration face in faces) {
      expect(face.boxShadow ?? const <BoxShadow>[], isEmpty);
    }
  });
}
