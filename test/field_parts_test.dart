import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

final a.ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// Draws [build] anew after each change.
class _Live extends a.StatefulWidget {
  const _Live(this.build);
  final a.Widget Function(void Function(a.VoidCallback change) set) build;

  @override
  a.State<_Live> createState() => _LiveState();
}

class _LiveState extends a.State<_Live> {
  @override
  a.Widget build(a.BuildContext context) => widget.build(setState);
}

Future<void> _show(
  WidgetTester tester,
  double width,
  a.Widget Function(void Function(a.VoidCallback change) set) build,
) async {
  await pumpPage(
    tester,
    WorkPage(
      theme: _theme,
      child: a.StyledBox(
        children: <a.Widget>[
          a.StyledBox(
            id: 'line',
            styles: <a.BoxStyle>[
              a.BoxStyle(display: a.BoxDisplay.flex, width: a.Length.px(width)),
            ],
            children: <a.Widget>[_Live(build)],
          ),
        ],
      ),
    ),
    size: const Size(800, 400),
  );
  await tester.pumpAndSettle();
}

const List<WorkOption<int>> _times = <WorkOption<int>>[
  WorkOption<int>(0, 'On join'),
  WorkOption<int>(1, 'On leave', disabledBecause: 'Needs Folia'),
  WorkOption<int>(2, 'Never'),
];

