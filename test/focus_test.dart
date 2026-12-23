import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/classic.dart' show DottedFocus;
import 'package:arcane_ui_flutter/src/control_feedback.dart' show FocusRing;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skin_parts.dart';
import 'skins.dart';
import 'theme_fonts.dart';

/// Presets whose focus is hard to tell from [part] at rest.
Future<List<String>> _faint(WidgetTester tester, a.Widget part) async {
  FocusManager.instance.highlightStrategy =
      FocusHighlightStrategy.alwaysTraditional;
  addTearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );
  final List<String> faint = <String>[];
  for (final MapEntry<String, a.ArcaneTheme>(key: preset, value: theme)
      in presets.entries) {
    await show(tester, theme, part);
    final Picture rest = await photograph(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final Picture focused = await photograph(tester);
    double strongest = 1;
    for (int i = 0; i < rest.pixels.length; i++) {
      if (rest.pixels[i] == focused.pixels[i]) continue;
      strongest = math.max(
        strongest,
        a.contrastRatio(
          rest.at(i % rest.width, i ~/ rest.width),
          focused.at(i % rest.width, i ~/ rest.width),
        ),
      );
    }
    if (strongest < 3) {
      faint.add('$preset ${strongest.toStringAsFixed(2)}');
    }
  }
  return faint;
}

void main() {
  setUpAll(loadThemeFonts);

  // Parts that have nothing to focus, or that move focus on their own.
  const Set<String> still = <String>{
    'progress',
    'ring',
    'locked field',
    'badges',
    'alert',
    'card',
    'avatar',
    'keys',
    'chart',
    'menu',
    'popover',
    'command palette',
    'confirmation',
    'split view',
  };
  for (final MapEntry<String, a.Widget>(key: name, value: part)
      in parts.entries) {
    if (still.contains(name)) continue;
    testWidgets(
      'keyboard focus stands out on $name',
      (WidgetTester tester) async =>
          expect(await _faint(tester, part), isEmpty),
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );
  }

  testWidgets(
    'keyboard focus stands out on words that open a hover card',
    (WidgetTester tester) async => expect(
      await _faint(
        tester,
        a.Padding(
          padding: const a.EdgeInsets.all(16),
          child: a.ArcaneHoverCard.hovercard(
            trigger: const a.Text('Walden'),
            content: const a.Text('Henry David Thoreau'),
          ),
        ),
      ),
      isEmpty,
    ),
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('an area with a menu takes the focus mark of its theme', (
    WidgetTester tester,
  ) async {
    Future<CustomPainter> mark(a.ArcaneTheme theme) async {
      await show(
        tester,
        theme,
        a.ArcaneContextMenu(
          items: <a.ArcaneMenuItem>[
            a.MenuItemAction(label: 'Rename', onSelect: () {}),
          ],
          trigger: const a.Card.outlined(child: a.Text('Shelf')),
        ),
      );
      final Finder painted = find.ancestor(
        of: find.text('Shelf'),
        matching: find.byWidgetPredicate(
          (Widget part) =>
              part is CustomPaint &&
              (part.foregroundPainter is FocusRing ||
                  part.foregroundPainter is DottedFocus),
        ),
      );
      expect(painted, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      return tester.widget<CustomPaint>(painted).foregroundPainter!;
    }

    expect(await mark(a.ArcaneTheme.win95), isA<DottedFocus>());
    expect(
      await mark(a.ArcaneTheme.ascii),
      isA<FocusRing>().having((FocusRing r) => r.dashed, 'dashed', isTrue),
    );
  });
}
