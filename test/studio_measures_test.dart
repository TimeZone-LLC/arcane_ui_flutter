import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/command.dart' show SearchRow;
import 'package:arcane_ui_flutter/src/dialog_face.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/scrollbar.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'theme_fonts.dart';

const a.ArcaneTheme _studio = a.ArcaneTheme.studio;

Future<void> _show(
  WidgetTester tester,
  a.Widget child, {
  double width = 1000,
}) async {
  tester.view
    ..physicalSize = Size(width, 800)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ArcaneApp(
      key: UniqueKey(),
      services: a.PlatformServices(),
      child: a.Theme(data: _studio, child: child),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _on(TargetPlatform host, Future<void> Function() body) async {
  debugDefaultTargetPlatformOverride = host;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

List<double> _pitch(WidgetTester tester, List<String> labels) {
  final List<double> tops = <double>[
    for (final String label in labels) tester.getTopLeft(find.text(label)).dy,
  ];
  return <double>[for (int i = 1; i < tops.length; i++) tops[i] - tops[i - 1]];
}

const a.ArcaneDialog _targets = a.ArcaneDialog(
  title: 'Build targets',
  isOpen: true,
  children: <a.Widget>[
    a.Checkbox(value: true, label: 'Web', onChanged: _ignore),
    a.Checkbox(value: false, label: 'iOS', onChanged: _ignore),
    a.Checkbox(value: false, label: 'Linux', onChanged: _ignore),
  ],
  onClose: _leave,
);
void _leave() {}
void _ignore(bool _) {}

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('rows of a dialog stand 12 pixels apart', (
    WidgetTester tester,
  ) async {
    await _on(TargetPlatform.macOS, () async {
      await _show(tester, _targets);
      expect(_pitch(tester, <String>['Web', 'iOS', 'Linux']), <double>[30, 30]);
    });
    await _on(TargetPlatform.android, () async {
      await _show(tester, _targets, width: 390);
      expect(_pitch(tester, <String>['Web', 'iOS', 'Linux']), <double>[56, 56]);
      final Rect frame = tester.getRect(
        find.ancestor(
          of: find.byType(NativePanelContent),
          matching: find.byType(PaperSurface),
        ),
      );
      expect((frame.left, frame.right), (16, 374));
      final double close = tester
          .getCenter(find.bySemanticsLabel('Close').last)
          .dx;
      expect(frame.right - close, 1 + 22, reason: 'the target ends the bar');
    });
  });

  testWidgets('labels in a list of check boxes keep one pitch under a finger', (
    WidgetTester tester,
  ) async {
    const List<String> books = <String>['Emma', 'Walden', 'Dracula', 'Ulysses'];
    await _on(TargetPlatform.android, () async {
      await _show(
        tester,
        a.Collection(
          gap: 12,
          children: <a.Widget>[
            for (final String book in books)
              a.ArcaneCheckbox(
                label: book,
                description: '27 chapters',
                checked: book == 'Emma',
                onChanged: _ignore,
              ),
          ],
        ),
      );
      expect(_pitch(tester, books), <double>[50, 50, 50]);
      for (final Element row in find.byType(CheckboxListTile).evaluate()) {
        expect(row.size!.height, greaterThanOrEqualTo(44));
      }
    });
  });

  testWidgets('a note stands under a check box as under a radio card', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      a.Collection(
        children: <a.Widget>[
          const a.Checkbox(
            value: true,
            label: 'Walden',
            description: '18 chapters',
            onChanged: _ignore,
          ),
          a.RadioCards<String>(
            values: const <String>['Title'],
            labelBuilder: (String name) => name,
            descriptionBuilder: (_) => 'A to Z',
            onChanged: (_) {},
          ),
        ],
      ),
    );
    expect(
      _pitch(tester, <String>['Walden', '18 chapters']),
      _pitch(tester, <String>['Title', 'A to Z']),
    );
  });

  testWidgets('the search row of a list is higher than its rows', (
    WidgetTester tester,
  ) async {
    await _on(TargetPlatform.macOS, () async {
      await _show(
        tester,
        a.Selector<String>(
          label: 'Theme',
          placeholder: 'Any theme',
          values: const <String>['Arcane', 'Neon'],
          labelBuilder: (String name) => name,
          value: null,
          onChanged: (String? _) {},
        ),
      );
      await tester.tap(find.text('Any theme'));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(SearchRow)).height, 34);
    });
  });

  testWidgets('a table in a narrow pane wraps its words and shows them all', (
    WidgetTester tester,
  ) async {
    await _on(TargetPlatform.macOS, () async {
      await _show(
        tester,
        const a.SizedBox(
          width: 278,
          child: a.StaticTable(
            striped: true,
            headers: <String>['Package', 'Job'],
            rows: <List<a.Widget>>[
              <a.Widget>[
                a.Text.code('arcane_ui_flutter'),
                a.Text('Core framework of the desktop'),
              ],
              <a.Widget>[a.Text.code('arcane_ui'), a.Text('Parts')],
            ],
          ),
        ),
      );
      final Rect table = tester.getRect(find.byType(TableRegion));
      final Rect job = tester.getRect(find.textContaining('Core'));
      expect(table.width, 278);
      expect(job.right, lessThanOrEqualTo(table.right));
      expect(job.height, 36);
      expect(tester.getSize(find.text('arcane_ui_flutter')).height, 18);
      expect(tester.getSize(find.byType(TableRowFace).at(1)).height, 42);
      expect(tester.getSize(find.byType(TableRowFace).at(2)).height, 28);
    });
  });

  testWidgets('a thumb marks what scrolls before it is touched', (
    WidgetTester tester,
  ) async {
    const a.Widget parts = a.Collection(
      children: <a.Widget>[
        a.ArcaneScrollArea(
          height: 100,
          child: a.SizedBox(height: 400, child: a.Text('Chapters')),
        ),
        a.Row(
          children: <a.Widget>[
            a.SizedBox(
              width: 100,
              child: a.StaticTable(
                striped: true,
                headers: <String>['Alphabetical', 'Chronological'],
                rows: <List<a.Widget>>[
                  <a.Widget>[a.Text('One'), a.Text('Two')],
                ],
              ),
            ),
          ],
        ),
      ],
    );
    await _on(TargetPlatform.macOS, () async {
      await _show(tester, parts);
      final Iterable<RawScrollbar> bars = tester.widgetList<RawScrollbar>(
        find.byWidgetPredicate((Widget part) => part is RawScrollbar),
      );
      expect(bars, hasLength(2), reason: 'the area and the table');
      expect(bars.every((RawScrollbar bar) => bar.thumbVisibility!), isTrue);
      // The bar takes a strip under the table, so it covers no row.
      expect(
        tester.getRect(find.byType(TableRegion)).bottom -
            tester.getRect(find.byType(TableRowFace).last).bottom,
        1 + 12,
      );
    });
    await _on(TargetPlatform.android, () async {
      await _show(tester, parts);
      expect(
        find.descendant(
          of: find.byType(TableRegion),
          matching: find.byType(LookScrollbar),
        ),
        findsNothing,
      );
    });
  });

  testWidgets('the count of a tab stands apart from its name', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      const a.ArcaneTabs(
        tabs: <a.ArcaneTabItem>[
          a.ArcaneTabItem(
            label: 'Chapters',
            badge: '18',
            content: a.SizedBox.shrink(),
          ),
          a.ArcaneTabItem(label: 'Notes', content: a.SizedBox.shrink()),
        ],
      ),
    );
    final Rect name = tester.getRect(find.text('Chapters'));
    final Rect count = tester.getRect(find.text('18'));
    expect(count.left - name.right, 6);
    expect(tester.widget<Text>(find.text('18')).style!.fontSize, 12);
  });

  testWidgets('the name of a group of fields is a heading of its form', (
    WidgetTester tester,
  ) async {
    await _show(tester, const a.ArcaneFieldLegend('Shipping'));
    final Text name = tester.widget(find.text('Shipping'));
    expect(name.style!.fontSize, _studio.headingSize);
    expect(name.style!.fontWeight, FontWeight.w600);
    expect(tester.getSize(find.text('Shipping')).height, 22);
  });

  testWidgets('what follows the title of a form ends at its edge', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      const a.SizedBox(
        width: 800,
        child: a.FormHeader(titleText: 'Add a book', trailing: a.Text('Draft')),
      ),
    );
    expect(tester.getTopRight(find.text('Draft')).dx, 800);
  });

  testWidgets('rows of a navigation panel stand at the inset of a menu', (
    WidgetTester tester,
  ) async {
    await _on(TargetPlatform.macOS, () async {
      await _show(
        tester,
        const a.ArcaneNavDropdown(
          label: 'Guides',
          width: 280,
          content: a.Collection(
            gap: 4,
            children: <a.Widget>[
              a.ArcaneDropdownSectionHeader(title: 'Start'),
              a.ArcaneDropdownDivider(),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Guides'));
      await tester.pumpAndSettle();
      final double left = tester.getTopLeft(find.byType(MenuAnchor)).dx;
      expect(tester.getTopLeft(find.text('Start')).dx - left, 12);
    });
  });

  testWidgets('a switch stands level with the name beside it', (
    WidgetTester tester,
  ) async {
    const a.Widget field = a.ArcaneFormField(
      orientation: a.FieldOrientation.horizontal,
      children: <a.Widget>[
        a.ArcaneToggleSwitch(
          ariaLabel: 'Remind me',
          value: true,
          onChanged: _ignore,
        ),
        a.ArcaneFieldContent(
          children: <a.Widget>[
            a.ArcaneFieldTitle('Remind me'),
            a.ArcaneFieldDescription('Two days before the return date'),
          ],
        ),
      ],
    );
    for (final TargetPlatform host in <TargetPlatform>[
      TargetPlatform.macOS,
      TargetPlatform.android,
    ]) {
      await _on(host, () async {
        await _show(tester, field, width: 390);
        expect(
          tester
              .getSize(
                find
                    .ancestor(
                      of: find.text('On'),
                      matching: find.byType(IntrinsicWidth),
                    )
                    .first,
              )
              .height,
          host == TargetPlatform.macOS ? 22 : 32,
        );
        expect(
          tester.getCenter(find.text('Remind me')).dy,
          moreOrLessEquals(tester.getCenter(find.text('On')).dy, epsilon: .5),
        );
      });
    }
  });

  testWidgets('the mark of a required field keeps the line of its label', (
    WidgetTester tester,
  ) async {
    await _show(tester, const a.ArcaneFieldLabel('Borrower', required: true));
    expect(
      tester.getSize(find.text('*')).height,
      tester.getSize(find.text('Borrower')).height,
    );
  });
}
