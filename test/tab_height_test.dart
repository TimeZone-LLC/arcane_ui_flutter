import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/tab_face.dart';
import 'package:flutter/material.dart' show OutlinedButton;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

void main() {
  const a.Widget tabs = a.ArcaneTabs(
    tabs: <a.ArcaneTabItem>[
      a.ArcaneTabItem(label: 'Open', content: a.Text('One')),
      a.ArcaneTabItem(label: 'Finished', content: a.Text('Two')),
    ],
  );
  Future<List<double>> heights(
    WidgetTester tester,
    a.ButtonStyleId style,
  ) async {
    await show(tester, bare(style), tabs);
    return <double>[
      for (final String label in <String>['Open', 'Finished'])
        tester.getSize(find.widgetWithText(OutlinedButton, label)).height,
    ];
  }

  testWidgets('tabs keep the height of their face under a mouse', (
    WidgetTester tester,
  ) async {
    for (final a.ButtonStyleId style in a.ButtonStyleId.values) {
      expect(
        (await heights(tester, style)).last,
        TabFace.resolve(bare(style))!.height(false),
        reason: style.name,
      );
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('index tabs share one height on a touch screen', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    expect(await heights(tester, a.ButtonStyleId.knowledgeBase), <double>[
      44,
      44,
    ]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
