import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

void _nothing([Object? _, Object? _]) {}

/// Counts its builds and shows the brightness it reads.
class _Reader extends a.StatelessWidget {
  static int builds = 0;
  const _Reader();

  @override
  a.Widget build(a.BuildContext context) {
    builds++;
    return a.Text(context.brightnessClass);
  }
}

/// Draws its child again when the test changes [step].
class _Steps extends a.StatefulWidget {
  final a.Widget Function(int step) child;
  const _Steps(this.child);

  @override
  a.State<_Steps> createState() => _StepsState();
}

class _StepsState extends a.State<_Steps> {
  static late _StepsState latest;
  int step = 0;

  void next() => setState(() => step++);

  @override
  void initState() {
    super.initState();
    latest = this;
  }

  @override
  a.Widget build(a.BuildContext context) => widget.child(step);
}

a.Widget _sidebar(bool folded) => a.ArcaneSidebar.controlled(
  isCollapsed: folded,
  onToggleCollapse: _nothing,
  children: const [
    a.ArcaneSidebarGroup(
      label: 'Fiction',
      children: [a.ArcaneSidebarItem(label: 'Emma', onTap: _nothing)],
    ),
    a.ArcaneSidebarSection(
      label: 'Essays',
      children: [
        a.ArcaneSidebarItem(label: 'Walden', href: '/walden'),
        a.ArcaneSidebarSubMenu(
          label: 'Letters',
          children: [a.ArcaneSidebarItem(label: 'Seneca', onTap: _nothing)],
        ),
      ],
    ),
  ],
);

