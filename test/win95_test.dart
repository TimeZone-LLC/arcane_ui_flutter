import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/code_cells.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/tab_art.dart';
import 'package:arcane_ui_flutter/src/group_box.dart';
import 'package:arcane_ui_flutter/src/spin_field.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

const a.ArcaneTheme _win95 = a.ArcaneTheme.win95;
final a.ThemePalette _palette = _win95.colors.roles!;
final a.ClassicEdges _edges = a.ClassicEdges.of(_palette);

final TargetPlatformVariant _mac = TargetPlatformVariant.only(
  TargetPlatform.macOS,
);

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  RepaintBoundary(
    key: stage,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Colors.white,
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    ),
  ),
);

/// Rebuilds its content with each value it receives.
class _Live<T> extends a.StatefulWidget {
  const _Live(this.start, this.builder);
  final T start;
  final a.Widget Function(T value, ValueChanged<T> change) builder;

  @override
  a.State<_Live<T>> createState() => _LiveState<T>();
}

class _LiveState<T> extends a.State<_Live<T>> {
  late T _value = widget.start;

  @override
  a.Widget build(a.BuildContext context) =>
      widget.builder(_value, (T value) => setState(() => _value = value));
}

void main() {
  setUpAll(loadThemeFonts);

  setUp(() {
    final TestWidgetsFlutterBinding binding =
        TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.single
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 400);
    addTearDown(binding.platformDispatcher.views.single.reset);
  });

  testWidgets('a surface between two pixels keeps two solid edges', (
    tester,
  ) async {
    await _pump(
      tester,
      Padding(
        padding: const EdgeInsets.only(left: 10.4, top: 7.7),
        child: ClassicBox(
          palette: _palette,
          edge: ClassicEdge.raised,
          child: const SizedBox(width: 30.3, height: 12.2),
        ),
      ),
    );
    final Picture picture = await photograph(tester);
    expect(picture.colors(), <int>{
      0xffffffff,
      _edges.highlight,
      _edges.light,
      _edges.shade,
      _edges.dark,
      _palette.card,
    });
    // 30.3 px of content and two edges of 2 px end on the 35th pixel.
    expect(picture.at(10 + 34, 8 + 16), _edges.dark);
    expect(picture.at(10 + 35, 8 + 16), 0xffffffff);
  });

  testWidgets('a part inside a moved surface lands on the grid once', (
    tester,
  ) async {
    await _pump(
      tester,
      Padding(
        padding: const EdgeInsets.all(5.4),
        child: ClassicBox(
          palette: _palette,
          edge: ClassicEdge.well,
          padding: const EdgeInsets.all(3.3),
          child: const PixelSignMark(PixelSign.bullet, Color(0xff123456)),
        ),
      ),
    );
    final Picture picture = await photograph(tester);
    int ink = 0;
    for (int y = 0; y < 30; y++) {
      for (int x = 0; x < 30; x++) {
        if (picture.at(x, y) == 0xff123456) ink++;
      }
    }
    expect(ink, 24);
    expect(picture.colors(), <int>{
      0xffffffff,
      0xff123456,
      _edges.shade,
      _edges.dark,
      _edges.light,
    });
  });

  testWidgets('a layer that moves keeps its parts on the grid', (tester) async {
    const Widget layer = RepaintBoundary(
      child: Padding(
        padding: EdgeInsets.all(3.3),
        child: WholePixels.surface(
          child: ColoredBox(
            color: Color(0xff123456),
            child: SizedBox.square(dimension: 8),
          ),
        ),
      ),
    );
    final Widget anchor = anchored(_win95, layer);
    for (final double left in <double>[5, 5.4, 6.7]) {
      await _pump(
        tester,
        Stack(
          children: <Widget>[Positioned(left: left, top: left, child: anchor)],
        ),
      );
      final Picture picture = await photograph(tester);
      expect(picture.colors(), <int>{
        0xffffffff,
        0xff123456,
      }, reason: 'at $left');
    }
  });

  testWidgets('words of fields and messages start on whole pixels', (
    tester,
  ) async {
    await show(
      tester,
      _win95,
      a.Padding(
        padding: const a.EdgeInsets.only(left: 10.4),
        child: a.Column(
          crossAxisAlignment: a.CrossAxisAlignment.start,
          children: <a.Widget>[
            const a.TextInput(label: 'Title', error: 'Too short'),
            a.ArcaneDatePicker(
              label: 'Return by',
              value: DateTime(2026, 4, 17),
              error: 'Choose a later day',
              onChanged: (DateTime? _) {},
            ),
            a.ArcaneRadioGroup<int>(
              label: 'Sort by',
              value: 0,
              options: const <a.RadioOption<int>>[
                a.RadioOption<int>(value: 0, label: 'Author'),
              ],
              onChanged: (_) {},
            ),
            const a.ArcaneAlert.info(
              title: 'Saved',
              message: 'The list is up.',
            ),
          ],
        ),
      ),
    );
    for (final String words in <String>[
      'Title',
      'Too short',
      'Return by',
      'Apr 17, 2026',
      'Choose a later day',
      'Sort by',
      'Author',
      'Saved',
      'The list is up.',
    ]) {
      final double left = tester.getTopLeft(find.text(words)).dx;
      expect(left, closeTo(left.roundToDouble(), .02), reason: words);
    }
  }, variant: _mac);

  testWidgets('WholePixels leaves its child where hit tests look for it', (
    tester,
  ) async {
    int taps = 0;
    await _pump(
      tester,
      Padding(
        padding: const EdgeInsets.all(8.6),
        child: WholePixels.surface(
          child: GestureDetector(
            onTap: () => taps++,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: ColoredBox(color: Colors.red),
            ),
          ),
        ),
      ),
    );
    await photograph(tester);
    expect(tester.getTopLeft(find.byType(ColoredBox).last), const Offset(9, 9));
    await tester.tapAt(const Offset(28.5, 28.5));
    expect(taps, 1);
  });

  testWidgets('a surface follows a child that changes its size', (
    tester,
  ) async {
    final ValueNotifier<double> side = ValueNotifier<double>(20.5);
    addTearDown(side.dispose);
    await _pump(
      tester,
      WholePixels.surface(
        child: ValueListenableBuilder<double>(
          valueListenable: side,
          builder: (_, double side, _) => SizedBox.square(dimension: side),
        ),
      ),
    );
    for (final double next in <double>[20.5, 40.5, 10.5]) {
      side.value = next;
      await tester.pump();
      expect(
        tester.getSize(find.byType(WholePixels)),
        Size.square(next + .5),
        reason: '$next',
      );
    }
  });

  for (final double scale in <double>[1, 2]) {
    testWidgets(
      'marks stand on the first line of a label at $scale',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (final bool enabled in <bool>[true, false]) {
          await show(
            tester,
            _win95,
            a.SizedBox(
              width: 300,
              child: a.Column(
                children: [
                  a.ArcaneCheckbox(
                    checked: true,
                    disabled: !enabled,
                    label: 'Check box',
                    description: 'Note',
                    onChanged: (_) {},
                  ),
                  a.ArcaneToggleSwitch(
                    value: true,
                    disabled: !enabled,
                    label: 'Switch',
                    onChanged: (_) {},
                  ),
                  for (final a.RadioGroupVariant variant
                      in a.RadioGroupVariant.values)
                    a.ArcaneRadioGroup<String>(
                      value: 'x',
                      disabled: !enabled,
                      variant: variant,
                      options: [
                        a.RadioOption(
                          value: 'x',
                          label: variant.name,
                          description: 'Note',
                        ),
                      ],
                      onChanged: (_) {},
                    ),
                ],
              ),
            ),
          );
          final Finder marks = find.byWidgetPredicate(
            (Widget w) => w is ExcludeSemantics && w.child is IgnorePointer,
          );
          for (final (int i, String label) in <String>[
            'Check box',
            'Switch',
            for (final a.RadioGroupVariant variant
                in a.RadioGroupVariant.values)
              variant.name,
          ].indexed) {
            expect(
              tester.getCenter(marks.at(i)).dy,
              closeTo(tester.getCenter(find.text(label)).dy, .5),
              reason: '$label, enabled: $enabled',
            );
          }
        }
      },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.android,
        TargetPlatform.macOS,
      }),
    );
  }

  testWidgets('a check box keeps its place beside words between two pixels', (
    tester,
  ) async {
    for (final double top in <double>[0, .22, .5, .72]) {
      await show(
        tester,
        _win95,
        a.Padding(
          padding: a.EdgeInsets.only(top: top),
          child: a.Column(
            children: <a.Widget>[
              a.ArcaneCheckbox(
                checked: false,
                label: 'Small',
                onChanged: (_) {},
              ),
              a.ArcaneCheckbox(
                checked: false,
                label: 'Large',
                description: 'Note',
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      );
      await photograph(tester);
      final Finder marks = find.byWidgetPredicate(
        (Widget w) => w is CustomPaint && w.foregroundPainter is ClassicBevel,
      );
      for (final (int i, String label) in <String>['Small', 'Large'].indexed) {
        expect(
          tester.getTopLeft(marks.at(i)).dy -
              tester.getTopLeft(find.text(label)).dy,
          closeTo(2, .02),
          reason: '$label at $top',
        );
      }
    }
  }, variant: _mac);

  testWidgets('the groove of a group box makes way for its title', (
    tester,
  ) async {
    for (final TextDirection direction in TextDirection.values) {
      await _pump(
        tester,
        Directionality(
          textDirection: direction,
          child: GroupBox(
            palette: _palette,
            title: const SizedBox(width: 40, height: 16),
            child: const SizedBox(width: 160, height: 50),
          ),
        ),
      );
      final Rect box = tester.getRect(find.byType(GroupBox));
      expect(box.size, const Size(184, 88));
      final Picture picture = await photograph(tester);
      final int title = direction == TextDirection.ltr ? 34 : 184 - 34;
      final int far = direction == TextDirection.ltr ? 150 : 34;
      expect(picture.at(title, 7), 0xffffffff);
      expect(picture.at(far, 7), _edges.shade);
      expect(picture.at(far, 87), _edges.highlight);
    }
  });

  testWidgets('a spin button steps once, repeats while held and can be off', (
    tester,
  ) async {
    final List<int> steps = <int>[];
    Future<void> pump(ValueChanged<int>? onStep) => _pump(
      tester,
      SizedBox(
        width: 100,
        height: 28,
        child: SpinField(
          palette: _palette,
          onStep: onStep,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await pump(steps.add);
    const Offset up = Offset(90, 8), down = Offset(90, 20);
    await tester.tapAt(up);
    await tester.tapAt(down);
    expect(steps, <int>[1, -1]);
    final TestGesture hold = await tester.startGesture(up);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 60));
    expect(steps.length, greaterThan(3));
    await hold.up();
    await tester.pump();
    final int count = steps.length;
    await tester.pump(const Duration(seconds: 1));
    expect(steps, hasLength(count));
    await pump(null);
    await tester.tapAt(up);
    expect(steps, hasLength(count));
  });

  testWidgets('a held button turns its bevel over and sinks its label', (
    tester,
  ) async {
    await show(
      tester,
      _win95,
      a.Button.outline(label: 'Close', onPressed: () {}),
    );
    final Rect face = tester.getRect(find.byType(ClassicButton));
    final Offset label = tester.getTopLeft(find.text('Close'));
    Future<int> corner() async =>
        (await photograph(tester)).at(face.left.toInt(), face.top.toInt());
    expect(await corner(), _edges.highlight);
    final TestGesture hold = await tester.startGesture(face.center);
    await tester.pump(const Duration(milliseconds: 200));
    expect(await corner(), _edges.dark);
    expect(tester.getTopLeft(find.text('Close')), label + const Offset(1, 1));
    await hold.up();
    await tester.pumpAndSettle();
  }, variant: _mac);

  testWidgets('a quiet button goes down by its single edge', (tester) async {
    await show(tester, _win95, a.Button.ghost(label: 'Text', onPressed: () {}));
    final Rect face = tester.getRect(find.byType(ClassicButton));
    final TestGesture hold = await tester.startGesture(face.center);
    await tester.pump(const Duration(milliseconds: 200));
    final Picture held = await photograph(tester);
    final int x = face.left.toInt(), y = face.top.toInt();
    expect(held.at(x, y), _edges.shade);
    expect(held.at(x + 1, y + 1), _win95.colors.roles!.card);
    await hold.up();
    await tester.pumpAndSettle();
  }, variant: _mac);

  testWidgets('a pressable card brightens under the pointer', (tester) async {
    await show(
      tester,
      _win95,
      a.Center(
        child: a.Card(onTap: () {}, child: const a.Text('Card')),
      ),
    );
    final Rect card = tester.getRect(find.byType(InkWell));
    Future<int> fill() async =>
        (await photograph(tester))
            .at(card.left.toInt() + 6, card.top.toInt() + 6);
    expect(await fill(), _palette.card);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: card.center);
    await tester.pumpAndSettle();
    expect(await fill(), const CardFace(_win95).hoverBackground);
    await mouse.removePointer();
  }, variant: _mac);

  testWidgets('progress runs in blocks with a gap between them', (
    tester,
  ) async {
    await show(
      tester,
      _win95,
      const a.SizedBox(width: 200, child: a.ProgressBar(value: .5)),
    );
    final Picture picture = await photograph(tester);
    bool found = false;
    for (int row = 0; row < picture.height && !found; row++) {
      int runs = 0;
      bool inside = false;
      for (int x = 0; x < picture.width; x++) {
        final bool ink = picture.at(x, row) == _palette.primary;
        if (ink && !inside) runs++;
        inside = ink;
      }
      found = runs > 5;
    }
    expect(found, isTrue);
  });

  testWidgets('the chosen tab stands over its neighbors and opens its sheet', (
    tester,
  ) async {
    await show(
      tester,
      _win95,
      const a.SizedBox(
        width: 300,
        child: a.ArcaneTabs(
          tabs: [
            a.ArcaneTabItem(label: 'General', content: a.Text('One')),
            a.ArcaneTabItem(label: 'Details', content: a.Text('Two')),
          ],
        ),
      ),
    );
    final Rect front = tester.getRect(
      find.widgetWithText(OutlinedButton, 'General'),
    );
    final Rect back = tester.getRect(
      find.widgetWithText(OutlinedButton, 'Details'),
    );
    expect(front.height, back.height + 4);
    expect(front.top, lessThan(back.top));
    expect(front.right, greaterThan(back.left));
    // No edge runs between the front tab and the sheet below it.
    final Picture picture = await photograph(tester);
    for (int y = front.bottom.toInt() - 2; y < front.bottom.toInt() + 2; y++) {
      expect(picture.at(front.center.dx.toInt(), y), _palette.card);
    }
  }, variant: _mac);

  testWidgets('tabs that fill a sheet end at its edge', (tester) async {
    await show(
      tester,
      _win95,
      const a.SizedBox(
        width: 300,
        child: a.ArcaneTabs(
          fill: true,
          tabs: [
            a.ArcaneTabItem(label: 'Open', content: a.Text('One')),
            a.ArcaneTabItem(label: 'Finished', content: a.Text('Two')),
          ],
        ),
      ),
    );
    final Rect strip = tester.getRect(find.byType(ClassicTabStrip));
    final Rect first = tester.getRect(
      find.widgetWithText(OutlinedButton, 'Open'),
    );
    final Rect last = tester.getRect(
      find.widgetWithText(OutlinedButton, 'Finished'),
    );
    expect(first.left, strip.left);
    expect(last.right, strip.right - 2);
  }, variant: _mac);

  testWidgets('a selected row shows white words on navy', (tester) async {
    await show(
      tester,
      _win95,
      a.DataTable<String>(
        items: const <String>['Walden', 'Emma'],
        selectable: true,
        rowLabel: (String item) => item,
        columns: <a.DataColumn<String>>[
          a.DataColumn<String>(
            header: 'Title',
            builder: (String item) => a.Text(item),
          ),
        ],
      ),
    );
    Color? ink(String word) => tester
        .widget<RichText>(
          find.descendant(of: find.text(word), matching: find.byType(RichText)),
        )
        .text
        .style
        ?.color;
    await tester.tap(find.bySemanticsLabel('Select Walden'));
    await tester.pumpAndSettle();
    expect(ink('Walden'), Color(_palette.primaryForeground));
    expect(ink('Emma'), Color(_palette.foreground));
  });

  testWidgets('a long detail goes below the label of its row', (tester) async {
    Future<double> drop(String detail) async {
      await show(
        tester,
        _win95,
        a.ArcaneSidebar(
          width: 180,
          showCollapseToggle: false,
          children: [
            a.ArcaneSidebarItem(label: 'Reports', detail: detail, onTap: () {}),
          ],
        ),
      );
      return tester.getTopLeft(find.text(detail)).dy -
          tester.getTopLeft(find.text('Reports')).dy;
    }

    expect(await drop('12'), 0);
    expect(await drop('Changed on the twelfth'), greaterThanOrEqualTo(16));
  });
  testWidgets('the row of the chosen tab stands at the page', (tester) async {
    const List<String> names = <String>[
      'Actions',
      'Bars and meters',
      'Surfaces',
      'Overlays',
      'Type',
    ];
    await show(
      tester,
      _win95,
      a.SizedBox(
        width: 200,
        child: a.ArcaneTabs(
          tabs: <a.ArcaneTabItem>[
            for (final String name in names)
              a.ArcaneTabItem(label: name, content: a.Text('$name page')),
          ],
        ),
      ),
    );
    Rect tab(String name) =>
        tester.getRect(find.widgetWithText(OutlinedButton, name));
    final Rect strip = tester.getRect(find.byType(ClassicTabStrip));
    for (final String chosen in <String>['Actions', 'Type']) {
      await tester.tap(find.widgetWithText(OutlinedButton, chosen));
      await tester.pumpAndSettle();
      expect(tab(chosen).bottom, strip.bottom);
      for (final String other in names) {
        expect(tab(other).bottom, lessThanOrEqualTo(strip.bottom));
      }
    }
    expect(tab('Actions').bottom, lessThan(tab('Type').top + 4));
  }, variant: _mac);

  testWidgets('a code types into one sunken cell per digit', (tester) async {
    final List<String> codes = <String>[];
    await show(
      tester,
      _win95,
      a.ArcaneOtpInput.fourDigit(label: 'Code', onChanged: codes.add),
    );
    final Rect cells = tester.getRect(
      find
          .descendant(
            of: find.byType(CodeCells),
            matching: find.byType(CustomPaint),
          )
          .first,
    );
    final Picture picture = await photograph(tester);
    final int y = cells.center.dy.toInt();
    final List<int> starts = <int>[
      for (int x = cells.left.toInt(); x < cells.right; x++)
        if (picture.at(x, y) == _edges.shade &&
            picture.at(x + 1, y) == _edges.dark)
          x,
    ];
    expect(starts, hasLength(4));
    final double pitch = (starts[3] - starts[0]) / 3;

    await tester.enterText(find.byType(EditableText), '2468');
    await tester.pump();
    expect(codes.last, '2468');
    final RenderEditable editor = tester
        .state<EditableTextState>(find.byType(EditableText))
        .renderEditable;
    for (int i = 0; i < 4; i++) {
      final double digit = editor
          .localToGlobal(
            editor.getLocalRectForCaret(TextPosition(offset: i)).topLeft,
          )
          .dx;
      expect(digit, greaterThan(cells.left + pitch * i - pitch / 2));
      expect(digit, lessThan(cells.left + pitch * i + pitch / 2));
    }
  }, variant: _mac);

  testWidgets('a date clears with the cross beside its arrow', (tester) async {
    await show(
      tester,
      _win95,
      _Live<DateTime?>(
        DateTime(2026, 4, 17),
        (DateTime? day, ValueChanged<DateTime?> change) => a.ArcaneDatePicker(
          label: 'Return by',
          value: day,
          onChanged: change,
        ),
      ),
    );
    final Rect cross = tester.getRect(find.byType(ClassicClear));
    final Rect arrow = tester.getRect(find.byType(ClassicDrop));
    expect(cross.right, lessThanOrEqualTo(arrow.left));
    await tester.tap(find.byType(ClassicClear));
    await tester.pumpAndSettle();
    expect(find.byType(ClassicClear), findsNothing);
    expect(find.text('April 2026'), findsNothing);
  }, variant: _mac);

  testWidgets('a rejected date or time has a red frame', (tester) async {
    await show(
      tester,
      _win95,
      a.Column(
        children: <a.Widget>[
          a.ArcaneDatePicker(
            label: 'Started',
            error: 'Choose an earlier day',
            onChanged: (DateTime? _) {},
          ),
          a.ArcaneTimePicker(
            label: 'Quiet hours',
            error: 'Choose a later time',
            onChanged: (a.TimeOfDay? _) {},
          ),
        ],
      ),
    );
    final Picture picture = await photograph(tester);
    final Finder fields = find.byType(StyledField);
    expect(fields, findsNWidgets(2));
    for (int i = 0; i < 2; i++) {
      final Rect field = tester.getRect(fields.at(i));
      expect(
        picture.at(field.center.dx.toInt(), field.top.toInt()),
        _palette.destructive,
      );
    }
  }, variant: _mac);

  testWidgets('an open list between two pixels covers its red field', (
    tester,
  ) async {
    await show(
      tester,
      _win95,
      const a.Padding(
        padding: a.EdgeInsets.only(left: 10.4),
        child: a.SizedBox(
          width: 200.8,
          child: a.ArcaneCombobox<String>(
            options: <a.ComboboxOption<String>>[
              a.ComboboxOption<String>(value: 'nyc', label: 'New York'),
              a.ComboboxOption<String>(value: 'par', label: 'Paris'),
            ],
            placeholder: 'Choose a library',
            error: 'Choose a library nearby',
          ),
        ),
      ),
    );
    final Rect field = tester.getRect(find.byType(StyledField));
    await tester.tap(find.byType(StyledField));
    await tester.pumpAndSettle();
    final Picture picture = await photograph(tester);
    final int right = field.right.round() - 1;
    final int row = tester.getCenter(find.text('Paris')).dy.toInt();
    expect(picture.at(field.left.round(), row), _edges.dark);
    expect(picture.at(right, row), _edges.dark);
    expect(picture.at(right + 1, row), _palette.background);
  }, variant: _mac);

  testWidgets('a check box beside its title leaves no gap for a finger', (
    tester,
  ) async {
    final List<bool> changes = <bool>[];
    await show(
      tester,
      _win95,
      _Live<bool>(
        false,
        (bool on, ValueChanged<bool> change) => a.ArcaneFormField(
          controlId: 'remind',
          orientation: a.FieldOrientation.horizontal,
          children: <a.Widget>[
            a.ArcaneToggleSwitch(
              controlId: 'remind',
              ariaLabel: 'Remind me',
              value: on,
              onChanged: (bool value) {
                changes.add(value);
                change(value);
              },
            ),
            const a.ArcaneFieldContent(
              children: <a.Widget>[a.ArcaneFieldTitle('Remind me')],
            ),
          ],
        ),
      ),
    );
    final Rect title = tester.getRect(find.text('Remind me'));
    expect(title.left, lessThan(16 + 44));
    // The mark is 13px wide and still answers to its 44px target.
    await tester.tapAt(Offset(16 + 6, title.center.dy + 30));
    await tester.pumpAndSettle();
    expect(changes, <bool>[true]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a button stays down while its popover is open', (tester) async {
    await show(
      tester,
      _win95,
      _Live<bool>(
        false,
        (bool open, ValueChanged<bool> change) => a.ArcanePopover(
          id: 'width',
          isOpen: open,
          onOpenChange: change,
          trigger: a.Button(
            label: 'Page width',
            variant: a.ButtonVariant.outline,
            onPressed: () {},
          ),
          content: const a.Text('Narrow'),
        ),
      ),
    );
    final Rect button = tester.getRect(find.bySubtype<ButtonStyleButton>());
    Future<int> edge() async =>
        (await photograph(tester))
            .at(button.center.dx.toInt(), button.top.toInt());
    expect(await edge(), _edges.highlight);
    await tester.tap(find.text('Page width'));
    await tester.pumpAndSettle();
    expect(await edge(), _edges.dark);
    // The panel hugs its content and starts at the edge of the button.
    final Rect panel = tester.getRect(find.text('Narrow'));
    expect(panel.left - button.left, inInclusiveRange(0, 20));
  }, variant: _mac);

  testWidgets('the dotted frame reaches the end of words on Linux', (
    WidgetTester tester,
  ) async {
    Future<Picture> dotted(double width) async {
      await _pump(
        tester,
        CustomPaint(
          size: Size(width, 12),
          painter: const DottedFocus(Colors.black),
        ),
      );
      return photograph(tester);
    }

    final Picture whole = await dotted(46);
    // Text of 46 pixels measures a hair less there.
    expect((await dotted(45.99998)).pixels, whole.pixels);
  });
}
