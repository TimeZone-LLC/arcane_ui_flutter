import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoPageTransitionsBuilder, NoDefaultCupertinoThemeData;
import 'package:flutter/material.dart';

/// Material's configuration with every role taken from [theme]. Nothing is
/// seeded, so a widget from the host app never falls back to a tonal color.
ThemeData nativeTheme(a.ArcaneTheme theme) {
  final NativeLook look = NativeLook.of(theme);
  final a.Palette colors = theme.colors;
  final Color ink = Color(colors.ink);
  final Color muted = Color(colors.muted);
  final Color accent = Color(colors.accent);
  final Color surface = Color(colors.surface);
  final Color background = Color(colors.background);
  final Color edge = Color(theme.borderColor);
  final Color error = legible(
    a.ComicPrint.of(theme)?.alarm ?? colors.fill(a.ButtonVariant.destructive),
    colors.ink,
    <int>[colors.surface, colors.background],
  );
  final Color secondary = Color(colors.fill(a.ButtonVariant.secondary));
  final Color onSecondary = Color(colors.foreground(a.ButtonVariant.secondary));
  final ColorScheme scheme = ColorScheme(
    brightness: ThemeData.estimateBrightnessForColor(background),
    primary: accent,
    onPrimary: Color(colors.onAccent),
    primaryContainer: secondary,
    onPrimaryContainer: onSecondary,
    secondary: secondary,
    onSecondary: onSecondary,
    error: error,
    onError: Color(a.PaletteGenerator.contrastingForeground(error.toARGB32())),
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: edge,
    outlineVariant: edge,
    inverseSurface: ink,
    onInverseSurface: surface,
    inversePrimary: surface,
    surfaceTint: Colors.transparent,
  );
  final ThemeData data = ThemeData(
    colorScheme: scheme,
    fontFamily: theme.font == 'sans-serif' ? null : theme.font,
    fontFamilyFallback: faceFallback(theme.font),
    scaffoldBackgroundColor: background,
    canvasColor: surface,
    cardColor: surface,
    dividerColor: edge,
    disabledColor: muted,
    hintColor: muted,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    highlightColor: Colors.transparent,
  );
  // The type scale without Material's tracking.
  final TextTheme scale = Typography.englishLike2021.apply(
    letterSpacingFactor: 0,
  );
  final TextTheme merged = scale.merge(data.textTheme);
  final TextTheme type = merged.copyWith(
    bodyLarge: merged.bodyLarge?.copyWith(fontFeatures: look.figures),
    bodyMedium: merged.bodyMedium?.copyWith(fontFeatures: look.figures),
  );
  final CaretLook caret = look.caret;
  final BorderRadius corners = BorderRadius.circular(theme.radius);
  final Paper menu = look.paper(PaperKind.menu);
  final MenuLook rows = look.menu();
  final Paper dialog = look.paper(PaperKind.dialog);
  final Paper toast = look.paper(PaperKind.toast);
  final Paper tip = look.paper(PaperKind.tooltip);
  final BorderSide side = BorderSide(
    color: edge,
    width: theme.borderWidth < 1 ? 1 : theme.borderWidth,
  );
  final OutlinedBorder outline = RoundedRectangleBorder(
    borderRadius: corners,
    side: side,
  );

  ButtonStyle button(a.ButtonVariant variant, {BorderSide? border}) {
    final bool bare =
        variant == a.ButtonVariant.ghost || variant == a.ButtonVariant.outline;
    final Color fill = Color(colors.fill(variant));
    final Color label = Color(colors.foreground(variant));
    return ButtonStyle(
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      overlayColor: noOverlay,
      elevation: const WidgetStatePropertyAll<double>(0),
      textStyle: WidgetStatePropertyAll<TextStyle?>(type.labelLarge),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: corners),
      ),
      side: border == null ? null : WidgetStatePropertyAll<BorderSide>(border),
      backgroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => bare
            ? Colors.transparent
            : states.contains(WidgetState.disabled)
            ? fill.withValues(alpha: .5)
            : fill,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => states.contains(WidgetState.disabled)
            ? (bare ? muted : label.withValues(alpha: .7))
            : bare
            ? ink
            : label,
      ),
      backgroundBuilder: buttonFeedback(
        theme,
        variant,
        borderWidth: border?.width ?? 0,
      ),
    );
  }

  final ScrollbarLook bar = look.scrollbar;
  return data.copyWith(
    extensions: <ThemeExtension<dynamic>>[LookTheme(look)],
    textTheme: type,
    primaryTextTheme: scale.merge(data.primaryTextTheme),
    iconTheme: IconThemeData(color: ink),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        for (final TargetPlatform platform in TargetPlatform.values)
          platform: switch (platform) {
            _ when theme.reducedMotion => const _Cut(),
            TargetPlatform.iOS ||
            TargetPlatform.macOS => const CupertinoPageTransitionsBuilder(),
            _ => const _Dissolve(),
          },
      },
    ),
    listTileTheme: const ListTileThemeData(enableFeedback: false),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: caret.caret,
      selectionColor: caret.selection,
      selectionHandleColor: caret.handle,
    ),
    cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
      primaryColor: accent,
      selectionHandleColor: caret.handle,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStatePropertyAll<double>(bar.thickness),
      radius: bar.radius,
      crossAxisMargin: bar.margin,
      thumbColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.dragged)
            ? bar.active
            : bar.thumb,
      ),
      trackColor: WidgetStatePropertyAll<Color>(
        bar.track ?? Colors.transparent,
      ),
      trackBorderColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
    ),
    tooltipTheme: TooltipThemeData(
      enableFeedback: false,
      triggerMode: TooltipTriggerMode.manual,
      constraints: const BoxConstraints(maxWidth: 320),
      padding: tip.insets,
      margin: const EdgeInsets.all(8),
      textStyle: look.tooltip,
      decoration: ShapeDecoration(color: tip.fill, shape: tip.shape),
    ),
    dividerTheme: DividerThemeData(color: edge, thickness: 1),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: outline,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: background,
      selectedColor: accent,
      disabledColor: background,
      secondarySelectedColor: accent,
      surfaceTintColor: Colors.transparent,
      labelStyle: type.labelLarge?.copyWith(color: ink),
      secondaryLabelStyle: type.labelLarge?.copyWith(
        color: Color(colors.onAccent),
      ),
      side: side,
      shape: RoundedRectangleBorder(borderRadius: corners),
      elevation: 0,
      pressElevation: 0,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dialog.fill,
      surfaceTintColor: Colors.transparent,
      barrierColor: look.barrier,
      elevation: 0,
      clipBehavior: Clip.none,
      shape: dialog.shape,
      titleTextStyle: look.panel.title.copyWith(
        color: look.panel.title.color ?? dialog.ink,
      ),
      contentTextStyle: type.bodyMedium?.copyWith(color: dialog.ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: look.paper(PaperKind.sheet).fill,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: look.barrier,
      elevation: 0,
      modalElevation: 0,
      shape: look.paper(PaperKind.sheet).shape,
      dragHandleColor: look.panel.handleInk,
      dragHandleSize: look.panel.handle,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: toast.fill,
      shape: toast.shape,
      contentTextStyle: type.bodyMedium?.copyWith(color: toast.ink),
      actionTextColor: toast.ink,
      closeIconColor: toast.ink,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: menu.fill,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: menu.shape,
      menuPadding: menu.insets,
      textStyle: rows.text.copyWith(color: menu.ink),
    ),
    menuTheme: MenuThemeData(style: paperMenu(menu)),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: Color(colors.progressInk(colors.accent)),
      linearTrackColor: Color(colors.progressTrack),
      circularTrackColor: Color(colors.progressTrack),
      borderRadius: corners,
      stopIndicatorColor: Colors.transparent,
    ),
    checkboxTheme: CheckboxThemeData(
      overlayColor: noOverlay,
      splashRadius: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          theme.radius > 4 ? 4 : theme.radius,
        ),
      ),
      side: BorderSide(color: muted, width: side.width),
      fillColor: _chosen(accent, Colors.transparent),
      checkColor: WidgetStatePropertyAll<Color>(Color(colors.onAccent)),
    ),
    radioTheme: RadioThemeData(
      overlayColor: noOverlay,
      splashRadius: 0,
      fillColor: _chosen(accent, muted),
    ),
    switchTheme: SwitchThemeData(
      overlayColor: noOverlay,
      splashRadius: 0,
      thumbColor: _chosen(Color(colors.onAccent), muted),
      trackColor: _chosen(accent, background),
      trackOutlineColor: _chosen(accent, muted),
    ),
    // FieldFeedback paints the press state. Material's thumbs otherwise
    // animate a shadow even with a transparent overlay.
    sliderTheme: SliderThemeData(
      overlayColor: Colors.transparent,
      activeTrackColor: accent,
      inactiveTrackColor: Color(colors.progressTrack),
      thumbColor: accent,
      trackShape: const RectangularSliderTrackShape(),
      rangeTrackShape: const RectangularRangeSliderTrackShape(),
      thumbShape: const RoundSliderThumbShape(
        elevation: 0,
        pressedElevation: 0,
      ),
      rangeThumbShape: const RoundRangeSliderThumbShape(
        elevation: 0,
        pressedElevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      hintStyle: TextStyle(color: muted),
      labelStyle: TextStyle(color: muted),
      floatingLabelStyle: TextStyle(color: ink),
      helperStyle: TextStyle(color: muted),
      errorStyle: TextStyle(color: error),
      prefixIconColor: muted,
      suffixIconColor: muted,
      hoverColor: Colors.transparent,
      border: OutlineInputBorder(borderRadius: corners),
      enabledBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: BorderSide(color: muted),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: BorderSide(color: edge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: BorderSide(color: Color(colors.focusRing), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: BorderSide(color: error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: BorderSide(color: error, width: 2),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(style: button(a.ButtonVariant.ghost)),
    iconButtonTheme: IconButtonThemeData(style: button(a.ButtonVariant.ghost)),
    textButtonTheme: TextButtonThemeData(style: button(a.ButtonVariant.ghost)),
    filledButtonTheme: FilledButtonThemeData(
      style: button(a.ButtonVariant.primary),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: button(a.ButtonVariant.secondary, border: side),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button(a.ButtonVariant.outline, border: side),
    ),
  );
}

/// Material merges its own elevation and side into a menu panel unless both
/// are given here. The shape carries the outline and shadows.
MenuStyle paperMenu(Paper paper) => MenuStyle(
  elevation: const WidgetStatePropertyAll<double>(0),
  shadowColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
  surfaceTintColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
  backgroundColor: WidgetStatePropertyAll<Color>(paper.fill),
  shape: WidgetStatePropertyAll<OutlinedBorder>(paper.shape),
  padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(paper.insets),
  visualDensity: VisualDensity.standard,
);

WidgetStateProperty<Color> _chosen(Color on, Color off) =>
    WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) =>
          states.contains(WidgetState.selected) ? on : off,
    );

class _Dissolve extends PageTransitionsBuilder {
  const _Dissolve();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: CurveTween(curve: Curves.easeOut).animate(animation),
    child: child,
  );
}

class _Cut extends PageTransitionsBuilder {
  const _Cut();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
