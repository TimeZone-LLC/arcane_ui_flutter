import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart' as a;
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

Future<void> _show(
  WidgetTester tester,
  a.Widget child, {
  bool mirrored = false,
}) => pumpPage(
  tester,
  a.WorkPage(
    theme: a.workbenchTheme('Bench', a.WorkAccent.purple),
    rightToLeft: mirrored,
    child: a.StyledBox(
      styles: const <a.BoxStyle>[
        a.BoxStyle(display: a.BoxDisplay.flex, justify: a.BoxAlign.center),
      ],
      children: <a.Widget>[child],
    ),
  ),
  size: const Size(900, 600),
);

a.MenuItemRadio _theme(String name, {bool chosen = false}) => a.MenuItemRadio(
  label: name,
  group: 'theme',
  value: name,
  selected: chosen,
  description: 'The $name one',
  onChanged: (_) {},
);

/// The row that has the focus.
String _focused(WidgetTester tester) {
  final BuildContext row = FocusManager.instance.primaryFocus!.context!;
  return tester
      .widget<Text>(
        find
            .descendant(
              of: find.byElementPredicate((Element one) => one == row),
              matching: find.byType(Text),
            )
            .first,
      )
      .data!;
}

Rect _panel(WidgetTester tester, String entry) => tester.getRect(
  find.ancestor(of: find.text(entry), matching: find.byType(FocusScope)).first,
);

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a menu of radios starts at the checked one', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      a.ArcaneDropdownMenu(
        trigger: const a.Button(label: 'Theme', autofocus: true),
        items: <a.ArcaneMenuItem>[
          _theme('Light'),
          _theme('Dark', chosen: true),
          _theme('System'),
        ],
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(find.text('The Dark one'), findsOneWidget);
    expect(_focused(tester), 'Dark');
  });

  testWidgets('a menu tells why nothing in it can be chosen', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      a.ArcaneDropdownMenu(
        trigger: const a.Button(label: 'More'),
        items: <a.ArcaneMenuItem>[
          a.MenuItemAction(
            label: 'Delete',
            disabled: true,
            description: 'The server is off',
            onSelect: () => fail('It is off'),
          ),
        ],
      ),
    );
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('The server is off'), findsOneWidget);
    await tester.tap(find.text('Delete'), warnIfMissed: false);
    await tester.pumpAndSettle();
  });

  testWidgets('a menu at a point needs no trigger', (
    WidgetTester tester,
  ) async {
    bool open = true;
    await _show(
      tester,
      a.ArcaneDropdownMenu(
        menuLabel: 'Stage',
        at: const a.PointerSpot(400, 300, at: Duration.zero),
        isOpen: true,
        onOpenChange: (bool now) => open = now,
        items: <a.ArcaneMenuItem>[
          a.MenuItemAction(label: 'Fit', onSelect: () {}),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fit'), findsOneWidget);
    expect(_panel(tester, 'Fit').topLeft.dx, closeTo(400, 2));
    expect(_panel(tester, 'Fit').topLeft.dy, closeTo(300, 2));
    expect(open, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(open, isFalse);
  });

  for (final bool mirrored in <bool>[false, true]) {
    testWidgets('a menu shares the far edge of its trigger when '
        '${mirrored ? 'mirrored' : 'plain'}', (WidgetTester tester) async {
      await _show(
        tester,
        a.ArcaneDropdownMenu(
          trigger: const a.Button(label: 'More'),
          alignment: a.DropdownAlignment.right,
          items: <a.ArcaneMenuItem>[
            a.MenuItemAction(
              label: 'A long entry of the menu',
              onSelect: () {},
            ),
          ],
        ),
        mirrored: mirrored,
      );
      final Rect trigger = tester.getRect(find.byType(FilledButton));
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      final Rect panel = _panel(tester, 'A long entry of the menu');
      expect(panel.width, greaterThan(trigger.width + 20));
      if (mirrored) {
        expect(panel.left, closeTo(trigger.left, 2));
      } else {
        expect(panel.right, closeTo(trigger.right, 2));
      }
      final BuildContext words = tester.element(
        find.text('A long entry of the menu'),
      );
      expect(
        Directionality.of(words),
        mirrored ? TextDirection.rtl : TextDirection.ltr,
      );
    });
  }

  testWidgets('a menu names its keys as the computer does', (
    WidgetTester tester,
  ) async {
    Future<void> open() async {
      await _show(
        tester,
        a.ArcaneDropdownMenu(
          menuLabel: 'Keys',
          isOpen: true,
          at: const a.PointerSpot(20, 20, at: Duration.zero),
          onOpenChange: (_) {},
          items: <a.ArcaneMenuItem>[
            a.MenuItemAction(label: 'Copy', shortcut: 'Mod+D', onSelect: () {}),
            a.MenuItemCheckbox(
              label: 'Up',
              shortcut: 'Alt+Up',
              checked: false,
              onChanged: (_) {},
            ),
            a.MenuItemAction(
              label: 'World',
              shortcut: 'Offline',
              onSelect: () {},
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Ctrl+D'), findsNothing, reason: 'A phone has no keys');
    expect(find.text('Alt+Up'), findsNothing);
    expect(find.text('Offline'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer();
    addTearDown(mouse.removePointer);
    await open();
    expect(find.text('Ctrl+D'), findsOneWidget);
    expect(find.text('Alt+Up'), findsOneWidget);

    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      await tester.pumpWidget(const SizedBox());
      await open();
      expect(find.text('Cmd+D'), findsOneWidget);
      expect(find.text('Option+Up'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
