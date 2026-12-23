import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skin_parts.dart';
import 'skins.dart';
import 'theme_fonts.dart';

const a.Slot<a.Widget> _loud = a.Slot<a.Widget>('loud');
const Color _alarm = Color(0xffff00ff);

/// Material with one color for everything it would draw on its own.
ThemeData _alarmed(ThemeData theme) => ThemeData(
  platform: theme.platform,
  textTheme: theme.textTheme,
  extensions: theme.extensions.values,
  splashFactory: NoSplash.splashFactory,
  colorScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: _alarm,
    onPrimary: _alarm,
    secondary: _alarm,
    onSecondary: _alarm,
    error: _alarm,
    onError: _alarm,
    surface: _alarm,
    onSurface: _alarm,
  ),
  canvasColor: _alarm,
  cardColor: _alarm,
  dividerColor: _alarm,
  hintColor: _alarm,
);

void main() {
  setUpAll(loadThemeFonts);

  final a.SlotRegistry<Widget> slots = a.SlotRegistry<Widget>()
    ..registerLayout<a.Widget>(
      _loud,
      (a.Widget child, Widget Function(a.Widget) render) => Builder(
        builder: (BuildContext context) =>
            Theme(data: _alarmed(Theme.of(context)), child: render(child)),
      ),
    );

  for (final MapEntry<String, a.Widget>(key: name, value: part)
      in parts.entries) {
    testWidgets('Material leaves no paint on $name', (tester) async {
      for (final a.ButtonStyleId? style in <a.ButtonStyleId?>[
        null,
        ...a.ButtonStyleId.values,
      ]) {
        await show(
          tester,
          bare(style),
          a.PlatformSlot<a.Widget>(_loud, part, fallback: part),
          slots: slots,
        );
        final Set<int> colors = (await photograph(tester)).colors();
        expect(
          colors.contains(_alarm.toARGB32()),
          isFalse,
          reason: style?.name ?? 'plain',
        );
      }
    });
  }
}
