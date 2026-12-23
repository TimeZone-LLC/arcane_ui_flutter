import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/dialog_face.dart' show PanelClose;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/shaped_box.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

/// Room beside a dialog on a phone, its inset there and on a wide window, and
/// the type of an alert, all as the page sets them.
typedef Measures = ({
  double margin,
  double narrow,
  double wide,
  double words,
  double line,
});

final Map<a.ArcaneTheme, Measures> _measures = <a.ArcaneTheme, Measures>{
  a.ArcaneTheme.arcane: (
    margin: 16,
    narrow: 24,
    wide: 24,
    words: 15,
    line: 22.5,
  ),
  a.ArcaneTheme.shadcn: (margin: 16, narrow: 24, wide: 24, words: 14, line: 21),
  a.ArcaneTheme.minimalism: (
    margin: 16,
    narrow: 24,
    wide: 24,
    words: 14,
    line: 22.75,
  ),
  a.ArcaneTheme.neubrutalism: (
    margin: 24,
    narrow: 16,
    wide: 24,
    words: 15,
    line: 24.375,
  ),
  a.ArcaneTheme.neuComic: (
    margin: 24,
    narrow: 20,
    wide: 36,
    words: 15,
    line: 24.375,
  ),
  a.ArcaneTheme.knowledgeBase: (
    margin: 16,
    narrow: 32,
    wide: 32,
    words: 16,
    line: 26,
  ),
};

const a.Widget _page = a.Text('Page');

a.Widget _alert() => a.ArcaneDialog(
  isOpen: true,
  alert: true,
  title: 'Delete this list?',
  onClose: () {},
  children: <a.Widget>[
    a.ArcaneIcon.triangleAlert(),
    const a.Text('Its five books are removed with it.'),
  ],
  actions: <a.Widget>[a.Button(label: 'Delete', onPressed: () {})],
);

Rect _paperOver(WidgetTester tester, String words) => tester.getRect(
  find.ancestor(of: find.text(words), matching: find.byType(ShapedBox)).first,
);

