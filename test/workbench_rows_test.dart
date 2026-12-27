import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/testing.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart'
    show
        Alignment,
        EditableText,
        Element,
        FocusManager,
        RenderBox,
        TextEditingController;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

final a.ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// Builds its page anew after each [_change].
class _Live extends a.StatefulWidget {
  const _Live(this.build);
  final a.Widget Function() build;

  @override
  a.State<_Live> createState() => _LiveState();
}

class _LiveState extends a.State<_Live> {
  @override
  a.Widget build(a.BuildContext context) {
    _change = setState;
    return widget.build();
  }
}

late void Function(a.VoidCallback change) _change;
late a.PageWindow _window;

Future<void> _show(WidgetTester tester, a.Widget Function() build) async {
  await pumpPage(
    tester,
    _Live(
      () => WorkPage(
        theme: _theme,
        child: a.StyledBox(
          styles: const <a.BoxStyle>[
            a.BoxStyle(
              display: a.BoxDisplay.flex,
              direction: a.FlexDirection.column,
              height: a.Length.px(400),
            ),
          ],
          children: <a.Widget>[
            Peek((a.PageWindow found) => _window = found),
            build(),
          ],
        ),
      ),
    ),
    size: const Size(500, 400),
  );
  await tester.pumpAndSettle();
}

/// The id of the box with the focus.
String? get _focused => switch (FocusManager.instance.primaryFocus) {
  final BoxFocusNode node => node.box?.setup.id,
  _ => null,
};

/// The rows of the long list that are built.
List<String> _built(WidgetTester tester) => <String>[
  for (final PlacedBox box in styledBoxesIn(tester.binding.rootElement!))
    if (box.id case final String id when RegExp(r'^r\d+$').hasMatch(id)) id,
];

