import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  final List<String> notes = <String>[];
  setUp(notes.clear);

  a.StyledBox box(
    String id, {
    a.BoxTag tag = a.BoxTag.button,
    int? tabIndex,
    bool disabled = false,
    bool inert = false,
    String? href,
    a.BoxStyle style = const a.BoxStyle(),
    a.BoxSemantics semantics = const a.BoxSemantics(),
  }) => a.StyledBox(
    id: id,
    tag: tag,
    tabIndex: tabIndex,
    disabled: disabled,
    inert: inert,
    href: href,
    semantics: semantics,
    styles: <a.BoxStyle>[style],
    onTap: () => notes.add('tap $id'),
    onFocus: (bool has) {
      if (has) notes.add(id);
    },
    children: <a.Widget>[a.TextRun(id)],
  );

  Future<List<String>> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool shift = false,
  }) async {
    notes.clear();
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    await tester.pump();
    return List<String>.of(notes);
  }

  testWidgets('tab visits the controls in the order of the page', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      box('one'),
      box('plain', tag: a.BoxTag.div),
      box('off', disabled: true),
      box('stands', semantics: const a.BoxSemantics(disabled: true)),
      box('passed', tabIndex: -1),
      box('made', tag: a.BoxTag.div, tabIndex: 0),
      box('behind', inert: true),
      box('gone', style: const a.BoxStyle(display: a.BoxDisplay.none)),
      box('unseen', style: const a.BoxStyle(visible: false)),
      box('link', tag: a.BoxTag.a, href: '/there'),
      const a.StyledField(id: 'field'),
      box('first', tabIndex: 1),
    ]);
    window.focus('one');
    await tester.pump();
    final List<String> way = <String>[];
    for (int i = 0; i < 3; i++) {
      way.addAll(await press(tester, LogicalKeyboardKey.tab));
    }
    expect(way, <String>['stands', 'made', 'link']);
    expect(await press(tester, LogicalKeyboardKey.tab, shift: true), <String>[
      'made',
    ]);
    window.focus('passed');
    await tester.pump();
    expect(await press(tester, LogicalKeyboardKey.enter), <String>[
      'tap passed',
    ]);
  });

  testWidgets('space and enter press a button, enter follows a link', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      box('button'),
      box('link', tag: a.BoxTag.a, href: '#there'),
      const a.StyledBox(
        id: 'plain',
        tag: a.BoxTag.a,
        href: '#there',
        children: <a.Widget>[a.TextRun('plain')],
      ),
      box('made', tag: a.BoxTag.div, tabIndex: 0),
      box('stands', semantics: const a.BoxSemantics(disabled: true)),
    ]);
    Future<List<String>> pressed(String id) async {
      window.focus(id);
      await tester.pump();
      return <String>[
        ...await press(tester, LogicalKeyboardKey.enter),
        ...await press(tester, LogicalKeyboardKey.space),
      ];
    }

    expect(await pressed('button'), <String>['tap button', 'tap button']);
    expect(await pressed('link'), <String>['tap link']);
    expect(window.address.fragment, isEmpty);
    await pressed('plain');
    expect(window.address.fragment, 'there');
    expect(await pressed('made'), isEmpty);
    expect(await pressed('stands'), <String>['tap stands', 'tap stands']);
  });

  testWidgets('a box around can use a key that would press a button', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final List<a.BoxKey> used = <a.BoxKey>[];
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      a.StyledBox(
        onKey: (a.KeyPress press) {
          used.add(press.key);
          return press.key == a.BoxKey.space;
        },
        children: <a.Widget>[box('button')],
      ),
    ]);
    window.focus('button');
    await tester.pump();
    expect(await press(tester, LogicalKeyboardKey.space), isEmpty);
    expect(await press(tester, LogicalKeyboardKey.enter), <String>[
      'tap button',
    ]);
    expect(used, <a.BoxKey>[a.BoxKey.space, a.BoxKey.enter]);
  });

  testWidgets('the focus shows after a key and not after a click', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpPage(
      tester,
      a.StyledPage(
        style: plainStyle,
        focus: const a.BoxStyle(height: a.Length.px(50)),
        child: a.StyledBox(
          children: <a.Widget>[
            Peek((a.PageWindow found) => window = found),
            box('one', style: const a.BoxStyle(height: a.Length.px(30))),
            box('two', style: const a.BoxStyle(height: a.Length.px(30))),
          ],
        ),
      ),
    );
    await tester.tapAt(
      areaOf(tester, 'one').center,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(notes, contains('one'));
    expect(window.showsFocus, isFalse);
    expect(areaOf(tester, 'one').height, 30);
    await press(tester, LogicalKeyboardKey.tab);
    expect(window.showsFocus, isTrue);
    expect(areaOf(tester, 'two').height, 50);
  });

  testWidgets('the page scrolls with the keys of a browser', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      box('one'),
      const a.StyledBox(
        styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(3000))],
      ),
    ]);
    window.focus('one');
    await tester.pump();
    Future<double> after(LogicalKeyboardKey key) async {
      await press(tester, key);
      await tester.pumpAndSettle();
      return window.scroll.y;
    }

    expect(await after(LogicalKeyboardKey.arrowDown), 40);
    expect(await after(LogicalKeyboardKey.pageDown), closeTo(302.5, 1));
    expect(await after(LogicalKeyboardKey.arrowUp), closeTo(262.5, 1));
    expect(await after(LogicalKeyboardKey.end), window.scroll.maxY);
    expect(await after(LogicalKeyboardKey.home), 0);
  });

  testWidgets('a summary folds its details open with a key', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    a.Widget details({bool open = false}) => a.StyledBox(
      tag: a.BoxTag.details,
      open: open,
      onToggle: (bool open) => notes.add('open $open'),
      children: <a.Widget>[
        const a.StyledBox(
          tag: a.BoxTag.summary,
          id: 'summary',
          styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(30))],
        ),
        box('inside', style: const a.BoxStyle(height: a.Length.px(50))),
      ],
    );
    Future<void> show({bool open = false}) => pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      details(open: open),
      const a.StyledBox(id: 'after'),
    ]);
    await show();
    expect(areaOf(tester, 'after').top, 30);
    window.focus('summary');
    await tester.pump();
    expect(await press(tester, LogicalKeyboardKey.tab), isEmpty);
    window.focus('summary');
    await tester.pump();
    expect(await press(tester, LogicalKeyboardKey.enter), <String>[
      'open true',
    ]);
    expect(areaOf(tester, 'after').top, 80);
    expect(await press(tester, LogicalKeyboardKey.tab), <String>['inside']);

    // Another build does not take back what the reader did.
    await show();
    expect(areaOf(tester, 'after').top, 80);
    window.focus('summary');
    await tester.pump();
    expect(await press(tester, LogicalKeyboardKey.space), <String>[
      'open false',
    ]);
    expect(areaOf(tester, 'after').top, 30);
  });

  testWidgets('moveFocus goes through the boxes it is given', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      box('before'),
      a.StyledBox(
        id: 'menu',
        children: <a.Widget>[box('a'), box('b', tabIndex: -1), box('c')],
      ),
    ]);
    Future<String> step(int by, {bool wraps = false}) async {
      notes.clear();
      window.moveFocus(const <String>['menu'], by, wraps: wraps);
      await tester.pump();
      return notes.join();
    }

    expect(await step(1), 'a');
    expect(await step(1), 'b');
    expect(await step(1), 'c');
    expect(await step(1), '');
    expect(await step(1, wraps: true), 'a');
    expect(await step(-1, wraps: true), 'c');
    window.focus('before');
    await tester.pump();
    expect(await step(-1), 'c');
  });
}
