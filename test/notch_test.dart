import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  Future<Picture> open(
    WidgetTester tester,
    a.ArcaneTheme theme,
    a.FloatingPosition position, {
    bool showArrow = true,
  }) async {
    await show(
      tester,
      theme,
      a.Padding(
        padding: const a.EdgeInsets.only(left: 240, top: 200),
        child: a.ArcanePopover(
          trigger: const a.Button(label: 'Open'),
          position: position,
          isOpen: true,
          showArrow: showArrow,
          content: const a.Text('Page width'),
        ),
      ),
    );
    return photograph(tester);
  }

  testWidgets('a popover points at its button as on the page', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(600, 500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      a.ArcaneTheme.minimalism,
      a.ArcaneTheme.neubrutalism,
      a.ArcaneTheme.neubrutalism.preferences(dark: true),
    ]) {
      final int fill = NativeLook.of(theme)
          .paper(PaperKind.popover)
          .fill
          .toARGB32();
      for (final (a.FloatingPosition position, Offset outward)
          in <(a.FloatingPosition, Offset)>[
            (a.FloatingPosition.bottom, const Offset(0, -1)),
            (a.FloatingPosition.top, const Offset(0, 1)),
            (a.FloatingPosition.right, const Offset(-1, 0)),
            (a.FloatingPosition.left, const Offset(1, 0)),
          ]) {
        final Picture bare = await open(
          tester,
          theme,
          position,
          showArrow: false,
        );
        final Rect panel = tester.getRect(
          find
              .ancestor(
                of: find.text('Page width'),
                matching: find.byType(PaperSurface),
              )
              .first,
        );
        final Offset button = tester.getCenter(find.text('Open'));
        final Offset edge = Offset(
          outward.dx == 0
              ? button.dx
              : outward.dx < 0
              ? panel.left
              : panel.right,
          outward.dy == 0
              ? button.dy
              : outward.dy < 0
              ? panel.top
              : panel.bottom,
        );
        List<int> run(Picture picture) => <int>[
          for (int i = 1; i <= 10; i++)
            picture.at(
              (edge.dx + outward.dx * (i - .5)).floor(),
              (edge.dy + outward.dy * (i - .5)).floor(),
            ),
        ];
        final List<int> plain = run(bare);
        final List<int> pointed = run(await open(tester, theme, position));
        final String reason = '${theme.name} ${position.name}';
        expect(plain, isNot(contains(fill)), reason: reason);
        expect(pointed, contains(fill), reason: reason);
        expect(
          pointed.toSet().difference(<int>{fill, plain.last}),
          isNotEmpty,
          reason: '$reason outline',
        );
        expect(pointed.last, plain.last, reason: reason);
      }
    }
  });

  testWidgets('a hint has a pointer only where it speaks', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final NativeLook look = NativeLook.of(theme);
      expect(
        look.tail(look.paper(PaperKind.tooltip), () => null, hint: true),
        theme.controls.buttonStyle == a.ButtonStyleId.neucomic
            ? isNotNull
            : isNull,
        reason: theme.name,
      );
    }
  });
}
