import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

/// Builds its page anew after each [_change].
class _Live extends a.StatefulWidget {
  const _Live(this.build);
  final a.Widget Function() build;

  @override
  a.State<_Live> createState() => _LiveState();
}

class _LiveState extends a.State<_Live> {
  @override
  a.Widget build(a.BuildContext context) {
    _change = setState;
    return widget.build();
  }
}

late void Function(a.VoidCallback change) _change;

void main() {
  setUpAll(loadThemeFonts);

  late List<String> asked;
  late a.PageWindow window;
  setUp(() => asked = <String>[]);

  a.ValueChanged<a.PointerSpot> note(String name) =>
      (a.PointerSpot spot) => asked.add(
        '$name ${spot.x.round()},${spot.y.round()}'
        '${spot.touch ? ' touch' : ''}',
      );

  /// A box with a menu, a control, a field and a box inside with its own.
  Future<void> show(WidgetTester tester) => pumpBoxes(tester, <a.Widget>[
    Peek((a.PageWindow found) => window = found),
    a.StyledBox(
      id: 'outer',
      onMenu: note('outer'),
      children: <a.Widget>[
        a.StyledBox(
          id: 'control',
          tag: a.BoxTag.button,
          onTap: () => asked.add('tap'),
          styles: const <a.BoxStyle>[
            a.BoxStyle(width: a.Length.px(100), height: a.Length.px(28)),
          ],
          children: const <a.Widget>[a.TextRun('Open')],
        ),
        const a.StyledField(
          id: 'field',
          styles: <a.BoxStyle>[
            a.BoxStyle(width: a.Length.px(100), height: a.Length.px(28)),
          ],
        ),
        const a.StyledBox(
          id: 'words',
          children: <a.Widget>[a.TextRun('Some words to read')],
        ),
        a.StyledBox(
          id: 'inner',
          onMenu: note('inner'),
          styles: const <a.BoxStyle>[a.BoxStyle(height: a.Length.px(28))],
        ),
      ],
    ),
    const a.StyledBox(
      id: 'elsewhere',
      styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(28))],
    ),
  ]);

  Future<void> rightPress(WidgetTester tester, String id) => tester.tapAt(
    areaOf(tester, id).topLeft + const Offset(20, 10),
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryButton,
  );

  testWidgets('a right press asks the innermost box', (
    WidgetTester tester,
  ) async {
    await show(tester);
    final Rect control = areaOf(tester, 'control');
    await rightPress(tester, 'control');
    expect(asked, <String>[
      'outer ${control.left.round() + 20},${control.top.round() + 10}',
    ]);
    await rightPress(tester, 'inner');
    expect(asked.last, startsWith('inner '));
    await rightPress(tester, 'field');
    await rightPress(tester, 'elsewhere');
    expect(asked, hasLength(2), reason: 'a text has a menu of its own');
  });

  testWidgets('a press for a menu leaves the text of the page alone', (
    WidgetTester tester,
  ) async {
    await show(tester);
    window.focus('control');
    await tester.pump();
    final FocusNode control = FocusManager.instance.primaryFocus!;
    await tester.tapAt(
      areaOf(tester, 'words').centerLeft + const Offset(12, 0),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    expect(asked, hasLength(1));
    expect(FocusManager.instance.primaryFocus, control);
    expect(find.text('Copy'), findsNothing);
    await tester.longPressAt(
      areaOf(tester, 'words').centerLeft + const Offset(12, 0),
    );
    await tester.pumpAndSettle();
    expect(asked, hasLength(2));
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets('the keys ask at the control with the focus', (
    WidgetTester tester,
  ) async {
    await show(tester);
    window.focus('control');
    await tester.pump();
    final Rect control = areaOf(tester, 'control');
    final String at = 'outer ${control.left.round()},${control.bottom.round()}';
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    expect(asked, <String>[at]);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(asked, <String>[at, at]);
    window.focus('field');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    expect(asked, hasLength(2));
  });

  testWidgets('a finger that rests asks, and its release taps nothing', (
    WidgetTester tester,
  ) async {
    await show(tester);
    final Offset at = areaOf(tester, 'control').center;
    await tester.longPressAt(at);
    await tester.pump();
    expect(asked, <String>['outer ${at.dx.round()},${at.dy.round()} touch']);
    await tester.tapAt(at);
    await tester.pump();
    expect(asked.last, 'tap');
    final TestGesture mouse = await tester.startGesture(
      at,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(asked, hasLength(2), reason: 'a mouse has a button for it');
    await mouse.up();
  });

  testWidgets('a tap with keys held can do something else', (
    WidgetTester tester,
  ) async {
    final List<String> taps = <String>[];
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      a.StyledBox(
        id: 'row',
        tag: a.BoxTag.button,
        onTap: () => taps.add('tap'),
        onHeldTap: (a.HeldKeys keys) => taps.add(
          <String>[
            if (keys.shift) 'shift',
            if (keys.control) 'control',
            if (keys.meta) 'meta',
          ].join('+'),
        ),
        children: const <a.Widget>[a.TextRun('Row')],
      ),
    ]);
    final Offset row = areaOf(tester, 'row').center;
    Future<void> tapWith(List<LogicalKeyboardKey> keys) async {
      for (final LogicalKeyboardKey key in keys) {
        await tester.sendKeyDownEvent(key);
      }
      await tester.tapAt(row, kind: PointerDeviceKind.mouse);
      for (final LogicalKeyboardKey key in keys) {
        await tester.sendKeyUpEvent(key);
      }
    }

    await tapWith(const <LogicalKeyboardKey>[]);
    await tapWith(const <LogicalKeyboardKey>[LogicalKeyboardKey.shiftLeft]);
    await tapWith(const <LogicalKeyboardKey>[
      LogicalKeyboardKey.shiftLeft,
      LogicalKeyboardKey.controlLeft,
    ]);
    await tapWith(const <LogicalKeyboardKey>[LogicalKeyboardKey.metaLeft]);
    expect(taps, <String>['tap', 'shift', 'shift+control', 'meta']);
  });

  testWidgets('a link with a tap stays on the page', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    final List<Uri> followed = <Uri>[];
    await pumpPage(
      tester,
      a.StyledPage(
        style: plainStyle,
        child: a.StyledBox(
          children: <a.Widget>[
            Peek((a.PageWindow found) => window = found),
            a.StyledBox(
              id: 'link',
              tag: a.BoxTag.a,
              href: 'https://example.com/there',
              onTap: () => taps++,
              children: const <a.Widget>[a.TextRun('There')],
            ),
          ],
        ),
      ),
      services: a.PlatformServices()
        ..register(a.Operation.open, (Uri uri) {
          followed.add(uri);
          return const a.Result<void>.success(null);
        }),
    );
    final Offset link = areaOf(tester, 'link').center;
    await tester.tapAt(link, kind: PointerDeviceKind.mouse);
    window.focus('link');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taps, 2);
    expect(followed, isEmpty);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.tapAt(link, kind: PointerDeviceKind.mouse);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pump();
    expect(taps, 2);
    expect(followed, hasLength(1));
  });

  testWidgets(
    'keys have names of their own',
    (WidgetTester tester) async {
      final List<a.KeyPress> presses = <a.KeyPress>[];
      await pumpBoxes(tester, <a.Widget>[
        Peek((a.PageWindow found) => window = found),
        a.StyledBox(
          id: 'box',
          tabIndex: 0,
          onKey: (a.KeyPress press) {
            presses.add(press);
            return true;
          },
        ),
      ]);
      window.focus('box');
      await tester.pump();
      for (final LogicalKeyboardKey key in <LogicalKeyboardKey>[
        LogicalKeyboardKey.delete,
        LogicalKeyboardKey.backspace,
        LogicalKeyboardKey.f2,
        LogicalKeyboardKey.contextMenu,
      ]) {
        await tester.sendKeyEvent(key);
      }
      expect(presses.map((a.KeyPress press) => press.key), <a.BoxKey>[
        a.BoxKey.delete,
        a.BoxKey.backspace,
        a.BoxKey.f2,
        a.BoxKey.contextMenu,
      ]);
      final bool apple =
          debugDefaultTargetPlatformOverride == TargetPlatform.macOS;
      expect(window.isApple, apple);
      expect(presses.first.apple, apple);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('the window knows what scrolls around a box and where', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      const a.StyledBox(
        id: 'pane',
        styles: <a.BoxStyle>[
          a.BoxStyle(
            margin: a.Insets.only(top: a.Length.px(40)),
            width: a.Length.px(200),
            height: a.Length.px(100),
            overflowY: a.BoxOverflow.auto,
          ),
        ],
        children: <a.Widget>[
          a.StyledBox(
            id: 'tall',
            styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(400))],
          ),
        ],
      ),
      const a.StyledBox(id: 'free'),
    ]);
    final a.PageScroll around = window.scrollAround('tall');
    expect(around.maxY, 300);
    final a.BoxArea area = around.area;
    expect(<double>[area.top, area.width, area.height], <double>[40, 200, 100]);
    around.moveTo(y: 120);
    await tester.pump();
    expect(areaOf(tester, 'tall').top, -80);
    final a.BoxArea page = window.scrollAround('free').area;
    expect(<double>[page.width, page.height], <double>[400, 300]);
  });

  testWidgets('a menu can hang at a place of the window', (
    WidgetTester tester,
  ) async {
    a.PointerSpot? at;
    final List<bool> turns = <bool>[];
    int copies = 0;
    await pumpPage(
      tester,
      a.StyledPage(
        style: plainStyle,
        child: _Live(
          () => a.StyledBox(
            children: <a.Widget>[
              Peek((a.PageWindow found) => window = found),
              const a.StyledBox(
                id: 'row',
                tag: a.BoxTag.button,
                children: <a.Widget>[a.TextRun('Row')],
              ),
              a.ArcaneDropdownMenu(
                trigger: a.Button(label: 'More', onPressed: () {}),
                isOpen: at == null ? null : true,
                at: at,
                onOpenChange: (bool open) => _change(() {
                  turns.add(open);
                  if (!open) at = null;
                }),
                items: <a.ArcaneMenuItem>[
                  a.MenuItemAction(label: 'Copy', onSelect: () => copies++),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    window.focus('row');
    await tester.pump();
    final FocusNode row = FocusManager.instance.primaryFocus!;
    _change(() => at = const a.PointerSpot(160, 90, at: Duration.zero));
    await tester.pumpAndSettle();
    final Offset copy = tester.getTopLeft(find.text('Copy'));
    expect(copy.dx, closeTo(160, 40));
    expect(copy.dy, closeTo(90, 24));
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copies, 1);
    expect(turns.last, isFalse);
    expect(FocusManager.instance.primaryFocus, row);
  });
}