void _size(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(loadThemeFonts);

  for (final MapEntry<a.ArcaneTheme, Measures>(key: theme, value: of)
      in _measures.entries) {
    testWidgets('${theme.name}: an alert keeps the room and type of the page', (
      WidgetTester tester,
    ) async {
      for (final (double width, double inset) in <(double, double)>[
        (390, of.narrow),
        (1200, of.wide),
      ]) {
        _size(tester, Size(width, 800));
        await show(tester, theme, _alert());
        const String words = 'Its five books are removed with it.';
        final Rect paper = _paperOver(tester, words);
        if (width == 390) expect(paper.left, of.margin, reason: 'margin');
        expect(
          paper.right - tester.getRect(find.text('Delete')).right,
          greaterThan(inset),
        );
        final RenderParagraph text = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(words),
            matching: find.byType(RichText),
          ),
        );
        final TextStyle style = text.text.style!;
        expect(style.fontSize, of.words, reason: 'type');
        expect(style.fontSize! * style.height!, of.line, reason: 'line');
      }
    });
  }

  testWidgets('a sign stands level with one line of an alert', (
    WidgetTester tester,
  ) async {
    _size(tester, const Size(800, 600));
    for (final (a.ArcaneTheme theme, double size) in <(a.ArcaneTheme, double)>[
      (a.ArcaneTheme.shadcn, 16),
      (a.ArcaneTheme.minimalism, 14),
      (a.ArcaneTheme.neuComic, 20),
    ]) {
      await show(tester, theme, _alert());
      final Rect sign = tester.getRect(
        find.byWidgetPredicate(
          (Widget w) =>
              w is LucideMark &&
              w.icon.name == a.ArcaneIcon.triangleAlert().name,
        ),
      );
      final Rect words = tester.getRect(
        find.text('Its five books are removed with it.'),
      );
      expect(sign.height, size, reason: theme.name);
      expect(
        sign.center.dy,
        closeTo(words.top + words.height / 2, 1),
        reason: theme.name,
      );
    }
  });

  testWidgets('a short question keeps to one line on a phone', (
    WidgetTester tester,
  ) async {
    _size(tester, const Size(390, 800));
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await show(tester, theme, _alert());
      final RenderParagraph title = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('Delete this list?'),
          matching: find.byType(RichText),
        ),
      );
      expect(
        title.size.height,
        lessThan(title.text.style!.fontSize! * 2),
        reason: theme.name,
      );
    }
  });

  testWidgets('the page behind a dialog takes the veil of the theme', (
    WidgetTester tester,
  ) async {
    for (final (a.ArcaneTheme theme, int veil) in <(a.ArcaneTheme, int)>[
      (a.ArcaneTheme.neubrutalism, 0x8c000000),
      (a.ArcaneTheme.knowledgeBase, 0x6b141a26),
      (a.ArcaneTheme.knowledgeBase.preferences(dark: true), 0xa8080b12),
    ]) {
      await show(tester, theme, _alert());
      expect(
        tester.widgetList<ModalBarrier>(find.byType(ModalBarrier)).last.color,
        Color(veil),
        reason: theme.name,
      );
    }
  });

  testWidgets('a question keeps the same room as a dialog', (
    WidgetTester tester,
  ) async {
    _size(tester, const Size(390, 800));
    for (final (a.ArcaneTheme theme, double margin)
        in <(a.ArcaneTheme, double)>[
          (a.ArcaneTheme.shadcn, 16),
          (a.ArcaneTheme.neuComic, 24),
          (a.ArcaneTheme.win95, 6),
        ]) {
      late a.BuildContext page;
      await show(
        tester,
        theme,
        a.Builder(
          builder: (a.BuildContext context) {
            page = context;
            return _page;
          },
        ),
      );
      final Future<bool> answer = page.confirm('Leave?', 'Nothing is saved.');
      await tester.pumpAndSettle();
      expect(
        _paperOver(tester, 'Nothing is saved.').left,
        margin,
        reason: theme.name,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await answer, isFalse);
    }
  });

  testWidgets('two themes run the header of a drawer across its frame', (
    WidgetTester tester,
  ) async {
    _size(tester, const Size(1200, 800));
    for (final (a.ArcaneTheme theme, double height)
        in <(a.ArcaneTheme, double)>[
          (a.ArcaneTheme.arcane, 73),
          (a.ArcaneTheme.knowledgeBase, 63),
        ]) {
      for (final TargetPlatform platform in <TargetPlatform>[
        TargetPlatform.macOS,
        TargetPlatform.android,
      ]) {
        debugDefaultTargetPlatformOverride = platform;
        await show(
          tester,
          theme,
          a.ArcaneDrawer.left(
            isOpen: true,
            header: const a.Text.heading3('Filters'),
            onClose: () {},
            child: const a.Text('Unread only'),
          ),
        );
        final Rect paper = _paperOver(tester, 'Unread only');
        final Rect body = tester.getRect(find.text('Unread only'));
        final String reason = '${theme.name} on ${platform.name}';
        expect(body.left - paper.left, closeTo(25, 1), reason: reason);
        expect(body.top - paper.top, closeTo(height + 24, 1.5), reason: reason);
        expect(
          tester.getCenter(find.text('Filters')).dy,
          closeTo(tester.getCenter(find.byType(PanelClose)).dy, 1),
          reason: reason,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a drawer takes the width of its theme', (
    WidgetTester tester,
  ) async {
    _size(tester, const Size(1200, 800));
    for (final (a.ArcaneTheme theme, double width) in <(a.ArcaneTheme, double)>[
      (a.ArcaneTheme.minimalism, 360),
      (a.ArcaneTheme.neon, 400),
    ]) {
      await show(
        tester,
        theme,
        a.ArcaneDrawer.left(
          isOpen: true,
          onClose: () {},
          child: const a.Text('Unread only'),
        ),
      );
      final Rect paper = _paperOver(tester, 'Unread only');
      expect(paper.width, width, reason: theme.name);
    }
  });

  testWidgets('a heading in a drawer keeps its own type', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      a.ArcaneTheme.studio,
      a.ArcaneTheme.neubrutalism,
    ]) {
      await show(
        tester,
        theme,
        a.Collection(
          children: <a.Widget>[
            const a.Text.heading3('Filters'),
            a.ArcaneDrawer.left(
              isOpen: true,
              header: const a.Text.heading3('Sorting'),
              onClose: () {},
              child: const a.Text('Unread only'),
            ),
          ],
        ),
      );
      final TextStyle page = tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.text('Filters', skipOffstage: false),
              matching: find.byType(RichText, skipOffstage: false),
            ),
          )
          .text
          .style!;
      final TextStyle title = tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.text('Sorting'),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      expect(title.fontSize, page.fontSize, reason: theme.name);
      expect(title.fontWeight, page.fontWeight, reason: theme.name);
    }
  });

  testWidgets('a NeuComic drawer sets its title and content as the web does', (
    WidgetTester tester,
  ) async {
    _size(tester, const Size(1200, 800));
    await show(
      tester,
      a.ArcaneTheme.neuComic,
      a.ArcaneDrawer.left(
        isOpen: true,
        header: const a.Text.heading3('Filters'),
        onClose: () {},
        child: const a.ArcaneCheckbox(
          label: 'Unread only',
          checked: true,
          onChanged: null,
        ),
      ),
    );
    final double top = _paperOver(tester, 'Unread only').top;
    final double title = tester.getCenter(find.text('Filters')).dy - top;
    final double row = tester.getCenter(find.text('Unread only')).dy - top;
    expect(title, closeTo(44, 2));
    expect(row, closeTo(105.4, 3));
  });

  testWidgets('a character sheet keeps the side room of the page', (
    WidgetTester tester,
  ) async {
    for (final double width in <double>[390, 1200]) {
      _size(tester, Size(width, 800));
      await show(
        tester,
        a.ArcaneTheme.ascii,
        a.ArcaneSheet.bottom(
          isOpen: true,
          title: 'Filters',
          onClose: () {},
          child: const a.Text('Unread only'),
        ),
      );
      expect(tester.getTopLeft(find.text('Unread only')).dx, 24);
    }
  });

  testWidgets('NeuComic actions fill the frame of a dialog on a phone', (
    WidgetTester tester,
  ) async {
    Future<(Rect, Rect, Rect)> lay(double width, List<String> labels) async {
      _size(tester, Size(width, 800));
      await show(
        tester,
        a.ArcaneTheme.neuComic,
        a.ArcaneDialog(
          isOpen: true,
          title: 'Rename',
          onClose: () {},
          child: const a.Text('Pick a name that says what the list holds.'),
          actions: <a.Widget>[
            for (final String label in labels)
              a.Button(label: label, onPressed: () {}),
          ],
        ),
      );
      Rect button(String label) =>
          tester.getRect(find.widgetWithText(FilledButton, label));
      return (
        _paperOver(tester, 'Rename'),
        button(labels.first),
        button(labels.last),
      );
    }

    final (Rect paper, Rect cancel, Rect save) = await lay(390, <String>[
      'Cancel',
      'Save the list',
    ]);
    expect(cancel.left - paper.left, closeTo(paper.right - save.right, 1));
    expect(save.left - cancel.right, closeTo(10, .5));
    expect(save.width, greaterThan(cancel.width));

    final (Rect frame, Rect first, Rect last) = await lay(390, <String>[
      'Move to another shelf',
      'Delete the whole list',
    ]);
    expect(last.top, greaterThan(first.bottom));
    expect(first.width, closeTo(last.width, .5));
    expect(first.width, greaterThan(frame.width - 60));

    final (Rect wide, Rect left, _) = await lay(1200, <String>[
      'Cancel',
      'Save',
    ]);
    expect(left.left - wide.left, greaterThan(100));
  });
}
