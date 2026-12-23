import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' show TextField;
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

void main() {
  const String words = 'Search files';
  final Map<String, a.Widget> fields = <String, a.Widget>{
    'a bare field with a form name': const a.TextInput(
      borderless: true,
      name: words,
      placeholder: words,
    ),
    'a bare field with a label': const a.TextInput(
      borderless: true,
      label: words,
    ),
    'a field with a form name': const a.TextInput(
      name: words,
      placeholder: words,
    ),
    'a field with a label': const a.TextInput(label: words, placeholder: words),
    'a text area': const a.TextArea(label: words, placeholder: words),
    'a form field': const a.ArcaneFormField(
      children: <a.Widget>[
        a.ArcaneFieldLabel(words),
        a.TextInput(placeholder: words),
      ],
    ),
  };
  for (final MapEntry<String, a.Widget> field in fields.entries) {
    testWidgets('${field.key} says a repeated placeholder once', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      for (final a.ArcaneTheme theme in presets.values) {
        await tester.pumpWidget(app(theme, a.Screen(child: field.value)));
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(find.byType(TextField)).label,
          words,
          reason: theme.name,
        );
      }
      handle.dispose();
    });
  }
  testWidgets('a repeated placeholder looks like any other', (
    WidgetTester tester,
  ) async {
    Future<Picture> picture(a.ArcaneTheme theme, String name) async {
      await show(
        tester,
        theme,
        a.Column(
          children: <a.Widget>[
            a.TextInput(borderless: true, name: name, placeholder: words),
            a.TextInput(name: name, placeholder: words),
            a.TextArea(name: name, placeholder: '$words $words'),
            a.TextArea(name: '$name $name', placeholder: '$words $words'),
          ],
        ),
      );
      return photograph(tester, scale: 2);
    }

    for (final MapEntry<String, a.ArcaneTheme> preset in presets.entries) {
      final Picture other = await picture(preset.value, 'Query');
      expect(find.text(words), findsNWidgets(2));
      expect(
        await picture(preset.value, words) == other,
        isTrue,
        reason: preset.key,
      );
    }
  });
  testWidgets('a button is read by its own name alone', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      ...presets.values,
      bare(null),
    ]) {
      await show(
        tester,
        theme,
        a.Column(
          children: <a.Widget>[
            a.RatingStars(
              rating: 2,
              interactive: true,
              onRatingChanged: (_) {},
            ),
            a.Button(
              semanticLabel: 'Edit draft',
              onPressed: () {},
              child: const a.Text('Edit'),
            ),
          ],
        ),
      );
      for (final String name in <String>['Rate 4 out of 5', 'Edit draft']) {
        expect(find.bySemanticsLabel(name), findsOneWidget, reason: theme.name);
      }
    }
    handle.dispose();
  });
  testWidgets('a placeholder with other words is still read', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.Screen(
          child: a.TextInput(label: 'Email', placeholder: 'you@example.com'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(TextField)).label,
      allOf(contains('Email'), contains('you@example.com')),
    );
    handle.dispose();
  });
}
