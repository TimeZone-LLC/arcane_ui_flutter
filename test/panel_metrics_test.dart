import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget panel(a.ButtonStyleId style, a.Widget child, {bool dark = false}) =>
      ArcaneApp(
        child: a.Theme(
          data: a.ArcaneTheme(
            style.name,
            columns: a.ArcaneTheme.grid,
            colors: a.Palette.fromSeed(
              a.ThemeSeed(primary: 0xff006b80, isDark: dark),
            ),
            controls: a.ControlConfig(buttonStyle: style),
            radii: const a.RadiusConfig(xs: 2, sm: 2, md: 3),
          ),
          child: child,
        ),
      );

  testWidgets('NeuComic media keeps the corners of an ink frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      panel(
        a.ButtonStyleId.neucomic,
        a.ArcaneAspectRatio.video(
          child: a.ArcaneCalendar(selected: DateTime(2026, 4, 24)),
        ),
      ),
    );
    expect(find.byType(ClipRRect), findsNothing);
    final List<InkBox> frames = <InkBox>[
      for (final Container box in tester.widgetList<Container>(
        find.ancestor(
          of: find.text('April 2026'),
          matching: find.byType(Container),
        ),
      ))
        if (box.decoration case final InkBox ink) ink,
    ];
    expect(frames.single.edge, ComicEdge.panel);
    expect(frames.single.weight, 3);
  });

  testWidgets('NeuBrutalism split panes use the card shadow in each mode', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      await tester.pumpWidget(
        panel(
          a.ButtonStyleId.neubrutalism,
          a.ArcaneResizable.sidebarLayout(
            sidebar: const a.Text('Navigation'),
            content: const a.Text('Article'),
          ),
          dark: dark,
        ),
      );
      final decoration = tester
          .widgetList<Container>(
            find.ancestor(
              of: find.text('Navigation'),
              matching: find.byType(Container),
            ),
          )
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .singleWhere((box) => box.boxShadow?.isNotEmpty == true);
      expect(decoration.boxShadow!.single.offset, const Offset(5, 5));
    }
  });
}
