import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The presets as they ship, light and dark.
final Map<String, a.ArcaneTheme> presets = <String, a.ArcaneTheme>{
  for (final a.ArcaneTheme theme in a.ArcaneTheme.presets)
    for (final bool dark in <bool>[false, true])
      '${theme.name} ${dark ? 'dark' : 'light'}': theme.preferences(dark: dark),
};

/// A family with the palette and type that every other family gets, so a
/// difference between two of them comes from their faces. High contrast has
/// no family.
a.ArcaneTheme bare(a.ButtonStyleId? style, {bool dark = false}) {
  final a.ArcaneTheme theme = a.ArcaneTheme(
    style?.name ?? 'high contrast',
    columns: a.ArcaneTheme.grid,
    controls: a.ControlConfig(buttonStyle: style ?? a.ButtonStyleId.arcane),
    colors: a.Palette.fromSeed(
      dark
          ? const a.ThemeSeed(primary: 0xff5fc7dc, background: 0xff101418)
          : const a.ThemeSeed(primary: 0xff006b80),
    ),
  );
  return style == null
      ? theme.preferences(dark: dark, highContrast: true)
      : theme;
}

const Key stage = ValueKey<String>('stage');

ArcaneApp app(
  a.ArcaneTheme theme,
  a.Widget child, {
  a.SlotRegistry<Widget>? slots,
}) => ArcaneApp(
  services: a.PlatformServices(),
  slots: slots,
  child: a.Theme(
    key: a.ValueKey<String>('${theme.name} ${theme.colors.background}'),
    data: theme,
    child: a.Screen(child: child),
  ),
);

/// The mark of a busy button turns until its work is done, so nothing settles
/// while one is on the page.
void holdStill(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> show(
  WidgetTester tester,
  a.ArcaneTheme theme,
  a.Widget child, {
  a.SlotRegistry<Widget>? slots,
  bool still = true,
}) async {
  if (still) holdStill(tester);
  await tester.pumpWidget(
    RepaintBoundary(
      key: stage,
      child: app(theme, child, slots: slots),
    ),
  );
  await tester.pumpAndSettle();
}

/// The box of [words] in the layout. Win95 paints them on whole pixels, up to
/// half a pixel away from it.
Rect wordBox(WidgetTester tester, String words) {
  final Finder text = find.text(words);
  final Finder whole = find.ancestor(
    of: text,
    matching: find.byType(WholePixels),
  );
  return tester.getRect(whole.evaluate().isEmpty ? text : whole.first);
}

class Picture {
  const Picture(this.width, this.height, this.pixels);
  final int width, height;
  final Uint32List pixels;

  /// Opaque color at [x], [y] as ARGB.
  int at(int x, int y) => _argb(pixels[y * width + x]);

  Set<int> colors([Rect? area]) {
    final Rect part = (area ?? Rect.largest).intersect(
      Offset.zero & Size(width * 1.0, height * 1.0),
    );
    return <int>{
      for (int y = part.top.round(); y < part.bottom.round(); y++)
        for (int x = part.left.round(); x < part.right.round(); x++) at(x, y),
    };
  }

  Picture crop(Rect area) {
    final Rect part = area.intersect(
      Offset.zero & Size(width * 1.0, height * 1.0),
    );
    final int left = part.left.round(), top = part.top.round();
    final int across = part.width.floor(), down = part.height.floor();
    return Picture(
      across,
      down,
      Uint32List.fromList(<int>[
        for (int y = top; y < top + down; y++)
          for (int x = left; x < left + across; x++) pixels[y * width + x],
      ]),
    );
  }

  static int _argb(int rgba) =>
      0xff000000 |
      (rgba & 0xff) << 16 |
      (rgba >> 8 & 0xff) << 8 |
      (rgba >> 16 & 0xff);

  @override
  bool operator ==(Object other) =>
      other is Picture &&
      other.width == width &&
      other.height == height &&
      _same(other.pixels, pixels);

  @override
  int get hashCode => Object.hashAll(pixels);

  static bool _same(Uint32List a, Uint32List b) {
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// What the boundary with key [of] shows, at [scale] pixels per logical pixel.
/// Thin strokes may reach their full color only in an enlarged picture.
Future<Picture> photograph(
  WidgetTester tester, {
  Key of = stage,
  double scale = 1,
}) async {
  final RenderRepaintBoundary boundary = tester.renderObject(find.byKey(of));
  return (await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: scale);
    final Uint32List pixels = (await image.toByteData())!.buffer.asUint32List();
    final Picture picture = Picture(image.width, image.height, pixels);
    image.dispose();
    return picture;
  }))!;
}
