import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/even_grid.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/panel_hits.dart';
import 'package:arcane_ui_flutter/src/trailing_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

final List<a.ArcaneTheme> families = <a.ArcaneTheme>[
  bare(null),
  ...a.ArcaneTheme.presets,
];

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a single radio is as wide as its label', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in families) {
      await show(
        tester,
        theme,
        a.Collection(
          children: <a.Widget>[
            a.ArcaneRadio(label: 'Alone', selected: true, onSelected: () {}),
            a.Row(
              spacing: 16,
              children: <a.Widget>[
                a.ArcaneRadio(label: 'Left', selected: true, onSelected: () {}),
                a.ArcaneRadio(
                  label: 'Right',
                  selected: false,
                  onSelected: () {},
                ),
              ],
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull, reason: theme.name);
      final Finder radios = find.byType(RadioListTile<int>);
      expect(
        tester.getSize(radios.first).width,
        lessThan(160),
        reason: theme.name,
      );
      expect(
        tester.getRect(radios.at(2)).left,
        greaterThan(tester.getRect(radios.at(1)).right),
        reason: theme.name,
      );
    }
  });

  testWidgets('cards in one row of a grid share its height', (
    WidgetTester tester,
  ) async {
    const List<a.Widget> cards = <a.Widget>[
      a.Card(fillWidth: true, child: a.Text('Short')),
      a.Card(
        fillWidth: true,
        child: a.Collection(
          children: <a.Widget>[a.Text('One'), a.Text('Two'), a.Text('Three')],
        ),
      ),
      a.Card(fillWidth: true, child: a.Text('Next')),
    ];
    for (final a.ArcaneTheme theme in families) {
      for (final a.Widget grid in const <a.Widget>[
        a.Carpet(minItemWidth: 260, gap: 16, children: cards),
        a.ResponsiveGrid(
          columns: a.Adaptive<int>(compact: 2),
          spacing: 16,
          children: cards,
        ),
      ]) {
        await show(tester, theme, a.SizedBox(width: 600, child: grid));
        final List<Rect> boxes = <Rect>[
          for (final RenderBox child
              in tester
                  .renderObject<RenderEvenGrid>(find.byType(EvenGrid))
                  .getChildrenAsList())
            child.localToGlobal(Offset.zero) & child.size,
        ];
        final Rect low = boxes[0], high = boxes[1];
        expect(low.height, high.height, reason: theme.name);
        expect(boxes[2].height, lessThan(high.height), reason: theme.name);
        // The frame of the low card has to reach the same line.
        final Picture picture = await photograph(tester);
        Picture foot(Rect box) => picture.crop(
          Rect.fromLTRB(box.left, box.bottom - 6, box.left + 40, box.bottom),
        );
        expect(foot(low) == foot(high), isTrue, reason: theme.name);
      }
    }
  });

  testWidgets('a card in a taller row keeps its words at the top', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in families) {
      Future<double> drop(List<a.Widget> cards) async {
        await show(
          tester,
          theme,
          a.ResponsiveGrid(
            columns: const a.Adaptive<int>(compact: 2),
            children: cards,
          ),
        );
        return tester.getTopLeft(find.textContaining('Terminal')).dy -
            tester.getTopLeft(find.byType(EvenGrid)).dy;
      }

      final a.Widget card = a.IconCard(
        title: 'Terminal',
        icon: a.ArcaneIcon.terminal(),
        onTap: () {},
      );
      final double alone = await drop(<a.Widget>[card]);
      expect(
        await drop(<a.Widget>[
          card,
          const a.SizedBox(height: 300, child: a.Text('Tall')),
        ]),
        closeTo(alone, .01),
        reason: theme.name,
      );
    }
  });

  testWidgets('names in a key and value table keep the size of the text', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in families) {
      await show(
        tester,
        theme,
        a.KeyValueTable(
          rows: <a.KeyValueRow>[a.KeyValueRow.text('Title', 'Walden')],
        ),
      );
      final a.ButtonStyleId? style = theme.colors.roles == null
          ? null
          : theme.controls.buttonStyle;
      if (style
          case null ||
              a.ButtonStyleId.arcane ||
              a.ButtonStyleId.neucomic ||
              a.ButtonStyleId.knowledgeBase) {
        double size(String words) => tester
            .widget<RichText>(
              find.byWidgetPredicate(
                (Widget part) =>
                    part is RichText && part.text.toPlainText() == words,
              ),
            )
            .text
            .style!
            .fontSize!;
        expect(size('Title'), size('Walden'), reason: theme.name);
      }
    }
  });

  testWidgets('tabs in a disabled field set are out of use', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in families) {
      int moves = 0;
      a.Widget set(bool disabled) => a.ArcaneFieldSet(
        disabled: disabled,
        children: <a.Widget>[
          a.ArcaneTabBar(
            label: 'Lists',
            selectedIndex: 0,
            onChanged: (int _) => moves++,
            tabs: const <a.ArcaneTabBarItem>[
              a.ArcaneTabBarItem(label: 'First'),
              a.ArcaneTabBarItem(label: 'Second'),
            ],
          ),
        ],
      );
      await show(tester, theme, set(false));
      final Picture open = await photograph(tester);
      await show(tester, theme, set(true));
      await tester.tap(find.text('Second'), warnIfMissed: false);
      expect(moves, 0, reason: theme.name);
      expect(await photograph(tester) == open, isFalse, reason: theme.name);
    }
  });

  testWidgets('a link without a handler keeps the look of a link', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in families) {
      TextStyle style(String words) => tester
          .widget<RichText>(
            find.byWidgetPredicate(
              (Widget part) =>
                  part is RichText && part.text.toPlainText() == words,
            ),
          )
          .text
          .style!;
      const String text = 'Read the [guide](/guide) first.';
      await show(tester, theme, a.Markdown(text, onNavigate: (Uri _) {}));
      final TextStyle live = style('guide');
      await show(tester, theme, const a.Markdown(text));
      expect(style('guide').color, live.color, reason: theme.name);
      expect(
        style('guide').decoration,
        TextDecoration.underline,
        reason: theme.name,
      );
    }
  });

  testWidgets('one link in a paragraph is announced by its own words', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in families) {
      for (final ValueChanged<Uri>? open in <ValueChanged<Uri>?>[
        (Uri _) {},
        null,
      ]) {
        await show(
          tester,
          theme,
          a.Markdown('Read the [guide](/guide) first.', onNavigate: open),
        );
        final List<SemanticsNode> links = <SemanticsNode>[];
        final StringBuffer rest = StringBuffer();
        void walk(SemanticsNode node) {
          node.flagsCollection.isLink
              ? links.add(node)
              : rest.write(node.label);
          node.visitChildren((SemanticsNode child) {
            walk(child);
            return true;
          });
        }

        walk(tester.semantics.find(find.byKey(stage)));
        expect(links.single.label, 'guide', reason: theme.name);
        expect('$rest', contains('Read the'), reason: theme.name);
      }
    }
  });

  testWidgets('a narrow table keeps its words whole', (
    WidgetTester tester,
  ) async {
    _page(tester, 320);
    for (final a.ArcaneTheme theme in families) {
      await show(
        tester,
        theme,
        const a.StaticTable(
          headers: <String>['Package', 'Purpose'],
          rows: <List<a.Widget>>[
            <a.Widget>[
              a.Text.code('arcane_ui_flutter'),
              a.Text('Draws the shared widgets in a Flutter application'),
            ],
            <a.Widget>[
              a.Text.code('arcane_ui'),
              a.Text('Holds the shared widgets'),
            ],
          ],
        ),
      );
      expect(tester.takeException(), isNull, reason: theme.name);
      expect(_lines(tester, 'arcane_ui_flutter'), 1, reason: theme.name);
      // Words of the second column break between them, not inside.
      final RenderParagraph text = _paragraph(
        tester,
        'Draws the shared widgets in a Flutter application',
      );
      expect(
        text.size.width,
        greaterThanOrEqualTo(text.getMinIntrinsicWidth(double.infinity)),
        reason: theme.name,
      );
    }
  });

  testWidgets('a long action wraps and leaves its field room to type', (
    WidgetTester tester,
  ) async {
    _page(tester, 320);
    for (final a.ArcaneTheme theme in families) {
      await show(
        tester,
        theme,
        a.ArcaneInputGroup(
          children: <a.Widget>[
            a.TextInput(value: 'Thoreau', onChanged: (String _) {}),
            a.Button(
              label: 'Send an invitation to every reader',
              onPressed: () {},
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull, reason: theme.name);
      expect(
        tester.getSize(find.byType(EditableText)).width,
        greaterThan(60),
        reason: theme.name,
      );
    }
  });

  testWidgets('a field beside its label fits a narrow page', (
    WidgetTester tester,
  ) async {
    _page(tester, 320);
    for (final a.ArcaneTheme theme in families) {
      await show(
        tester,
        theme,
        a.ArcaneFormField(
          orientation: a.FieldOrientation.horizontal,
          children: <a.Widget>[
            const a.ArcaneFieldLabel('Borrower card number'),
            a.TextInput(value: 'Thoreau', onChanged: (String _) {}),
          ],
        ),
      );
      expect(tester.takeException(), isNull, reason: theme.name);
      final Rect name = tester.getRect(find.text('Borrower card number'));
      final Rect editor = tester.getRect(find.byType(EditableText));
      expect(editor.width, greaterThan(80), reason: theme.name);
      expect(name.right, lessThan(editor.left), reason: theme.name);
    }
  });

  testWidgets('tabs that fill their bar move to a new row whole', (
    WidgetTester tester,
  ) async {
    _page(tester, 320);
    const List<String> names = <String>[
      'Overview',
      'Characters',
      'Bibliography',
      'Notes',
    ];
    for (final a.ArcaneTheme theme in families) {
      await show(
        tester,
        theme,
        a.ArcaneTabBar(
          label: 'Book',
          fill: true,
          selectedIndex: 0,
          onChanged: (int _) {},
          tabs: <a.ArcaneTabBarItem>[
            for (final String name in names) a.ArcaneTabBarItem(label: name),
          ],
        ),
      );
      expect(tester.takeException(), isNull, reason: theme.name);
      for (final String name in names) {
        expect(_lines(tester, name), 1, reason: '${theme.name} $name');
      }
    }
  });

  testWidgets('a control takes no room for fingers under a mouse', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final double face = theme
          .buttonFace(a.ButtonVariant.outline, a.ButtonSize.sm)!
          .height;
      await show(
        tester,
        theme,
        a.Collection(
          gap: 10,
          children: <a.Widget>[
            const a.Text('Above'),
            a.Button.outline(
              label: 'Small',
              size: a.ButtonSize.sm,
              onPressed: () {},
            ),
            const a.Text('Below'),
          ],
        ),
      );
      final double room =
          tester.getRect(find.text('Below')).top -
          tester.getRect(find.text('Above')).bottom;
      expect(room - 20, closeTo(face, 2), reason: theme.name);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a popover is as wide as its content within its bounds', (
    WidgetTester tester,
  ) async {
    _page(tester, 800);
    Future<double> width(a.ArcaneTheme theme, a.Widget content) async {
      await show(
        tester,
        theme,
        a.ArcanePopover(
          isOpen: true,
          trigger: const a.Text('Open'),
          content: content,
        ),
      );
      return tester.getSize(find.byType(PanelHits)).width;
    }

    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final ({double least, double most}) bounds = NativeLook.of(theme)
          .floatWidth;
      final double narrow = await width(
        theme,
        const a.Collection(
          children: <a.Widget>[a.Text('Two'), a.Text('words')],
        ),
      );
      final double wide = await width(
        theme,
        a.Collection(children: <a.Widget>[a.Text('word ' * 40)]),
      );
      expect(narrow, greaterThanOrEqualTo(bounds.least), reason: theme.name);
      expect(narrow, lessThan(300), reason: theme.name);
      expect(wide, closeTo(bounds.most, 40), reason: theme.name);
      expect(wide, lessThanOrEqualTo(bounds.most), reason: theme.name);
    }
  });

  testWidgets('a menu of a bar is as wide as the bar asks for', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await show(
        tester,
        theme,
        a.ArcaneMenubar(
          menus: <a.ArcaneMenubarMenu>[
            a.ArcaneMenubarMenu(
              label: 'File',
              items: <a.ArcaneMenuItem>[
                a.MenuItemAction(label: 'New', onSelect: () {}),
              ],
            ),
          ],
        ),
      );
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      final double row = tester
          .getSize(
            find
                .ancestor(of: find.text('New'), matching: find.byType(InkWell))
                .first,
          )
          .width;
      expect(
        row,
        inInclusiveRange(NativeLook.of(theme).menuWidth(bar: true) - 26, 220),
        reason: theme.name,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a command palette starts at its search field', (
    WidgetTester tester,
  ) async {
    _page(tester, 1200);
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      int closed = 0;
      await show(
        tester,
        theme,
        a.ArcaneCommand(
          isOpen: true,
          onClose: () => closed++,
          groups: <a.CommandGroup>[
            a.CommandGroup(
              heading: 'Lists',
              items: <a.CommandItem>[
                a.CommandItem(label: 'New list', onSelect: () {}),
              ],
            ),
          ],
        ),
      );
      expect(find.text('Search commands'), findsNothing, reason: theme.name);
      expect(
        find.text('Commands').evaluate().isNotEmpty,
        <a.ButtonStyleId>{
          a.ButtonStyleId.neucomic,
          a.ButtonStyleId.win95,
          a.ButtonStyleId.knowledgeBase,
        }.contains(theme.controls.buttonStyle),
        reason: theme.name,
      );
      final EditableText editor = tester.widget(find.byType(EditableText));
      expect(editor.focusNode.hasFocus, isTrue, reason: theme.name);
      expect(
        tester.getSemantics(find.byType(EditableText)).label,
        startsWith('Search commands'),
        reason: theme.name,
      );
      await tester.tap(find.bySemanticsLabel('Close').last);
      expect(closed, 1, reason: theme.name);
    }
  });

  testWidgets('a link below its message keeps a target for a finger', (
    WidgetTester tester,
  ) async {
    _page(tester, 320);
    for (final a.ButtonStyleId style in <a.ButtonStyleId>[
      a.ButtonStyleId.studio,
      a.ButtonStyleId.shadcn,
      a.ButtonStyleId.neon,
    ]) {
      final a.ArcaneTheme theme = a.ArcaneTheme.presets.firstWhere(
        (a.ArcaneTheme theme) => theme.controls.buttonStyle == style,
      );
      int taps = 0;
      await show(
        tester,
        theme,
        a.ArcaneInlineHeroBanner(
          message: 'Ten themes share one set of widgets',
          ctaText: 'See themes',
          dismissible: false,
          onCtaClick: () => taps++,
        ),
      );
      final Rect group = tester.getRect(find.byType(TrailingLink));
      final Rect message = tester.getRect(
        find.text('Ten themes share one set of widgets'),
      );
      final Rect link = tester.getRect(find.text('See themes'));
      expect(
        link.top,
        greaterThanOrEqualTo(message.bottom),
        reason: style.name,
      );
      expect(
        group.height,
        lessThan(
          message.height +
              theme.buttonFace(a.ButtonVariant.link, a.ButtonSize.md)!.height +
              12,
        ),
        reason: style.name,
      );
      for (final double rise in <double>[2, 22, 42]) {
        await tester.tapAt(Offset(link.center.dx, group.bottom - rise));
      }
      expect(taps, 3, reason: style.name);
    }
  });

  testWidgets('check boxes with a note keep one distance', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in families) {
      await show(
        tester,
        theme,
        a.Collection(
          children: <a.Widget>[
            for (final String title in <String>['Dracula', 'Walden', 'Emma'])
              a.ArcaneCheckbox(
                label: title,
                description: 'Chapters',
                checked: false,
                onChanged: (bool _) {},
              ),
          ],
        ),
      );
      double top(String title) => tester.getRect(find.text(title)).top;
      expect(
        top('Walden') - top('Dracula'),
        closeTo(top('Emma') - top('Walden'), 1),
        reason: theme.name,
      );
    }
  });

  testWidgets('radios in a row are as wide as their labels', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final a.ArcaneTheme theme in families) {
      await show(
        tester,
        theme,
        a.ArcaneRadioGroup<int>(
          layout: a.RadioGroupLayout.horizontal,
          value: 0,
          options: <a.RadioOption<int>>[
            for (final (int i, String label) in <String>[
              'Title',
              'Author',
              'Year',
            ].indexed)
              a.RadioOption<int>(value: i, label: label),
          ],
          onChanged: (int _) {},
        ),
      );
      expect(
        <double>{
          for (final String label in <String>['Title', 'Author', 'Year'])
            tester.getCenter(find.text(label)).dy.roundToDouble(),
        },
        hasLength(1),
        reason: theme.name,
      );
    }
  });

  testWidgets('names beside values take the type of their theme', (
    WidgetTester tester,
  ) async {
    for (final (a.ArcaneTheme theme, double size, FontWeight weight)
        in <(a.ArcaneTheme, double, FontWeight)>[
          (a.ArcaneTheme.neubrutalism, 14, FontWeight.w700),
          (a.ArcaneTheme.win95, 14, FontWeight.w400),
          (a.ArcaneTheme.neuComic, 16, FontWeight.w600),
        ]) {
      await show(
        tester,
        theme,
        a.KeyValueTable(
          rows: <a.KeyValueRow>[a.KeyValueRow.text('Title', 'Walden')],
        ),
      );
      final TextStyle style = tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.text('Title'),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      expect(style.fontSize, size, reason: theme.name);
      expect(style.fontWeight, weight, reason: theme.name);
    }
  });

  testWidgets('a disabled tab and toggle fade alike', (
    WidgetTester tester,
  ) async {
    double strength(String words) {
      final double opacity = tester
          .widgetList<Opacity>(
            find.ancestor(of: find.text(words), matching: find.byType(Opacity)),
          )
          .fold(1, (double all, Opacity layer) => all * layer.opacity);
      final TextStyle style = tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(words),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      return opacity * style.color!.a;
    }

    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final a.ButtonStyleId style = theme.controls.buttonStyle;
      // Both of these change the ink, and Neubrutalism does in its tabs.
      if (style == a.ButtonStyleId.ascii || style == a.ButtonStyleId.win95) {
        continue;
      }
      await show(
        tester,
        theme,
        a.Collection(
          children: <a.Widget>[
            const a.ArcaneToggleButton(
              label: 'Bold',
              value: false,
              disabled: true,
            ),
            a.ArcaneTabBar(
              label: 'Lists',
              selectedIndex: 0,
              onChanged: (int _) {},
              tabs: const <a.ArcaneTabBarItem>[
                a.ArcaneTabBarItem(label: 'First'),
                a.ArcaneTabBarItem(label: 'Second', disabled: true),
              ],
            ),
          ],
        ),
      );
      expect(strength('Bold'), closeTo(.6, .01), reason: theme.name);
      if (style != a.ButtonStyleId.neubrutalism) {
        expect(strength('Second'), closeTo(.6, .01), reason: theme.name);
      }
    }
  });
}

void _page(WidgetTester tester, double width) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
}

RenderParagraph _paragraph(WidgetTester tester, String words) =>
    tester.renderObject<RenderParagraph>(
      find.byWidgetPredicate(
        (Widget part) =>
            part is RichText &&
            part.text.toPlainText().toLowerCase() == words.toLowerCase(),
      ),
    );

int _lines(WidgetTester tester, String words) => _paragraph(tester, words)
    .getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: words.length),
    )
    .map((TextBox box) => box.top.round())
    .toSet()
    .length;
