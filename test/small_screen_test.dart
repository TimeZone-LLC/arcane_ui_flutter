import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

void phone(WidgetTester tester, double text) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const f.Size(320, 640);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Shows [child] in every preset and looks for [words] inside the screen.
Future<void> expectFits(
  WidgetTester tester,
  a.Widget child,
  List<String> words,
) async {
  for (final MapEntry<String, a.ArcaneTheme> preset in presets.entries) {
    await show(tester, preset.value, child);
    expect(tester.takeException(), isNull, reason: preset.key);
    for (final String text in words) {
      final f.Rect box = tester.getRect(find.text(text));
      expect(box.left, greaterThanOrEqualTo(0), reason: '${preset.key} $text');
      expect(box.right, lessThanOrEqualTo(320), reason: '${preset.key} $text');
    }
  }
}

void main() {
  for (final double text in <double>[1, 1.6, 2]) {
    testWidgets('a notification keeps its action on a phone at $text', (
      WidgetTester tester,
    ) async {
      phone(tester, text);
      await expectFits(
        tester,
        a.ArcaneToast(
          title: 'Project updates',
          message: 'The review schedule was successfully updated.',
          duration: 0,
          variant: a.ToastVariant.success,
          action: a.ToastAction(
            label: 'Change review schedule',
            onPressed: () {},
          ),
        ),
        <String>['Project updates', 'Change review schedule'],
      );
    });
    testWidgets('a menu row keeps its keys in a small window at $text', (
      WidgetTester tester,
    ) async {
      phone(tester, text);
      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      await expectFits(
        tester,
        a.Center(
          child: a.ArcaneDropdownMenu(
            trigger: const a.Button.outline(label: 'Actions'),
            width: 420,
            initiallyOpen: true,
            items: <a.ArcaneMenuItem>[
              a.MenuItemAction(
                label: 'Show project details',
                description: 'Display the full project summary',
                shortcut: 'Control + Shift + Enter',
                icon: a.ArcaneIcon.layers(),
                onSelect: () {},
              ),
            ],
          ),
        ),
        <String>['Show project details', 'Ctrl+Shift+Enter'],
      );
    });
    testWidgets('a command keeps its shortcut on a phone at $text', (
      WidgetTester tester,
    ) async {
      phone(tester, text);
      await expectFits(
        tester,
        a.ArcaneCommand(
          isOpen: true,
          onClose: () {},
          groups: const <a.CommandGroup>[
            a.CommandGroup(
              items: <a.CommandItem>[
                a.CommandItem(
                  label: 'Details',
                  shortcut: 'Control + Shift + Enter',
                ),
              ],
            ),
          ],
        ),
        <String>['Details', 'Control + Shift + Enter'],
      );
    });
    testWidgets('a slider keeps a long value on a phone at $text', (
      WidgetTester tester,
    ) async {
      phone(tester, text);
      await expectFits(
        tester,
        a.ArcaneSlider.controlled(
          label: 'Budget',
          isRange: true,
          min: 0,
          max: 9000000,
          rangeMin: 1000000,
          rangeMax: 9000000,
          valueSuffix: ' credits',
          onChanged: (_) {},
          onRangeChanged: (_, _) {},
        ),
        <String>['Budget'],
      );
    });
  }
}
