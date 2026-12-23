import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts how often its state starts again.
class _Draft extends a.StatefulWidget {
  const _Draft();

  @override
  a.State<_Draft> createState() => _DraftState();
}

class _DraftState extends a.State<_Draft> {
  static int starts = 0;

  @override
  void initState() {
    super.initState();
    starts++;
  }

  @override
  a.Widget build(a.BuildContext context) => const a.Text('Draft');
}

class _Stage extends a.StatefulWidget {
  final a.Widget child;
  const _Stage(this.child);

  @override
  a.State<_Stage> createState() => _StageState();
}

class _StageState extends a.State<_Stage> {
  static late _StageState latest;
  a.ArcaneTheme theme = a.ArcaneTheme.presets.first;

  void show(a.ArcaneTheme next) => setState(() => theme = next);

  @override
  void initState() {
    super.initState();
    latest = this;
  }

  @override
  a.Widget build(a.BuildContext context) =>
      a.Theme(data: theme, child: widget.child);
}

final Map<String, a.Widget> _places = {
  for (final (String name, a.DisclosureVariant variant) in [
    ('plain', a.DisclosureVariant.default_),
    ('minimal', a.DisclosureVariant.minimal),
    ('bordered', a.DisclosureVariant.bordered),
    ('filled', a.DisclosureVariant.filled),
  ])
    'a $name disclosure': a.ArcaneDisclosureGroup(
      variant: variant,
      initialOpenIndex: 0,
      items: const [
        a.ArcaneDisclosureItem(summary: a.Text('Notes'), content: _Draft()),
      ],
    ),
  for (final bool bordered in [false, true])
    '${bordered ? 'a bordered' : 'an'} accordion': a.ArcaneAccordion(
      bordered: bordered,
      items: const [
        a.ArcaneAccordionItem(title: 'Walden', content: 'Thoreau'),
        a.ArcaneAccordionItem(
          title: 'Notes',
          defaultOpen: true,
          customContent: _Draft(),
        ),
      ],
    ),
  'a toolbar': const a.ArcaneToolbar(children: [_Draft()]),
  'the actions of a page': const a.ArcanePage(
    title: 'Library',
    actions: [_Draft()],
    body: a.Text('Walden'),
  ),
  'the tools of a bar': const a.Bar(titleText: 'Library', trailing: [_Draft()]),
  'the content of a bar': const a.Bar(child: _Draft()),
  'the rows of a sidebar': const a.ArcaneSidebar(children: [_Draft()]),
  'the header of a sidebar': const a.ArcaneSidebar(
    header: _Draft(),
    footer: a.Text('Signed in'),
    children: [a.ArcaneSidebarItem(label: 'Emma', href: '/emma')],
  ),
};

void main() {
  const List<a.ArcaneTheme> themes = a.ArcaneTheme.presets;
  for (final MapEntry(key: String place, value: a.Widget content)
      in _places.entries) {
    testWidgets('a theme change keeps the state of $place', (tester) async {
      await tester.pumpWidget(
        ArcaneApp(services: a.PlatformServices(), child: _Stage(content)),
      );
      await tester.pumpAndSettle();
      final List<String> lost = [];
      Future<void> turn(a.ArcaneTheme from, a.ArcaneTheme to) async {
        final int before = _DraftState.starts;
        _StageState.latest.show(to);
        await tester.pumpAndSettle();
        if (_DraftState.starts != before) {
          lost.add('${from.name} to ${to.name}');
        }
      }

      for (final (int i, a.ArcaneTheme from) in themes.indexed) {
        if (i > 0) await turn(themes[i - 1], from);
        for (final a.ArcaneTheme to in themes.skip(i + 1)) {
          await turn(from, to);
          await turn(to, from);
        }
      }
      expect(lost, isEmpty);
    });
  }
}
