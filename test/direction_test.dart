import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/prompt_line.dart' show PaletteHints;
import 'package:arcane_ui_flutter/src/scene.dart' show NativeArt;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

Future<void> _mirrored(
  WidgetTester tester,
  a.ArcaneTheme theme,
  a.Widget child,
) => show(
  tester,
  theme,
  a.ArcaneDirection(
    value: a.ArcaneDirectionValue.rtl,
    children: <a.Widget>[child],
  ),
);

Finder _typed(String text) => find.byWidgetPredicate(
  (Widget part) => part is EditableText && part.controller.text == text,
);

/// Pages that read from right to left, in every theme.
void main() {
  testWidgets('the digits of a code still run from left to right', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await _mirrored(
        tester,
        theme,
        const a.Collection(
          children: <a.Widget>[
            a.ArcaneOtpInput(label: 'Code', value: '27'),
            a.ArcaneOtpInput.indexed(
              label: 'Pin',
              digits: <String>['3', '5', '', ''],
              length: 4,
            ),
          ],
        ),
      );
      final Iterable<RenderEditable> editors = tester
          .stateList<EditableTextState>(find.byType(EditableText))
          .map((EditableTextState editor) => editor.renderEditable);
      expect(editors, isNotEmpty);
      for (final RenderEditable editor in editors) {
        expect(editor.textDirection, TextDirection.ltr, reason: theme.name);
      }
      final Iterable<double> digits = <String>[
        '3',
        '5',
      ].map((String digit) => tester.getCenter(_typed(digit)).dx);
      expect(digits.first, lessThan(digits.last), reason: theme.name);
    }
  });

  testWidgets('a time keeps the order of its own words', (
    WidgetTester tester,
  ) async {
    final a.ArcaneTheme plain = a.ArcaneTheme.studio.preferences(
      highContrast: true,
    );
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      ...a.ArcaneTheme.presets,
      plain,
    ]) {
      await _mirrored(
        tester,
        theme,
        a.ArcaneTimePicker(
          label: 'Start',
          value: const a.TimeOfDay(hour: 20, minute: 30),
          onChanged: (a.TimeOfDay? _) {},
        ),
      );
      final Text words = tester.widget(find.textContaining('PM').first);
      expect(words.textDirection, TextDirection.ltr, reason: theme.name);
      expect(words.textAlign, TextAlign.right, reason: theme.name);
    }
  });

  testWidgets('what stands at the start of the line moves with it', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await _mirrored(
        tester,
        theme,
        a.Collection(
          children: <a.Widget>[
            const a.NavigationRegion(label: 'Shelves', child: a.Text('Novels')),
            const a.Align(
              alignment: a.Alignment.topLeft,
              child: a.Text('Poems'),
            ),
            a.Container(
              alignment: a.Alignment.centerRight,
              child: const a.Text('Plays'),
            ),
            const a.AsciiRadialMeter(.5, label: 'Read'),
          ],
        ),
      );
      final double right = tester.getRect(find.byKey(stage)).right;
      Rect box(Finder part) => tester.getRect(part);
      expect(right - box(find.text('Novels')).right, lessThan(80));
      expect(right - box(find.text('Poems')).right, lessThan(80));
      expect(box(find.text('Plays')).left, lessThan(80));
      expect(right - box(find.byType(NativeArt)).right, lessThan(80));
    }
  });

  testWidgets('a closed Studio disclosure points at its words', (
    WidgetTester tester,
  ) async {
    await _mirrored(
      tester,
      a.ArcaneTheme.studio,
      const a.ArcaneDisclosure(
        summary: a.Text('Dracula'),
        child: a.Text('Bram Stoker'),
      ),
    );
    final Finder arrow = find.text(a.ArcaneIcon.chevronRight().character);
    final RenderBox box = tester.renderObject(arrow);
    expect(
      box.localToGlobal(Offset(box.size.width, 0)).dx,
      lessThan(box.localToGlobal(Offset.zero).dx),
    );
    expect(
      tester.getCenter(find.text('Dracula')).dx,
      lessThan(tester.getCenter(arrow).dx),
    );
  });

  testWidgets('a key stands before what it does', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: PaletteHints(
            a.Text('\u2191 \u2193 Move   Enter Select   Esc Close'),
            TextStyle(fontSize: 12),
          ),
        ),
      ),
    );
    final List<Rect> hints = <Rect>[
      for (final String word in <String>['Move', 'Select', 'Close'])
        tester.getRect(find.textContaining(word)),
    ];
    expect(hints.first.left, greaterThan(hints[1].right));
    expect(hints[1].left, greaterThan(hints.last.right));
    final RenderParagraph move = tester.renderObject(
      find.descendant(
        of: find.textContaining('Move'),
        matching: find.byType(RichText),
      ),
    );
    final TextBox arrow = move
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 1),
        )
        .single;
    expect(arrow.left, 0);
  });
}
