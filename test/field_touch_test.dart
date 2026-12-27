import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/workbench.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

// Apart from the tests of a desktop, since an app keeps the look of the device
// that it was first drawn on.
void main() {
  setUpAll(loadThemeFonts);

  testWidgets('fields are 44 pixels high for a finger', (
    WidgetTester tester,
  ) async {
    int chosen = 0;
    await pumpPage(
      tester,
      WorkPage(
        theme: workbenchTheme('Bench', WorkAccent.purple),
        child: a.StyledBox(
          children: <a.Widget>[
            WorkChoice<int>(
              id: 'when',
              label: 'When',
              value: 0,
              options: const <WorkOption<int>>[
                WorkOption<int>(0, 'On join'),
                WorkOption<int>(1, 'On leave'),
                WorkOption<int>(2, 'Never'),
              ],
              onChanged: (int next) => chosen = next,
            ),
            a.StyledBox(
              id: 'number',
              children: <a.Widget>[
                WorkNumber(label: 'Height', value: 4, onChanged: (_) {}),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final Rect all = areaOf(tester, 'when');
    expect(all.height, 44);
    for (final double y in <double>[1, 43]) {
      chosen = 0;
      await tester.tapAt(Offset(all.right - 20, all.top + y));
      await tester.pumpAndSettle();
      expect(chosen, 2, reason: 'at $y');
    }
    expect(areaOf(tester, 'number').height, 44);
  });
}
