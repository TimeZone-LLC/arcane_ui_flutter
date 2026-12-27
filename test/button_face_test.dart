import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart' show wordBox;

a.ArcaneTheme themeFor(a.ButtonStyleId style, {bool reduced = false}) =>
    a.ArcaneTheme(
      'Stylesheet',
      columns: const a.Adaptive(compact: 1),
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      controls: a.ControlConfig(buttonStyle: style),
      reducedMotion: reduced,
    );

Widget app(a.ArcaneTheme theme, a.Widget button) => ArcaneApp(
  services: a.PlatformServices(),
  child: a.Theme(
    data: theme,
    child: a.Center(child: button),
  ),
);

/// The painted face inside the tap target of [button]. The frame around a
/// primary Win95 button belongs to its height, not to its fill.
Finder faceOf(Finder button) => find.descendant(
  of: button,
  matching: find.byWidgetPredicate(
    (Widget w) => w is AnimatedContainer || w is ClassicButton,
  ),
);

Color? fillOf(WidgetTester tester, Finder face) => switch (tester.widget(
  face,
)) {
  ClassicButton(:final Color fill) => fill,
  AnimatedContainer(decoration: InkBox(:final Color fill)) => fill,
  AnimatedContainer(decoration: FineBox(:final Color? fill)) => fill,
  AnimatedContainer(decoration: BoxDecoration(:final Color? color)) => color,
  _ => null,
};

