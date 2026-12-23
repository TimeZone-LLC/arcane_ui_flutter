import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/native_theme.dart';
import 'package:arcane_ui_flutter/src/scrollbar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart' show show;

/// The families whose bar takes a strip of its own beside the content.
final List<a.ArcaneTheme> themes = <a.ArcaneTheme>[
  for (final a.ArcaneTheme theme in a.ArcaneTheme.presets)
    if (NativeLook.of(theme).scrollbar.pinned) theme,
];

const double wide = 400;
const Key body = ValueKey<String>('body');

double strip(a.ArcaneTheme theme) {
  final ScrollbarLook look = NativeLook.of(theme).scrollbar;
  return look.thickness + 2 * look.margin;
}

/// [child] in a box of [wide] by [height] under the scrollbars of [theme].
Widget host(
  a.ArcaneTheme theme,
  double height,
  Widget child, [
  TextDirection direction = TextDirection.ltr,
]) => MediaQuery(
  data: const MediaQueryData(),
  child: Theme(
    data: nativeTheme(theme),
    child: Directionality(
      textDirection: direction,
      child: ScrollConfiguration(
        behavior: const NativeScrollBehavior(),
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: wide, height: height, child: child),
        ),
      ),
    ),
  ),
);

/// A scrolling page of [wide] by [height] around [child].
Widget page(
  a.ArcaneTheme theme,
  double height,
  Widget child, [
  TextDirection direction = TextDirection.ltr,
]) => host(
  theme,
  height,
  SingleChildScrollView(
    child: KeyedSubtree(key: body, child: child),
  ),
  direction,
);

/// A list of 40 rows, each 20 high and keyed by [name] and its number.
Widget rows(
  String name, {
  Key? key,
  ScrollController? controller,
  ScrollPhysics? physics,
}) => ListView(
  key: key,
  controller: controller,
  physics: physics,
  itemExtent: 20,
  children: <Widget>[
    for (int row = 0; row < 40; row++)
      SizedBox.expand(key: ValueKey<String>('$name $row')),
  ],
);

/// Pulls the bar at the right edge of [host] down by 60 once it has faded in.
Future<void> pull(WidgetTester tester, a.ArcaneTheme theme) async {
  final ScrollbarLook look = NativeLook.of(theme).scrollbar;
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.dragFrom(
    Offset(wide - look.margin - look.thickness / 2, look.thickness + 15),
    const Offset(0, 60),
    kind: PointerDeviceKind.mouse,
  );
  await tester.pumpAndSettle();
}

Rect rect(WidgetTester tester, String row) =>
    tester.getRect(find.byKey(ValueKey<String>(row)));

/// Runs [act] and fails if a frame of it reported anything.
Future<void> quietly(String reason, Future<void> Function() act) async {
  final Set<String> reports = <String>{};
  final FlutterExceptionHandler? handler = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) =>
      reports.add(details.exceptionAsString().split('\n').first);
  try {
    await act();
  } finally {
    FlutterError.onError = handler;
  }
  expect(reports, isEmpty, reason: reason);
}

