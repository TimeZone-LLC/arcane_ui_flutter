import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('initials keep the square of their size in every preset', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      const List<a.ArcaneAvatar> people = <a.ArcaneAvatar>[
        a.ArcaneAvatar(initials: 'AB', size: a.AvatarSize.sm),
        a.ArcaneAvatar(initials: 'C', size: a.AvatarSize.md),
        a.ArcaneAvatar(initials: 'EF', size: a.AvatarSize.xl),
      ];
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: const a.Center(child: a.Wrap(children: people)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final a.ArcaneAvatar person in people) {
        final double side = person.diameterFor(theme);
        expect(
          tester.getSize(find.bySemanticsLabel(person.initials!)),
          Size.square(side),
          reason: theme.name,
        );
      }
    }
  });
}