void main() {
  testWidgets(
    'NeuBrutalism actions yield inner padding before wrapping a label',
    (tester) async {
      final theme = themeFor(a.ButtonStyleId.neubrutalism);
      final face = theme.buttonFace(a.ButtonVariant.primary, a.ButtonSize.md)!;
      var taps = 0;
      final button = a.Button.primary(
        label: 'Create item',
        onPressed: () => taps++,
      );
      final label = find.text('Create item');
      final target = find.byType(FilledButton);
      await tester.pumpWidget(app(theme, button));
      final natural = tester.getSize(target);
      final text = tester.getSize(label);
      expect(
        natural.width,
        text.width + 2 * (face.paddingX + face.borderWidth),
      );
      expect(natural.height, face.height);

      // The 375px empty-state example is just under 4px short of a full face.
      final width = natural.width - 4;
      await tester.pumpWidget(
        app(theme, a.SizedBox(width: width, child: button)),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(target), Size(width, face.height));
      expect(tester.getSize(label), text);
      expect(tester.getCenter(label).dx, tester.getCenter(target).dx);
      await tester.tap(target);
      expect(taps, 1);

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.getSize(target).height, greaterThan(face.height));
      expect(
        tester.getRect(target).contains(tester.getRect(label).bottomRight),
        isTrue,
      );
    },
  );

  testWidgets(
    'prose table fallback keeps specimen and scene controls interactive',
    (tester) async {
      final taps = <String>[];
      final controls = [
        a.Theme(
          data: themeFor(a.ButtonStyleId.minimalism),
          child: a.MinimalismButton(
            familyTab: true,
            label: 'Serif',
            variant: a.ButtonVariant.secondary,
            onPressed: () => taps.add('Serif'),
          ),
        ),
        a.AsciiButton(
          label: 'Next',
          variant: a.ButtonVariant.secondary,
          appearance: a.AsciiAction.compactStep,
          onPressed: () => taps.add('Next'),
        ),
        a.AsciiSceneSelect(
          compact: true,
          ariaLabel: 'Scene',
          value: 'Sky',
          options: const [
            a.ArcaneSelectOption(label: 'Sky', value: 'Sky'),
            a.ArcaneSelectOption(label: 'Ocean', value: 'Ocean'),
          ],
          onChanged: (value) => taps.add(value),
        ),
      ];
      final rows = [
        for (final cell in [const a.Text('Preview'), ...controls])
          [a.Padding(padding: const a.EdgeInsets.all(4), child: cell)],
      ];
      await tester.pumpWidget(
        app(
          themeFor(a.ButtonStyleId.ascii),
          a.SizedBox(
            width: 280,
            child: a.ProseTable(
              rows: rows,
              textStyle: const a.TextStyle(),
              line: const a.Color(0xff333333),
              builder: (_, bounds) {
                expect(bounds.maxWidth, 280);
                return a.Collection(
                  children: [for (final row in rows) row.single],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tab = find.ancestor(
        of: find.text('Serif'),
        matching: find.byType(AnimatedContainer),
      );
      expect(tester.getSize(tab.first).height, 44);
      expect(
        DefaultTextStyle.of(tester.element(find.text('Next'))).style.fontSize,
        14.4,
      );
      final picker = find.text('Sky');
      expect(tester.widget<Text>(picker).style!.fontSize, 13.6);
      await tester.tap(find.text('Serif'));
      await tester.tap(find.text('Next'));
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ocean').last);
      await tester.pumpAndSettle();
      expect(taps, ['Serif', 'Next', 'Ocean']);
    },
  );

  test('standard presets carry a face for every button', () {
    for (final preset in a.ArcaneTheme.presets) {
      for (final dark in [false, true]) {
        final theme = preset.preferences(dark: dark);
        for (final variant in a.ButtonVariant.values) {
          for (final size in a.ButtonSize.values) {
            expect(theme.buttonFace(variant, size), isNotNull);
          }
        }
      }
    }
  });

  testWidgets(
    'ghost buttons use the original styles and retain a single label',
    (tester) async {
      const heights = {
        a.ButtonStyleId.ascii: 44.0,
        a.ButtonStyleId.minimalism: 36.0,
        a.ButtonStyleId.win95: 28.0,
        a.ButtonStyleId.neon: 40.0,
        a.ButtonStyleId.shadcn: 36.0,
        a.ButtonStyleId.neucomic: 42.0,
        a.ButtonStyleId.neubrutalism: 48.0,
        a.ButtonStyleId.knowledgeBase: 38.0,
      };
      for (final entry in heights.entries) {
        final theme = themeFor(entry.key);
        var taps = 0;
        await tester.pumpWidget(
          app(
            theme,
            a.Button.ghost(label: 'Quiet action', onPressed: () => taps++),
          ),
        );
        await tester.pumpAndSettle();
        final face = theme.buttonFace(a.ButtonVariant.ghost, a.ButtonSize.md)!;
        final button = find.byType(FilledButton);
        final surface = faceOf(button);
        expect(tester.getSize(surface).height, closeTo(entry.value, .01));
        final label = find.text('Quiet action');
        expect(
          DefaultTextStyle.of(tester.element(label)).style.fontFamily,
          face.font,
        );
        expect(
          tester.getSemantics(button),
          isSemantics(label: 'Quiet action', hasTapAction: true),
        );
        if (!face.classic) expect(face.fill, 0);
        expect(face.shadowOffset, 0);
        if (face.terminal) {
          expect(find.text('‹'), findsOneWidget);
          expect(find.text('›'), findsOneWidget);
        }
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(button));
        await tester.pumpAndSettle();
        if (face.terminal) {
          expect(find.text('['), findsOneWidget);
          expect(find.text(']'), findsOneWidget);
        }
        expect(fillOf(tester, surface), Color(face.hoverFill));
        await mouse.removePointer();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(taps, 1);
      }
    },
  );
  for (final style in a.ButtonStyleId.values) {
    testWidgets('${style.name} draws its face within a stationary target', (
      tester,
    ) async {
      final theme = themeFor(style);
      final face = theme.buttonFace(a.ButtonVariant.primary, a.ButtonSize.md)!;
      var taps = 0;
      await tester.pumpWidget(
        app(theme, a.Button.primary(label: 'Press', onPressed: () => taps++)),
      );
      await tester.pumpAndSettle();
      final button = find.byType(FilledButton);
      final text = find.text('Press');
      final surface = faceOf(button);
      final target = tester.getRect(button);
      final bounds = tester.getRect(surface);
      final label = tester.getRect(text);
      final font = DefaultTextStyle.of(tester.element(text)).style;
      expect(target.height, greaterThanOrEqualTo(theme.targetSize));
      expect(
        bounds.height,
        // Studio paints all that a finger can press.
        closeTo(
          face.studio
              ? theme.targetSize
              : face.height - (face.classic ? 2 * face.borderWidth : 0),
          .01,
        ),
      );
      expect(tester.widget<FilledButton>(button).clipBehavior, Clip.none);
      expect(font.fontFamily, face.font);
      // Studio has the type of its editors under a finger.
      expect(font.fontSize, face.studio ? 16 : face.size);
      expect(font.letterSpacing, face.tracking);
      expect(
        tester.getSemantics(button),
        isSemantics(label: 'Press', hasTapAction: true),
      );
      if (face.terminal) expect(find.text('→'), findsOneWidget);

      expect(fillOf(tester, surface), Color(face.fill));
      Offset? shadow() => tester
          .widgetList<CustomPaint>(
            find.descendant(of: button, matching: find.byType(CustomPaint)),
          )
          .map((w) => w.painter)
          .whereType<OuterCardShadow>()
          .firstOrNull
          ?.shadow
          .offset;
      if (face.shadcn) expect(shadow(), const Offset(0, 1));
      if (face.shadowOffset > 0) {
        expect(shadow(), Offset(face.shadowOffset, face.shadowOffset));
      }

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(target.center);
      await tester.pumpAndSettle();
      expect(fillOf(tester, surface), Color(face.hoverFill));
      if (face.terminal) expect(find.text('»'), findsOneWidget);
      if (face.brutal) {
        expect(
          shadow(),
          Offset(face.hoverShadowOffset, face.hoverShadowOffset),
        );
      }
      await mouse.down(target.center);
      await tester.pumpAndSettle();
      final delta = face.brutal
          ? Offset(face.shadowOffset, face.shadowOffset)
          : face.comic
          ? const Offset(1, 1)
          : face.book
          ? const Offset(0, 1)
          : Offset.zero;
      expect(tester.getRect(surface), bounds.shift(delta));
      // A Win95 label sinks with the bevel around it.
      final Offset sunk = face.classic ? const Offset(1, 1) : delta;
      expect(tester.getRect(text), label.shift(sunk));
      expect(tester.getRect(button), target);
      if (face.shadowOffset > 0) expect(shadow(), isNull);
      if (face.terminal) expect(find.text('√'), findsOneWidget);
      await mouse.up();
      await mouse.removePointer();
      await tester.pumpAndSettle();
      expect(taps, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(Focus.of(tester.element(text)).hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(taps, 2);
    });
  }

  testWidgets('group gutters and toolbar padding include the tap target', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.shadcn);
    final taps = <String>[];
    final actions = [
      a.Button.secondary(label: 'Back', onPressed: () => taps.add('Back')),
      a.Button.primary(label: 'Next', onPressed: () => taps.add('Next')),
    ];
    await tester.pumpWidget(
      app(
        theme,
        a.Column(
          mainAxisSize: a.MainAxisSize.min,
          children: [
            const a.Text('Group'),
            a.ButtonGroup(children: actions),
            const a.Gutter.medium(),
            const a.Text('Toolbar'),
            a.ArcaneToolbar(children: actions),
            const a.Gutter.medium(),
            const a.Text('Panel'),
            a.ButtonPanel(children: actions),
            const a.Text('After'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    // A 36px face shares its extra touch space with the 16px gutter,
    // the toolbar's 4px vertical padding or the panel's 8px padding. The
    // toolbar also draws a 1px frame.
    for (final (before, after, height) in [
      ('Group', 'Toolbar', 36 + 16),
      ('Toolbar', 'Panel', 36 + 8 + 2 + 16),
      ('Panel', 'After', 36 + 16),
    ]) {
      final start = tester.getBottomLeft(find.text(before)).dy;
      final end = tester.getTopLeft(find.text(after)).dy;
      expect(end - start, closeTo(height, .01), reason: before);
    }
    final buttons = find.byType(FilledButton);
    expect(buttons, findsNWidgets(6));
    for (var i = 0; i < 6; i++) {
      final target = tester.getRect(buttons.at(i));
      expect(target.height, greaterThanOrEqualTo(theme.targetSize));
      await tester.tapAt(target.topCenter + const Offset(0, 1));
    }
    expect(taps, ['Back', 'Next', 'Back', 'Next', 'Back', 'Next']);
  });

  testWidgets('stacked actions share the outer padding across wrapped rows', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.neucomic);
    var taps = 0;
    await tester.pumpWidget(
      app(
        theme,
        a.SizedBox(
          width: 140,
          child: a.Column(
            mainAxisSize: a.MainAxisSize.min,
            children: [
              const a.Text('Above'),
              a.Padding(
                padding: const a.EdgeInsets.symmetric(vertical: 16),
                child: a.Column(
                  mainAxisSize: a.MainAxisSize.min,
                  children: [
                    a.Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        a.Button.primary(label: 'One', onPressed: () => taps++),
                        a.Button.secondary(
                          label: 'Two',
                          onPressed: () => taps++,
                        ),
                        a.Button.outline(label: 'End', onPressed: () => taps++),
                      ],
                    ),
                  ],
                ),
              ),
              const a.Text('Below'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final buttons = find.byType(FilledButton);
    final faces = find.descendant(
      of: buttons,
      matching: find.byType(AnimatedContainer),
    );
    var y = tester.getBottomLeft(find.text('Above')).dy + 16;
    for (var i = 0; i < 3; i++) {
      final target = tester.getRect(buttons.at(i));
      final face = tester.getRect(faces.at(i));
      expect(face.top, closeTo(y, .01));
      expect(target.height, greaterThanOrEqualTo(theme.targetSize));
      await tester.tapAt(target.topCenter + const Offset(0, 1));
      y = face.bottom + 8;
    }
    expect(wordBox(tester, 'Below').top, closeTo(y + 8, .01));
    expect(taps, 3);
  });

  testWidgets(
    'a final action can share both the column gap and bottom padding',
    (tester) async {
      final theme = themeFor(a.ButtonStyleId.win95);
      var taps = 0;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final width in [800.0, 375.0]) {
        tester.view.physicalSize = Size(width, 600);
        await tester.pumpWidget(
          app(
            theme,
            a.Column(
              mainAxisSize: a.MainAxisSize.min,
              children: [
                a.Padding(
                  padding: const a.EdgeInsets.only(bottom: 16),
                  child: a.ArcaneBox(
                    maxWidth: 320,
                    child: a.Collection(
                      gap: 8,
                      children: [
                        const a.Text('Progress'),
                        a.Button.secondary(
                          label: 'Advance',
                          onPressed: () => taps++,
                        ),
                      ],
                    ),
                  ),
                ),
                const a.Text('Below'),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        final target = tester.getRect(find.byType(FilledButton));
        final face = tester.getRect(faceOf(find.byType(FilledButton)));
        expect(face.top - wordBox(tester, 'Progress').bottom, closeTo(8, .01));
        expect(wordBox(tester, 'Below').top - face.bottom, closeTo(16, .01));
        expect(
          target.height,
          defaultTargetPlatform == TargetPlatform.macOS
              ? face.height
              : greaterThanOrEqualTo(theme.targetSize),
        );
        await tester.tapAt(target.bottomCenter - const Offset(0, 1));
      }
      expect(taps, 2);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('progress action uses only the final gap for touch padding', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.shadcn);
    var taps = 0;
    Future<void> show(double gap, {bool loading = false}) async {
      await tester.pumpWidget(
        app(
          theme,
          a.Collection(
            gap: gap,
            children: [
              const a.Text('Progress'),
              const a.Wrap(
                children: [
                  a.ArcaneCircularProgress(
                    value: .4,
                    size: 72,
                    label: 'Completed',
                  ),
                ],
              ),
              a.Button.secondary(
                label: 'Advance progress',
                loading: loading,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    final meter = find.bySemanticsLabel('Completed');
    for (final gap in [8.0, 4.0, 16.0]) {
      await show(gap);
      final circle = tester.getRect(meter);
      final target = tester.getRect(find.byType(FilledButton));
      final face = tester.getRect(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(
        circle.top - wordBox(tester, 'Progress').bottom,
        closeTo(gap, .01),
      );
      expect(face.top - circle.bottom, closeTo(gap, .01));
      expect(face.height, closeTo(36, .01));
      expect(target.top, greaterThanOrEqualTo(circle.bottom));
      expect(target.height, greaterThanOrEqualTo(theme.targetSize));
      await tester.tapAt(target.topCenter + const Offset(0, 1));
    }
    expect(taps, 3);
    final element = tester.element(meter);
    await show(16, loading: true);
    expect(tester.element(meter), same(element));
  });

  testWidgets(
    'wrapped labels keep the visual gap and focus when a sibling loads',
    (tester) async {
      var taps = 0;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Future<void> show(bool busy) async {
        await tester.pumpWidget(
          app(
            themeFor(a.ButtonStyleId.shadcn),
            a.SizedBox(
              width: 200,
              child: a.Wrap(
                runSpacing: 8,
                children: [
                  a.Button.primary(
                    label: 'Long label',
                    onPressed: () => taps++,
                  ),
                  a.Button.secondary(
                    label: 'Save',
                    loading: busy,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }

      await show(false);
      final faces = find.byType(AnimatedContainer);
      final first = tester.getRect(faces.first);
      expect(first.height, greaterThan(44));
      expect(tester.getRect(faces.last).top - first.bottom, closeTo(8, .01));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await show(true);
      expect(
        Focus.of(tester.element(find.text('Long label'))).hasFocus,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(taps, 1);
    },
  );

  testWidgets(
    'a second line of a label keeps off the edge',
    (WidgetTester tester) async {
      const String words = 'Move this book to another shelf now';
      for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
        final a.ButtonFace face = theme.buttonFace(
          a.ButtonVariant.primary,
          a.ButtonSize.md,
        )!;
        for (final a.ArcaneGlyph? icon in <a.ArcaneGlyph?>[
          null,
          a.ArcaneIcon.check(size: a.IconSize.lg),
        ]) {
          Future<Rect> press(String label) async {
            await tester.pumpWidget(
              app(
                theme,
                a.SizedBox(
                  width: 180,
                  child: a.Button.primary(
                    label: label,
                    icon: icon,
                    onPressed: () {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            return tester.getRect(find.byType(FilledButton));
          }

          final String reason = '${theme.name}, icon ${icon?.size.pixels}';
          final double line = face.terminal
              ? face.lineHeight
              : math.max(face.lineHeight, icon?.size.pixels ?? 0);
          // One pixel of slack keeps a single line at the height of its theme.
          final double room = (face.height - line) / 2 - 1;
          final Rect button = await press(words);
          final Rect text = wordBox(tester, words);
          expect(text.height, greaterThan(line), reason: reason);
          expect(text.top - button.top, closeTo(room, 1), reason: reason);
          expect(button.bottom - text.bottom, closeTo(room, 1), reason: reason);
          if (defaultTargetPlatform == TargetPlatform.macOS &&
              (icon == null || !face.terminal)) {
            expect((await press('Move')).height, face.height, reason: reason);
          }
        }
      }
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('adding a wrapped action preserves keyboard focus', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.shadcn);
    var taps = 0;
    Future<void> show(bool expanded) async {
      await tester.pumpWidget(
        app(
          theme,
          a.Container(
            padding: const a.EdgeInsets.all(8),
            child: a.Wrap(
              runSpacing: 8,
              children: [
                a.Button.primary(label: 'Save', onPressed: () => taps++),
                if (expanded)
                  a.Button.secondary(label: 'Cancel', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(false);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final save = find.text('Save');
    expect(Focus.of(tester.element(save)).hasFocus, isTrue);
    await show(true);
    expect(find.text('Cancel'), findsOneWidget);
    expect(Focus.of(tester.element(save)).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('appending a button preserves the second input draft and focus', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.shadcn);
    Future<void> show(bool canSave) async {
      await tester.pumpWidget(
        app(
          theme,
          a.SizedBox(
            width: 320,
            child: a.Column(
              mainAxisSize: a.MainAxisSize.min,
              spacing: 8,
              children: [
                const a.TextInput(label: 'Title'),
                const a.TextInput(label: 'Notes'),
                if (canSave) a.Button.primary(label: 'Save', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(false);
    final notes = find.byType(EditableText).at(1);
    await tester.enterText(notes, 'Draft notes');
    await tester.pump();
    final before = tester.widget<EditableText>(notes);
    expect(before.focusNode.hasFocus, isTrue);
    await show(true);
    expect(find.text('Save'), findsOneWidget);
    final after = tester.widget<EditableText>(notes);
    expect(after.controller, same(before.controller));
    expect(after.controller.text, 'Draft notes');
    expect(after.focusNode.hasFocus, isTrue);
  });

  testWidgets('Ascii playback keeps paused brackets and label ink at rest', (
    tester,
  ) async {
    // A seeded palette gives both playback states the same ink.
    final theme = a.ArcaneTheme.ascii.preferences(dark: false);
    final colors = theme.colors;
    final target = find.byType(FilledButton);
    for (final (label, paused, disabled) in [
      ('Pause', false, false),
      ('Play', true, false),
      ('Still', true, true),
      ('Pause', false, false),
    ]) {
      await tester.pumpWidget(
        app(
          theme,
          a.AsciiButton(
            appearance: a.AsciiAction.compactInstrument,
            label: label,
            motionPaused: paused,
            disabled: disabled,
            variant: a.ButtonVariant.ghost,
            onPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final glyph in paused ? ['[', ']'] : ['‹', '›']) {
        expect(
          tester.widget<Text>(find.text(glyph)).style!.color,
          Color(paused ? colors.accent : colors.muted),
        );
      }
      final ink = disabled
          ? colors.muted
          : paused
          ? colors.roles!.secondaryForeground
          : colors.roles!.foreground;
      expect(
        DefaultTextStyle.of(tester.element(find.text(label))).style.color,
        Color(ink),
      );
      expect(
        tester.getSemantics(target),
        isSemantics(label: label, hasTapAction: !disabled),
      );
    }
  });

  testWidgets('touch hold and cancel restore the Ascii frame and arrow', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        themeFor(a.ButtonStyleId.ascii),
        a.Button.primary(label: 'Go', onPressed: () => taps++),
      ),
    );
    await tester.pumpAndSettle();
    CellFrame frame() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.foregroundPainter)
        .whereType<CellFramePainter>()
        .single
        .frame;
    final rest = frame();
    expect((rest.corner, rest.rule), (CellCorner.plus, CellRule.single));
    final touch = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(frame().rule, CellRule.twin);
    expect(find.text('√'), findsOneWidget);
    await touch.cancel();
    await tester.pumpAndSettle();
    expect(taps, 0);
    expect(frame(), rest);
    expect(find.text('→'), findsOneWidget);
  });

  testWidgets('a Minimalism trigger turns over while its menu is open', (
    tester,
  ) async {
    const a.ArcaneTheme theme = a.ArcaneTheme.minimalism;
    await tester.pumpWidget(
      app(
        theme,
        a.ArcaneDropdownMenu(
          trigger: a.Button(
            label: 'Shelf options',
            variant: a.ButtonVariant.ghost,
            onPressed: () {},
          ),
          items: <a.ArcaneMenuItem>[
            a.MenuItemAction(label: 'Sort', onSelect: () {}),
          ],
        ),
      ),
    );
    final Finder trigger = find.widgetWithText(FilledButton, 'Shelf options');
    Color ink() =>
        DefaultTextStyle.of(tester.element(find.text('Shelf options')))
            .style
            .color!;
    expect(ink(), Color(theme.colors.ink));
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(find.text('Sort'), findsOneWidget);
    expect(fillOf(tester, faceOf(trigger)), Color(theme.colors.ink));
    expect(ink(), Color(theme.colors.surface));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Sort'), findsNothing);
    expect(fillOf(tester, faceOf(trigger))!.a, 0);
    expect(ink(), Color(theme.colors.ink));
  });

  testWidgets(
    'reduced motion, disabled and truncated labels keep their behavior',
    (tester) async {
      final theme = themeFor(a.ButtonStyleId.neucomic, reduced: true);
      var taps = 0;
      await tester.pumpWidget(
        app(
          theme,
          a.Column(
            children: [
              a.Button(label: 'Move', onPressed: () => taps++),
              a.Button(
                label: 'Locked',
                disabled: true,
                onPressed: () => taps++,
              ),
              a.Button(
                label: 'Shorten',
                truncate: true,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.text('Move'));
      final gesture = await tester.startGesture(rect.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Move')), rect);
      await gesture.up();
      await tester.tap(find.text('Locked'));
      expect(
        tester.widget<Text>(find.text('Shorten')).overflow,
        TextOverflow.ellipsis,
      );
      expect(taps, 1);
    },
  );
}