void main() {
  const a.TextInput notes = a.TextInput(label: 'Notes', onChanged: _nothing);

  for (final (String place, List<a.Widget> more) in [
    ('one widget', const [a.Text('Saved')]),
    ('two widgets', const [a.Text('Saved'), a.Button(label: 'Undo')]),
  ]) {
    testWidgets(
      'keeps typed text and focus with $place added before the field',
      (tester) async {
        Future<void> draw(bool added) => show(
          tester,
          presets.values.first,
          a.Collection(
            children: [
              const a.Text.pageTitle('Walden'),
              if (added) ...more,
              notes,
            ],
          ),
        );
        final Finder field = find.byType(f.EditableText);
        await draw(false);
        await tester.enterText(field, 'Chapter two');
        final f.State<f.StatefulWidget> state = tester.state(field);
        for (final bool added in [true, false]) {
          await draw(added);
          expect(tester.state(field), same(state));
          expect(
            tester.widget<f.EditableText>(field).controller.text,
            'Chapter two',
          );
          expect(
            tester.widget<f.EditableText>(field).focusNode.hasFocus,
            isTrue,
          );
        }
      },
    );
  }

  testWidgets('keeps typed text and focus when a row turns into a column', (
    tester,
  ) async {
    Future<void> draw(a.Axis direction) => show(
      tester,
      presets.values.first,
      a.Flex(
        direction: direction,
        mainAxisSize: a.MainAxisSize.min,
        spacing: 16,
        children: const [
          a.SizedBox(width: 200, child: notes),
          a.Flexible(child: a.Text('Walden')),
        ],
      ),
    );
    final Finder field = find.byType(f.EditableText);
    await draw(a.Axis.horizontal);
    await tester.enterText(field, 'Chapter two');
    final f.State<f.StatefulWidget> state = tester.state(field);
    for (final a.Axis direction in [a.Axis.vertical, a.Axis.horizontal]) {
      await draw(direction);
      expect(tester.state(field), same(state));
      expect(tester.widget<f.EditableText>(field).focusNode.hasFocus, isTrue);
    }
  });

  testWidgets('keeps typed text and focus when a grid gets one more child', (
    tester,
  ) async {
    Future<void> draw(bool added) => show(
      tester,
      presets.values.first,
      a.Carpet(
        minItemWidth: 200,
        children: <a.Widget>[if (added) const a.Text('Saved'), notes],
      ),
    );
    final Finder field = find.byType(f.EditableText);
    await draw(false);
    await tester.enterText(field, 'Chapter two');
    final f.State<f.StatefulWidget> state = tester.state(field);
    await draw(true);
    expect(tester.state(field), same(state));
    expect(tester.widget<f.EditableText>(field).focusNode.hasFocus, isTrue);
  });

  testWidgets('a theme provider rebuilds its readers only for a new setting', (
    tester,
  ) async {
    _Reader.builds = 0;
    await show(
      tester,
      presets.values.first,
      _Steps(
        (int step) => a.ArcaneThemeProvider(
          theme: a.ArcaneTheme.studio,
          brightness: step < 2 ? a.Brightness.dark : a.Brightness.light,
          child: const _Reader(),
        ),
      ),
    );
    final int first = _Reader.builds;
    _StepsState.latest.next();
    await tester.pumpAndSettle();
    expect(_Reader.builds, first);
    expect(find.text('dark'), findsOneWidget);
    _StepsState.latest.next();
    await tester.pumpAndSettle();
    expect(_Reader.builds, first + 1);
    expect(find.text('light'), findsOneWidget);
  });

  testWidgets('a hint leaves the width of its child alone', (tester) async {
    const a.Text title = a.Text('Walden');
    const a.Row row = a.Row(children: [a.Expanded(child: title)]);
    const Map<String, a.Widget> children = {
      'row': row,
      'row in a box': a.Container(color: a.Color(0xffff0000), child: row),
      'band': a.Container(color: a.Color(0xffff0000), height: 18),
      'collection': a.Collection(children: [title]),
      'progress': a.ArcaneProgressBar(value: .4, label: 'Import'),
      'field': notes,
    };
    await show(
      tester,
      presets.values.first,
      a.Center(
        child: a.SizedBox(
          width: 400,
          child: a.Collection(
            children: [
              for (final a.Widget child in children.values)
                a.Tooltip(message: 'By Thoreau', child: child),
            ],
          ),
        ),
      ),
    );
    final Finder hints = find.byWidgetPredicate(
      (f.Widget widget) =>
          widget is f.Semantics && widget.properties.tooltip == 'By Thoreau',
    );
    expect(hints, findsNWidgets(children.length));
    for (final (int index, String name) in children.keys.indexed) {
      expect(tester.getSize(hints.at(index)).width, 400, reason: name);
    }
  });

  const Map<String, a.Widget> unnamed = {
    'title': a.TextInput(name: 'title', onChanged: _nothing),
    'notes': a.TextArea(name: 'notes', onChanged: _nothing),
    'remind': a.ArcaneToggleSwitch(
      group: 'remind',
      value: true,
      onChanged: _nothing,
    ),
    'loan': a.Checkbox(
      label: '',
      group: 'loan',
      value: true,
      onChanged: _nothing,
    ),
  };

  testWidgets('a field without a label is read by its form name', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    for (final bool labelled in [false, true]) {
      await show(
        tester,
        presets.values.first,
        a.Collection(
          children: [
            for (final a.Widget field in unnamed.values)
              labelled
                  ? a.ArcaneFormField(
                      children: [const a.ArcaneFieldLabel('Borrower'), field],
                    )
                  : field,
          ],
        ),
      );
      for (final String name in unnamed.keys) {
        expect(
          find.bySemanticsLabel(name),
          labelled ? findsNothing : findsOneWidget,
          reason: name,
        );
      }
    }
    handle.dispose();
  });

  for (final MapEntry<String, a.ArcaneTheme>(key: String name, value: theme)
      in presets.entries) {
    testWidgets('sidebar rows keep the focus while it folds in $name', (
      tester,
    ) async {
      await show(tester, theme, _Steps((int step) => _sidebar(step == 1)));
      for (int row = 0; row < 4; row++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final f.FocusNode focus = f.FocusManager.instance.primaryFocus!;
        for (int step = 0; step < 2; step++) {
          _StepsState.latest.next();
          await tester.pumpAndSettle();
          expect(
            f.FocusManager.instance.primaryFocus,
            same(focus),
            reason: 'row $row',
          );
        }
        // The next row starts from the wide sidebar again.
        _StepsState.latest.step = 0;
      }
    });
  }
}
