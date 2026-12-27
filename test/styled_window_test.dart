import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

typedef _Act = void Function(a.PageWindow page);

/// Turns to the page when it comes and when it goes.
class _Parting extends a.StatefulWidget {
  const _Parting({required this.onStart, required this.onEnd});
  final _Act onStart, onEnd;

  @override
  a.State<_Parting> createState() => _PartingState();
}

class _PartingState extends a.State<_Parting> {
  late a.PageWindow _window;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _window = a.PageWindow.of(context);
    widget.onStart(_window);
  }

  @override
  void dispose() {
    widget.onEnd(_window);
    super.dispose();
  }

  @override
  a.Widget build(a.BuildContext context) => const a.StyledBox();
}

/// Builds again whenever the page scrolls.
class _Counter extends a.StatefulWidget {
  const _Counter({required this.onScroll});
  final a.VoidCallback onScroll;

  @override
  a.State<_Counter> createState() => _CounterState();
}

class _CounterState extends a.State<_Counter> {
  a.VoidCallback? _end;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a.PageWindow window = a.PageWindow.of(context);
    window.afterBuild(() {
      _end ??= window.scroll.follow(() => setState(widget.onScroll));
    });
  }

  @override
  void dispose() {
    _end?.call();
    super.dispose();
  }

  @override
  a.Widget build(a.BuildContext context) => const a.StyledBox();
}

/// A button over a choice that goes away with the first key.
class _Choice extends a.StatefulWidget {
  const _Choice({required this.onFocus});
  final a.ValueChanged<String> onFocus;

  @override
  a.State<_Choice> createState() => _ChoiceState();
}

class _ChoiceState extends a.State<_Choice> {
  bool _isOpen = true;

  @override
  a.Widget build(a.BuildContext context) => a.StyledBox(
    children: <a.Widget>[
      _button('button'),
      a.StyledBox(
        styles: <a.BoxStyle>[
          if (!_isOpen) const a.BoxStyle(display: a.BoxDisplay.none),
        ],
        children: <a.Widget>[_button('one'), _button('two')],
      ),
      _button('next'),
    ],
  );

