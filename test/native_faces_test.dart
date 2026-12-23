import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/press_target.dart';
import 'package:arcane_ui_flutter/src/scene.dart' show NativeFrame;
import 'package:arcane_ui_flutter/src/whole_words.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoDesktopTextSelectionToolbar, CupertinoTextSelectionToolbar;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

void _noop([Object? _]) {}

a.ArcaneTheme get _win95 => presets['Win95 light']!;

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadThemeFonts);

  final TargetPlatformVariant mac = TargetPlatformVariant.only(
    TargetPlatform.macOS,
  );

  testWidgets('commands line up like the rows of a menu', (tester) async {
    for (final a.ArcaneTheme theme in presets.values) {
      final List<String> ran = <String>[];
      await show(
        tester,
        theme,
        a.ArcaneCommand(
          isOpen: true,
          onClose: _noop,
          groups: <a.CommandGroup>[
            a.CommandGroup(
              heading: 'Lists',
              items: <a.CommandItem>[
                a.CommandItem(
                  label: 'New list',
                  shortcut: 'Ctrl+N',
                  onSelect: () => ran.add('new'),
                ),
                a.CommandItem(
                  label: 'Merge the lists',
                  disabled: true,
                  onSelect: () => ran.add('merge'),
                ),
                a.CommandItem(
                  label: 'Export',
                  shortcut: 'Ctrl+E',
                  onSelect: () => ran.add('export'),
                ),
              ],
            ),
          ],
        ),
      );
      final Rect first = tester.getRect(find.text('New list'));
      final Rect locked = tester.getRect(find.text('Merge the lists'));
      final Rect last = tester.getRect(find.text('Export'));
      expect(locked.left, closeTo(first.left, .1), reason: theme.name);
      expect(last.left, closeTo(first.left, .1), reason: theme.name);
      expect(
        tester.getRect(find.text('Ctrl+N')).right,
        closeTo(tester.getRect(find.text('Ctrl+E')).right, .1),
        reason: theme.name,
      );
      await tester.tap(find.text('Merge the lists'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(ran, isEmpty, reason: theme.name);
      await tester.tap(find.byType(EditableText));
      await _key(tester, LogicalKeyboardKey.arrowDown);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(ran, <String>['export'], reason: theme.name);
    }
  });

  testWidgets('a header text becomes the title of the panel', (tester) async {
    for (final a.ArcaneTheme theme in presets.values) {
      await show(
        tester,
        theme,
        const a.ArcaneDrawer.right(
          isOpen: true,
          onClose: _noop,
          header: a.Text.heading3('Filters'),
          child: a.Text('Genre'),
        ),
      );
      final Rect title = tester.getRect(find.text('Filters'));
      final Rect close = tester.getRect(
        find.byWidgetPredicate(
          (Widget w) => w is PressTarget && w.label == 'Close',
        ),
      );
      expect(
        title.center.dy,
        inInclusiveRange(close.top, close.bottom),
        reason: theme.name,
      );
    }
  });

  testWidgets('a caption stays inside its option', (tester) async {
    for (final a.ArcaneTheme theme in presets.values) {
      await show(
        tester,
        theme,
        a.Align(
          alignment: a.Alignment.topCenter,
          child: a.ArcaneCombobox<int>(
            placeholder: 'Shelf',
            options: const <a.ComboboxOption<int>>[
              a.ComboboxOption<int>(
                value: 1,
                label: 'Poetry',
                description: 'Second floor',
              ),
              a.ComboboxOption<int>(value: 2, label: 'Drama'),
            ],
            onChanged: _noop,
          ),
        ),
      );
      await tester.tap(find.text('Shelf'));
      await tester.pumpAndSettle();
      final Rect label = tester.getRect(find.text('Poetry'));
      final Rect caption = tester.getRect(find.text('Second floor'));
      final Rect next = tester.getRect(find.text('Drama'));
      expect(caption.top, greaterThanOrEqualTo(label.bottom - 1));
      expect(caption.bottom, lessThan(next.top + .1), reason: theme.name);
      expect(caption.left, closeTo(label.left, .1), reason: theme.name);
    }
  });

  testWidgets('a date is picked in the calendar of the theme', (tester) async {
    for (final a.ArcaneTheme theme in presets.values) {
      final List<DateTime> picked = <DateTime>[];
      await show(
        tester,
        theme,
        a.DatePicker(
          label: 'Return by',
          value: DateTime(2026, 4, 24),
          onChanged: picked.add,
        ),
      );
      await tester.tap(find.textContaining('24'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);
      await tester.tap(find.bySemanticsLabel(RegExp('^Apr 16, 2026')));
      await tester.pumpAndSettle();
      expect(picked, <DateTime>[DateTime(2026, 4, 16)], reason: theme.name);
    }
  });

  testWidgets(
    'selected text and its menu belong to the theme',
    (tester) async {
      final bool mouse = defaultTargetPlatform == TargetPlatform.macOS;
      for (final a.ArcaneTheme theme in presets.values) {
        await show(
          tester,
          theme,
          const a.TextInput(label: 'Title', value: 'Walden'),
        );
        final NativeLook look = NativeLook.of(theme);
        final Rect field = tester.getRect(find.byType(EditableText));
        final Offset word = field.centerLeft + const Offset(12, 0);
        if (mouse) {
          await tester.tapAt(
            word,
            buttons: kSecondaryMouseButton,
            kind: PointerDeviceKind.mouse,
          );
        } else {
          await tester.tapAt(word);
          await tester.pump(const Duration(milliseconds: 60));
          await tester.tapAt(word);
        }
        await tester.pumpAndSettle();
        expect(find.byType(TextSelectionToolbar), findsNothing);
        expect(find.byType(CupertinoTextSelectionToolbar), findsNothing);
        expect(find.byType(DesktopTextSelectionToolbar), findsNothing);
        expect(find.byType(CupertinoDesktopTextSelectionToolbar), findsNothing);
        final Finder copy = find.byWidgetPredicate(
          (Widget w) => w is PressTarget && w.label == 'Copy',
        );
        expect(copy, findsOneWidget, reason: theme.name);
        expect(
          tester
              .widget<PaperSurface>(
                find.ancestor(of: copy, matching: find.byType(PaperSurface)),
              )
              .paper
              .fill,
          look.paper(PaperKind.context).fill,
          reason: theme.name,
        );
        if (!mouse) {
          final Picture picture = await photograph(tester);
          expect(
            picture.colors(field.inflate(24)),
            contains(look.caret.handle.toARGB32()),
            reason: theme.name,
          );
        }
        await tester.tap(copy);
        await tester.pumpAndSettle();
        expect(copy, findsNothing, reason: theme.name);
      }
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('Win95 scrolls with the buttons of its bar', (tester) async {
    await show(
      tester,
      _win95,
      a.Collection(
        children: <a.Widget>[for (int i = 0; i < 60; i++) a.Text('Chapter $i')],
      ),
    );
    final ScrollableState page = tester.state(find.byType(Scrollable).first);
    final Rect view = tester.getRect(find.byType(Scrollable).first);
    final double thickness = NativeLook.of(_win95).scrollbar.thickness;
    final Offset down = Offset(
      view.right - thickness / 2,
      view.bottom - thickness / 2,
    );
    await tester.tapAt(down);
    await tester.tapAt(down);
    await tester.pumpAndSettle();
    expect(page.position.pixels, 96);
    await tester.tapAt(Offset(down.dx, view.top + thickness / 2));
    await tester.pumpAndSettle();
    expect(page.position.pixels, 48);
  }, variant: mac);

  testWidgets('a scrolled page stays through a change of theme', (
    tester,
  ) async {
    ScrollPosition? before;
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      ...presets.values,
      ...presets.values.toList().reversed,
    ]) {
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.Screen(
              child: a.Collection(
                children: <a.Widget>[
                  for (int i = 0; i < 60; i++) a.Text('Chapter $i'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: theme.name);
      final ScrollableState page = tester.state(find.byType(Scrollable).first);
      if (before == null) page.position.jumpTo(240);
      expect(page.position.pixels, 240, reason: theme.name);
      before = page.position;
    }
  }, variant: mac);

  testWidgets('waiting moves, or rests without motion', (tester) async {
    for (final a.ButtonStyleId style in a.ButtonStyleId.values) {
      final a.ArcaneTheme theme = bare(style);
      Future<Picture> frame(Duration time) async {
        await tester.pump(time);
        return photograph(tester);
      }

      Future<void> mount({required bool still}) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(800, 600),
              disableAnimations: still,
            ),
            child: RepaintBoundary(
              key: stage,
              child: app(
                theme,
                const a.ArcaneProgressBar(
                  value: 0,
                  label: 'Syncing',
                  indeterminate: true,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
      }

      await mount(still: true);
      final Picture rest = await photograph(tester);
      expect(await frame(const Duration(milliseconds: 400)), rest);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: style.name);
      await mount(still: false);
      final Picture first = await photograph(tester);
      expect(
        await frame(const Duration(milliseconds: 400)),
        // Studio sets busy work in blocks that never move.
        style == a.ButtonStyleId.studio ? first : isNot(first),
        reason: style.name,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a long word keeps in one piece', (tester) async {
    Future<Rect> lay(double width, {double align = 0}) {
      const TextStyle style = TextStyle(fontSize: 10);
      return tester
          .pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: SizedBox(
                  key: stage,
                  width: width,
                  child: WholeWords(
                    align: align,
                    child: const Text('ten squares', style: style),
                  ),
                ),
              ),
            ),
          )
          .then((_) {
            final Rect box = tester.getRect(find.byKey(stage));
            return tester.getRect(find.byType(Text)).shift(-box.topLeft);
          });
    }

    Matcher near(Rect value) => rectMoreOrLessEquals(value, epsilon: .02);
    // Test glyphs are squares of the font size, so the long word is 70 px.
    expect(await lay(110), near(const Rect.fromLTWH(0, 0, 110, 10)));
    expect(await lay(70), near(const Rect.fromLTWH(0, 0, 70, 20)));
    expect(await lay(60), near(const Rect.fromLTWH(0, 0, 70, 20)));
    expect(await lay(60, align: .5), near(const Rect.fromLTWH(-5, 0, 70, 20)));
    // More than the padding around it can take: let it break.
    expect((await lay(50)).height, greaterThan(20));
  });

  testWidgets('a title takes the step its column has room for', (tester) async {
    // Test glyphs are squares of the font size.
    Future<Size> lay(
      double column,
      String words, {
      double size = 72,
      bool fixed = false,
      double textScale = 1,
    }) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: column,
                child: WholeWords(
                  heading: (size: size, fixed: fixed),
                  child: Text(words, style: TextStyle(fontSize: size)),
                ),
              ),
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(WholeWords));
    }

    expect((await lay(600, 'Emma')).height, 72);
    expect((await lay(358, 'Emma')).height, closeTo(40, .01));
    expect((await lay(358, 'Emma', size: 56)).height, closeTo(36, .01));
    expect((await lay(358, 'Emma', fixed: true)).height, 72);
    expect((await lay(200, 'Emma', fixed: true)).height, closeTo(48, .01));
    expect((await lay(120, 'Persuasion', size: 24)).height, closeTo(40, .01));
    // At the last step a few pixels run into the padding.
    expect((await lay(190, 'Persuasion', size: 24)).height, closeTo(20, .01));
    // Twice the text leaves half the column.
    final Size large = await lay(600, 'Emma', textScale: 2);
    expect(large.height, closeTo(80, .01));
    // Lines fill the column at the smaller step.
    expect((await lay(358, 'Emma Emma Emma')).height, closeTo(120, .01));
    expect((await lay(358, 'Em Em Em')).height, closeTo(40, .01));
  });

  testWidgets('a dialog title steps down before a word breaks', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<RenderParagraph> title(a.ArcaneTheme theme, String words) async {
      await show(
        tester,
        theme,
        a.ArcaneDialog(
          isOpen: true,
          title: words,
          onClose: () {},
          child: const a.Text('Emma'),
        ),
      );
      return tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(words), matching: find.byType(RichText)),
      );
    }

    for (final a.ArcaneTheme theme in presets.values) {
      final RenderParagraph short = await title(theme, 'M');
      final double line = short.size.height;
      final double column = short.constraints.maxWidth;
      final double letter = short.getMaxIntrinsicWidth(double.infinity);
      final double size = NativeLook.of(theme).panel.title.fontSize!;
      // The longest word that fits the column at 20 pixels.
      final String word =
          'M' * (column / letter * (size > 20 ? size / 20 : 1)).floor();
      expect(
        (await title(theme, word)).size.height,
        line,
        reason: '${theme.name} $word',
      );
      expect(
        (await title(theme, 'Commands')).size.height,
        line,
        reason: theme.name,
      );
    }
  });

  testWidgets('a frame of characters keeps clear of its content', (
    tester,
  ) async {
    await show(
      tester,
      presets['Ascii light']!,
      const a.Collection(
        gap: 24,
        children: <a.Widget>[
          a.Card(
            padding: a.EdgeInsets.all(0),
            child: a.Container(height: 60, color: a.Color(0xffff00ff)),
          ),
          a.AsciiFrame(
            style: a.AsciiFrameStyle.single,
            child: a.Text('Walden'),
          ),
        ],
      ),
    );
    final Picture picture = await photograph(tester);
    final Set<int> rows = <int>{}, columns = <int>{};
    for (int y = 0; y < picture.height; y++) {
      for (int x = 0; x < picture.width; x++) {
        if (picture.at(x, y) != 0xffff00ff) continue;
        rows.add(y);
        columns.add(x);
      }
    }
    expect(rows.length, 60);
    // The screen has a gutter of 24 on both sides.
    expect(columns.length, 800 - 48 - 20);
    final Finder frame = find.byType(NativeFrame);
    expect(tester.getSize(frame).width, 800 - 48);
    expect(
      tester
          .getSize(
            find
                .descendant(of: frame, matching: find.byType(CustomPaint))
                .first,
          )
          .width,
      800 - 48,
    );
  });

  testWidgets('a word fits a box of its own width', (tester) async {
    const Text title = Text(
      'Component gallery',
      style: TextStyle(
        fontFamily: 'ArcaneCells',
        fontSize: 29.4,
        letterSpacing: -1.8,
      ),
    );
    Future<RenderParagraph> lay(double width) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: width,
              child: const WholeWords(
                heading: (size: 29.4, fixed: true),
                child: title,
              ),
            ),
          ),
        ),
      );
      return tester.renderObject(find.byType(RichText));
    }

    final double word = (await lay(400)).getMinIntrinsicWidth(double.infinity);
    for (final double width in <double>[word + 1, word, word - 1]) {
      final RenderParagraph text = await lay(width);
      expect(
        text.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 9),
        ),
        hasLength(1),
        reason: '$width',
      );
    }
  });

  testWidgets('a title never breaks inside a word', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final a.ArcaneTheme theme in presets.values) {
      await show(tester, theme, const a.Text.pageTitle('Component gallery'));
      final RenderParagraph title = tester.renderObject(
        find.descendant(
          of: find.textContaining(RegExp('gallery', caseSensitive: false)),
          matching: find.byType(RichText),
        ),
      );
      expect(
        title.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 9),
        ),
        hasLength(1),
        reason: theme.name,
      );
    }
  });

  testWidgets('entries of a contents list start at one edge', (tester) async {
    for (final a.ArcaneTheme theme in presets.values) {
      await show(
        tester,
        theme,
        a.ArcaneToc(
          onNavigate: _noop,
          entries: <a.TocEntry>[
            a.TocEntry(id: 'shelves', text: 'Shelves', depth: 1),
            a.TocEntry(id: 'borrowing', text: 'Borrowing a book', depth: 1),
          ],
        ),
      );
      double start(String entry) => tester
          .getRect(find.textContaining(RegExp(entry, caseSensitive: false)))
          .left;
      expect(
        start('Borrowing a book'),
        closeTo(start('Shelves'), .1),
        reason: theme.name,
      );
    }
  }, variant: mac);
}
