import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart' show FocusRing;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/plain.dart';
import 'package:arcane_ui_flutter/src/looks/studio.dart';
import 'package:arcane_ui_flutter/src/looks/studio_art.dart';
import 'package:arcane_ui_flutter/src/otp.dart' show SlotRuler;
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

final a.ArcaneTheme _light = a.ArcaneTheme.studio;
final a.ArcaneTheme _dark = a.ArcaneTheme.studio.preferences(dark: true);

a.ThemePalette _roles(a.ArcaneTheme theme) => theme.colors.roles!;

final Finder _rings = find.byWidgetPredicate(
  (Widget part) => part is CustomPaint && part.foregroundPainter is FocusRing,
);

/// A pointer that is as fine as that of a mouse.
const TargetPlatformVariant _desktop = TargetPlatformVariant(<TargetPlatform>{
  TargetPlatform.macOS,
});

Finder _button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((Widget part) => part is ButtonStyleButton),
);

void _window(
  WidgetTester tester, {
  Size size = const Size(1000, 700),
  double ratio = 1,
}) {
  tester.view.devicePixelRatio = ratio;
  tester.view.physicalSize = size * ratio;
  addTearDown(tester.view.reset);
}

Future<TestGesture> _rest(WidgetTester tester, Finder on) async {
  final TestGesture mouse = await tester.createGesture(
    kind: PointerDeviceKind.mouse,
  );
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  await mouse.moveTo(tester.getCenter(on));
  await tester.pump();
  return mouse;
}

/// Colors from the top of the page to its foot, each named once per run.
List<int> _down(Picture picture, int x, int top, int bottom) {
  final List<int> run = <int>[];
  for (int y = top; y < bottom; y++) {
    final int color = picture.at(x, y);
    if (run.isEmpty || run.last != color) run.add(color);
  }
  return run;
}