Future<void> _key(
  WidgetTester tester,
  LogicalKeyboardKey key, [
  LogicalKeyboardKey? held,
]) async {
  if (held != null) await tester.sendKeyDownEvent(held);
  await tester.sendKeyEvent(key);
  if (held != null) await tester.sendKeyUpEvent(held);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadThemeFonts);

  // The first one, as a theme keeps the platform that it is first drawn on.
  testWidgets('a count ends its row until a tool shows', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      () => WorkList(
        label: 'Rows',
        children: <a.Widget>[
          WorkRow(
            id: 'a',
            name: 'Cast',
            marks: const <a.Widget>[
              a.StyledBox(id: 'count', children: <a.Widget>[a.TextRun('6')]),
            ],
            tools: <a.Widget>[
              a.StyledBox(id: 'tool', tag: a.BoxTag.button, onTap: () {}),
            ],
            onTap: () {},
          ),
        ],
      ),
    );
    final Rect row = areaOf(tester, 'a-row');
    final Rect count = areaOf(tester, 'count');
    expect(row.right - count.right, 8);
    _window.focus('a');
    await tester.pumpAndSettle();
    expect(areaOf(tester, 'count'), count);
    expect(areaOf(tester, 'a-row'), row);
    expect(areaOf(tester, 'tool').right, greaterThan(count.left));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('rows are selected, renamed and moved with keys', (
    WidgetTester tester,
  ) async {
    List<String> ids = <String>['apple', 'banana', 'cherry'];
    Set<String> selected = <String>{};
    final List<String> names = <String>[];
    await _show(
      tester,
      () => WorkList(
        label: 'Fruit',
        selected: selected,
        onSelected: (Set<String> next) => _change(() => selected = next),
        onMove: (int from, int to) => _change(() {
          ids = <String>[...ids];
          ids.insert(to, ids.removeAt(from));
        }),
        children: <a.Widget>[
          for (final String id in ids)
            WorkRow(
              id: id,
              name: id,
              onTap: () => names.add('open $id'),
              onRename: names.add,
              key: a.ValueKey<String>(id),
            ),
        ],
      ),
    );
    _window.focus('apple');
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.space);
    await _key(
      tester,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.shiftLeft,
    );
    expect(selected, <String>{'apple', 'banana'});
    await _key(tester, LogicalKeyboardKey.escape);
    expect(selected, isEmpty);
    await _key(
      tester,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.altLeft,
    );
    expect(ids, <String>['apple', 'cherry', 'banana']);
    expect(_focused, 'banana');
    await _key(tester, LogicalKeyboardKey.f2);
    final TextEditingController name = tester
        .widget<EditableText>(find.byType(EditableText))
        .controller;
    expect(name.selection.textInside(name.text), 'banana');
    await tester.enterText(find.byType(EditableText), 'mango');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(names, <String>['mango']);
    expect(_focused, 'banana');
    await _key(tester, LogicalKeyboardKey.keyA);
    expect(_focused, 'apple');
  });

  testWidgets('a row shows its menu with a right press and the keys', (
    WidgetTester tester,
  ) async {
    int copies = 0;
    await _show(
      tester,
      () => WorkList(
        label: 'Fruit',
        children: <a.Widget>[
          for (final String id in <String>['apple', 'banana'])
            WorkRow(
              id: id,
              name: id,
              onTap: () {},
              menu: <a.ArcaneMenuItem>[
                a.MenuItemAction(label: 'Copy $id', onSelect: () => copies++),
              ],
            ),
        ],
      ),
    );
    await tester.tapAt(
      areaOf(tester, 'banana').center,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy banana'));
    await tester.pumpAndSettle();
    expect(copies, 1);
    expect(find.text('Copy banana'), findsNothing);
    expect(_focused, 'banana');
    _window.focus('apple');
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.contextMenu);
    expect(find.text('Copy apple'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text('Copy apple'), findsNothing);
    expect(_focused, 'apple');
  });

  testWidgets('a row is dragged between lists of a group', (
    WidgetTester tester,
  ) async {
    final Map<String, List<String>> lists = <String, List<String>>{
      'one': <String>['a', 'b', 'c'],
      'two': <String>['x'],
    };
    final WorkDragGroup group = WorkDragGroup();
    await _show(
      tester,
      () => a.StyledBox(
        children: <a.Widget>[
          for (final MapEntry<String, List<String>>(
                key: String name,
                value: List<String> ids,
              )
              in lists.entries)
            WorkOrder(
              label: name,
              group: group,
              onMove: (int from, int to) =>
                  _change(() => ids.insert(to, ids.removeAt(from))),
              onTake: (List<String> from, int to) => _change(() {
                for (final List<String> other in lists.values) {
                  other.removeWhere(from.contains);
                }
                ids.insertAll(to, from);
              }),
              items: <WorkOrderItem>[
                for (final String id in ids)
                  WorkOrderItem(WorkRow(id: id, name: id)),
              ],
            ),
        ],
      ),
    );
    Future<void> drag(String id, String to, Alignment part) async {
      final TestGesture mouse = await tester.startGesture(
        areaOf(tester, id).center,
        kind: PointerDeviceKind.mouse,
      );
      final Offset end = part.withinRect(areaOf(tester, to));
      for (int step = 1; step <= 4; step++) {
        await mouse.moveTo(
          Offset.lerp(areaOf(tester, id).center, end, step / 4)!,
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await mouse.up();
      await tester.pumpAndSettle();
    }

    await drag('a', 'c', const Alignment(0, .6));
    expect(lists['one'], <String>['b', 'c', 'a']);
    await drag('b', 'x', const Alignment(0, -.6));
    expect(lists['one'], <String>['c', 'a']);
    expect(lists['two'], <String>['b', 'x']);
  });

  testWidgets('the Tab key passes over the tools of the other rows', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      () => a.Column(
        children: <a.Widget>[
          WorkOrder(
            label: 'Steps',
            items: <WorkOrderItem>[
              for (final String id in <String>['wash', 'peel'])
                WorkOrderItem(
                  WorkRow(
                    id: id,
                    name: id,
                    onTap: () {},
                    keepsTools: true,
                    tools: <a.Widget>[
                      a.StyledBox(
                        id: 'drop-$id',
                        tag: a.BoxTag.button,
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
            ],
            add: a.StyledBox(id: 'add', tag: a.BoxTag.button, onTap: () {}),
          ),
        ],
      ),
    );
    _window.focus('peel');
    await tester.pumpAndSettle();
    final List<String?> seen = <String?>[];
    for (int i = 0; i < 2; i++) {
      await _key(tester, LogicalKeyboardKey.tab);
      seen.add(_focused);
    }
    for (int i = 0; i < 2; i++) {
      await _key(tester, LogicalKeyboardKey.tab, LogicalKeyboardKey.shiftLeft);
      seen.add(_focused);
    }
    expect(seen, <String>['drop-peel', 'add', 'drop-peel', 'peel']);
    await _key(tester, LogicalKeyboardKey.arrowUp);
    await _key(tester, LogicalKeyboardKey.tab);
    expect(_focused, 'drop-wash');
    await _key(tester, LogicalKeyboardKey.tab);
    expect(_focused, 'add');
  });

  testWidgets('a field in a row has its own keys', (WidgetTester tester) async {
    final List<String> texts = <String>['one', 'two'];
    await _show(
      tester,
      () => WorkList(
        label: 'Lines',
        children: <a.Widget>[
          for (final (int i, String text) in texts.indexed)
            WorkRow(
              id: 'line-$i',
              name: 'Line $i',
              field: a.StyledField(
                id: 'text-$i',
                value: text,
                onChanged: (String next) => texts[i] = next,
              ),
            ),
        ],
      ),
    );
    _window.focus('line-0');
    await tester.pumpAndSettle();
    expect(_focused, 'line-0');
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(_focused, 'line-1');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(_window.holdsFocus('text-1'), isTrue);
    await tester.enterText(find.byType(EditableText).last, 'three');
    await tester.pumpAndSettle();
    expect(texts, <String>['one', 'three']);
    await _key(tester, LogicalKeyboardKey.home);
    expect(_window.holdsFocus('text-1'), isTrue);
  });

  testWidgets('a list of thousands builds what is in sight', (
    WidgetTester tester,
  ) async {
    final List<String> ids = <String>[for (int i = 0; i < 20000; i++) 'r$i'];
    final WorkListPlace place = WorkListPlace();
    await _show(
      tester,
      () => WorkLongList(
        label: 'Rows',
        ids: ids,
        place: place,
        row: (int index) => WorkRow(name: 'Row $index', onTap: () {}),
      ),
    );
    expect(_built(tester).first, 'r0');
    expect(_built(tester).length, lessThan(50));
    _window.focus('r0');
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.end);
    expect(_focused, 'r19999');
    expect(areaOf(tester, 'r19999').bottom, closeTo(400, 1));
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(_focused, 'r19998');
    place.show('r700', focuses: true);
    await tester.pumpAndSettle();
    expect(_focused, 'r700');
    expect(areaOf(tester, 'r700').top, inInclusiveRange(0, 372));
    final double before = areaOf(tester, 'r700').top;
    await tester.sendEventToBinding(
      const PointerScrollEvent(
        position: Offset(200, 200),
        scrollDelta: Offset(0, 280),
      ),
    );
    await tester.pumpAndSettle();
    expect(areaOf(tester, 'r700').top, before - 280);
    expect(_built(tester), contains('r715'));
    expect(_built(tester).length, lessThan(70));
  });

  testWidgets('a long list has all its height where nothing limits it', (
    WidgetTester tester,
  ) async {
    final List<String> ids = <String>[for (int i = 0; i < 5000; i++) 'r$i'];
    await _show(
      tester,
      () => WorkScroll(
        id: 'around',
        child: a.StyledBox(
          styles: const <a.BoxStyle>[
            a.BoxStyle(
              display: a.BoxDisplay.flex,
              direction: a.FlexDirection.column,
            ),
          ],
          children: <a.Widget>[
            const a.StyledBox(
              id: 'head',
              styles: <a.BoxStyle>[
                a.BoxStyle(height: a.Length.px(60), shrink: 0),
              ],
            ),
            WorkLongList(
              label: 'Rows',
              ids: ids,
              row: (int index) => WorkRow(name: 'Row $index', onTap: () {}),
            ),
          ],
        ),
      ),
    );
    expect(areaOf(tester, 'head').top, 0);
    final double high = areaOf(tester, 'r0').height;
    expect(_window.scrollOf('around')!.maxY, 60 + 5000 * high - 400);
    expect(_built(tester).length, lessThan(80));
    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: const Offset(200, 200),
        scrollDelta: Offset(0, 60 + 100 * high),
      ),
    );
    await tester.pumpAndSettle();
    expect(areaOf(tester, 'r100').top, 0);
    expect(_built(tester).length, lessThan(80));
  });

  for (final bool mirrored in const <bool>[false, true]) {
    testWidgets('a closed row points into the page, mirrored: $mirrored', (
      WidgetTester tester,
    ) async {
      await pumpPage(
        tester,
        WorkPage(
          theme: _theme,
          rightToLeft: mirrored,
          child: a.StyledBox(
            children: <a.Widget>[
              WorkList(
                label: 'Files',
                children: <a.Widget>[
                  WorkRow(name: 'src', expanded: false, onTap: () {}),
                ],
              ),
              WorkGroup(
                label: 'More',
                open: false,
                onToggle: (_) {},
                builder: () => const a.StyledBox(),
              ),
            ],
          ),
        ),
      );
      final Finder arrows = find.text(a.ArcaneIcon.chevronRight().character);
      expect(arrows, findsNWidgets(2));
      for (final Element arrow in arrows.evaluate()) {
        // The host turns the icon, so the page asks for the same one.
        final RenderBox box = arrow.renderObject! as RenderBox;
        final double turned = box.getTransformTo(null).entry(0, 0);
        expect(turned, mirrored ? -1 : 1);
      }
    });
  }
}
