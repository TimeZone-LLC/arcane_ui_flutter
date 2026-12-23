import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart' show FocusRing;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart' show show;

void main() {
  for (final (style, triggerHeight, nextTop) in [
    // Two title lines and three content lines, plus the theme's padding
    // and either its row divider or its gap.
    (a.ButtonStyleId.neucomic, 75.2, 75.2 + 74.25 + 16 + 1),
    (a.ButtonStyleId.ascii, 70.0, 70 + 78 + 12 + 1),
    (a.ButtonStyleId.neon, 71.5, 71.5 + 72 + 16 + 1),
  ]) {
    testWidgets('${style.name} preserves multiline accordion heights', (
      tester,
    ) async {
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        controls: a.ControlConfig(buttonStyle: style),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff059669)),
      );
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: const a.Center(
              child: a.SizedBox(
                width: 211,
                child: a.ArcaneAccordion(
                  items: [
                    a.ArcaneAccordionItem(
                      title: 'One\nTwo',
                      content: 'A\nB\nC',
                      defaultOpen: true,
                    ),
                    a.ArcaneAccordionItem(title: 'Next', content: 'D'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final first = find.widgetWithText(f.TextButton, 'One\nTwo');
      final next = find.widgetWithText(f.TextButton, 'Next');
      expect(tester.getSize(first).height, closeTo(triggerHeight, .01));
      expect(
        tester.getTopLeft(next).dy - tester.getTopLeft(first).dy,
        closeTo(nextTop, .01),
      );
    });
  }

  testWidgets('changing the disclosure branch preserves the editable child', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(320, 640);
    addTearDown(tester.view.reset);
    final services = a.PlatformServices();
    Future<void> render(bool lines) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Theme(
            data: const a.ArcaneTheme('Plain', columns: a.ArcaneTheme.grid),
            child: a.ArcaneDisclosure(
              summary: const a.Text('Notes'),
              open: true,
              showTreeLines: lines,
              child: a.TextInput(label: 'Draft', onChanged: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(true);
    final editor = find.byType(f.EditableText);
    final controller = tester.widget<f.EditableText>(editor).controller;
    final start = tester.getTopLeft(editor).dx;
    await tester.enterText(editor, 'Keep me');
    await render(false);
    expect(start - tester.getTopLeft(editor).dx, closeTo(24, 0.01));
    expect(tester.widget<f.EditableText>(editor).controller, same(controller));
    expect(controller.text, 'Keep me');
    await tester.tap(find.widgetWithText(f.TextButton, 'Notes'));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'themed accordions and standalone panels toggle independently',
    variant: const TargetPlatformVariant({
      f.TargetPlatform.android,
      f.TargetPlatform.macOS,
    }),
    (tester) async {
      for (final style in a.ButtonStyleId.values) {
        final theme = a.ArcaneTheme(
          style.name,
          columns: a.ArcaneTheme.grid,
          controls: a.ControlConfig(buttonStyle: style),
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff059669)),
        );
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: theme,
              child: a.Collection(
                key: a.ValueKey(style),
                children: const [
                  a.ArcaneAccordion(
                    items: [
                      a.ArcaneAccordionItem(
                        title: 'One',
                        content: 'First',
                        defaultOpen: true,
                      ),
                      a.ArcaneAccordionItem(title: 'Two', content: 'Second'),
                    ],
                  ),
                  a.Center(
                    child: a.ArcaneDisclosure(
                      summary: a.Text('Panel'),
                      child: a.Text('Standalone'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('First'), findsOneWidget);
        final trigger = find.widgetWithText(f.TextButton, 'Two');
        expect(
          tester.getSize(trigger).height,
          closeTo(switch (style) {
            a.ButtonStyleId.win95 =>
              defaultTargetPlatform == f.TargetPlatform.android ? 44 : 28,
            a.ButtonStyleId.ascii => 44,
            a.ButtonStyleId.neon => 49.75,
            a.ButtonStyleId.neucomic => 58,
            a.ButtonStyleId.arcane =>
              defaultTargetPlatform == f.TargetPlatform.android ? 44 : 41.6,
            a.ButtonStyleId.studio =>
              defaultTargetPlatform == f.TargetPlatform.android ? 44 : 40,
            a.ButtonStyleId.minimalism => 50,
            _ => 52,
          }, 1.2),
          reason: style.name,
        );
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        expect(find.text('First'), findsNothing);
        expect(find.text('Second'), findsOneWidget);
        final panel = find.widgetWithText(f.TextButton, 'Panel');
        f.BorderRadiusGeometry panelCorners() {
          final shape = tester.widget<f.TextButton>(panel).style!.shape!;
          return (shape.resolve({}) as f.RoundedRectangleBorder).borderRadius;
        }

        if (style == a.ButtonStyleId.shadcn) {
          // Between the 6px rows and the 8px panels of the default radii.
          expect(panelCorners(), f.BorderRadius.circular(7));
        }
        expect(tester.getSize(panel).width, lessThan(400));
        await tester.tap(panel);
        await tester.pumpAndSettle();
        if (style == a.ButtonStyleId.shadcn) {
          expect(panelCorners(), f.BorderRadius.circular(7));
        }
        expect(find.text('Standalone'), findsOneWidget);
        expect(find.text('Second'), findsOneWidget);
      }
    },
  );

  for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
    a.ArcaneTheme.arcane,
    a.ArcaneTheme.neon,
  ]) {
    testWidgets('${theme.name} rings an open heading down to its panel', (
      WidgetTester tester,
    ) async {
      await show(
        tester,
        theme,
        const a.ArcaneDisclosure(
          summary: a.Text('Panel'),
          child: a.Text('Standalone'),
        ),
      );
      final Finder ring = find.byWidgetPredicate(
        (f.Widget widget) =>
            widget is f.CustomPaint && widget.foregroundPainter is FocusRing,
      );
      PaintPattern corners({required bool square}) =>
          paints..something((Symbol method, List<dynamic> arguments) {
            if (method != #drawDRRect) return false;
            final f.RRect outer = arguments.first as f.RRect;
            return outer.tlRadiusX > 0 && (outer.blRadiusX == 0) == square;
          });
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(ring, corners(square: false));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('Standalone'), findsOneWidget);
      expect(ring, corners(square: true));
    });
  }
}