void main() {
  setUpAll(loadThemeFonts);

  test('the look belongs to the family and gives way to high contrast', () {
    expect(isStudio(_light), isTrue);
    expect(NativeLook.of(_light), isA<StudioLook>());
    final a.ArcaneTheme strong = _light.preferences(highContrast: true);
    expect(isStudio(strong), isFalse);
    expect(NativeLook.of(strong), isA<PlainLook>());
  });

  test('a floating surface is a flat panel in the edge of a field', () {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[_light, _dark]) {
      final NativeLook look = NativeLook.of(theme);
      for (final PaperKind kind in PaperKind.values) {
        final Paper paper = look.paper(kind);
        expect(paper.shape.shadows, isEmpty, reason: kind.name);
        final FineFrame frame = paper.shape.art! as FineFrame;
        expect(frame.side.color, Color(_roles(theme).input));
        expect(frame.side.width, 1);
      }
      expect(
        a.contrastRatio(_roles(theme).input, _roles(theme).background),
        greaterThanOrEqualTo(3),
      );
    }
  });

  test('a docked panel is round where it meets the page', () {
    final NativeLook look = NativeLook.of(_light);
    PaperShape shape(a.PanelPlacement placement, TextDirection direction) =>
        look.panelPaper(placement, direction).shape;
    const BorderRadius right = BorderRadius.horizontal(
      right: Radius.circular(4),
    );
    final PaperShape drawer = shape(a.PanelPlacement.left, TextDirection.ltr);
    expect(drawer.corners, right);
    expect((drawer.art! as FineFrame).corners, right);
    expect(
      shape(a.PanelPlacement.end, TextDirection.rtl).corners,
      right,
      reason: 'the end of the window is its left side',
    );
    expect(
      shape(a.PanelPlacement.bottom, TextDirection.ltr).corners,
      const BorderRadius.vertical(top: Radius.circular(4)),
    );
  });

  testWidgets('a button takes the fill of the pointer at once', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      _light,
      a.Button.secondary(label: 'Lend', onPressed: () {}),
    );
    Future<int> fill() async => (await photograph(tester)).at(
      tester.getRect(_button('Lend')).left.round() + 4,
      tester.getCenter(find.text('Lend')).dy.round(),
    );
    final a.ButtonFace face = _light.buttonFace(
      a.ButtonVariant.secondary,
      a.ButtonSize.medium,
    )!;
    expect(await fill(), face.fill);
    final TestGesture mouse = await _rest(tester, find.text('Lend'));
    await tester.pump(const Duration(milliseconds: 1));
    expect(await fill(), face.hoverFill);
    await mouse.down(tester.getCenter(find.text('Lend')));
    await tester.pump(const Duration(milliseconds: 1));
    expect(await fill(), face.heldFill);
    await mouse.up();
  }, variant: _desktop);

  testWidgets('a finger gets the whole button', (WidgetTester tester) async {
    _window(tester, size: const Size(390, 700));
    await show(
      tester,
      _light,
      a.Button.outline(label: 'Lend', onPressed: () {}),
    );
    expect(tester.getSize(_button('Lend')).height, 44);
  });

  group('the switch', () {
    Future<List<bool>> mount(
      WidgetTester tester, {
      bool value = false,
      bool disabled = false,
    }) async {
      final List<bool> asked = <bool>[];
      await show(
        tester,
        _light,
        a.ToggleSwitch(
          value: value,
          label: 'Remind me',
          onChanged: disabled ? null : asked.add,
        ),
      );
      return asked;
    }

    testWidgets('names both of its states', (WidgetTester tester) async {
      await mount(tester, value: true);
      expect(find.byType(StudioSwitch), findsOneWidget);
      expect(
        tester.getCenter(find.text('On')).dx,
        lessThan(tester.getCenter(find.text('Off')).dx),
      );
      Color ink(String half) =>
          tester.widget<Text>(find.text(half)).style!.color!;
      expect(ink('On'), Color(_roles(_light).primaryForeground));
      expect(ink('Off'), Color(_roles(_light).foreground));
    });

    testWidgets('a tap on a half asks for that state', (
      WidgetTester tester,
    ) async {
      final List<bool> asked = await mount(tester);
      await tester.tap(find.text('Off'));
      expect(asked, isEmpty, reason: 'it is off already');
      await tester.tap(find.text('On'));
      expect(asked, <bool>[true]);
    });

    testWidgets('the label and the keyboard turn it over', (
      WidgetTester tester,
    ) async {
      final List<bool> asked = await mount(tester, value: true);
      await tester.tap(find.text('Remind me'));
      expect(asked, <bool>[false]);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_rings, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(asked, <bool>[false, false]);
    });

    testWidgets('is one switch to a screen reader', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await mount(tester, value: true);
      expect(
        tester.getSemantics(find.byType(StudioSwitch)),
        matchesSemantics(
          label: 'Remind me',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('stays as it is while disabled', (WidgetTester tester) async {
      final List<bool> asked = await mount(tester, disabled: true);
      await tester.tap(find.text('On'), warnIfMissed: false);
      expect(asked, isEmpty);
    });

    testWidgets('an error does not move it', (WidgetTester tester) async {
      Future<Size> size({required bool invalid}) async {
        await show(
          tester,
          _light,
          a.ToggleSwitch(
            value: true,
            label: 'Remind me',
            invalid: invalid,
            onChanged: (_) {},
          ),
        );
        return tester.getSize(find.byType(StudioSwitch));
      }

      final Size calm = await size(invalid: false);
      expect(await size(invalid: true), calm);
      expect(
        find.byWidgetPredicate(
          (Widget part) => part is CustomPaint && part.painter is FocusRing,
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('the line of the tabs runs on past the last one', (
    WidgetTester tester,
  ) async {
    _window(tester);
    await show(
      tester,
      _light,
      const a.ArcaneTabs(
        tabs: <a.ArcaneTabItem>[
          a.ArcaneTabItem(label: 'Open', content: a.Text('One')),
          a.ArcaneTabItem(label: 'Finished', content: a.Text('Two')),
        ],
      ),
    );
    final Picture picture = await photograph(tester);
    final a.ThemePalette p = _roles(_light);
    final Rect open = tester.getRect(find.byType(OutlinedButton).first);
    final int foot = open.bottom.round() - 1;
    expect(picture.at(open.center.dx.round(), foot), p.ring);
    expect(picture.at(open.center.dx.round(), foot - 1), p.ring);
    expect(picture.at(open.center.dx.round(), foot - 2), p.background);
    final Rect last = tester.getRect(find.byType(OutlinedButton).last);
    expect(picture.at(last.right.round() + 200, foot), p.border);
    expect(picture.at(last.right.round() + 200, foot - 1), p.card);
  });

  testWidgets('tables part their rows by stripes of 28 pixels', (
    WidgetTester tester,
  ) async {
    _window(tester);
    await show(
      tester,
      _light,
      const a.StaticTable(
        headers: <String>['Title', 'Author'],
        rows: <List<a.Widget>>[
          <a.Widget>[a.Text('Walden'), a.Text('Thoreau')],
          <a.Widget>[a.Text('Emma'), a.Text('Austen')],
          <a.Widget>[a.Text('Dracula'), a.Text('Stoker')],
        ],
      ),
    );
    final double walden = tester.getCenter(find.text('Walden')).dy;
    final double emma = tester.getCenter(find.text('Emma')).dy;
    final double dracula = tester.getCenter(find.text('Dracula')).dy;
    expect(dracula - emma, 28);
    final Picture picture = await photograph(tester);
    final a.ThemePalette p = _roles(_light);
    expect(
      _down(
        picture,
        tester.getRect(find.text('Thoreau')).right.round() + 4,
        walden.round(),
        dracula.round(),
      ),
      <int>[p.background, p.backgroundTertiary, p.background],
    );
  });

  testWidgets('a value stands beside its key, or under it on a phone', (
    WidgetTester tester,
  ) async {
    _window(tester);
    const a.KeyValueTable table = a.KeyValueTable(
      rows: <a.KeyValueRow>[
        a.KeyValueRow(key: 'Title', value: a.Text('Walden')),
        a.KeyValueRow(key: 'Published', value: a.Text('1854')),
      ],
    );
    await show(tester, _light, table);
    final Text value = tester.widget<Text>(find.text('Walden'));
    expect(value.style!.fontFamily, contains(_light.typefaces.mono));
    expect(value.style!.fontSize, 12);
    Offset at(String words) => tester.getTopLeft(find.text(words));
    expect(at('Walden').dy, at('Title').dy);
    expect(at('Published').dy - at('Title').dy, 28);
    _window(tester, size: const Size(390, 700));
    await tester.pumpAndSettle();
    expect(at('Walden').dx, at('Title').dx);
    expect(at('Walden').dy - at('Title').dy, 28);
  });

  testWidgets('a code is ruled into a slot for each digit', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      _light,
      const a.ArcaneOtpInput(label: 'Code', value: '27'),
    );
    final SlotRuler ruler = tester.widget<SlotRuler>(find.byType(SlotRuler));
    expect(ruler.length, 6);
    expect(tester.getSize(find.byType(SlotRuler)).width, 6 * 28);
  }, variant: _desktop);

  testWidgets('work of unknown length does not move', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      _light,
      const a.ArcaneProgressBar(value: 0, label: 'Import', indeterminate: true),
      still: false,
    );
    expect(tester.hasRunningAnimations, isFalse);
  });

  group('a menu', () {
    Future<void> mount(WidgetTester tester, {double top = 0}) => show(
      tester,
      _light,
      a.Collection(
        children: <a.Widget>[
          a.SizedBox(height: top),
          a.ArcaneDropdownMenu(
            trigger: a.Button.outline(label: 'Shelf', onPressed: () {}),
            items: <a.ArcaneMenuItem>[
              a.MenuItemAction(label: 'New shelf', onSelect: () {}),
              a.MenuItemAction(label: 'Merge', onSelect: () {}),
            ],
          ),
        ],
      ),
    );

    testWidgets('opens on whole pixels under a trigger that is not', (
      WidgetTester tester,
    ) async {
      _window(tester);
      await mount(tester, top: 20.4);
      await tester.tap(find.text('Shelf'));
      await tester.pumpAndSettle();
      final Rect row = tester.getRect(find.byType(MenuItemButton).first);
      final Picture picture = await photograph(tester);
      final a.ThemePalette p = _roles(_light);
      final int x = row.right.round() - 12;
      expect(_down(picture, x, row.top.round() - 8, row.top.round() + 2), <int>[
        p.background,
        p.input,
        p.popover,
      ]);
    });

    testWidgets('tells the row of the keyboard from that of the pointer', (
      WidgetTester tester,
    ) async {
      _window(tester);
      await mount(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      final a.ThemePalette p = _roles(_light);
      int ground(Picture picture, String label) {
        final Rect row = tester.getRect(
          find.widgetWithText(MenuItemButton, label),
        );
        return picture.at(row.right.round() - 6, row.center.dy.round());
      }

      Picture picture = await photograph(tester);
      expect(ground(picture, 'New shelf'), p.primary);
      expect(ground(picture, 'Merge'), p.popover);
      await _rest(tester, find.text('Merge'));
      await tester.pumpAndSettle();
      picture = await photograph(tester);
      expect(ground(picture, 'Merge'), p.accent);
    });

    testWidgets('that a mouse opened waits for a key to light a row', (
      WidgetTester tester,
    ) async {
      _window(tester);
      await mount(tester);
      final TestGesture mouse = await _rest(tester, find.text('Shelf'));
      await mouse.down(tester.getCenter(find.text('Shelf')));
      await mouse.up();
      await tester.pumpAndSettle();
      final a.ThemePalette p = _roles(_light);
      Future<List<int>> grounds() async {
        final Picture picture = await photograph(tester);
        return <int>[
          for (final Element row in find.byType(MenuItemButton).evaluate())
            picture.at(
              tester.getRect(find.byWidget(row.widget)).right.round() - 6,
              tester.getRect(find.byWidget(row.widget)).center.dy.round(),
            ),
        ];
      }

      expect(await grounds(), <int>[p.popover, p.popover]);
      expect(_rings, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(await grounds(), <int>[p.primary, p.popover]);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(MenuItemButton), findsNothing);
    }, variant: _desktop);

    testWidgets('opens a branch clear of its own edge', (
      WidgetTester tester,
    ) async {
      _window(tester);
      for (final bool mirrored in <bool>[false, true]) {
        await show(
          tester,
          _light,
          a.ArcaneDirection(
            value: mirrored
                ? a.ArcaneDirectionValue.rtl
                : a.ArcaneDirectionValue.ltr,
            children: <a.Widget>[
              a.ArcaneDropdownMenu(
                key: a.ValueKey<bool>(mirrored),
                trigger: a.Button.outline(label: 'Shelf', onPressed: () {}),
                items: <a.ArcaneMenuItem>[
                  a.MenuItemSubmenu(
                    label: 'Export',
                    children: <a.ArcaneMenuItem>[
                      a.MenuItemAction(label: 'CSV', onSelect: () {}),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
        await tester.tap(find.text('Shelf'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Export'));
        await tester.pumpAndSettle();
        final Rect parent = tester.getRect(find.byType(SubmenuButton));
        final Rect row = tester.getRect(
          find.widgetWithText(MenuItemButton, 'CSV'),
        );
        final double inset = StudioLook(_light)
            .paper(PaperKind.menu)
            .insets
            .left;
        expect(
          mirrored ? parent.left - row.right : row.left - parent.right,
          moreOrLessEquals(2 * inset + 4, epsilon: 1),
        );
        expect(row.width, 180 - 2 * inset);
      }
    });

    testWidgets('keeps the row lit whose own menu is open', (
      WidgetTester tester,
    ) async {
      _window(tester);
      await show(
        tester,
        _light,
        a.ArcaneDropdownMenu(
          trigger: a.Button.outline(label: 'Shelf', onPressed: () {}),
          items: <a.ArcaneMenuItem>[
            a.MenuItemSubmenu(
              label: 'Export',
              children: <a.ArcaneMenuItem>[
                a.MenuItemAction(label: 'Plain text', onSelect: () {}),
                a.MenuItemAction(label: 'Markdown', onSelect: () {}),
              ],
            ),
          ],
        ),
      );
      final TestGesture mouse = await _rest(tester, find.text('Shelf'));
      await mouse.down(tester.getCenter(find.text('Shelf')));
      await mouse.up();
      await tester.pumpAndSettle();
      for (final String label in <String>['Export', 'Markdown']) {
        await mouse.moveTo(tester.getCenter(find.text(label)));
        await tester.pumpAndSettle();
      }
      final Picture picture = await photograph(tester);
      for (final String label in <String>['Export', 'Markdown']) {
        final Offset word = tester.getRect(find.text(label)).topLeft;
        expect(
          picture.at(word.dx.round() - 3, word.dy.round() + 9),
          _roles(_light).accent,
          reason: label,
        );
      }
    });

    testWidgets('keeps one edge for labels beside icons and marks', (
      WidgetTester tester,
    ) async {
      Future<List<double>> edges(List<a.ArcaneMenuItem> items) async {
        await show(
          tester,
          _light,
          a.ArcaneDropdownMenu(
            key: a.ValueKey<int>(items.length),
            trigger: a.Button.outline(label: 'Shelf', onPressed: () {}),
            items: items,
          ),
        );
        await tester.tap(find.text('Shelf'));
        await tester.pumpAndSettle();
        final double start = tester
            .getRect(find.byType(MenuItemButton).first)
            .left;
        return <double>[
          for (final a.ArcaneMenuItem item in items)
            tester.getRect(find.text(item.label)).left - start,
        ];
      }

      final a.MenuItemAction merge = a.MenuItemAction(
        label: 'Merge',
        onSelect: () {},
      );
      expect(await edges(<a.ArcaneMenuItem>[merge]), <double>[7]);
      expect(
        await edges(<a.ArcaneMenuItem>[
          a.MenuItemAction(
            label: 'New shelf',
            icon: a.ArcaneIcon.plus(),
            onSelect: () {},
          ),
          merge,
          a.MenuItemRadio(
            label: 'Cozy',
            group: 'rows',
            value: 'cozy',
            selected: true,
            onChanged: (_) {},
          ),
        ]),
        everyElement(30),
      );
    });
  });

  testWidgets('the last star of a rating keeps the ground of the others', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      _light,
      a.RatingStars(
        rating: 3,
        size: 20,
        interactive: true,
        onRatingChanged: (_) {},
      ),
    );
    final List<FineBox> faces = <FineBox>[
      for (final AnimatedContainer face in tester.widgetList<AnimatedContainer>(
        find.byType(AnimatedContainer),
      ))
        face.decoration! as FineBox,
    ];
    expect(faces, hasLength(5));
    expect(faces.toSet(), hasLength(1));
    expect(tester.getSize(find.byType(AnimatedContainer).first).height, 28);
  }, variant: _desktop);

  testWidgets('a pane is moved by a line that turns blue for the keyboard', (
    WidgetTester tester,
  ) async {
    _window(tester);
    await show(
      tester,
      _light,
      const a.SizedBox(
        height: 200,
        child: a.ArcaneResizable(
          panels: <a.ResizablePanelData>[
            a.ResizablePanelData(label: 'Notes', child: a.Text('Notes')),
            a.ResizablePanelData(label: 'Reader', child: a.Text('Reader')),
          ],
        ),
      ),
    );
    final a.ThemePalette p = _roles(_light);
    Picture picture = await photograph(tester);
    final int y = tester.getTopLeft(find.text('Notes')).dy.round() + 60;
    List<int> across() => <int>[
      for (int x = 100; x < 900; x++)
        if (picture.at(x, y) != p.background) picture.at(x, y),
    ];
    expect(across(), <int>[p.border]);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    picture = await photograph(tester);
    expect(across(), <int>[p.ring, p.ring, p.ring]);
  });

  testWidgets('a dialog rules off its title and its buttons', (
    WidgetTester tester,
  ) async {
    _window(tester);
    await show(
      tester,
      _light,
      a.ArcaneDialog(
        title: 'Edit book',
        isOpen: true,
        onClose: () {},
        actions: <a.Widget>[a.Button.primary(label: 'Save', onPressed: () {})],
        child: const a.Text('Walden'),
      ),
    );
    final Rect panel = tester.getRect(find.byType(PaperSurface));
    final Picture picture = await photograph(tester);
    final a.ThemePalette p = _roles(_light);
    final int x = panel.left.round() + 4;
    expect(
      _down(picture, x, panel.top.round() + 2, panel.bottom.round() - 2),
      <int>[p.popover, p.border, p.popover, p.border, p.popover],
    );
  });
}
