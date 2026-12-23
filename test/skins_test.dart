import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show RichText;
import 'package:flutter_test/flutter_test.dart';

import 'skin_parts.dart';
import 'skins.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  for (final MapEntry<String, a.Widget>(key: name, value: part)
      in parts.entries) {
    testWidgets('no two families share a face for $name', (tester) async {
      for (final bool dark in <bool>[false, true]) {
        final Map<Picture, String> seen = <Picture, String>{};
        for (final a.ButtonStyleId? style in <a.ButtonStyleId?>[
          null,
          ...a.ButtonStyleId.values,
        ]) {
          await show(tester, bare(style, dark: dark), part);
          expect(tester.takeException(), isNull, reason: '$style');
          final Picture picture = await photograph(tester);
          final String title = style?.name ?? 'high contrast';
          expect(seen[picture], isNull, reason: '$title looks like it');
          seen[picture] = title;
        }
      }
    });
  }

  testWidgets('every word is set in a face that ships with the adapter', (
    tester,
  ) async {
    const String package = 'packages/arcane_ui_flutter/';
    for (final MapEntry<String, a.ArcaneTheme>(key: name, value: theme)
        in presets.entries) {
      for (final MapEntry<String, a.Widget>(key: part, value: child)
          in parts.entries) {
        await show(tester, theme, child);
        for (final RenderParagraph paragraph
            in tester
                .renderObjectList(find.byType(RichText))
                .whereType<RenderParagraph>()) {
          paragraph.text.visitChildren((InlineSpan span) {
            if (span is! TextSpan || (span.text ?? '').trim().isEmpty) {
              return true;
            }
            final TextStyle style =
                paragraph.text.style?.merge(span.style) ?? span.style!;
            final List<String> faces = <String>[
              ?style.fontFamily,
              ...?style.fontFamilyFallback,
            ];
            expect(
              faces.any(
                (String face) =>
                    face.startsWith(package) &&
                    (face.endsWith('ArcaneLucide') ||
                        bundledFaces.contains(face.substring(package.length))),
              ),
              isTrue,
              reason: '$name $part "${span.text}" asks for $faces',
            );
            return true;
          });
        }
      }
    }
  });
}
