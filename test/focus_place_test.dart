import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/choice_face.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

/// How far the ring reaches out of a radio mark, a page, a name in a menubar,
/// the chosen day and a joined toggle. The web adapter tests the same table.
typedef _Reach = ({int mark, int page, int name, int day, int toggle});
const Map<a.ButtonStyleId, _Reach> _reach = <a.ButtonStyleId, _Reach>{
  a.ButtonStyleId.arcane: (mark: 4, page: 4, name: 0, day: 4, toggle: 4),
  a.ButtonStyleId.studio: (mark: 3, page: 3, name: 0, day: 3, toggle: 0),
  a.ButtonStyleId.shadcn: (mark: 4, page: 4, name: 4, day: 4, toggle: 4),
  a.ButtonStyleId.ascii: (mark: 5, page: 0, name: 0, day: -2, toggle: 0),
  a.ButtonStyleId.minimalism: (mark: 5, page: 0, name: 0, day: -2, toggle: 0),
  a.ButtonStyleId.neon: (mark: 4, page: 4, name: 0, day: 4, toggle: 4),
  a.ButtonStyleId.neubrutalism: (mark: 6, page: 6, name: -4, day: 6, toggle: 6),
  a.ButtonStyleId.neucomic: (mark: 6, page: 6, name: 6, day: 6, toggle: 6),
  a.ButtonStyleId.win95: (mark: 2, page: -3, name: -3, day: 0, toggle: -3),
  a.ButtonStyleId.knowledgeBase: (mark: 6, page: 6, name: 0, day: 6, toggle: 6),
};

void _nothing([Object? _]) {}

/// The box that changes once the control around [words] takes the focus, and
/// the box of that control. Within a card, its [frame] does not count.
Future<({Rect ring, Rect control})> _focus(
  WidgetTester tester,
  a.ArcaneTheme theme,
  a.Widget part,
  String words, {
  double frame = -24,
}) async {
  FocusManager.instance.highlightStrategy =
      FocusHighlightStrategy.alwaysTraditional;
  addTearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );
  await show(
    tester,
    theme,
    a.Padding(padding: const a.EdgeInsets.all(24), child: part),
  );
  final Picture rest = await photograph(tester, scale: 2);
  final FocusNode node = Focus.of(
    tester.element(find.textContaining(words, findRichText: true).first),
  );
  node.requestFocus();
  await tester.pumpAndSettle();
  expect(node.hasPrimaryFocus, isTrue);
  final Picture focused = await photograph(tester, scale: 2);
  final Rect control = node.rect, area = control.deflate(frame);
  double left = double.infinity, top = double.infinity, right = 0, bottom = 0;
  for (int i = 0; i < rest.pixels.length; i++) {
    final int x = i % rest.width, y = i ~/ rest.width;
    if (rest.pixels[i] == focused.pixels[i]) continue;
    if (!area.contains(Offset(x / 2, y / 2))) continue;
    final int before = rest.at(x, y), after = focused.at(x, y);
    // Leaves out the soft pixels beside a line.
    if (a.contrastRatio(before, after) < 1.5) continue;
    left = math.min(left, x / 2);
    right = math.max(right, (x + 1) / 2);
    top = math.min(top, y / 2);
    bottom = math.max(bottom, (y + 1) / 2);
  }
  return (ring: Rect.fromLTRB(left, top, right, bottom), control: control);
}

/// Labels end on fractions of a pixel, so an edge may be off by less than one.
Matcher _around(Rect box, int reach) => isA<Rect>()
    .having((Rect r) => r.left, 'left', closeTo(box.left - reach, .75))
    .having((Rect r) => r.top, 'top', closeTo(box.top - reach, .75))
    .having((Rect r) => r.right, 'right', closeTo(box.right + reach, .75))
    .having((Rect r) => r.bottom, 'bottom', closeTo(box.bottom + reach, .75));

