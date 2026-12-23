import 'dart:ui' show Tristate;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skin_parts.dart';
import 'skins.dart';
import 'theme_fonts.dart';

/// Tappable nodes below [node] with their size on screen.
Iterable<(String, Size)> _targets(SemanticsNode node) sync* {
  final SemanticsData data = node.getSemanticsData();
  if (!node.isInvisible &&
      !node.isMergedIntoParent &&
      data.hasAction(SemanticsAction.tap) &&
      data.flagsCollection.isEnabled != Tristate.isFalse) {
    yield (data.label, node.rect.size);
  }
  final List<SemanticsNode> children = <SemanticsNode>[];
  node.visitChildren((SemanticsNode child) {
    children.add(child);
    return true;
  });
  for (final SemanticsNode child in children) {
    yield* _targets(child);
  }
}

void main() {
  setUpAll(loadThemeFonts);

  for (final MapEntry<String, a.Widget>(key: name, value: part)
      in parts.entries) {
    testWidgets('fingers reach $name', (tester) async {
      tester.view
        ..physicalSize = const Size(800, 2000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final SemanticsHandle handle = tester.ensureSemantics();
      final Set<String> small = <String>{};
      for (final MapEntry<String, a.ArcaneTheme>(key: preset, value: theme)
          in presets.entries) {
        await show(tester, theme, part);
        final SemanticsNode root = tester
            .getSemantics(find.byKey(stage))
            .owner!
            .rootSemanticsNode!;
        for (final (String label, Size size) in _targets(root)) {
          if (size.shortestSide < 44 - .01) {
            small.add('$preset "$label" $size');
          }
        }
      }
      expect(small, isEmpty);
      handle.dispose();
    });
  }

  testWidgets('a stand-alone icon of two themes takes 44 px', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      a.ArcaneTheme.neon,
      a.ArcaneTheme.shadcn,
    ]) {
      await show(
        tester,
        theme,
        a.Wrap(
          children: <a.Widget>[
            a.IconButton(
              icon: a.ArcaneIcon.settings(),
              semanticLabel: 'Settings',
              onPressed: () {},
            ),
          ],
        ),
      );
      expect(
        tester.getSize(find.byType(FilledButton)),
        const Size(44, 44),
        reason: theme.name,
      );
    }
  });

  testWidgets('a word that links is as wide as a finger in Studio', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.studio,
      a.Wrap(
        children: <a.Widget>[a.Button.link(label: 'All', onPressed: () {})],
      ),
    );
    expect(tester.getSize(find.byType(FilledButton)).width, 44);
  });

  testWidgets('a star of Ascii is no taller than its cell', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.ascii,
      a.RatingStars(
        rating: 3,
        size: 28,
        interactive: true,
        onRatingChanged: (int _) {},
      ),
    );
    expect(tester.getSize(find.byType(FilledButton).first).height, 44);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('the link of a ShadCN announcement stands beside its words', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      a.ArcaneInlineHeroBanner(
        message: 'The beta targets Dart 3.13',
        ctaText: 'Requirements',
        onCtaClick: () {},
      ),
    );
    final Rect words = tester.getRect(find.textContaining('The beta'));
    final Rect link = tester.getRect(find.text('Requirements'));
    expect(link.left, greaterThan(words.right));
    expect(link.center.dy, closeTo(words.center.dy, 2));
  });
}
