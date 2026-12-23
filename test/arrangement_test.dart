import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/looks/studio_art.dart' show StudioSwitch;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart' show Picture, bare, photograph, presets, show;

const double _column = 600;

/// Studio draws a switch of its own.
final Finder _switches = find.byWidgetPredicate(
  (Widget part) => part is Switch || part is StudioSwitch,
);

Future<void> _show(
  WidgetTester tester,
  a.ArcaneTheme theme,
  List<a.Widget> children, {
  double width = _column,
}) async {
  await tester.pumpWidget(
    ArcaneApp(
      services: a.PlatformServices(),
      child: a.Theme(
        data: theme,
        child: a.Align(
          alignment: a.Alignment.topLeft,
          child: a.SizedBox(
            width: width,
            child: a.Collection(children: children),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a code of six digits stays on one line of a phone', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await _show(tester, theme, <a.Widget>[
        a.ArcaneOtpInput.indexed(
          digits: '271828'.split(''),
          separator: '-',
          separatorPosition: 3,
        ),
      ], width: 288);
      final List<Rect> slots = <Rect>[
        for (int i = 0; i < 6; i++)
          tester.getRect(find.byKey(ValueKey<int>(i))),
      ];
      expect(
        slots.map((Rect slot) => slot.top).toSet(),
        hasLength(1),
        reason: theme.name,
      );
      expect(slots.last.right, lessThanOrEqualTo(288));
      expect(slots.first.width, greaterThanOrEqualTo(40));
    }
  });

  testWidgets('slots of a code grow in steps around the same digits', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final a.FieldFace face = theme.fieldFace(a.ButtonSize.md)!;
      for (final (a.OtpInputSize size, double step)
          in const <(a.OtpInputSize, double)>[
            (a.OtpInputSize.sm, -4),
            (a.OtpInputSize.md, 0),
            (a.OtpInputSize.lg, 8),
          ]) {
        await _show(tester, theme, <a.Widget>[
          a.ArcaneOtpInput.indexed(
            digits: '2718'.split(''),
            length: 4,
            size: size,
          ),
        ]);
        final String reason = '${theme.name} ${size.name}';
        expect(
          tester.getSize(find.byKey(const ValueKey<int>(0))),
          Size(
            math.max(face.digitWidth + step, face.digitSize + 6),
            math.max(face.digitHeight + step, face.digitSize * 1.5),
          ),
          reason: reason,
        );
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText).first)
              .style
              .fontSize,
          face.digitSize,
          reason: reason,
        );
      }
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a code in one field starts where other values start', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final a.FieldFace face = theme.fieldFace(a.ButtonSize.md)!;
      final bool shared = <a.ButtonStyleId>{
        a.ButtonStyleId.arcane,
        a.ButtonStyleId.ascii,
        a.ButtonStyleId.minimalism,
        a.ButtonStyleId.knowledgeBase,
      }.contains(face.style);
      if (!shared) continue;
      await _show(tester, theme, <a.Widget>[
        a.TextInput(value: '2718', onChanged: (String _) {}),
        const a.ArcaneOtpInput(value: '2718', length: 4),
      ]);
      double start(Finder field) {
        final RenderEditable line = tester
            .state<EditableTextState>(field)
            .renderEditable;
        final TextBox digit = line
            .getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: 1),
            )
            .single;
        return line.localToGlobal(Offset(digit.left, 0)).dx;
      }

      final Finder fields = find.byType(EditableText);
      expect(fields, findsNWidgets(2), reason: theme.name);
      expect(
        start(fields.last),
        closeTo(start(fields.first), .1),
        reason: theme.name,
      );
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('badges, toggles and choices keep their own width', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await _show(tester, theme, <a.Widget>[
        const a.ArcaneStatusBadge(label: 'Draft'),
        a.ArcaneToggleGroup(
          items: const <a.ToggleGroupItem>[
            a.ToggleGroupItem(value: 'list', child: a.Text('List')),
            a.ToggleGroupItem(value: 'grid', child: a.Text('Grid')),
          ],
          value: 'list',
          onChanged: (String? _) {},
        ),
        a.ArcaneCheckbox(
          label: 'Shared',
          checked: true,
          onChanged: (bool _) {},
        ),
        a.ArcaneToggleSwitch(
          label: 'Remind me',
          labelLeft: true,
          value: true,
          onChanged: (bool _) {},
        ),
      ]);
      const double end = _column / 2;
      for (final Finder part in <Finder>[
        find.textContaining(RegExp('Draft', caseSensitive: false)),
        find.textContaining(RegExp('Grid', caseSensitive: false)),
        find.byType(CheckboxListTile),
        _switches,
      ]) {
        final Rect box = tester.getRect(part);
        expect(box.right, lessThan(end), reason: '${theme.name} $part');
      }
      // The label stays on one line beside its switch.
      final RenderParagraph label = tester.renderObject<RenderParagraph>(
        find.text('Remind me'),
      );
      expect(label.didExceedMaxLines, isFalse);
      expect(label.size.height, lessThan(32), reason: theme.name);
    }
  });

  testWidgets('a field with an error marks the edge of its input', (
    WidgetTester tester,
  ) async {
    for (final bool invalid in <bool>[false, true]) {
      await _show(tester, a.ArcaneTheme.shadcn, <a.Widget>[
        a.ArcaneFormField(
          controlId: 'days',
          invalid: invalid,
          children: <a.Widget>[
            const a.ArcaneFieldLabel('Days', forId: 'days'),
            a.TextInput(id: 'days', value: '90', onChanged: (String _) {}),
          ],
        ),
      ]);
      expect(
        tester.widget<StyledField>(find.byType(StyledField)).invalid,
        invalid,
      );
    }
  });

  testWidgets('the edge of an invalid picker stays off its text', (
    WidgetTester tester,
  ) async {
    for (final MapEntry(key: String name, value: a.ArcaneTheme theme)
        in presets.entries) {
      await show(
        tester,
        theme,
        a.ArcaneCombobox<String>(
          placeholder: 'Choose a library',
          error: 'Pick a library',
          options: const <a.ComboboxOption<String>>[],
          onChanged: (_) {},
        ),
      );
      final Picture picture = await photograph(tester);
      final int edge = FieldSkin(theme, a.ButtonSize.md).alert.toARGB32();
      expect(picture.colors(), contains(edge), reason: name);
      expect(
        picture.colors(
          tester.getRect(find.text('Choose a library')).inflate(1),
        ),
        isNot(contains(edge)),
        reason: name,
      );
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets(
    'labels and counters stand on the line of their controls',
    (WidgetTester tester) async {
      for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
        bare(null),
        ...a.ArcaneTheme.presets,
      ]) {
        await _show(tester, theme, <a.Widget>[
          a.ArcaneFormField(
            orientation: a.FieldOrientation.horizontal,
            children: <a.Widget>[
              const a.ArcaneFieldLabel('Card'),
              a.TextInput(value: 'Sybil', onChanged: (_) {}),
              const a.ArcaneFieldDescription('On the back'),
            ],
          ),
          a.ArcaneFormField(
            orientation: a.FieldOrientation.horizontal,
            children: <a.Widget>[
              const a.ArcaneFieldLabel('Send'),
              a.ArcaneToggleSwitch(value: true, onChanged: (_) {}),
            ],
          ),
          const a.ArcaneNavigableCarousel(
            showIndicators: false,
            children: <a.Widget>[a.Text('Emma'), a.Text('Persuasion')],
          ),
        ], width: 480);
        Rect words(String text) => tester.getRect(
          find.byWidgetPredicate(
            (Widget part) =>
                part is Text && part.data?.toLowerCase() == text.toLowerCase(),
          ),
        );
        final Rect editor = tester.getRect(find.byType(TextField));
        final Rect mark = tester.getRect(_switches);
        final List<Rect> arrows = <Rect>[
          for (final Element button
              in find
                  .byWidgetPredicate((Widget part) => part is ButtonStyleButton)
                  .evaluate())
            tester.getRect(find.byWidget(button.widget)),
        ];
        expect(arrows, hasLength(2), reason: theme.name);
        for (final (Rect text, Rect control) in <(Rect, Rect)>[
          (words('Card'), editor),
          (words('Send'), mark),
          (words('1 of 2'), arrows.first),
          (words('1 of 2'), arrows.last),
        ]) {
          expect(
            text.center.dy,
            closeTo(control.center.dy, 2.5),
            reason: '${theme.name} $text $control',
          );
        }
        expect(words('Card').right, lessThan(editor.left));
        expect(words('Send').right, lessThan(mark.left));
        // The switch of Shadcn reaches 14 px past its track.
        final Rect field = tester.getRect(find.byType(StyledField));
        expect(mark.left, closeTo(field.left, 14), reason: theme.name);
        expect(arrows.first.right, lessThan(words('1 of 2').left));
        expect(words('1 of 2').right, lessThan(arrows.last.left));
      }
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('a narrow row keeps the words of its label whole', (
    WidgetTester tester,
  ) async {
    a.ArcaneSidebarItem row(String label, String detail) => a.ArcaneSidebarItem(
      label: label,
      detail: detail,
      icon: a.ArcaneIcon.book(),
      onTap: () {},
    );
    for (final (a.ArcaneTheme theme, double width) in <(a.ArcaneTheme, double)>[
      // High contrast has larger type.
      (bare(null), 340),
      (bare(a.ButtonStyleId.arcane), 288),
      for (final a.ArcaneTheme preset in a.ArcaneTheme.presets) (preset, 288),
    ]) {
      await _show(tester, theme, <a.Widget>[
        row('Emma', 'Austen'),
        row('Treasure Island', 'Robert Louis Stevenson'),
      ], width: width);
      final Rect short = tester.getRect(find.text('Emma'));
      final Rect end = tester.getRect(find.text('Austen'));
      expect(end.center.dy, closeTo(short.center.dy, 1), reason: theme.name);
      expect(end.right, greaterThan(short.right + 80), reason: theme.name);
      final Rect label = tester.getRect(find.text('Treasure Island'));
      final Rect detail = tester.getRect(find.text('Robert Louis Stevenson'));
      expect(label.height, short.height, reason: theme.name);
      expect(detail.left, label.left, reason: theme.name);
      expect(
        detail.top,
        greaterThanOrEqualTo(label.bottom),
        reason: theme.name,
      );
    }
  });

  testWidgets('a link stands on the line of its sentence', (
    WidgetTester tester,
  ) async {
    await _show(tester, a.ArcaneTheme.shadcn, <a.Widget>[
      a.RichText(
        children: <a.Widget>[
          const a.TextSpan('Read the '),
          a.ArcaneItem(
            href: '/notes',
            onNavigate: (Uri _) {},
            child: const a.Text('notes'),
          ),
          const a.TextSpan(' first'),
        ],
      ),
    ]);
    final RenderParagraph words = tester.renderObject<RenderParagraph>(
      find.textContaining('Read the', findRichText: true).first,
    );
    final PlaceholderSpan? link = <PlaceholderSpan>[
      for (final InlineSpan run in _runs(words.text))
        if (run is PlaceholderSpan) run,
    ].firstOrNull;
    expect(link?.alignment, PlaceholderAlignment.baseline);
  });

  testWidgets('the rules beside a caption run from the edge to its words', (
    WidgetTester tester,
  ) async {
    const a.ArcaneSeparator rule = a.ArcaneFieldSeparator(text: 'Reminders');
    for (final MapEntry<String, a.ArcaneTheme> entry in presets.entries) {
      await show(tester, entry.value, rule);
      final Finder words = find.text('Reminders');
      expect(
        tester.widget<Text>(words).style?.color?.toARGB32(),
        rule.labelStyle(entry.value)?.color?.value,
        reason: entry.key,
      );
      final Rect caption = tester.getRect(words);
      final Rect line = tester.getRect(
        find.ancestor(of: words, matching: find.byType(Row)).first,
      );
      final Picture picture = await photograph(tester);
      bool inked(double x) =>
          picture
              .colors(Rect.fromLTWH(x, caption.top, 1, caption.height))
              .length >
          1;
      for (final double x in <double>[
        line.left + 1,
        caption.left - 18,
        caption.right + 17,
        line.right - 2,
      ]) {
        expect(inked(x), isTrue, reason: '${entry.key} at $x');
      }
      expect(inked(caption.left - 3), isFalse, reason: entry.key);
    }
  });

  testWidgets('a strip of icons shows the mark of a logo without its words', (
    WidgetTester tester,
  ) async {
    a.ArcaneSidebar sidebar(bool collapsed) => a.ArcaneSidebar(
      collapsed: collapsed,
      header: a.Logo(
        title: 'Library',
        icon: a.ArcaneIcon.layers(),
        href: '/library',
        onNavigate: (Uri _) {},
      ),
      children: const <a.Widget>[],
    );
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await _show(tester, theme, <a.Widget>[sidebar(false)]);
      expect(find.text('Library'), findsOneWidget, reason: theme.name);
      await _show(tester, theme, <a.Widget>[sidebar(true)]);
      expect(find.text('Library'), findsNothing, reason: theme.name);
      expect(find.bySemanticsLabel('Library'), findsOneWidget);
    }
  });
}

Iterable<InlineSpan> _runs(InlineSpan span) sync* {
  yield span;
  if (span is TextSpan) {
    for (final InlineSpan child in span.children ?? const <InlineSpan>[]) {
      yield* _runs(child);
    }
  }
}
