import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  Future<void> show(WidgetTester tester) => pumpPage(
    tester,
    a.WorkPage(
      theme: a.workbenchTheme('Bench', a.WorkAccent.purple),
      child: a.WorkProperties(
        children: <a.Widget>[
          a.WorkProperty(
            label: 'Block',
            control: a.ArcaneCombobox<int>(
              placeholder: 'Choose',
              options: <a.ComboboxOption<int>>[
                for (int i = 0; i < 1500; i++)
                  a.ComboboxOption<int>(value: i, label: 'Item $i'),
              ],
              onChanged: (_) {},
            ),
          ),
        ],
      ),
    ),
    size: const Size(900, 600),
  );

  testWidgets('a combobox takes the name of the setting around it', (
    WidgetTester tester,
  ) async {
    await show(tester);
    expect(find.bySemanticsLabel('Block, Choose'), findsOneWidget);
  });

  testWidgets('a long list draws its options step by step', (
    WidgetTester tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    Finder item(int at) => find.text('Item $at', skipOffstage: false);
    expect(item(99), findsOneWidget);
    expect(item(100), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(item(1499), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Item 1');
    await tester.pumpAndSettle();
    expect(item(1499), findsNothing);
    await tester.drag(item(10), const Offset(0, -3800));
    await tester.pumpAndSettle();
    expect(item(189), findsOneWidget);
  });
}
