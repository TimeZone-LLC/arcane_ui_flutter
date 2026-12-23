import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/classic.dart' show DottedFocus;
import 'package:flutter/foundation.dart' show ValueKey, defaultTargetPlatform;
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

final TargetPlatformVariant _mac = TargetPlatformVariant.only(
  f.TargetPlatform.macOS,
);

void main() {
  testWidgets('Win95 focus dots stay legible on the row they mark', (
    tester,
  ) async {
    for (final bool dark in [false, true]) {
      final a.ArcaneTheme theme = a.ArcaneTheme.win95.preferences(dark: dark);
      for (final bool selected in [false, true]) {
        await tester.pumpWidget(
          ArcaneApp(
            key: ValueKey((dark, selected)),
            child: a.Theme(
              data: theme,
              child: a.Center(
                child: a.ArcaneSidebar(
                  showCollapseToggle: false,
                  children: [
                    a.ArcaneSidebarItem(
                      label: 'Home',
                      selected: selected,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Iterable<DottedFocus> dots() => tester
            .widgetList<f.CustomPaint>(find.byType(f.CustomPaint))
            .map((paint) => paint.foregroundPainter)
            .whereType<DottedFocus>();
        expect(dots(), isEmpty);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final a.ThemePalette roles = theme.colors.roles!;
        expect(
          a.contrastRatio(
            dots().single.color.toARGB32(),
            selected ? roles.primary : roles.input,
          ),
          greaterThanOrEqualTo(3),
        );
      }
    }
  });

  testWidgets(
    'Projects uses the 44px target through each viewport breakpoint',
    (tester) async {
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      for (final (style, breakpoint, desktop) in [
        (a.ButtonStyleId.ascii, 720.0, 32),
        (a.ButtonStyleId.neon, 900.0, 36),
        (a.ButtonStyleId.win95, 900.0, 22),
      ]) {
        tester.view.physicalSize = f.Size(breakpoint, 640) * 2;
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: a.ArcaneTheme(
                style.name,
                columns: a.ArcaneTheme.grid,
                controls: a.ControlConfig(buttonStyle: style),
                colors: a.Palette.fromSeed(
                  const a.ThemeSeed(primary: 0xff059669),
                ),
              ),
              child: const a.Center(
                child: a.ArcaneSidebar(
                  width: 240,
                  showCollapseToggle: false,
                  children: [
                    a.ArcaneSidebarItem(label: 'Projects', href: '/projects'),
                  ],
                ),
              ),
            ),
          ),
        );
        final link = find.widgetWithText(f.TextButton, 'Projects');
        await tester.pumpAndSettle();
        expect(tester.getSize(link).height, 44, reason: style.name);

        tester.view.physicalSize = f.Size(breakpoint + 1, 640) * 2;
        await tester.pumpAndSettle();
        expect(tester.getSize(link).height, switch (defaultTargetPlatform) {
          f.TargetPlatform.android => 44,
          _ => desktop,
        }, reason: style.name);
      }
    },
    variant: const TargetPlatformVariant(<f.TargetPlatform>{
      f.TargetPlatform.android,
      f.TargetPlatform.macOS,
    }),
  );

  testWidgets('the button that folds a sidebar keeps focus', (tester) async {
    f.FocusManager.instance.highlightStrategy =
        f.FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => f.FocusManager.instance.highlightStrategy =
          f.FocusHighlightStrategy.automatic,
    );
    for (final MapEntry<String, a.ArcaneTheme>(key: name, value: theme)
        in presets.entries) {
      await show(
        tester,
        theme,
        const a.ArcaneSidebar(
          children: <a.Widget>[a.ArcaneSidebarItem(label: 'Emma')],
        ),
      );
      // Once as the label of the open button or as the tooltip of the other.
      Finder words(String action) =>
          find.textContaining(RegExp(action, caseSensitive: false));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final f.FocusNode focused = f.FocusManager.instance.primaryFocus!;
      expect(words('Collapse sidebar'), findsOneWidget, reason: name);
      for (final String action in <String>[
        'Expand sidebar',
        'Collapse sidebar',
      ]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(f.FocusManager.instance.primaryFocus, focused, reason: name);
        expect(words(action), findsOneWidget, reason: name);
      }
    }
  }, variant: _mac);

  testWidgets('sidebar uses the sheet density and keeps link actions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(1440, 900);
    addTearDown(tester.view.reset);
    for (final style in a.ButtonStyleId.values) {
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        controls: a.ControlConfig(buttonStyle: style),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff059669)),
      );
      Uri? target;
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.ArcaneSidebar(
                key: a.ValueKey(style),
                width: 240,
                showCollapseToggle: false,
                onNavigate: (uri) => target = uri,
                header: const a.Text('Workspace'),
                footer: const a.Text('v2.9'),
                children: const [
                  a.ArcaneSidebarItem(label: 'Dashboard', selected: true),
                  a.ArcaneSidebarItem(label: 'Projects', href: '/projects'),
                  a.ArcaneSidebarItem(label: 'Settings', disabled: true),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final (height, stride) = switch (style) {
        a.ButtonStyleId.win95 => (22, 22),
        a.ButtonStyleId.neon => (36, 40),
        a.ButtonStyleId.knowledgeBase => (34, 36),
        a.ButtonStyleId.neucomic => (40, 44),
        a.ButtonStyleId.neubrutalism => (46, 52),
        a.ButtonStyleId.arcane => (32, 35),
        // The rows share their rules.
        a.ButtonStyleId.minimalism => (32, 32),
        a.ButtonStyleId.studio => (40, 42),
        _ => (32, 40),
      };
      final first = find.widgetWithText(f.TextButton, 'Dashboard');
      final link = find.widgetWithText(f.TextButton, 'Projects');
      expect(
        tester.getSize(first).height,
        closeTo(height, 1),
        reason: style.name,
      );
      expect(
        tester.getTopLeft(link).dy - tester.getTopLeft(first).dy,
        closeTo(stride, 1),
        reason: style.name,
      );
      expect(
        tester
            .widget<f.TextButton>(find.widgetWithText(f.TextButton, 'Settings'))
            .onPressed,
        isNull,
      );
      if (style == a.ButtonStyleId.win95 || style == a.ButtonStyleId.neon) {
        final selection = find.byWidgetPredicate(
          (w) => style == a.ButtonStyleId.win95
              ? w is f.ColoredBox &&
                    w.color == f.Color(theme.colors.roles!.primary)
              : w is f.DecoratedBox &&
                    w.decoration is f.BoxDecoration &&
                    (w.decoration as f.BoxDecoration).border?.top.color ==
                        f.Color(theme.colors.roles!.primary),
        );
        expect(find.descendant(of: first, matching: selection), findsOneWidget);
        expect(find.descendant(of: link, matching: selection), findsNothing);
      }
      if (style == a.ButtonStyleId.ascii) {
        final rows = tester.widgetList<f.TextButton>(find.byType(f.TextButton));
        expect(rows, hasLength(3));
        // The lines of the tree run on over the gap to the next row.
        for (final row in rows) {
          expect(row.clipBehavior, f.Clip.none);
        }
        for (final label in ['Dashboard', 'Projects', 'Settings']) {
          expect(
            tester.getTopLeft(find.text(label)).dx -
                tester.getTopLeft(find.widgetWithText(f.TextButton, label)).dx,
            closeTo(33, .01),
          );
        }
      }
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(target, Uri.parse('/projects'));
    }
  }, variant: _mac);
}
