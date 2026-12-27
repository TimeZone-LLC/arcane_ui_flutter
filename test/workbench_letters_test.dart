import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart';
import 'package:arcane_ui_flutter/testing.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart'
    show
        EditableText,
        Focus,
        InlineSpan,
        Opacity,
        Rect,
        RichText,
        Size,
        TextScaler,
        TextSpan;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

final a.ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// The size of the letters of every control on the page.
Map<String, double> _letters(WidgetTester tester) {
  final Map<String, double> found = <String, double>{};
  for (final RichText text in tester.widgetList<RichText>(
    find.byType(RichText),
  )) {
    double? size = text.text.style?.fontSize;
    text.text.visitChildren((InlineSpan span) {
      if (span is TextSpan && span.text != null) {
        size = span.style?.fontSize ?? size;
      }
      return true;
    });
    final String words = text.text.toPlainText();
    if (words.contains(RegExp('[A-Za-z0-9]'))) {
      found[words] = text.textScaler.scale(size!);
    }
  }
  for (final EditableText text in tester.widgetList<EditableText>(
    find.byType(EditableText),
  )) {
    found[text.controller.text] = (text.textScaler ?? TextScaler.noScaling)
        .scale(text.style.fontSize!);
  }
  return found;
}

/// How wide every text in a box is.
Map<String, double> _widths(WidgetTester tester) => <String, double>{
  for (final PlacedBox box in styledBoxesIn(tester.binding.rootElement!))
    if (box case PlacedBox(:final String text, :final Rect rect)
        when text.contains(RegExp('[A-Za-z0-9]')))
      text: rect.width,
};

void _nothing([Object? _]) {}

class _Live extends a.StatefulWidget {
  const _Live(this.build);
  final a.Widget Function() build;

  @override
  a.State<_Live> createState() => _LiveState();
}

late void Function(a.VoidCallback change) _set;

class _LiveState extends a.State<_Live> {
  @override
  a.Widget build(a.BuildContext context) {
    _set = setState;
    return widget.build();
  }
}

