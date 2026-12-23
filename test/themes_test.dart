import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;

import 'package:flutter/services.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/bars.dart';
import 'package:arcane_ui_flutter/src/meters.dart' show MeterSpinner;
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

/// The text guideline of the test library takes the two commonest colors of a
/// label, which can be a frame, dots or the soft edge of a thin stroke. Compare
/// the ink of every label, as named and as painted, with the color behind it.
Future<void> expectReadable(WidgetTester tester, Key key, String reason) async {
  const double scale = 3;
  final Picture picture = await photograph(tester, of: key, scale: scale);
  for (final Element element in find.byType(RichText).evaluate()) {
    if (_disabled(element)) continue;
    final RichText label = element.widget as RichText;
    final RenderBox box = element.renderObject! as RenderBox;
    final Rect area = (box.localToGlobal(Offset.zero) & box.size)
        .inflate(1)
        .intersect(
          Offset.zero &
              Size(picture.width.toDouble(), picture.height.toDouble()) / scale,
        );
    if (area.isEmpty) continue;
    final Picture shown = picture.crop(
      area.topLeft * scale & area.size * scale,
    );
    // The pixels along the edge of the text box show the surface.
    final Map<int, int> edge = <int, int>{};
    for (int y = 0; y < shown.height; y++) {
      for (int x = 0; x < shown.width; x++) {
        if (x < 6 || x >= shown.width - 6 || y < 6 || y >= shown.height - 6) {
          edge.update(
            shown.at(x, y),
            (int count) => count + 1,
            ifAbsent: () => 1,
          );
        }
      }
    }
    final int behind = edge.entries
        .reduce(
          (MapEntry<int, int> a, MapEntry<int, int> b) =>
              a.value >= b.value ? a : b,
        )
        .key;
    final TextStyle style = label.text.style!;
    final double painted = shown
        .colors()
        .map((int color) => a.contrastRatio(color, behind))
        .reduce(math.max);
    expect(
      math.min(painted, a.contrastRatio(style.color!.toARGB32(), behind)),
      greaterThanOrEqualTo(
        style.fontFamily!.endsWith('ArcaneLucide') ? 3 : 4.5,
      ),
      reason: '$reason "${label.text.toPlainText()}"',
    );
  }
}

bool _disabled(Element element) {
  bool found = false;
  element.visitAncestorElements((Element parent) {
    final Widget widget = parent.widget;
    found = widget is Semantics && widget.properties.enabled == false;
    return !found;
  });
  return found;
}

Future<void> checkAppearances(
  WidgetTester tester,
  a.ArcaneTheme theme,
  Key key,
  a.Widget child,
) async {
  final services = a.PlatformServices();
  // The default comes last and stays on screen for the geometry and image checks.
  for (final (mode, appearance) in [
    ('dark', theme.preferences(dark: true)),
    ('high contrast', theme.preferences(highContrast: true)),
    (
      'dark with high contrast',
      theme.preferences(dark: true, highContrast: true),
    ),
    ('default', theme),
  ]) {
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ArcaneApp(
          services: services,
          child: a.Theme(data: appearance, child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scheme = Theme.of(tester.element(find.byType(RichText).first))
        .colorScheme;
    final reason = '${theme.name} $mode $key';
    expect(scheme.surface, Color(appearance.colors.surface), reason: reason);
    expect(scheme.primary, Color(appearance.colors.accent), reason: reason);
    await expectReadable(tester, key, reason);
  }
}

/// A fresh Windows host can supply review images before a reference set
/// exists. Keep geometry and accessibility checks active on every desktop.
Future<void> checkImage(WidgetTester tester, Key key, String name) async {
  // Text edges rasterize differently on macOS 26 and 27. Compare both
  // against their own reference pixels without a global tolerance.
  final target =
      Platform.isMacOS &&
          Platform.operatingSystemVersion.startsWith('Version 26.')
      ? 'macos26'
      : Platform.operatingSystem;
  final finder = find.byKey(key);
  if (Platform.isWindows ||
      Platform.environment['ARCANE_CAPTURE_THEMES'] == '1') {
    final boundary = tester.renderObject<RenderRepaintBoundary>(finder);
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        final png = (await image.toByteData(format: ImageByteFormat.png))!;
        final file = File('build/theme-review/$target/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(
          png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        );
      } finally {
        image.dispose();
      }
    });
  }
  if (Platform.isWindows &&
      !autoUpdateGoldenFiles &&
      !Directory('test/goldens/windows').existsSync()) {
    return;
  }
  await expectLater(finder, matchesGoldenFile('goldens/$target/$name.png'));
}

