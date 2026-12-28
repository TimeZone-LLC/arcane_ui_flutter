import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/testing.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

const a.BoxStyle _tall = a.BoxStyle(height: a.Length.px(2000));

/// Opens dialogs over each other and takes the last one away when asked.
class _Stack extends a.StatefulWidget {
  const _Stack(this.notes, {this.stays = false, this.usesKey = false});
  final List<String> notes;

  /// Whether the app leaves a dialog open that asks to go.
  final bool stays;

  /// Whether a button in the dialog has a use for Escape itself.
  final bool usesKey;

  @override
  a.State<_Stack> createState() => _StackState();
}

class _StackState extends a.State<_Stack> {
  int _count = 0;

  a.StyledBox _button(String id, a.VoidCallback onTap) => a.StyledBox(
    tag: a.BoxTag.button,
    id: id,
    styles: const <a.BoxStyle>[
      a.BoxStyle(width: a.Length.px(80), height: a.Length.px(30)),
    ],
    onTap: onTap,
    onFocus: (bool has) {
      if (has) widget.notes.add(id);
    },
    onKey: (a.KeyPress press) => widget.usesKey && press.key == a.BoxKey.escape,
    children: <a.Widget>[a.TextRun(id)],
  );

  void _open() => setState(() => _count++);

  @override
  a.Widget build(a.BuildContext context) => a.StyledBox(
    // Neither the shift nor the clip of a box around counts for a dialog.
    styles: const <a.BoxStyle>[
      a.BoxStyle(
        shift: a.Shift(x: a.Length.px(10)),
        width: a.Length.px(200),
        height: a.Length.px(100),
        overflowX: a.BoxOverflow.hidden,
        overflowY: a.BoxOverflow.hidden,
      ),
    ],
    children: <a.Widget>[
      _button('open', _open),
      _button('behind', () => widget.notes.add('tap behind')),
      for (int i = 1; i <= _count; i++)
        a.StyledBox(
          key: a.ValueKey<int>(i),
          tag: a.BoxTag.dialog,
          id: 'dialog $i',
          semantics: a.BoxSemantics(label: 'Dialog $i'),
          styles: const <a.BoxStyle>[
            a.BoxStyle(padding: a.Insets.all(a.Length.px(150))),
          ],
          onTap: () => widget.notes.add('tap dialog $i'),
          onDismiss: () {
            widget.notes.add('dismiss $i');
            if (!widget.stays) setState(() => _count--);
          },
          children: <a.Widget>[
            _button('more $i', _open),
            _button('done $i', () => setState(() => _count--)),
          ],
        ),
    ],
  );
}

