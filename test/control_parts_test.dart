import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart' as a;
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

Future<void> _show(
  WidgetTester tester,
  a.Widget child, {
  Size size = const Size(900, 700),
}) => pumpPage(
  tester,
  a.WorkPage(
    theme: a.workbenchTheme('Bench', a.WorkAccent.purple),
    child: child,
  ),
  size: size,
);

Rect _paper(WidgetTester tester) => tester.getRect(
  find
      .ancestor(of: find.text('Inside'), matching: find.byType(PaperSurface))
      .first,
);

a.ArcaneDialog _dialog({
  bool nearTop = false,
  bool fillsPhone = false,
  double height = 40,
}) => a.ArcaneDialog(
  isOpen: true,
  title: 'Files',
  closeLabel: 'Schließen',
  nearTop: nearTop,
  fillsPhone: fillsPhone,
  animate: false,
  onClose: () {},
  children: <a.Widget>[
    const a.Text('Inside'),
    a.SizedBox(height: height),
  ],
);

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a button says its own word while it is busy', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      const a.Button(label: 'Save', loading: true, loadingLabel: 'Speichert'),
    );
    expect(find.text('Speichert'), findsOneWidget);
    expect(find.bySemanticsLabel('Speichert'), findsOneWidget);
  });

  testWidgets('a button keeps its least width and takes the first focus', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      a.Row(
        children: <a.Widget>[
          a.Button(label: 'Go', minWidth: 120, onPressed: () {}),
          a.Button(label: 'Ok', autofocus: true, onPressed: () {}),
        ],
      ),
    );
    await tester.pump();
    expect(tester.getSize(find.byType(FilledButton).first).width, 120);
    expect(
      Focus.of(tester.element(find.text('Ok'))).hasFocus,
      isTrue,
    );
  });

  testWidgets('a button that is off tells why under the pointer', (
    WidgetTester tester,
  ) async {
    await _show(
      tester,
      const a.Button(label: 'Run', disabled: true, tooltip: 'Nothing to run'),
    );
    expect(find.text('Nothing to run'), findsNothing);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Run')));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Nothing to run'), findsOneWidget);
  });

  testWidgets('a switch and a box can be off for now', (
    WidgetTester tester,
  ) async {
    final List<bool> heard = <bool>[];
    await _show(
      tester,
      a.Column(
        children: <a.Widget>[
          a.Checkbox(
            value: false,
            label: 'Box',
            disabled: true,
            onChanged: heard.add,
          ),
          a.ToggleSwitch(
            value: false,
            label: 'Switch',
            disabled: true,
            onChanged: heard.add,
          ),
        ],
      ),
    );
    await tester.tap(find.text('Box'), warnIfMissed: false);
    await tester.tap(find.text('Switch'), warnIfMissed: false);
    expect(heard, isEmpty);
  });

  testWidgets('a dialog near the top keeps its upper edge', (
    WidgetTester tester,
  ) async {
    await _show(tester, _dialog(nearTop: true));
    await tester.pumpAndSettle();
    final Rect low = _paper(tester);
    expect(low.top, 84);
    await _show(tester, _dialog(nearTop: true, height: 300));
    await tester.pumpAndSettle();
    expect(_paper(tester).top, low.top);
    expect(_paper(tester).height, greaterThan(low.height + 200));
  });

  testWidgets('a dialog fills a phone and no other window', (
    WidgetTester tester,
  ) async {
    await _show(tester, _dialog(fillsPhone: true), size: const Size(390, 700));
    await tester.pumpAndSettle();
    expect(_paper(tester), const Rect.fromLTWH(0, 0, 390, 700));
    await _show(tester, _dialog(fillsPhone: true));
    await tester.pumpAndSettle();
    expect(_paper(tester).width, 500);
  });
}