void main() {
  setUpAll(loadThemeFonts);

  /// Runs with the small controls of a desktop.
  void testDesk(String name, WidgetTesterCallback body) =>
      testWidgets(name, (WidgetTester tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        try {
          await body(tester);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });

  testDesk('three numbers share a line and take a paste together', (
    WidgetTester tester,
  ) async {
    final List<double?> place = <double?>[1, 2, 3];
    await _show(
      tester,
      200,
      (void Function(a.VoidCallback change) set) => a.StyledBox(
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            display: a.BoxDisplay.flex,
            columnGap: a.Length.px(6),
            grow: 1,
            minWidth: a.Length.zero,
          ),
        ],
        children: <a.Widget>[
          for (final (int i, String letter) in <String>['X', 'Y', 'Z'].indexed)
            WorkNumber(
              id: letter,
              label: 'Place $letter',
              letter: letter,
              value: place[i],
              onChanged: (double? value) => set(() => place[i] = value),
              onPaste: (String text) {
                final List<String> words = text.split(' ');
                if (words.length != 3) return false;
                set(() {
                  for (int i = 0; i < 3; i++) {
                    place[i] = WorkNumber.read(words[i]);
                  }
                });
                return true;
              },
            ),
        ],
      ),
    );
    final Rect line = areaOf(tester, 'line');
    expect(areaOf(tester, 'Z').right, lessThanOrEqualTo(line.right));
    expect(areaOf(tester, 'X').width, closeTo(areaOf(tester, 'Z').width, 1));

    String held = '12 64.5 -8';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async => switch (call.method) {
        'Clipboard.getData' => <String, String>{'text': held},
        'Clipboard.hasStrings' => <String, bool>{'value': true},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    Future<void> paste() async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    await tester.tapAt(areaOf(tester, 'Y').center);
    await tester.pumpAndSettle();
    await paste();
    expect(place, <double>[12, 64.5, -8]);
    expect(
      <String>[
        for (final EditableText field in tester.widgetList<EditableText>(
          find.byType(EditableText),
        ))
          field.controller.text,
      ],
      <String>['12', '64.5', '-8'],
    );
    held = '7';
    await paste();
    expect(place[1], isNot(64.5));
  });

  testDesk('a choice stays a row for a few missing pixels', (
    WidgetTester tester,
  ) async {
    a.Widget choice(void Function(a.VoidCallback change) set) =>
        WorkChoice<int>(
          id: 'when',
          label: 'When',
          value: 0,
          options: _times,
          onChanged: (_) {},
        );
    await _show(tester, 600, choice);
    final double wide = areaOf(tester, 'when').width;
    await _show(tester, wide - 8, choice);
    expect(areaOf(tester, 'when').width, lessThanOrEqualTo(wide - 8));
    expect(areaOf(tester, 'when').height, 28);
    expect(tester.takeException(), isNull);
  });

  testDesk('a group takes a new name with F2', (WidgetTester tester) async {
    String name = 'Flight';
    await _show(
      tester,
      400,
      (void Function(a.VoidCallback change) set) => WorkGroup(
        id: 'group',
        label: name,
        open: false,
        onToggle: (_) {},
        onRename: (String next) => set(() => name = next),
        builder: () => const a.TextRun('inside'),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Fall');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(name, 'Fall');
    expect(find.byType(EditableText), findsNothing);
  });

  testDesk('a mark with a tip leaves the control alone', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      400,
      (void Function(a.VoidCallback change) set) => WorkProperties(
        children: <a.Widget>[
          WorkProperty(
            label: 'Items',
            tip: 'What it drops',
            control: const a.StyledBox(
              id: 'wide',
              styles: <a.BoxStyle>[a.BoxStyle(width: a.Length.px(900))],
              children: <a.Widget>[a.TextRun('wide')],
            ),
            tools: <a.Widget>[
              a.IconButton(
                id: 'more',
                icon: a.ArcaneIcon.plus(),
                tooltip: 'More',
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(areaOf(tester, 'line').right, 400);
  });

  testDesk('a problem of a setting marks every kind of field', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    late void Function(a.VoidCallback change) set;
    String? problem;
    for (final a.Widget field in <a.Widget>[
      WorkNumber(id: 'field', value: 2, onChanged: (_) {}),
      WorkText(id: 'field', value: 'a', onChanged: (_) {}),
      WorkChoice<int>(value: 0, options: _times, onChanged: (_) {}),
      a.TextInput(id: 'field', value: 'a', onChanged: (_) {}),
      a.StyledBox(
        children: <a.Widget>[
          a.ArcaneSelect(
            id: 'field',
            value: 'all',
            options: const <a.ArcaneSelectOption>[
              a.ArcaneSelectOption(label: 'All', value: 'all'),
            ],
            onChanged: (_) {},
          ),
        ],
      ),
      a.StyledBox(
        children: <a.Widget>[
          a.ToggleSwitch(
            id: 'field',
            value: true,
            label: '',
            onChanged: (_) {},
          ),
        ],
      ),
      a.ArcaneCombobox<String>(
        triggerId: 'field',
        options: const <a.ComboboxOption<String>>[
          a.ComboboxOption<String>(label: 'All', value: 'all'),
        ],
        value: 'all',
        onChanged: (_) {},
      ),
      a.ArcaneDatePicker(value: null, onChanged: (_) {}),
    ]) {
      problem = null;
      await _show(tester, 400, (void Function(a.VoidCallback change) change) {
        set = change;
        return WorkProperty(
          label: 'Rule',
          controlId: 'field',
          problem: problem,
          control: field,
        );
      });
      int marked() => find.semantics
          .byPredicate(
            (SemanticsNode node) =>
                node.getSemanticsData().validationResult ==
                SemanticsValidationResult.invalid,
          )
          .evaluate()
          .length;
      final String name = '${field.runtimeType}';
      expect(tester.takeException(), isNull, reason: name);
      expect(marked(), 0, reason: name);
      set(() => problem = 'Not allowed');
      await tester.pumpAndSettle();
      expect(marked(), isPositive, reason: name);
    }
    handle.dispose();
  });

  testWidgets('a finger finds a switch of 44 pixels in a row', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      360,
      (_) => a.StyledBox(
        styles: const <a.BoxStyle>[a.BoxStyle(width: a.Length.px(360))],
        children: <a.Widget>[
          WorkProperty(
            id: 'switch',
            label: 'Creepers',
            control: a.ToggleSwitch(
              value: true,
              label: '',
              ariaLabel: 'Creepers',
              onChanged: (_) {},
            ),
          ),
        ],
      ),
    );
    // With the three pixels over and under the control.
    expect(areaOf(tester, 'switch').height, 50);
  });

  testDesk('a part with its own colors keeps the ground around it', (
    WidgetTester tester,
  ) async {
    const a.Color row = a.Color(0xff204060);
    final a.ArcaneTheme light = workbenchTheme(
      'Light',
      WorkAccent.purple,
    ).preferences(dark: false);
    a.Widget part(a.ArcaneTheme theme) => a.Theme(
      data: theme,
      child: const a.StyledBox(
        styles: <a.BoxStyle>[
          a.BoxStyle(width: a.Length.px(40), height: a.Length.px(20)),
        ],
      ),
    );
    await _show(
      tester,
      400,
      (_) => a.StyledBox(
        styles: const <a.BoxStyle>[a.BoxStyle(background: row)],
        children: <a.Widget>[
          part(
            _theme.recolor(
              'Same',
              colors: _theme.colors,
              darkColors: _theme.colors,
            ),
          ),
          part(light),
        ],
      ),
    );
    final Pixels pixels = await pixelsOf(tester);
    expect(pixels.at(10, 10), closeTo8(const Color(0xff204060)));
    expect(pixels.at(10, 30), closeTo8(Color(light.colors.background)));
  });
}