void main() {
  setUpAll(loadThemeFonts);

  final List<String> notes = <String>[];
  setUp(notes.clear);

  late a.PageWindow window;

  Future<void> show(
    WidgetTester tester, {
    bool stays = false,
    bool usesKey = false,
  }) => pumpBoxes(tester, <a.Widget>[
    Peek((a.PageWindow found) => window = found),
    _Stack(notes, stays: stays, usesKey: usesKey),
    const a.StyledBox(styles: <a.BoxStyle>[_tall]),
  ]);

  Future<void> tap(WidgetTester tester, String id) async {
    await tester.tapAt(areaOf(tester, id).center);
    await tester.pumpAndSettle();
  }

  Future<List<String>> press(
    WidgetTester tester,
    LogicalKeyboardKey key,
  ) async {
    notes.clear();
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
    return List<String>.of(notes);
  }

  Set<String?> ids(WidgetTester tester) => <String?>{
    for (final PlacedBox box in styledBoxesIn(tester.binding.rootElement!))
      box.id,
  };

  testWidgets('a dialog fills the window also where the page has scrolled', (
    WidgetTester tester,
  ) async {
    await show(tester);
    window.scroll.moveTo(y: 10);
    await tester.pump();
    await tap(tester, 'open');
    // The places are those on the page.
    expect(areaOf(tester, 'dialog 1'), const Rect.fromLTWH(0, 10, 400, 300));
    expect(areaOf(tester, 'more 1').topLeft, const Offset(150, 160));
  });

  testWidgets('a dialog is an open box for its styles', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, const <a.Widget>[
      a.StyledBox(
        tag: a.BoxTag.dialog,
        children: <a.Widget>[
          a.StyledBox(
            id: 'sheet',
            styles: <a.BoxStyle>[
              a.BoxStyle(
                height: a.Length.px(10),
                on: <a.BoxOn>[
                  a.BoxOn(
                    a.BoxWhen.around('sheets', a.BoxState.open),
                    a.BoxStyle(height: a.Length.px(20)),
                  ),
                ],
              ),
            ],
          ),
        ],
        groups: <String>['sheets'],
      ),
    ]);
    expect(areaOf(tester, 'sheet').height, 20);
  });

  testWidgets('the focus goes in, stays there and comes back', (
    WidgetTester tester,
  ) async {
    await show(tester);
    window.focus('open');
    await tester.pump();
    expect(await press(tester, LogicalKeyboardKey.enter), <String>['more 1']);
    expect(await press(tester, LogicalKeyboardKey.tab), <String>['done 1']);
    expect(await press(tester, LogicalKeyboardKey.tab), <String>['more 1']);
    window.focus('behind');
    await tester.pump();
    expect(notes, <String>['more 1']);
    expect(await press(tester, LogicalKeyboardKey.escape), <String>[
      'dismiss 1',
      'open',
    ]);
    expect(ids(tester), isNot(contains('dialog 1')));
  });

  testWidgets('a press beside its content is one on the dialog', (
    WidgetTester tester,
  ) async {
    await show(tester);
    final Offset behind = areaOf(tester, 'behind').center;
    await tap(tester, 'open');
    notes.clear();
    await tester.tapAt(behind);
    await tester.pumpAndSettle();
    expect(notes, <String>['tap dialog 1']);
    await tap(tester, 'done 1');
    notes.clear();
    await tester.tapAt(behind);
    await tester.pumpAndSettle();
    expect(notes, contains('tap behind'));
  });

  testWidgets('Escape and back ask the one on top', (
    WidgetTester tester,
  ) async {
    await show(tester);
    await tap(tester, 'open');
    await tap(tester, 'more 1');
    expect(ids(tester), containsAll(<String>['dialog 1', 'dialog 2']));
    expect(await press(tester, LogicalKeyboardKey.escape), <String>[
      'dismiss 2',
      'more 1',
    ]);
    notes.clear();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(notes, contains('dismiss 1'));
    expect(ids(tester), isNot(contains('dialog 1')));
  });

  testWidgets('it stays until the app takes it away', (
    WidgetTester tester,
  ) async {
    await show(tester, stays: true);
    await tap(tester, 'open');
    for (int i = 0; i < 2; i++) {
      expect(await press(tester, LogicalKeyboardKey.escape), <String>[
        'dismiss 1',
      ]);
    }
    expect(ids(tester), contains('dialog 1'));
  });

  testWidgets('a control in it can keep Escape for itself', (
    WidgetTester tester,
  ) async {
    await show(tester, usesKey: true);
    await tap(tester, 'open');
    expect(await press(tester, LogicalKeyboardKey.escape), isEmpty);
    expect(ids(tester), contains('dialog 1'));
  });

  testWidgets('a screen reader finds nothing behind it', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    List<String> read() => <String>[
      for (final SemanticsNode node
          in tester.semantics.simulatedAccessibilityTraversal())
        node.label,
    ];
    await show(tester);
    expect(read(), <String>['open', 'behind']);
    await tap(tester, 'open');
    expect(read(), isNot(contains('behind')));
    expect(read(), containsAllInOrder(<String>['more 1', 'done 1']));
    final SemanticsData dialog = find.semantics
        .byLabel('Dialog 1')
        .evaluate()
        .single
        .getSemanticsData();
    expect(dialog.flagsCollection.scopesRoute, isTrue);
    await tap(tester, 'done 1');
    expect(read(), <String>['open', 'behind']);
    handle.dispose();
  });

  testWidgets('without a page it lies over the window', (
    WidgetTester tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 300);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Column(
          children: <a.Widget>[const a.Text('Before'), _Stack(notes)],
        ),
      ),
    );
    await tester.pump();
    await tap(tester, 'open');
    expect(areaOf(tester, 'dialog 1'), const Rect.fromLTWH(0, 0, 400, 300));
    expect(await press(tester, LogicalKeyboardKey.escape), <String>[
      'dismiss 1',
      'open',
    ]);
  });
}
