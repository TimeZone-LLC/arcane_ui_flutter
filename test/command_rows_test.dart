import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/shaped_box.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

void _noop() {}

final a.ArcaneCommand _palette = a.ArcaneCommand(
  isOpen: true,
  onClose: _noop,
  groups: <a.CommandGroup>[
    a.CommandGroup(
      heading: 'Go to',
      items: <a.CommandItem>[
        a.CommandItem(
          label: 'Open shelf',
          icon: a.ArcaneIcon.plus(),
          shortcut: 'G S',
          onSelect: _noop,
        ),
        a.CommandItem(
          label: 'Find a book',
          icon: a.ArcaneIcon.search(),
          shortcut: 'G F',
          onSelect: _noop,
        ),
      ],
    ),
    const a.CommandGroup(
      heading: 'Appearance',
      items: <a.CommandItem>[
        a.CommandItem(label: 'Use paper mode', disabled: true),
      ],
    ),
  ],
);

void main() {
  testWidgets('a pointer and the arrow keys keep the list of commands', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    for (final MapEntry<String, a.ArcaneTheme> skin in presets.entries) {
      await show(tester, skin.value, _palette);
      final Finder rows = find.byType(TextButton);
      final List<Rect> rest = <Rect>[
        for (int i = 0; i < rows.evaluate().length; i++)
          tester.getRect(rows.at(i)),
      ];
      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text('Find a book')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${skin.key} hover');
      await mouse.removePointer();
      for (int step = 1; step <= 3; step++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${skin.key} $step');
      }
      expect(
        <Rect>[
          for (int i = 0; i < rows.evaluate().length; i++)
            tester.getRect(rows.at(i)),
        ],
        rest,
        reason: skin.key,
      );
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('the commands keep the room beside them of the page', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    for (final MapEntry<String, a.ArcaneTheme> skin in presets.entries) {
      await show(tester, skin.value, _palette);
      final Rect paper = tester.getRect(
        find
            .ancestor(
              of: find.text('Open shelf'),
              matching: find.byType(ShapedBox),
            )
            .last,
      );
      final double room = switch (skin.value.controls.buttonStyle) {
        a.ButtonStyleId.neubrutalism || a.ButtonStyleId.neucomic => 12,
        _ => 16,
      };
      expect((paper.left, paper.right), (room, 390 - room), reason: skin.key);
    }
  });

  testWidgets('the shortcuts of an Ascii palette are as large as its rows', (
    WidgetTester tester,
  ) async {
    await show(tester, a.ArcaneTheme.ascii, _palette);
    double size(String words) => tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(words),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style!
        .fontSize!;
    expect(size('G S'), size('Open shelf'));
  });
}