void main() {
  testWidgets(
    'nested theme changes keep the child mounted and refresh brightness',
    (tester) async {
      final services = a.PlatformServices();
      final child = a.Builder(builder: (c) => a.Text(c.brightnessClass));
      Future<void> show(a.Brightness brightness) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.ArcaneThemeProvider(
              theme: a.ArcaneTheme.ascii,
              child: a.ArcaneThemeProvider(
                theme: a.ArcaneTheme.shadcn,
                brightness: brightness,
                child: child,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(a.Brightness.light);
      final element = tester.element(find.text('light'));
      expect(Theme.of(element).colorScheme.surface, const Color(0xffffffff));
      await show(a.Brightness.dark);
      expect(tester.element(find.text('dark')), same(element));
      expect(
        Theme.of(element).colorScheme.surface,
        Color(a.ArcaneTheme.shadcn.darkColors.surface),
      );
    },
  );

  testWidgets('progress uses legible defaults and honors explicit colors', (
    tester,
  ) async {
    // High contrast keeps the generic meters.
    const theme = a.ArcaneTheme(
      'Plain',
      columns: a.ArcaneTheme.grid,
      highContrastColors: a.Palette(
        0xfffff1cc,
        0xffffffff,
        0xff101010,
        0xff494949,
        0xffffcf39,
        0xff101010,
      ),
    );
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Theme(
          data: theme.preferences(reduceMotion: true, highContrast: true),
          child: const a.Collection(
            children: [
              a.ArcaneLoadingSpinner(),
              a.ArcaneCircularProgress(value: .5),
              a.ProgressBar(value: .5),
              a.ArcaneProgressBar.standard(value: .5),
              a.ProgressBar(
                value: .5,
                indicatorColor: 0x80123456,
                trackColor: 0xff776655,
              ),
              a.ArcaneCircularProgress(
                value: .5,
                fillColor: a.Color(0x80123456),
                trackColor: a.Color(0xff776655),
              ),
            ],
          ),
        ),
      ),
    );
    const ink = Color(0xff887025), rail = Color(0xffdbdbdb);
    const chosen = (Color(0x80123456), Color(0xff776655));
    final spinner = tester.widget<MeterSpinner>(find.byType(MeterSpinner));
    expect((spinner.arc!.ink, spinner.arc!.base), (ink, rail));
    expect(
      tester
          .widgetList<RingGauge>(find.byType(RingGauge))
          .map((w) => (w.color, w.track)),
      [(ink, rail), chosen],
    );
    expect(
      tester
          .widgetList<LevelBar>(find.byType(LevelBar))
          .map((w) => (w.color, w.track)),
      [(ink, rail), (ink, rail), chosen],
    );
  });
  testWidgets('host resolves type roles and themed decoration radii', (
    tester,
  ) async {
    const theme = a.ArcaneTheme(
      'Reading',
      columns: a.ArcaneTheme.grid,
      fonts: a.FontConfig(sans: 'Atlas', heading: 'Lato', mono: 'Courier'),
      radii: a.RadiusConfig.dense(),
    );
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Theme(
          data: theme.preferences(dark: true),
          child: const a.Container(
            decoration: a.BoxDecoration(
              borderRadius: a.Radius.xs,
              color: a.Color(0xff123456),
            ),
            child: a.Collection(
              children: [
                a.Text('Body'),
                a.Text.heading('Title'),
                a.Text.code('Source'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final row in {
      'Body': 'Atlas',
      'Title': 'Lato',
      'Source': 'Courier',
    }.entries) {
      expect(
        tester.widget<Text>(find.text(row.key)).style?.fontFamily,
        row.value,
      );
    }
    final boxes = tester
        .widgetList<Container>(find.byType(Container))
        .map((w) => w.decoration)
        .whereType<BoxDecoration>();
    expect(
      boxes.singleWhere((d) => d.color == const Color(0xff123456)).borderRadius,
      BorderRadius.circular(2),
    );
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadThemeFonts();
    final sdk = Platform.environment['FLUTTER_ROOT']!;
    final directory = '$sdk/bin/cache/artifacts/material_fonts';
    final icons = FontLoader('packages/arcane_ui_flutter/ArcaneLucide');
    icons.addFont(
      File('lib/fonts/lucide.ttf').readAsBytes().then(ByteData.sublistView),
    );
    await icons.load();
    final material = FontLoader('MaterialIcons');
    material.addFont(
      File('$directory/MaterialIcons-Regular.otf')
          .readAsBytes()
          .then(ByteData.sublistView),
    );
    await material.load();
    for (final family in ['Roboto', 'serif', 'monospace', 'sans-serif']) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        final font = File('$directory/Roboto-$weight.ttf');
        loader.addFont(font.readAsBytes().then(ByteData.sublistView));
      }
      await loader.load();
    }
  });
  for (final theme in a.ArcaneTheme.presets) {
    testWidgets('${theme.name} avatar shapes, presence and overflow', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 264);
      addTearDown(tester.view.reset);
      const key = ValueKey('avatars');
      await checkAppearances(
        tester,
        theme,
        key,
        a.Container(
          width: 375,
          padding: const a.EdgeInsets.all(16),
          child: a.Column(
            crossAxisAlignment: a.CrossAxisAlignment.start,
            spacing: 16,
            children: [
              a.ArcaneAvatarGroup(
                avatars: [
                  a.ArcaneAvatar.circle(
                    initials: 'MC',
                    size: a.AvatarSize.lg,
                    badge: const a.ArcaneAvatarBadge.online(),
                    onTap: () {},
                  ),
                  const a.ArcaneAvatar.rounded(
                    initials: 'AR',
                    size: a.AvatarSize.lg,
                    badge: a.ArcaneAvatarBadge.away(),
                  ),
                  const a.ArcaneAvatar.square(
                    initials: 'KL',
                    size: a.AvatarSize.lg,
                    badge: a.ArcaneAvatarBadge.offline(),
                  ),
                  const a.ArcaneAvatar.circle(
                    initials: 'SE',
                    size: a.AvatarSize.lg,
                    badge: a.ArcaneAvatarBadge.busy(),
                  ),
                  a.ArcaneAvatar.circle(
                    initials: 'JS',
                    size: a.AvatarSize.xl,
                    borderColor: a.Color(theme.colors.ink),
                    badge: const a.ArcaneAvatarBadge.count(12),
                  ),
                  const a.ArcaneAvatar(),
                ],
                maxVisible: 6,
              ),
              const a.ArcaneAvatarGroup.toRight(
                maxVisible: 3,
                overlap: 8,
                avatars: [
                  a.ArcaneAvatar(initials: 'MC'),
                  a.ArcaneAvatar(initials: 'AR'),
                  a.ArcaneAvatar(initials: 'KL'),
                  a.ArcaneAvatar(initials: 'SE'),
                  a.ArcaneAvatar(initials: 'JS'),
                ],
              ),
            ],
          ),
        ),
      );
      final name = theme.name.toLowerCase().replaceAll(' ', '_');
      await checkImage(tester, key, '${name}_avatars');
    });

    testWidgets('${theme.name} menu and notification surfaces', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 504);
      addTearDown(tester.view.reset);
      const key = ValueKey('overlays');
      await checkAppearances(
        tester,
        theme,
        key,
        a.SizedBox(
          width: 375,
          child: a.Padding(
            padding: const a.EdgeInsets.all(16),
            child: a.Column(
              mainAxisSize: a.MainAxisSize.max,
              crossAxisAlignment: a.CrossAxisAlignment.start,
              children: [
                a.ArcaneDropdownMenu(
                  initiallyOpen: true,
                  width: 300,
                  trigger: a.Button.outline(
                    label: 'Project',
                    icon: a.ArcaneIcon.layers(),
                  ),
                  items: [
                    const a.MenuItemLabel(label: 'Options'),
                    a.MenuItemAction(
                      label: 'Edit review',
                      description: 'Change the title',
                      icon: a.ArcaneIcon.pencil(),
                      onSelect: () {},
                    ),
                    const a.MenuItemSeparator(),
                    a.MenuItemCheckbox(
                      label: 'Pin schedule',
                      checked: true,
                      onChanged: (_) {},
                    ),
                    a.MenuItemSubmenu(
                      label: 'Review cadence',
                      children: [
                        a.MenuItemAction(label: 'Weekly', onSelect: () {}),
                      ],
                    ),
                  ],
                ),
                const a.ArcaneToast(
                  title: 'Project saved',
                  message: 'The new title is ready.',
                  duration: 0,
                  variant: a.ToastVariant.success,
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getBottomLeft(find.text('Review cadence')).dy,
        lessThan(tester.getTopLeft(find.text('Project saved')).dy),
      );
      final name = theme.name.toLowerCase().replaceAll(' ', '_');
      await checkImage(tester, key, '${name}_overlays');
    });

    testWidgets('${theme.name} feedback and field validation', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 560);
      addTearDown(tester.view.reset);
      const key = ValueKey('feedback');
      await checkAppearances(
        tester,
        theme,
        key,
        a.Padding(
          padding: const a.EdgeInsets.all(16),
          child: a.Column(
            crossAxisAlignment: a.CrossAxisAlignment.stretch,
            mainAxisSize: a.MainAxisSize.max,
            spacing: 16,
            children: [
              a.ArcaneAlert.warning(
                title: 'Review pending',
                message: 'Choose a title before sharing this note.',
                action: a.Button.outline(
                  label: 'Use project name',
                  onPressed: () {},
                ),
                dismissible: true,
              ),
              const a.ArcaneFormField(
                orientation: a.FieldOrientation.responsive,
                children: [
                  a.ArcaneFieldLabel('Review name', required: true),
                  a.ArcaneFieldContent(
                    children: [
                      a.TextInput(value: 'Q1'),
                      a.ArcaneFieldDescription('Use 3 to 40 characters.'),
                      a.ArcaneFieldError('Add more characters'),
                    ],
                  ),
                ],
              ),
              a.Wrap(
                crossAxisAlignment: a.WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  const a.ArcaneStatusBadge.warning('Pending'),
                  const a.ArcaneStatusBadge.successSolid('Approved'),
                  a.ArcaneStatusBadge.outline(
                    'Draft',
                    icon: a.ArcaneIcon.pencil(size: a.IconSize.sm),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      // Some families set badges in capitals.
      Finder badge(String label) =>
          find.textContaining(RegExp('^$label\$', caseSensitive: false));
      final center = tester.getCenter(badge('Pending')).dy;
      for (final label in ['Approved', 'Draft']) {
        expect(
          tester.getCenter(badge(label)).dy,
          closeTo(center, 1),
          reason: 'The three badges should fit on one row at 375 pixels',
        );
      }
      final name = theme.name.toLowerCase().replaceAll(' ', '_');
      await checkImage(tester, key, '${name}_feedback');
    });
    testWidgets('${theme.name} controls retain their visual treatment', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 480);
      addTearDown(tester.view.reset);
      const key = ValueKey('capture');
      await checkAppearances(
        tester,
        theme,
        key,
        a.Padding(
          padding: const a.EdgeInsets.all(16),
          child: a.Column(
            crossAxisAlignment: a.CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              const a.Text('Overview', heading: true),
              a.Card(
                child: a.Collection(
                  gap: 12,
                  children: [
                    const a.Text('Sessions'),
                    const a.Text('2 completed', muted: true),
                    const a.ProgressBar(value: .2),
                    a.Button.primary(label: 'Add session', onPressed: () {}),
                    a.Button.outline(label: 'Reset', onPressed: () {}),
                    const a.Button(label: 'Save', disabled: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      final name = theme.name.toLowerCase().replaceAll(' ', '_');
      await checkImage(tester, key, name);
    });
  }
}
