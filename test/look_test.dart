import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/native_theme.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';

double _contrast(Color ink, Color under) =>
    a.contrastRatio(Color.alphaBlend(ink, under).toARGB32(), under.toARGB32());

void main() {
  for (final MapEntry<String, a.ArcaneTheme>(key: name, value: theme)
      in presets.entries) {
    final NativeLook look = NativeLook.of(theme);
    final Color page = Color(theme.colors.background);
    final Color card = Color(theme.colors.surface);

    test('$name surfaces and menu rows are readable', () {
      for (final PaperKind kind in PaperKind.values) {
        final Paper paper = look.paper(kind);
        final Color fill = Color.alphaBlend(paper.fill, page);
        expect(
          _contrast(paper.ink, fill),
          greaterThanOrEqualTo(4.5),
          reason: '$kind',
        );
      }
      final Paper paper = look.paper(PaperKind.menu);
      final MenuLook rows = look.menu();
      final Color rest = Color.alphaBlend(paper.fill, page);
      expect(
        _contrast(rows.hoverInk, Color.alphaBlend(rows.hover, rest)),
        greaterThanOrEqualTo(4.5),
      );
      if (rows.danger case final Color danger) {
        expect(_contrast(danger, rest), greaterThanOrEqualTo(4.5));
      }
      final Paper tip = look.paper(PaperKind.tooltip);
      expect(
        _contrast(
          look.tooltip.color ?? tip.ink,
          Color.alphaBlend(tip.fill, page),
        ),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('$name caret, handles, selection and scrollbar stand out', () {
      final CaretLook caret = look.caret;
      expect(_contrast(caret.caret, card), greaterThanOrEqualTo(3));
      expect(_contrast(caret.handle, card), greaterThanOrEqualTo(3));
      expect(
        _contrast(
          Color(theme.colors.ink),
          Color.alphaBlend(caret.selection, card),
        ),
        greaterThanOrEqualTo(4.5),
      );
      final ScrollbarLook bar = look.scrollbar;
      // A thumb with drawn edges stands out by those.
      if (bar.shape == null) {
        expect(bar.thumb, isNot(bar.active));
        expect(
          _contrast(bar.thumb, bar.track ?? page),
          greaterThanOrEqualTo(3),
        );
      }
    });

    test('$name gives Material no tone of its own', () {
      final ThemeData data = nativeTheme(theme);
      final ColorScheme scheme = data.colorScheme;
      final a.Palette colors = theme.colors;
      final Set<int> known = <int>{
        0,
        0xff000000,
        0xffffffff,
        theme.borderColor,
        scheme.error.toARGB32(),
        for (final a.ButtonVariant variant in a.ButtonVariant.values) ...<int>[
          colors.fill(variant),
          colors.foreground(variant),
        ],
        colors.ink,
        colors.muted,
        colors.accent,
        colors.onAccent,
        colors.surface,
        colors.background,
      };
      for (final Color color in <Color>[
        scheme.primary,
        scheme.onPrimary,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        scheme.primaryFixed,
        scheme.secondary,
        scheme.onSecondary,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        scheme.tertiary,
        scheme.tertiaryContainer,
        scheme.errorContainer,
        scheme.surface,
        scheme.surfaceBright,
        scheme.surfaceDim,
        scheme.surfaceContainer,
        scheme.surfaceContainerHigh,
        scheme.surfaceContainerHighest,
        scheme.surfaceContainerLow,
        scheme.onSurface,
        scheme.onSurfaceVariant,
        scheme.outline,
        scheme.outlineVariant,
        scheme.inverseSurface,
        scheme.surfaceTint,
        data.splashColor,
        data.highlightColor,
        data.hoverColor,
        data.focusColor,
      ]) {
        expect(known, contains(color.toARGB32()));
      }
      expect(data.splashFactory, NoSplash.splashFactory);
      for (final ButtonStyle? style in <ButtonStyle?>[
        data.filledButtonTheme.style,
        data.outlinedButtonTheme.style,
        data.textButtonTheme.style,
        data.elevatedButtonTheme.style,
        data.iconButtonTheme.style,
      ]) {
        final Set<WidgetState> held = <WidgetState>{WidgetState.pressed};
        expect(style!.overlayColor!.resolve(held), Colors.transparent);
        expect(style.elevation!.resolve(held), 0);
        expect(
          style.shape!.resolve(held),
          isA<RoundedRectangleBorder>(),
          reason: 'no pills',
        );
      }
      expect(data.sliderTheme.trackShape, isA<RectangularSliderTrackShape>());
      expect(
        data.sliderTheme.rangeTrackShape,
        isA<RectangularRangeSliderTrackShape>(),
      );
    });
  }
}
