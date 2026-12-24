import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/testing.dart';
import 'package:arcane_ui_test/arcane_ui_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  for (final StyledCase scene in styledCases) {
    for (final int width in scene.widths) {
      testWidgets('${scene.name} at $width', (WidgetTester tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = Size(width.toDouble(), styledCaseHeight);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ArcaneApp(services: a.PlatformServices(), child: scene.page),
        );
        await tester.pump();
        final Map<String, Rect?> places = <String, Rect?>{
          for (final PlacedBox box in styledBoxesIn(
            tester.binding.rootElement!,
          ))
            if (box.id case final String id) id: box.rect,
        };
        final Map<String, List<double>> wanted =
            styledMeasures[scene.name]![width]!;
        final List<String> wrong = <String>[];
        wanted.forEach((String id, List<double> at) {
          final Rect? rect = places[id];
          final List<double> got = rect == null
              ? const <double>[0, 0, 0, 0]
              : <double>[rect.left, rect.top, rect.width, rect.height];
          for (int i = 0; i < 4; i++) {
            if ((got[i] - at[i]).abs() <= 1) continue;
            wrong.add(
              '$id: ${got.map((double v) => v.toStringAsFixed(2))} '
              'instead of $at',
            );
            break;
          }
        });
        expect(wrong, isEmpty);
      });
    }
  }
}
