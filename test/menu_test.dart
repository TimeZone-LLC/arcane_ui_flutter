import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart' as f;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

void main() {
  testWidgets('the open list of a select is as wide as its field', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await tester.pumpWidget(const f.SizedBox());
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.SizedBox(
                width: 640,
                child: a.ArcaneSelect.strings(
                  label: 'Color',
                  options: const <String>['Sky', 'Fog'],
                  value: 'Sky',
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sky'));
      await tester.pumpAndSettle();
      final double row = tester
          .getSize(
            find.ancestor(
              of: find.text('Fog'),
              matching: find.byType(f.MenuItemButton),
            ),
          )
          .width;
      expect(row, inInclusiveRange(600, 640), reason: theme.name);
    }
  });

  testWidgets('custom control metrics carry through the dropdown rows', (
    tester,
  ) async {
    const theme = a.ArcaneTheme(
      'Editor',
      columns: a.ArcaneTheme.grid,
      controls: a.ControlConfig(heightSm: 28, fontSize: 13),
      targetSize: 28,
      colors: a.Palette(
        0xff1b1c1f,
        0xff27292b,
        0xffdfe1e5,
        0xffb0b6c0,
        0xff3164c6,
        0xffffffff,
      ),
    );
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: a.Center(
            child: a.ArcaneDropdownMenu(
              trigger: const a.Text('Editors'),
              triggerLabel: 'Editors',
              menuLabel: 'Tab options',
              items: [
                a.MenuItemAction(label: 'Close tab', onSelect: () {}),
                a.MenuItemAction(label: 'Close others', onSelect: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final row = find.byType(f.MenuItemButton).first;
    final style = tester.widget<f.MenuItemButton>(row).style!;
    const focus = {f.WidgetState.focused};
    expect(tester.getSize(row).height, 28);
    expect(style.textStyle!.resolve(focus)!.fontSize, 13);
    expect(style.backgroundColor!.resolve(focus), f.Color(theme.colors.accent));
    expect(
      style.foregroundColor!.resolve(focus),
      f.Color(theme.colors.onAccent),
    );
  });

  testWidgets('a separator crosses the menu of every theme', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await tester.pumpWidget(const f.SizedBox.shrink());
      await show(
        tester,
        theme,
        a.ArcaneDropdownMenu(
          trigger: const a.Text('Shelf'),
          triggerLabel: 'Shelf',
          items: <a.ArcaneMenuItem>[
            a.MenuItemAction(label: 'New shelf', onSelect: () {}),
            const a.MenuItemSeparator(),
            a.MenuItemAction(label: 'Rename', onSelect: () {}),
          ],
        ),
      );
      await tester.tap(find.text('Shelf'));
      await tester.pumpAndSettle();
      Rect row(String label) => tester.getRect(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(f.MenuItemButton),
        ),
      );
      final Rect above = row('New shelf');
      // One pixel more on both sides, since some rules fill their gap.
      final Picture gap = (await photograph(tester)).crop(
        Rect.fromLTRB(
          above.left,
          above.bottom - 1,
          above.right,
          row('Rename').top + 1,
        ),
      );
      final List<int> inked = <int>[
        for (int x = 0; x < gap.width; x++)
          if (<int>{for (int y = 0; y < gap.height; y++) gap.at(x, y)}.length >
              1)
            x,
      ];
      expect(inked, isNotEmpty, reason: theme.name);
      expect(
        inked.last - inked.first,
        greaterThan(gap.width * .8),
        reason: theme.name,
      );
    }
  });

  testWidgets('a note in a menu is five sixths of its label', (
    WidgetTester tester,
  ) async {
    double size(String words) => tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(words),
            matching: find.byType(f.RichText),
          ),
        )
        .text
        .style!
        .fontSize!;
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await tester.pumpWidget(const f.SizedBox.shrink());
      await show(
        tester,
        theme,
        a.ArcaneDropdownMenu(
          trigger: const a.Text('Shelf'),
          triggerLabel: 'Shelf',
          items: <a.ArcaneMenuItem>[
            a.MenuItemAction(
              label: 'Rename',
              description: 'Keeps the books',
              onSelect: () {},
            ),
          ],
        ),
      );
      await tester.tap(find.text('Shelf'));
      await tester.pumpAndSettle();
      expect(
        size('Keeps the books'),
        closeTo(switch (theme.controls.buttonStyle) {
          a.ButtonStyleId.shadcn ||
          a.ButtonStyleId.minimalism ||
          a.ButtonStyleId.studio => 12,
          // Pixel type comes in whole steps.
          a.ButtonStyleId.win95 => 14,
          _ => size('Rename') * 5 / 6,
        }, .01),
        reason: theme.name,
      );
    }
  });

  testWidgets('marks of an Arcane menu stand under its icons', (tester) async {
    await show(
      tester,
      a.ArcaneTheme.arcane,
      a.ArcaneDropdownMenu(
        trigger: const a.Text('Shelf'),
        triggerLabel: 'Shelf',
        items: <a.ArcaneMenuItem>[
          a.MenuItemAction(
            label: 'New shelf',
            icon: a.ArcaneIcon.plus(),
            onSelect: () {},
          ),
          a.MenuItemCheckbox(
            label: 'Show covers',
            checked: true,
            onChanged: (_) {},
          ),
          a.MenuItemRadio(
            label: 'Cozy',
            group: 'Rows',
            value: 'Cozy',
            selected: true,
            onChanged: (_) {},
          ),
        ],
      ),
    );
    await tester.tap(find.text('Shelf'));
    await tester.pumpAndSettle();
    final double icon = tester
        .getCenter(
          find.byWidgetPredicate(
            (f.Widget w) =>
                w is LucideMark && w.icon.name == a.ArcaneIcon.plus().name,
          ),
        )
        .dx;
    final Finder marks = find.byType(PixelMark);
    expect(marks, findsNWidgets(2));
    for (int i = 0; i < 2; i++) {
      expect(tester.getCenter(marks.at(i)).dx, icon);
    }
  });

  testWidgets('focused Win95 radio mark uses the selected label ink', (
    tester,
  ) async {
    final theme = a.ArcaneTheme(
      'win95',
      columns: a.ArcaneTheme.grid,
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.win95),
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff000080)),
    );
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: a.Center(
            child: a.ArcaneDropdownMenu(
              trigger: const a.Text('Choose theme'),
              triggerLabel: 'Reader theme',
              menuLabel: 'Stylesheets',
              items: [
                for (final name in ['Ascii', 'Windows 95'])
                  a.MenuItemRadio(
                    label: name,
                    group: 'Stylesheets',
                    value: name,
                    selected: name == 'Windows 95',
                    onChanged: (_) {},
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    f.Color? ink(Finder child) => tester
        .widget<f.RichText>(
          find.descendant(of: child, matching: find.byType(f.RichText)),
        )
        .text
        .style
        ?.color;
    final label = find.text('Windows 95');
    expect(f.Focus.of(tester.element(label)).hasFocus, isTrue);
    expect(ink(label), f.Color(theme.colors.roles!.primaryForeground));
    final mark = tester.widget<PixelSignMark>(find.byType(PixelSignMark));
    expect((mark.sign, mark.ink), (PixelSign.bullet, ink(label)));
  });

  testWidgets('navigation dropdown uses the sheet chevron and opens on tap', (
    tester,
  ) async {
    for (final a.ButtonStyleId style in [
      a.ButtonStyleId.ascii,
      a.ButtonStyleId.shadcn,
      a.ButtonStyleId.arcane,
    ]) {
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        controls: a.ControlConfig(buttonStyle: style),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      );
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: const a.Center(
              child: a.ArcaneNavDropdown(
                label: 'Products',
                width: 200,
                content: a.Text('Catalog'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final chevron = style == a.ButtonStyleId.ascii
          ? '⌄'
          : a.ArcaneIcon.chevronDown().character;
      expect(find.text(chevron), findsOneWidget);
      await tester.tap(find.text('Products'));
      await tester.pumpAndSettle();
      expect(find.text('Catalog'), findsOneWidget);
      await tester.tapAt(const f.Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.text('Catalog'), findsNothing);
    }
  });

  testWidgets('the left and right arrows go through the menus of a bar', (
    WidgetTester tester,
  ) async {
    for (final bool rtl in <bool>[false, true]) {
      final a.Widget bar = a.ArcaneMenubar(
        menus: <a.ArcaneMenubarMenu>[
          for (final (String name, List<a.ArcaneMenuItem> items)
              in <(String, List<a.ArcaneMenuItem>)>[
                (
                  'File',
                  <a.ArcaneMenuItem>[
                    a.MenuItemSubmenu(
                      label: 'Share',
                      children: <a.ArcaneMenuItem>[
                        a.MenuItemAction(label: 'By mail', onSelect: () {}),
                      ],
                    ),
                  ],
                ),
                (
                  'Edit',
                  <a.ArcaneMenuItem>[
                    a.MenuItemAction(label: 'Paste', onSelect: () {}),
                  ],
                ),
                (
                  'View',
                  <a.ArcaneMenuItem>[
                    a.MenuItemAction(label: 'Zoom', onSelect: () {}),
                  ],
                ),
              ])
            a.ArcaneMenubarMenu(label: name, items: items),
        ],
      );
      await tester.pumpWidget(const f.SizedBox.shrink());
      await show(
        tester,
        a.ArcaneTheme.studio,
        a.ArcaneDirection(
          value: rtl ? a.ArcaneDirectionValue.rtl : a.ArcaneDirectionValue.ltr,
          children: <a.Widget>[bar],
        ),
      );
      final LogicalKeyboardKey on = rtl
          ? LogicalKeyboardKey.arrowLeft
          : LogicalKeyboardKey.arrowRight;
      final LogicalKeyboardKey back = rtl
          ? LogicalKeyboardKey.arrowRight
          : LogicalKeyboardKey.arrowLeft;
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      bool focused(String name) =>
          f.Focus.of(tester.element(find.text(name))).hasPrimaryFocus;

      await press(LogicalKeyboardKey.tab);
      expect(focused('File'), isTrue);
      await press(on);
      expect(focused('Edit'), isTrue);
      await press(back);
      await press(back);
      expect(focused('View'), isTrue, reason: 'The bar goes round.');
      expect(find.text('Zoom'), findsNothing);
      await press(LogicalKeyboardKey.arrowDown);
      expect(focused('Zoom'), isTrue);
      await press(on);
      expect(find.text('Zoom'), findsNothing);
      expect(focused('Share'), isTrue);
      await press(on);
      expect(focused('By mail'), isTrue, reason: 'A branch opens first.');
      await press(back);
      expect(focused('Share'), isTrue);
      await press(on);
      await press(on);
      expect(find.text('Share'), findsNothing);
      expect(focused('Paste'), isTrue);
      await press(back);
      expect(focused('Share'), isTrue);
    }
  });

  testWidgets(
    'menubar follows parent changes and reports only user transitions',
    (tester) async {
      final events = <String>[];
      int? selected = 1;
      var version = 0;
      var enabled = true;
      late void Function(int?) select;
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Screen(
            child: a.ArcaneFormProvider(
              builder: (form) {
                select = (index) {
                  selected = index;
                  form.setValue('version', ++version);
                };
                final stamp = version;
                return a.Collection(
                  children: [
                    a.ArcaneMenubar(
                      openMenuIndex: selected,
                      onMenuChange: (index) {
                        events.add('menu $index');
                        select(index);
                      },
                      menus: [
                        a.ArcaneMenubarMenu(
                          label: 'File',
                          items: [
                            a.MenuItemAction(
                              label: 'Create',
                              onSelect: () => events.add('create $stamp'),
                            ),
                          ],
                        ),
                        a.ArcaneMenubarMenu(
                          label: 'Edit',
                          items: [
                            a.MenuItemAction(
                              label: 'Paste',
                              disabled: !enabled,
                              onSelect: () => events.add('paste $stamp'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    a.Button(label: 'Outside', onPressed: () {}),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> publish(int? index) async {
        select(index);
        await tester.pumpAndSettle();
        expect(
          find.byType(f.MenuItemButton).evaluate().length,
          lessThanOrEqualTo(1),
        );
      }

      Future<void> press(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      expect(find.text('Paste'), findsOneWidget);
      await publish(0);
      expect(find.text('Create'), findsOneWidget);
      await publish(1);
      expect(find.text('Paste'), findsOneWidget);
      // Reverse both transitions before the outgoing popup has unmounted.
      select(0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      select(1);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Paste'), findsOneWidget);
      expect(find.text('Create'), findsNothing);
      enabled = false;
      await publish(1);
      expect(find.text('Paste'), findsNothing);
      enabled = true;
      await publish(1);
      expect(find.text('Paste'), findsOneWidget);
      await publish(null);
      expect(find.byType(f.MenuItemButton), findsNothing);
      expect(events, isEmpty);
      await press('File');
      expect(events, ['menu 0']);
      await publish(0);
      final current = version;
      await press('Create');
      expect(find.byType(f.MenuItemButton), findsNothing);
      expect(events, containsAll(['menu 0', 'menu null', 'create $current']));
      expect(events, hasLength(3));
      await press('Edit');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(f.MenuItemButton), findsNothing);
      await press('File');
      await tester.tapAt(const f.Offset(770, 540));
      await tester.pumpAndSettle();
      expect(find.byType(f.MenuItemButton), findsNothing);
      expect(events.skip(3), ['menu 1', 'menu null', 'menu 0', 'menu null']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'menu links respect local handlers, external openers and unavailable routes',
    (tester) async {
      final visits = <String>[];
      final services = a.PlatformServices()
        ..register(a.Operation.open, (uri) {
          visits.add('external $uri');
          return const a.Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneDropdownMenu(
            trigger: const a.Button(label: 'Options'),
            items: [
              const a.MenuItemAction(
                label: 'No handler',
                href: '/unregistered',
              ),
              a.MenuItemAction(
                label: 'Dashboard',
                href: '#/dashboard',
                onNavigate: (uri) => visits.add('local $uri'),
              ),
              const a.MenuItemAction(
                label: 'Docs',
                href: 'https://example.org/guide',
              ),
              a.MenuItemAction(
                label: 'Custom',
                href: '/ignore',
                onSelect: () => visits.add('custom'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> press(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await press('Options');
      final missing = find.ancestor(
        of: find.text('No handler'),
        matching: find.byType(f.MenuItemButton),
      );
      expect(tester.widget<f.MenuItemButton>(missing).onPressed, isNull);
      expect(
        tester.getSemantics(find.text('Dashboard')),
        isSemantics(isLink: true, hasTapAction: true),
      );
      await press('Dashboard');
      expect(find.text('Docs'), findsNothing);
      await press('Options');
      await press('Docs');
      await press('Options');
      await press('Custom');
      expect(visits, [
        'local #/dashboard',
        'external https://example.org/guide',
        'custom',
      ]);
    },
  );

  testWidgets('a menu with only inaccessible nested links is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: const a.ArcaneDropdownMenu(
          trigger: a.Button(label: 'Options'),
          items: [
            a.MenuItemSubmenu(
              label: 'Links',
              children: [
                a.MenuItemAction(
                  label: 'No opener',
                  href: 'https://example.org/guide',
                ),
                a.MenuItemAction(label: 'No route', href: '/guide'),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<f.FilledButton>(find.byType(f.FilledButton)).onPressed,
      isNull,
    );
  });

  for (final PointerDeviceKind kind in <PointerDeviceKind>[
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
  ]) {
    testWidgets(
      'a select opened by ${kind.name} shows its chosen row at rest',
      (WidgetTester tester) async {
        for (final MapEntry(key: String name, value: a.ArcaneTheme theme)
            in presets.entries) {
          await show(
            tester,
            theme,
            a.ArcaneSelect.strings(
              label: 'Guide',
              options: const <String>['Core', 'Themes', 'Testing'],
              value: 'Themes',
              onChanged: (_) {},
            ),
          );
          await tester.tap(find.text('Themes'), kind: kind);
          await tester.pumpAndSettle();
          final Picture picture = await photograph(tester);
          // Inside the frame of a row, clear of its mark and its words.
          int fill(String row) {
            final Offset corner = tester
                .getRect(find.widgetWithText(f.MenuItemButton, row))
                .topLeft;
            return picture.at(corner.dx.round() + 4, corner.dy.round() + 4);
          }

          final a.ThemePalette p = theme.colors.roles!;
          expect(fill('Themes'), switch (theme.controls.buttonStyle) {
            a.ButtonStyleId.win95 => p.primary,
            a.ButtonStyleId.arcane => p.accent,
            a.ButtonStyleId.studio => p.accentContainer,
            a.ButtonStyleId.neubrutalism => p.muted,
            a.ButtonStyleId.neucomic => a.ComicPrint(p).tone,
            _ => fill('Core'),
          }, reason: name);
          await tester.pumpWidget(const f.SizedBox());
        }
      },
    );
  }
}