void main() {
  setUpAll(loadThemeFonts);
  // Touch adds room around the faces.
  final TargetPlatformVariant mouse = TargetPlatformVariant.only(
    TargetPlatform.macOS,
  );

  for (final MapEntry<String, a.ArcaneTheme>(key: name, value: theme)
      in presets.entries) {
    if (!name.endsWith('light')) continue;
    final _Reach reach = _reach[theme.controls.buttonStyle]!;

    testWidgets('$name keeps the ring of a radio card on its mark', (
      WidgetTester tester,
    ) async {
      final (:Rect ring, :Rect control) = await _focus(
        tester,
        theme,
        const a.ArcaneRadioGroup<int>(
          label: 'Shelf order',
          variant: a.RadioGroupVariant.cards,
          value: 1,
          options: <a.RadioOption<int>>[
            a.RadioOption<int>(value: 1, label: 'Author', description: 'Last'),
          ],
          onChanged: _nothing,
        ),
        'Author',
        // Ascii doubles its frame, in the middle of the outer cells.
        frame: theme.controls.buttonStyle == a.ButtonStyleId.ascii ? 14 : 8,
      );
      if (theme.controls.buttonStyle == a.ButtonStyleId.win95) {
        expect(
          ring,
          _around(
            wordBox(tester, 'Author').expandToInclude(wordBox(tester, 'Last')),
            reach.mark,
          ),
          reason: 'The words of a Win95 choice stand in for its mark.',
        );
        return;
      }
      final double side = ChoiceFace(
        theme,
        ChoiceKind.radio,
        a.ComponentSize.md,
        a.ColorVariant.primary,
      ).width;
      expect(ring.width, closeTo(side + 2 * reach.mark, 1));
      expect(control.contains(ring.center), isTrue);
    }, variant: mouse);

    testWidgets('$name keeps one place for the ring of its pages', (
      WidgetTester tester,
    ) async {
      final (:Rect ring, :Rect control) = await _focus(
        tester,
        theme,
        const a.ArcanePagination(
          currentPage: 1,
          totalPages: 3,
          onPageChange: _nothing,
        ),
        '2',
      );
      expect(ring, _around(control, reach.page));
    }, variant: mouse);

    testWidgets('$name keeps one place for the ring of a menu name', (
      WidgetTester tester,
    ) async {
      final (:Rect ring, :Rect control) = await _focus(
        tester,
        theme,
        const a.ArcaneMenubar(
          menus: <a.ArcaneMenubarMenu>[
            a.ArcaneMenubarMenu(
              label: 'File',
              items: <a.ArcaneMenuItem>[
                a.MenuItemAction(label: 'New list', onSelect: _nothing),
              ],
            ),
            a.ArcaneMenubarMenu(
              label: 'Edit',
              items: <a.ArcaneMenuItem>[
                a.MenuItemAction(label: 'Undo', onSelect: _nothing),
              ],
            ),
          ],
        ),
        'Edit',
      );
      // The rules of a bar can lie under the ring, so the sides alone count.
      expect(ring.left, closeTo(control.left - reach.name, .75));
      expect(ring.right, closeTo(control.right + reach.name, .75));
    }, variant: mouse);

    testWidgets('$name keeps one place for the ring of the chosen day', (
      WidgetTester tester,
    ) async {
      final (:Rect ring, :Rect control) = await _focus(
        tester,
        theme,
        a.ArcaneCalendar(
          month: DateTime(2026, 4),
          selected: DateTime(2026, 4, 15),
          onSelect: _nothing,
        ),
        '15',
      );
      expect(ring, _around(control, reach.day));
    }, variant: mouse);
  }

  testWidgets('the ring of a joined toggle lies over the next one', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final (:Rect ring, :Rect control) = await _focus(
        tester,
        theme,
        a.ArcaneToggleGroup(
          ariaLabel: 'Alignment',
          value: 'left',
          items: <a.ToggleGroupItem>[
            a.ToggleGroupItem.text('left', label: 'Left'),
            a.ToggleGroupItem.text('right', label: 'Right'),
          ],
          onChanged: _nothing,
        ),
        'Left',
      );
      expect(
        ring.right,
        closeTo(
          control.right + _reach[theme.controls.buttonStyle]!.toggle,
          .75,
        ),
        reason: theme.name,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  }, variant: mouse);

  testWidgets('a framed Minimalism toggle wears its ring outside', (
    WidgetTester tester,
  ) async {
    for (final (bool spaced, String words, int reach) in <(bool, String, int)>[
      (true, 'Bold', 5),
      (true, 'Left', 5),
      (false, 'Left', 0),
    ]) {
      final (:Rect ring, :Rect control) = await _focus(
        tester,
        a.ArcaneTheme.minimalism,
        words == 'Bold'
            ? const a.ArcaneToggleButton(
                label: 'Bold',
                value: true,
                onChanged: _nothing,
              )
            : a.ArcaneToggleGroup(
                ariaLabel: 'Alignment',
                value: 'left',
                variant: spaced
                    ? a.ToggleGroupVariant.outline
                    : a.ToggleGroupVariant.defaultVariant,
                items: <a.ToggleGroupItem>[
                  a.ToggleGroupItem.text('left', label: 'Left'),
                  a.ToggleGroupItem.text('right', label: 'Right'),
                ],
                onChanged: _nothing,
              ),
        words,
      );
      expect(ring, _around(control, reach), reason: '$words spaced $spaced');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  }, variant: mouse);
}