void main() {
  setUpAll(loadThemeFonts);

  Future<void> show(
    WidgetTester tester,
    a.Widget Function() build, {
    Size size = const Size(800, 900),
  }) async {
    await pumpPage(
      tester,
      WorkPage(theme: _theme, child: _Live(build)),
      size: size,
    );
    await tester.pumpAndSettle();
  }

  Future<void> on(TargetPlatform platform, Future<void> Function() body) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await body();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  // The first one, as what lies over the page keeps the platform of the
  // first test of a file.
  testWidgets(
    'options have the letters of their field under a finger',
    (WidgetTester tester) => on(TargetPlatform.android, () async {
      await show(
        tester,
        () => a.StyledBox(
          children: <a.Widget>[
            const a.ArcaneSelect(
              options: <a.ArcaneSelectOption>[
                a.ArcaneSelectOption(label: 'Lobby', value: 'lobby'),
                a.ArcaneSelectOption(label: 'Arena', value: 'arena'),
              ],
              value: 'lobby',
              onChanged: _nothing,
            ),
            const a.ArcaneCombobox<int>(
              options: <a.ComboboxOption<int>>[
                a.ComboboxOption<int>(value: 0, label: 'English'),
                a.ComboboxOption<int>(value: 1, label: 'German'),
              ],
              value: 0,
              onChanged: _nothing,
            ),
            const a.StyledBox(
              styles: <a.BoxStyle>[a.BoxStyle(fontSize: a.Length.px(16))],
              children: <a.Widget>[a.TextRun('gold')],
            ),
            WorkSuggest<int>(
              label: 'Tags',
              word: 'g',
              matches: const <WorkMatch<int>>[WorkMatch<int>(0, 'gold')],
              onChosen: _nothing,
              builder: (a.KeyHandler onKey, a.BoxSemantics semantics) =>
                  WorkText(
                    id: 'suggest',
                    value: 'gold',
                    onKey: onKey,
                    semantics: semantics,
                    onChanged: _nothing,
                  ),
            ),
          ],
        ),
      );
      for (final (String chosen, String other) in <(String, String)>[
        ('Lobby', 'Arena'),
        ('English', 'German'),
      ]) {
        expect(_letters(tester)[chosen], 16);
        await tester.tap(find.text(chosen));
        await tester.pumpAndSettle();
        expect(_letters(tester)[other], 16, reason: other);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text(other), findsNothing);
      }
      await tester.tap(find.byType(EditableText).last);
      await tester.pumpAndSettle();
      final List<double> widths = <double>[
        for (final PlacedBox box in styledBoxesIn(tester.binding.rootElement!))
          if (box.text == 'gold') box.rect!.width,
      ];
      expect(widths, hasLength(2));
      expect(widths.first, closeTo(widths.last, .1));
    }),
  );

  testWidgets(
    'the letters of the kit follow the text size of the reader',
    (WidgetTester tester) => on(TargetPlatform.linux, () async {
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      a.Widget page() => a.StyledBox(
        children: <a.Widget>[
          const WorkBar(
            start: <a.Widget>[
              WorkCount(12),
              WorkTools(<WorkTool>[WorkTool('Undo', onPressed: _nothing)]),
            ],
          ),
          WorkSearch(
            label: 'Search',
            value: 'a',
            matches: 3,
            onChanged: _nothing,
          ),
          WorkText(id: 'words', value: 'Lobby', onChanged: _nothing),
          WorkNumber(id: 'far', value: 4, unit: 'px', onChanged: _nothing),
          const WorkChoice<int>(
            options: <WorkOption<int>>[WorkOption<int>(0, 'Low')],
            value: 0,
            onChanged: _nothing,
          ),
          const WorkEmpty(title: 'No boards', reason: 'Add one'),
          const a.StyledBox(
            id: 'foot',
            children: <a.Widget>[
              WorkBar.footer(end: <a.Widget>[a.TextRun('Saved')]),
            ],
          ),
        ],
      );
      await show(tester, page);
      Map<String, double> all() => <String, double>{
        ..._widths(tester),
        ..._letters(tester),
      };
      final Map<String, double> before = all();
      final double foot = areaOf(tester, 'foot').height;
      expect(before.length, greaterThan(9));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await show(tester, page);
      final Map<String, double> after = all();
      expect(after.keys, before.keys);
      for (final MapEntry<String, double>(:String key, :double value)
          in before.entries) {
        expect(after[key]! / value, closeTo(2, .1), reason: key);
      }
      expect(areaOf(tester, 'foot').height, closeTo(foot * 2, 1));
    }),
  );

  testWidgets(
    'a notice has one size of letters under a finger',
    (WidgetTester tester) => on(TargetPlatform.android, () async {
      await show(
        tester,
        () => WorkNotices(<WorkNotice>[
          const WorkNotice(
            id: 'lost',
            tone: WorkTone.problem,
            text: 'Connection lost',
            actions: <WorkAction>[
              WorkAction('Load again', _nothing),
              WorkAction('Keep mine', _nothing),
            ],
          ),
          const WorkNotice(id: 'old', tone: WorkTone.warning, text: 'Old'),
        ]),
        size: const Size(390, 700),
      );
      expect(_letters(tester), <String, double>{
        'Load again': 13,
        'Keep mine': 13,
        '1 more': 13,
      });
    }),
  );

  testWidgets(
    'an action of a notice that is at work keeps its place',
    (WidgetTester tester) => on(TargetPlatform.linux, () async {
      bool busy = false, done = false;
      int runs = 0;
      late a.PageWindow window;
      await show(
        tester,
        () => WorkFrame(
          toolbar: const WorkBar(),
          notice: WorkNotices(<WorkNotice>[
            if (!done)
              WorkNotice(
                id: 'changed',
                tone: WorkTone.warning,
                text: 'Not saved',
                actions: <WorkAction>[
                  WorkAction('Save', () => runs++, busy: busy),
                  const WorkAction('Show', _nothing),
                ],
              ),
          ]),
          content: Peek((a.PageWindow page) => window = page),
        ),
      );
      Future<void> set(a.VoidCallback change) async {
        _set(change);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(runs, 1);
      final Size place = tester.getSize(find.text('Save'));
      await set(() => busy = true);
      expect(tester.getSize(find.text('Save')), place);
      await tester.tap(find.text('Save'));
      expect(runs, 1);
      await set(() => busy = false);
      Focus.of(tester.element(find.text('Save'))).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(runs, 2);
      await set(() => busy = true);
      await set(() => done = true);
      expect(find.text('Save'), findsNothing);
      expect(window.holdsFocus(WorkFrame.workId), isTrue);
    }),
  );

  testWidgets('what opens over the page appears in 120 ms', (
    WidgetTester tester,
  ) async {
    double seen(String words) => tester
        .widgetList<Opacity>(
          find.ancestor(of: find.text(words), matching: find.byType(Opacity)),
        )
        .fold(1, (double all, Opacity part) => all * part.opacity);
    for (final bool still in <bool>[false, true]) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: still);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final List<String> pressed = <String>[];
      await pumpPage(
        tester,
        WorkPage(
          theme: _theme,
          child: a.StyledBox(
            key: a.ValueKey<bool>(still),
            children: <a.Widget>[
              a.ArcanePopover(
                trigger: const a.Button(label: 'Grid'),
                content: a.Button(
                  label: 'Lines',
                  onPressed: () => pressed.add('Lines'),
                ),
              ),
              a.ArcaneCombobox<int>(
                options: <a.ComboboxOption<int>>[
                  a.ComboboxOption<int>(value: 1, label: 'Acacia'),
                ],
                placeholder: 'Wood',
                onChanged: (int? value) => pressed.add('$value'),
              ),
            ],
          ),
        ),
      );
      for (final (String trigger, String inside) in <(String, String)>[
        ('Grid', 'Lines'),
        ('Wood', 'Acacia'),
      ]) {
        await tester.tap(find.text(trigger));
        for (int i = 0; i < 3; i++) {
          await tester.pump();
        }
        expect(seen(inside), still ? 1 : lessThan(1), reason: inside);
        // A press does not wait for it.
        await tester.tap(find.text(inside));
        await tester.pump(const Duration(milliseconds: 130));
        await tester.pumpAndSettle();
        if (inside == 'Lines') {
          expect(seen(inside), 1);
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      }
      expect(pressed, <String>['Lines', '1']);
    }
  });
}
