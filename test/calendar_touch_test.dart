import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/calendar_face.dart' show CalendarFace;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart' show bare;
import 'theme_fonts.dart';

const double _finger = 44;
final RegExp _date = RegExp(r'^\[?\d+\]?$');

final List<a.ArcaneTheme> _themes = <a.ArcaneTheme>[
  bare(null),
  ...a.ArcaneTheme.presets,
];

Future<void> _show(
  WidgetTester tester,
  a.ArcaneTheme theme,
  double width,
  a.Widget child, {
  double height = 900,
}) async {
  tester.view
    ..physicalSize = Size(width, height)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ArcaneApp(
      key: UniqueKey(),
      services: a.PlatformServices(),
      child: a.Theme(
        data: theme,
        child: a.Padding(
          padding: const a.EdgeInsets.all(16),
          child: a.Align(alignment: a.Alignment.topLeft, child: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// On screen rectangles of the days, in reading order.
List<Rect> _days(WidgetTester tester) => <Rect>[
  for (final Element button
      in find
          .byWidgetPredicate((Widget part) => part is ButtonStyleButton)
          .evaluate())
    if (find
        .descendant(
          of: find.byWidget(button.widget),
          matching: find.byWidgetPredicate(
            (Widget text) =>
                text is Text &&
                _date.hasMatch(text.data ?? text.textSpan!.toPlainText()),
          ),
        )
        .evaluate()
        .isNotEmpty)
      tester.getRect(find.byWidget(button.widget)),
];

/// Days that a finger cannot reach whole.
Set<String> _missed(
  WidgetTester tester,
  String name, {
  required double window,
  double least = _finger,
}) {
  final List<Rect> days = _days(tester);
  expect(days.length, greaterThanOrEqualTo(28), reason: name);
  return <String>{
    for (final Rect day in days)
      if (day.width < least - .01 ||
          day.height < _finger - .01 ||
          day.left < 0 ||
          day.right > window)
        '$name ${day.left}..${day.right} ${day.size}',
  };
}

void main() {
  setUpAll(loadThemeFonts);

  for (final double width in <double>[320, 360, 375, 390]) {
    testWidgets('a finger reaches each day of a $width pixel phone', (
      WidgetTester tester,
    ) async {
      final Set<String> missed = <String>{};
      for (final a.ArcaneTheme theme in _themes) {
        for (final bool weekNumbers in <bool>[false, true]) {
          await _show(
            tester,
            theme,
            width,
            a.ArcaneCalendar(
              selected: DateTime(2026, 4, 24),
              showWeekNumbers: weekNumbers,
              onSelect: (DateTime _) {},
            ),
          );
          missed.addAll(
            _missed(
              tester,
              '${theme.name} page weeks $weekNumbers',
              window: width,
              // The smallest phones share their width between the days.
              least: width < 340 ? CalendarFace.leastDay : _finger,
            ),
          );
        }

        // The frame of Ascii takes one more pixel from each day.
        final double least =
            theme.controls.buttonStyle == a.ButtonStyleId.ascii && width == 320
            ? 42.5
            : _finger;
        await _show(
          tester,
          theme,
          width,
          a.ArcaneDatePicker(
            value: DateTime(2026, 4, 24),
            onChanged: (DateTime? _) {},
          ),
        );
        await tester.tap(find.textContaining('2026').first);
        await tester.pumpAndSettle();
        missed.addAll(
          _missed(tester, '${theme.name} popup', window: width, least: least),
        );

        await _show(
          tester,
          theme,
          width,
          a.DialogDateRange(
            title: 'Pick a range',
            value: a.DateRange(
              start: DateTime(2026, 4, 6),
              end: DateTime(2026, 4, 9),
            ),
            onConfirm: (a.DateRange? _) {},
          ),
        );
        missed.addAll(
          _missed(tester, '${theme.name} dialog', window: width, least: least),
        );
        for (final String words in <String>[
          'Pick a range',
          '2026 to ',
          'Cancel',
        ]) {
          final Rect part = tester.getRect(
            find.textContaining(RegExp(words, caseSensitive: false)).first,
          );
          // The words of a title bar start at its own edge.
          final bool bar =
              words == 'Pick a range' && NativeLook.of(theme).panel.titleBar;
          if (part.left < (bar ? 8 : 10) || part.right > width - 6) {
            missed.add('${theme.name} dialog $words $part');
          }
        }
        // The edge of the first column answers too.
        final Rect corner = _days(tester)[7];
        await tester.tapAt(corner.centerLeft + const Offset(1, 0));
        await tester.pumpAndSettle();
        expect(find.textContaining('Start '), findsOneWidget);
      }
      expect(missed, isEmpty);
    });
  }

  testWidgets('a month covers its field before it scrolls', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in _themes) {
      await _show(
        tester,
        theme,
        375,
        a.Padding(
          padding: const a.EdgeInsets.only(top: 200),
          child: a.ArcaneDatePicker(
            value: DateTime(2026, 4, 24),
            onChanged: (DateTime? _) {},
          ),
        ),
        height: 667,
      );
      await tester.tap(find.textContaining('2026').first);
      await tester.pumpAndSettle();
      final ScrollPosition month = Scrollable.of(
        tester.element(find.textContaining('15').last),
      ).position;
      expect(month.maxScrollExtent, 0, reason: theme.name);
      expect(
        _days(tester).last.bottom,
        lessThanOrEqualTo(659),
        reason: theme.name,
      );
    }
  });
}