  a.StyledBox _button(String id) => a.StyledBox(
    id: id,
    tag: a.BoxTag.button,
    onFocus: (bool has) {
      if (has) widget.onFocus(id);
    },
    onKey: (a.KeyPress press) {
      a.PageWindow.of(context).focus('button');
      setState(() => _isOpen = false);
      return false;
    },
  );
}

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a page knows whether something on it has the focus', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      const a.StyledBox(
        id: 'box',
        children: <a.Widget>[
          a.StyledBox(
            id: 'button',
            tag: a.BoxTag.button,
            children: <a.Widget>[a.TextRun('Press')],
          ),
          a.StyledField(id: 'field'),
        ],
      ),
      const a.StyledBox(id: 'words', children: <a.Widget>[a.TextRun('Words')]),
    ]);
    bool holds(String id) => window.holdsFocus(id);
    expect(window.hasFocus, isFalse);
    expect(holds('box'), isFalse);
    window.focus('field');
    await tester.pump();
    expect((holds('field'), holds('box')), (true, true));
    window.focus('button');
    await tester.pump();
    expect(window.hasFocus, isTrue);
    expect((holds('button'), holds('box')), (true, true));
    expect((holds('words'), holds('nowhere')), (false, false));
    await tester.tapAt(areaOf(tester, 'words').centerLeft);
    await tester.pump(const Duration(milliseconds: 400));
    expect(window.hasFocus, isFalse);
  });

  testWidgets('keys that no box has used go to the page, last follower first', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final List<String> notes = <String>[];
    bool used = false;
    await pumpPage(
      tester,
      a.StyledPage(
        style: plainStyle,
        onKey: (a.KeyPress press) {
          notes.add('page');
          return true;
        },
        child: a.StyledBox(
          children: <a.Widget>[
            Peek((a.PageWindow found) => window = found),
            a.StyledBox(
              id: 'button',
              tag: a.BoxTag.button,
              onKey: (a.KeyPress press) {
                notes.add('box');
                return used;
              },
            ),
          ],
        ),
      ),
    );
    final a.VoidCallback end = window.onKey((a.KeyPress press) {
      notes.add('first');
      return false;
    });
    window.onKey((a.KeyPress press) {
      notes.add('last');
      return press.key == a.BoxKey.escape;
    });
    window.focus('button');
    await tester.pump();
    Future<List<String>> press(LogicalKeyboardKey key) async {
      notes.clear();
      await tester.sendKeyEvent(key);
      return notes;
    }

    expect(await press(LogicalKeyboardKey.home), <String>[
      'box',
      'last',
      'first',
      'page',
    ]);
    expect(await press(LogicalKeyboardKey.escape), <String>['box', 'last']);
    end();
    expect(await press(LogicalKeyboardKey.home), <String>[
      'box',
      'last',
      'page',
    ]);
    used = true;
    expect(await press(LogicalKeyboardKey.escape), <String>['box']);
  });

  testWidgets('tab goes on from the box that a key handler gave the focus', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final List<String> notes = <String>[];
    a.StyledBox button(String id, {a.KeyHandler? onKey}) => a.StyledBox(
      id: id,
      tag: a.BoxTag.button,
      onFocus: (bool has) => notes.add('$id $has'),
      onKey: onKey,
    );
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      button(
        'first',
        onKey: (a.KeyPress press) {
          window.focus('third');
          return false;
        },
      ),
      button('second'),
      button('third'),
      button('fourth'),
    ]);
    window.focus('first');
    await tester.pump();
    notes.clear();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(notes.last, 'fourth true');
    expect(notes, isNot(contains('second true')));
  });

  testWidgets('a box lets go of the scroll as it leaves the page', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    Future<void> show({required bool holds}) => pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      if (holds)
        _Parting(
          onStart: (a.PageWindow page) => page.holdScroll(true),
          onEnd: (a.PageWindow page) => page.holdScroll(false),
        ),
      const a.StyledBox(
        styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(2000))],
      ),
    ]);
    Future<double> wheel() async {
      await tester.sendEventToBinding(
        const PointerScrollEvent(
          position: Offset(200, 150),
          scrollDelta: Offset(0, 50),
        ),
      );
      await tester.pump();
      return window.scroll.y;
    }

    await show(holds: true);
    await tester.pump();
    expect(await wheel(), 0);
    await show(holds: false);
    expect(tester.takeException(), isNull);
    await tester.pump();
    expect(await wheel(), 50);
  });

  testWidgets('a page can be moved while it is being built', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    int moves = 0;
    _Act? run;
    Future<void> show(int step) => pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) {
        window = found;
        run?.call(found);
      }),
      _Counter(onScroll: () => moves++),
      if (step == 0)
        _Parting(
          onStart: (_) {},
          onEnd: (a.PageWindow page) => page.scroll.moveTo(y: 100),
        ),
      const a.StyledBox(
        styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(1000))],
      ),
      const a.StyledBox(id: 'low', tag: a.BoxTag.button),
      const a.StyledBox(
        styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(1000))],
      ),
    ]);
    await show(0);
    await show(1);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(window.scroll.y, 100);
    expect(moves, 1);

    for (final (_Act act, double end) in <(_Act, double)>[
      ((a.PageWindow page) => page.scroll.moveTo(y: 200), 200),
      ((a.PageWindow page) => page.reveal('low'), 1000),
      ((a.PageWindow page) => page.open('#top'), 0),
      ((a.PageWindow page) => page.focus('low'), 700),
    ]) {
      run = act;
      await show(1);
      run = null;
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(window.scroll.y, closeTo(end, 24));
    }
  });

  testWidgets('tab passes what a key handler has just hidden', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final List<String> notes = <String>[];
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      _Choice(onFocus: notes.add),
    ]);
    window.focus('two');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.pump();
    expect(notes.last, 'next');
  });
}
