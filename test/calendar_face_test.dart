import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/calendar_face.dart' show CalendarFace;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

/// The opacity that the layers around [part] add up to.
double _faded(WidgetTester tester, Finder part) => tester
    .widgetList<Opacity>(
      find.ancestor(of: part, matching: find.byType(Opacity)),
    )
    .fold(1, (double all, Opacity layer) => all * layer.opacity);

void main() {
  for (final MapEntry<String, a.ArcaneTheme> preset in presets.entries) {
    testWidgets('${preset.key} fades a month in a disabled field set', (
      WidgetTester tester,
    ) async {
      for (final bool disabled in <bool>[false, true]) {
        await show(
          tester,
          preset.value,
          a.ArcaneFieldSet(
            key: a.ValueKey<bool>(disabled),
            disabled: disabled,
            children: <a.Widget>[
              a.ArcaneCalendar(
                selected: DateTime(2026, 4, 24),
                disabledDates: (DateTime day) => day.day == 10,
                onSelect: (_) {},
              ),
            ],
          ),
        );
        final double shown = disabled ? .6 : 1;
        for (final Finder part in <Finder>[
          find.text('15'),
          find.text('24'),
          find.bySemanticsLabel('Previous month'),
          find.bySemanticsLabel('Next month'),
          find.textContaining('Today'),
        ]) {
          expect(_faded(tester, part.first), shown, reason: '$part');
        }
        expect(_faded(tester, find.text('10').first), lessThan(.6));
      }
    });
  }
  for (final style in a.ButtonStyleId.values) {
    testWidgets(
      '${style.name} calendar preserves date actions and navigation',
      (tester) async {
        final events = <DateTime>[];
        final theme = a.ArcaneTheme(
          style.name,
          columns: a.ArcaneTheme.grid,
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
          controls: a.ControlConfig(buttonStyle: style),
        );
        await tester.pumpWidget(
          ArcaneApp(
            services: a.PlatformServices(),
            child: a.Theme(
              data: theme,
              child: a.ArcaneCalendar(
                id: 'delivery',
                selected: DateTime(2026, 4, 24),
                disabledDates: (day) => day.day == 10,
                onSelect: events.add,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsIdentifier('delivery'), findsOneWidget);
        expect(find.text('April 2026'), findsOneWidget);
        if (style == a.ButtonStyleId.shadcn ||
            style == a.ButtonStyleId.studio) {
          expect(
            tester.widget<Text>(find.text('Su')).style!.color,
            Color(theme.colors.roles!.mutedForeground),
          );
        } else {
          final header = find.ancestor(
            of: find.text(switch (style) {
              a.ButtonStyleId.win95 => 'Su',
              a.ButtonStyleId.neucomic => 'Sun',
              _ => 'SUN',
            }),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Opacity &&
                  w.opacity ==
                      (style == a.ButtonStyleId.ascii ||
                              style == a.ButtonStyleId.arcane
                          ? 1
                          : .7),
            ),
          );
          expect(
            header,
            style == a.ButtonStyleId.knowledgeBase
                ? findsNothing
                : findsOneWidget,
          );
        }
        if (style == a.ButtonStyleId.ascii) {
          final rules = find.text('┄' * 24);
          expect(rules, findsNWidgets(2));
          final center = tester.getCenter(find.text('[ Today ]'));
          for (final rule in [rules.first, rules.last]) {
            expect(tester.getCenter(rule).dy, closeTo(center.dy, .01));
          }
          final roles = theme.colors.roles!;
          final chosen = find.widgetWithText(TextButton, '24');
          expect(
            DefaultTextStyle.of(tester.element(find.text('24'))).style.color,
            Color(roles.background),
          );
          expect(
            tester
                .widgetList<DecoratedBox>(
                  find.descendant(
                    of: chosen,
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .map((box) => (box.decoration as BoxDecoration).color),
            contains(Color(roles.secondaryForeground)),
          );
        }
        final buttons = find.byType(TextButton);
        expect(buttons, findsNWidgets(45));
        final day = tester.widget<TextButton>(
          find.widgetWithText(TextButton, '15'),
        );
        final lineHeight = switch (style) {
          a.ButtonStyleId.win95 => 16 / 14,
          a.ButtonStyleId.neubrutalism => 1.7,
          a.ButtonStyleId.neucomic => 1.5,
          a.ButtonStyleId.knowledgeBase => 1.4,
          a.ButtonStyleId.arcane => 1.4,
          a.ButtonStyleId.studio => 20 / 14,
          _ => 1.6,
        };
        expect(day.style!.textStyle!.resolve({})!.height, lineHeight);
        if (style == a.ButtonStyleId.win95) {
          final prev = tester.getRect(find.bySemanticsLabel('Previous month'));
          final today = tester.getRect(
            find.widgetWithText(TextButton, 'Today'),
          );
          final touch = defaultTargetPlatform == TargetPlatform.android;
          // On touch the rows are targets of 44 px around the same faces.
          expect(today.top - prev.bottom, closeTo(5, .01));
          expect(today.width, closeTo(64, .01));
          expect(today.height, closeTo(touch ? 44 : 24, .01));
          final first = tester.getRect(find.widgetWithText(TextButton, '12'));
          final last = tester.getRect(find.widgetWithText(TextButton, '18'));
          expect(last.right - first.left, closeTo(7 * first.width, .01));
          expect(first.height, closeTo(touch ? 44 : 24, .01));
        }
        for (final button in tester.widgetList<TextButton>(buttons)) {
          expect(button.style!.splashFactory, NoSplash.splashFactory);
          expect(
            button.style!.overlayColor!.resolve({WidgetState.pressed}),
            Colors.transparent,
          );
        }
        await tester.tap(find.text('10'));
        await tester.tap(find.text('15'));
        await tester.pumpAndSettle();
        expect(events, [DateTime(2026, 4, 15)]);
        await tester.tap(find.bySemanticsLabel('Next month'));
        await tester.pumpAndSettle();
        expect(find.text('May 2026'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Previous month'));
        await tester.pumpAndSettle();
        expect(find.text('April 2026'), findsOneWidget);
        await tester.binding.setSurfaceSize(const Size(236, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpAndSettle();
        for (final button in buttons.evaluate()) {
          // The slot in the grid. Its face may start on the next device pixel.
          final box = tester.renderObject<RenderBox>(
            find
                .ancestor(
                  of: find.byElementPredicate((e) => identical(e, button)),
                  matching: find.byType(SizedBox),
                )
                .first,
          );
          final left = box.localToGlobal(Offset.zero).dx;
          expect(left, greaterThanOrEqualTo(-0.01));
          // A finger scrolls its larger days.
          if (Scrollable.maybeOf(button, axis: Axis.horizontal) != null) {
            expect(box.size.width, greaterThanOrEqualTo(CalendarFace.leastDay));
            continue;
          }
          expect(left + box.size.width, lessThanOrEqualTo(236.01));
        }
        expect(tester.takeException(), isNull);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
      }),
    );
  }
}