void main() {
  final TargetPlatformVariant desktop = TargetPlatformVariant.only(
    TargetPlatform.macOS,
  );

  double overflow(WidgetTester tester) => tester
      .state<ScrollableState>(find.byType(Scrollable))
      .position
      .maxScrollExtent;

  testWidgets('a page near the height of its content keeps one width', (
    WidgetTester tester,
  ) async {
    const Widget picture = AspectRatio(aspectRatio: 1.7, child: SizedBox());
    for (final a.ArcaneTheme theme in themes) {
      // The picture gets lower as the strip makes it narrower.
      final double high = wide / 1.7;
      final double low = (wide - strip(theme)) / 1.7;
      for (double height = low - 2.5; height < high + 2.5; height++) {
        await tester.pumpWidget(page(theme, height, picture));
        final double width = tester.getSize(find.byKey(body)).width;
        final String reason = '${theme.name} at $height';
        expect(
          width,
          height > high - 1 ? wide : wide - strip(theme),
          reason: reason,
        );
        for (int frame = 0; frame < 4; frame++) {
          await tester.pump(const Duration(milliseconds: 20));
          expect(tester.getSize(find.byKey(body)).width, width, reason: reason);
        }
        expect(
          overflow(tester),
          height < low - 1 ? greaterThan(0) : 0,
          reason: reason,
        );
      }
    }
  }, variant: desktop);

  testWidgets('an overflow below one pixel takes no strip', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in themes) {
      await tester.pumpWidget(page(theme, 300, const SizedBox(height: 300.4)));
      await tester.pump();
      expect(tester.getSize(find.byKey(body)).width, wide, reason: theme.name);
      expect(overflow(tester), 0, reason: theme.name);
    }
  }, variant: desktop);

  testWidgets('the strip comes and goes with the length of the content', (
    WidgetTester tester,
  ) async {
    for (final TextDirection direction in TextDirection.values) {
      for (final a.ArcaneTheme theme in themes) {
        final double edge = direction == TextDirection.ltr ? 0 : strip(theme);
        double height = 200;
        late StateSetter update;
        final Widget child = StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            update = setState;
            return SizedBox(width: double.infinity, height: height);
          },
        );
        await tester.pumpWidget(page(theme, 300, child, direction));
        Future<void> become(double next, Rect expected) async {
          update(() => height = next);
          await tester.pump();
          await tester.pump();
          expect(
            tester.getRect(find.byKey(body)),
            expected,
            reason: '${theme.name} ${direction.name} $next',
          );
        }

        await become(500, Rect.fromLTWH(edge, 0, wide - strip(theme), 500));
        await become(200, const Rect.fromLTWH(0, 0, wide, 200));
      }
    }
  }, variant: desktop);

  testWidgets('the tabs of a nested view keep their layout in a swipe', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final TabController tabs = TabController(length: 2, vsync: tester);
      await quietly(theme.name, () async {
        await tester.pumpWidget(
          host(
            theme,
            300,
            NestedScrollView(
              headerSliverBuilder: (_, _) => const <Widget>[
                SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
              body: TabBarView(
                controller: tabs,
                children: <Widget>[rows('first'), rows('second')],
              ),
            ),
          ),
        );
        await tester.pump();
        final Rect before = rect(tester, 'first 3');
        tabs.animateTo(1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(rect(tester, 'first 3').size, before.size, reason: theme.name);
        expect(rect(tester, 'second 3').size, before.size, reason: theme.name);
        await tester.pumpAndSettle();
        expect(
          rect(tester, 'second 3'),
          rectMoreOrLessEquals(before, epsilon: .5),
          reason: theme.name,
        );
      });
      await tester.pumpWidget(const SizedBox());
      tabs.dispose();
    }
  }, variant: desktop);

  testWidgets('lists on one controller each have a bar of their own', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      final ScrollbarLook look = NativeLook.of(theme).scrollbar;
      final double width = wide / 2 - (look.pinned ? strip(theme) : 0);
      final ScrollController shared = ScrollController();
      await quietly(theme.name, () async {
        await tester.pumpWidget(
          host(
            theme,
            300,
            Row(
              children: <Widget>[
                Expanded(child: rows('left', controller: shared)),
                Expanded(child: rows('right', controller: shared)),
              ],
            ),
          ),
        );
        await tester.pump();
        expect(rect(tester, 'left 3'), Rect.fromLTWH(0, 60, width, 20));
        expect(rect(tester, 'right 3'), Rect.fromLTWH(200, 60, width, 20));
        // Scrolling shows a bar that is not pinned.
        shared.positions.last.jumpTo(1);
        await pull(tester, theme);
      });
      expect(shared.positions.first.pixels, 0, reason: theme.name);
      expect(shared.positions.last.pixels, greaterThan(60), reason: theme.name);
      await tester.pumpWidget(const SizedBox());
      shared.dispose();
    }
  }, variant: desktop);

  testWidgets('a list takes over the controller of the one before it', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in themes) {
      final ScrollController controller = ScrollController();
      await quietly(theme.name, () async {
        for (final String name in <String>['one', 'two', 'three']) {
          await tester.pumpWidget(
            host(
              theme,
              300,
              rows(name, key: ValueKey<String>(name), controller: controller),
            ),
          );
          expect(
            rect(tester, '$name 3'),
            Rect.fromLTWH(0, 60, wide - strip(theme), 20),
            reason: '${theme.name} $name',
          );
        }
      });
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    }
  }, variant: desktop);

  testWidgets('a bar follows the new position of a view it had before', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in themes) {
      final ScrollController controller = ScrollController();
      await quietly(theme.name, () async {
        for (final ScrollPhysics physics in const <ScrollPhysics>[
          ClampingScrollPhysics(),
          BouncingScrollPhysics(),
        ]) {
          await tester.pumpWidget(
            host(
              theme,
              300,
              rows('row', controller: controller, physics: physics),
            ),
          );
        }
        await pull(tester, theme);
      });
      expect(controller.offset, greaterThan(60), reason: theme.name);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    }
  }, variant: desktop);

  testWidgets('a scroll area can change what it remembers', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in themes) {
      await quietly(theme.name, () async {
        for (final String name in <String>['shelf', 'loans']) {
          await show(
            tester,
            theme,
            a.ArcaneScrollArea(
              height: 200,
              scrollPersistenceId: name,
              child: a.SizedBox(height: 500, child: a.Text(name)),
            ),
          );
          expect(find.text(name), findsOneWidget, reason: theme.name);
        }
      });
    }
  }, variant: desktop);

  testWidgets('a scroll view without a measured length takes no strip', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in themes) {
      await quietly(theme.name, () async {
        await tester.pumpWidget(
          host(
            theme,
            300,
            Scrollable(
              viewportBuilder: (_, _) => const SizedBox.expand(key: body),
            ),
          ),
        );
        await tester.pump();
      });
      expect(tester.getSize(find.byKey(body)).width, wide, reason: theme.name);
    }
  }, variant: desktop);
}
