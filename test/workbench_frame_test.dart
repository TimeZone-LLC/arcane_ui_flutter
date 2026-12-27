import 'dart:io';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart';
import 'package:arcane_ui_flutter/src/page_files.dart';
import 'package:arcane_ui_flutter/testing.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show FocusManager;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

final a.ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// Builds its page anew after each [set].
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

Future<void> _set(WidgetTester tester, a.VoidCallback change) async {
  _change(change);
  await tester.pump();
  await tester.pump();
}

Future<void> _show(
  WidgetTester tester,
  a.Widget Function() build, {
  List<a.Widget> Function()? overlays,
  a.KeyHandler? onKey,
}) => pumpPage(
  tester,
  _Live(
    () => WorkPage(
      theme: _theme,
      onKey: onKey,
      overlays: overlays?.call() ?? const <a.Widget>[],
      child: build(),
    ),
  ),
  size: const Size(1200, 700),
);

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a column slides and its content keeps its width', (
    WidgetTester tester,
  ) async {
    bool open = true;
    await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        side: WorkPane(
          label: 'Files',
          width: 300,
          open: open,
          child: const a.StyledBox(id: 'files'),
        ),
        content: const a.StyledBox(id: 'work'),
      ),
    );
    await tester.pump();
    double width() => areaOf(tester, WorkFrame.sideId).width;
    expect(width(), 300);

    await _set(tester, () => open = false);
    await tester.pump(const Duration(milliseconds: 60));
    expect(width(), inExclusiveRange(0, 300));
    expect(areaOf(tester, 'files').width, 300);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(areaOf(tester, 'work').left, 0);

    await _set(tester, () => open = true);
    await tester.pump(const Duration(milliseconds: 60));
    expect(width(), inExclusiveRange(0, 300));
    expect(areaOf(tester, 'files').width, 300);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(width(), 300);
  });

  testWidgets('a column takes a new width and leaves the focus alone', (
    WidgetTester tester,
  ) async {
    bool there = true;
    double width = 300;
    late a.PageWindow window;
    a.StyledBox button(String id) => a.StyledBox(
      id: id,
      tag: a.BoxTag.button,
      children: <a.Widget>[a.TextRun(id)],
    );
    await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        side: there
            ? WorkPane(label: 'Files', width: width, child: button('file'))
            : null,
        content: a.Builder(
          builder: (a.BuildContext context) {
            window = a.PageWindow.of(context);
            return button('row');
          },
        ),
      ),
    );
    final Offset edge = areaOf(tester, WorkFrame.sideId).centerRight;
    await tester.dragFrom(
      edge + const Offset(.5, 0),
      const Offset(40, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(areaOf(tester, WorkFrame.sideId).width, 340);
    await _set(tester, () => width = 240);
    expect(areaOf(tester, WorkFrame.sideId).width, 240);

    window.focus('file');
    await tester.pump();
    window.afterBuild(() => window.focus('row'));
    await _set(tester, () => there = false);
    await tester.pumpAndSettle();
    expect(window.holdsFocus('row'), isTrue);
  });

  testWidgets('tools that do not fit go into the menu', (
    WidgetTester tester,
  ) async {
    double width = 400;
    await _show(
      tester,
      // The page itself makes its first box as wide as the window.
      () => a.StyledBox(
        children: <a.Widget>[
          a.StyledBox(
            styles: <a.BoxStyle>[a.BoxStyle(width: a.Length.px(width))],
            children: <a.Widget>[
              WorkBar(
                tools: WorkTools(<WorkTool>[
                  for (final String name in const <String>[
                    'One',
                    'Two',
                    'Three',
                  ])
                    WorkTool(name, onPressed: () {}),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final SemanticsHandle speech = tester.ensureSemantics();
    expect(find.semantics.byLabel('Three'), findsOne);
    expect(find.semantics.byLabel('More'), findsNothing);

    width = 130;
    await _set(tester, () {});
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('One'), findsOne);
    expect(find.semantics.byLabel('Three'), findsNothing);
    expect(find.semantics.byLabel('More'), findsOne);

    width = 400;
    await _set(tester, () {});
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('Three'), findsOne);
    speech.dispose();
  });

  testWidgets('a key of the keyboard runs its shortcut', (
    WidgetTester tester,
  ) async {
    final List<String> ran = <String>[];
    final WorkShortcuts shortcuts = WorkShortcuts(<WorkShortcut>[
      WorkShortcut('Mod+S', 'Save', action: () => ran.add('save')),
      WorkShortcut('F9', 'Run', action: () => ran.add('run')),
      WorkShortcut('G', 'Grid', action: () => ran.add('grid')),
    ]);
    await _show(
      tester,
      () => WorkSearch(
        id: 'find',
        label: 'Search',
        value: '',
        onChanged: (String _) {},
      ),
      onKey: shortcuts.handle,
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f9);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    expect(ran, <String>['save', 'run', 'grid']);

    await tester.tapAt(areaOf(tester, 'find').center);
    await tester.pump();
    ran.clear();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    await tester.sendKeyEvent(LogicalKeyboardKey.f9);
    expect(ran, <String>['run'], reason: 'the letter goes into the field');
  });

  final Map<String, a.Widget> popups = <String, a.Widget>{
    'popover': WorkPopover(
      trigger: const a.Button(label: 'Open'),
      label: 'Grid',
      builder: (a.VoidCallback close) =>
          a.Button(label: 'Inside', onPressed: close),
    ),
    'menu': a.ArcaneDropdownMenu(
      trigger: const a.Button(label: 'Open'),
      items: <a.ArcaneMenuItem>[
        a.MenuItemAction(label: 'Inside', onSelect: () {}),
      ],
    ),
    'date': a.ArcaneDatePicker(onChanged: (_) {}),
  };
  for (final String popup in popups.keys) {
    testWidgets('Escape closes a $popup before the drawer under it', (
      WidgetTester tester,
    ) async {
      int closed = 0;
      late a.PageWindow window;
      await _show(
        tester,
        () => WorkFrame(
          toolbar: const WorkBar(),
          side: WorkPane(
            label: 'Files',
            drawer: true,
            coversBelow: 1300,
            onDrawer: (_) => closed++,
            child: a.StyledBox(
              children: <a.Widget>[
                popups[popup]!,
                Peek((a.PageWindow found) => window = found),
                const a.StyledBox(id: 'rest', tabIndex: 0),
              ],
            ),
          ),
          content: const a.TextRun('Work'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final Finder inside = popup == 'date'
          ? find.text('We')
          : find.text('Inside');
      await tester.tapAt(
        areaOf(tester, WorkFrame.sideId).topLeft + const Offset(30, 14),
      );
      await tester.pumpAndSettle();
      expect(inside, findsWidgets);
      window.focus('rest');
      await tester.pump();
      expect(inside, findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(inside, findsNothing);
      expect(closed, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(closed, 1);
    });
  }

  testWidgets('a dialog starts at the chosen one of its tabs', (
    WidgetTester tester,
  ) async {
    int chosen = 1;
    await _show(
      tester,
      () => a.ArcaneDialog(
        title: 'Settings',
        isOpen: true,
        showCloseButton: false,
        onClose: () {},
        child: WorkTabs<int>(
          id: 'part',
          label: 'Part',
          tabs: const <WorkTab<int>>[
            WorkTab<int>(0, 'Files'),
            WorkTab<int>(1, 'Server'),
            WorkTab<int>(2, 'Look'),
          ],
          selected: chosen,
          onSelected: (int next) => chosen = next,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // From the tab in the middle, one step goes to the last one.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(chosen, 2);
  });

  testWidgets('a notice keeps to one line in a narrow window', (
    WidgetTester tester,
  ) async {
    const String words =
        'The connection to the server of the lobby is lost since an hour';
    await pumpPage(
      tester,
      WorkPage(
        theme: _theme,
        child: WorkFrame(
          toolbar: const WorkBar(),
          notice: WorkNotices(<WorkNotice>[
            WorkNotice(
              id: 'lost',
              tone: WorkTone.problem,
              text: words,
              actions: <WorkAction>[
                WorkAction('Try now', () {}),
                WorkAction('Show', () {}),
              ],
              onDismiss: () {},
            ),
          ]),
          content: const a.TextRun('Work'),
        ),
      ),
      size: const Size(390, 700),
    );
    await tester.pumpAndSettle();
    final Rect text = styledBoxesIn(tester.binding.rootElement!)
        .firstWhere((PlacedBox box) => box.tag == 'span' && box.id == null)
        .rect!;
    final Rect tool = tester.getRect(find.text('Try now'));
    expect(text.height, lessThan(50));
    expect(text.center.dy, closeTo(tool.center.dy, 1));
    expect(text.right, lessThan(tool.left));
    expect(text.width, greaterThan(40));
    expect(
      tester.getRect(find.text('Show')).center.dy,
      closeTo(tool.center.dy, 1),
    );
    await tester.tapAt(text.center);
    await tester.pumpAndSettle();
    expect(find.text(words), findsOne);
  });

  testWidgets('a question starts at the safe answer', (
    WidgetTester tester,
  ) async {
    final WorkQuestions questions = WorkQuestions();
    await _show(
      tester,
      () => const a.StyledBox(),
      overlays: () => <a.Widget>[WorkQuestionDialog(questions)],
    );
    final Future<WorkAnswer> answer = questions.ask(
      const WorkQuestion(
        'Delete lobby.json?',
        main: 'Delete',
        destructive: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete lobby.json?'), findsOne);
    expect(FocusManager.instance.primaryFocus, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(await answer, WorkAnswer.cancel);
    expect(find.text('Delete lobby.json?'), findsNothing);
  });

  testWidgets('says that it has no full screen and takes no files', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow page) => window = page),
    ]);
    expect(window.takesFiles, isFalse);
    expect(window.fullScreen.isSupported, isFalse);
    expect(await window.fullScreen.enter('view'), isFalse);
  });

  testWidgets('a question of one line has no empty part', (
    WidgetTester tester,
  ) async {
    final WorkQuestions questions = WorkQuestions();
    await _show(
      tester,
      () => const a.StyledBox(),
      overlays: () => <a.Widget>[WorkQuestionDialog(questions)],
    );
    Future<double> gap(WorkQuestion question) async {
      questions.ask(question);
      await tester.pumpAndSettle();
      final double gap =
          tester.getRect(find.text('Kick')).top -
          tester.getRect(find.text(question.title)).bottom;
      questions.answer(WorkAnswer.cancel);
      await tester.pumpAndSettle();
      return gap;
    }

    const String title = 'Kick Magic_Psycho?';
    final double bare = await gap(const WorkQuestion(title, main: 'Kick'));
    final double full = await gap(
      const WorkQuestion(title, text: 'They can come back.', main: 'Kick'),
    );
    // Half of the title bar, its line, the room of the buttons, half of one.
    expect(bare, lessThan(28));
    expect(full, greaterThan(bare + 30));
  });

  testWidgets('tabs keep their height, and one that rests is not chosen', (
    WidgetTester tester,
  ) async {
    String chosen = 'Edit';
    await _show(
      tester,
      () => a.StyledBox(
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            display: a.BoxDisplay.flex,
            direction: a.FlexDirection.column,
            height: a.Length.px(200),
          ),
        ],
        children: <a.Widget>[
          WorkTabs<String>(
            id: 'tabs',
            label: 'Parts',
            selected: chosen,
            onSelected: (String value) => _change(() => chosen = value),
            tabs: const <WorkTab<String>>[
              WorkTab<String>('Edit', 'Edit'),
              WorkTab<String>('Text', 'Text', disabledBecause: 'No text'),
              WorkTab<String>('Preview', 'Preview'),
            ],
          ),
          const a.StyledBox(
            styles: <a.BoxStyle>[
              a.BoxStyle(shrink: 0, height: a.Length.px(400)),
            ],
          ),
        ],
      ),
    );
    expect(areaOf(tester, 'tabs').height, 44, reason: 'room for a finger');
    await tester.tapAt(areaOf(tester, 'tabs-1').center);
    await tester.pump();
    expect(chosen, 'Edit');
    await tester.tapAt(areaOf(tester, 'tabs-2').center);
    await tester.pump();
    expect(chosen, 'Preview');
  });

  testWidgets('a split stacks its parts, each with all of it', (
    WidgetTester tester,
  ) async {
    a.Widget part(String id) => WorkScroll(
      id: id,
      child: const a.StyledBox(
        styles: <a.BoxStyle>[a.BoxStyle(shrink: 0, height: a.Length.px(500))],
      ),
    );
    bool rows = false;
    await _show(
      tester,
      () => a.StyledBox(
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            display: a.BoxDisplay.flex,
            direction: a.FlexDirection.column,
            height: a.Length.px(400),
          ),
        ],
        children: <a.Widget>[
          WorkSplit(
            label: 'Map',
            rows: rows,
            size: 220,
            stacksBelow: 4000,
            first: part('first'),
            second: part('second'),
          ),
        ],
      ),
    );
    expect(areaOf(tester, 'first').height, 500);
    expect(areaOf(tester, 'second').height, 500);
    expect(areaOf(tester, 'second').top, areaOf(tester, 'first').bottom);
    await _set(tester, () => rows = true);
    expect(areaOf(tester, 'first').height, 220);
    expect(areaOf(tester, 'second').height, 500);
  });

  test('a folder comes with its structure', () async {
    final Directory root = Directory.systemTemp.createTempSync('files');
    addTearDown(() => root.deleteSync(recursive: true));
    final Directory pack = Directory('${root.path}/my pack')..createSync();
    File('${pack.path}/biomes/plains.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{}');
    File('${pack.path}/a.json').writeAsStringSync('[1]');
    // It would lead around in a circle.
    Link('${pack.path}/again').createSync(pack.path);

    final List<a.PageFile> files = await filesUnder(pack);
    expect(
      <String>[for (final a.PageFile file in files) file.path],
      <String>['my pack/a.json', 'my pack/biomes/plains.json'],
    );
    expect(await files.first.readText(), '[1]');
    expect(
      (await filesUnder(Directory('${pack.path}/'))).first.path,
      'my pack/a.json',
    );
  });

  test('a kind without an ending shows every file', () {
    expect(kindsOf(const <String>[]), isEmpty);
    expect(kindsOf(const <String>['image/*']), isEmpty);
    expect(kindsOf(const <String>['.json', '.zip']).single.extensions, <String>[
      'json',
      'zip',
    ]);
  });
}
