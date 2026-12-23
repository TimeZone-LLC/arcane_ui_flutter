import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/shaped_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

int _materialsAbove(String words) => find
    .ancestor(of: find.text(words), matching: find.byType(Material))
    .evaluate()
    .length;

const a.Slot<Object> _guest = a.Slot<Object>('guest');

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('cards and tables lie on the page without Material', (
    tester,
  ) async {
    for (final MapEntry<String, a.ArcaneTheme>(key: name, value: theme)
        in presets.entries) {
      await show(
        tester,
        theme,
        a.Collection(
          children: <a.Widget>[
            const a.Text('Page'),
            const a.Card(child: a.Text('Plain')),
            const a.Card.elevated(child: a.Text('Raised')),
            const a.Card(clipContent: true, child: a.Text('Clipped')),
            a.Card(onTap: () {}, child: const a.Text('Pressed')),
            const a.StaticTable(
              headers: <String>['Book'],
              rows: <List<a.Widget>>[
                <a.Widget>[a.Text('Listed')],
              ],
            ),
          ],
        ),
      );
      final int page = _materialsAbove('Page');
      for (final String words in <String>[
        'Plain',
        'Raised',
        'Clipped',
        'Pressed',
        'Listed',
      ]) {
        expect(_materialsAbove(words), page, reason: '$name $words');
      }
    }
  });

  testWidgets('a panel outside the page has one Material of its own', (
    tester,
  ) async {
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      const a.Panel(
        label: 'Panel',
        onClose: null,
        isOpen: true,
        placement: a.PanelPlacement.center,
        content: a.Card(child: a.Text('Open')),
      ),
    );
    expect(_materialsAbove('Open'), 1);
  });

  testWidgets('a new theme colors the page and its cards in one frame', (
    tester,
  ) async {
    const a.Widget page = a.Collection(
      children: <a.Widget>[
        a.Text('Page'),
        a.Card(child: a.Text('Card')),
      ],
    );
    Color ink(String words) =>
        DefaultTextStyle.of(tester.element(find.text(words))).style.color!;
    a.Widget themed(bool dark) => a.Theme(
      data: a.ArcaneTheme.shadcn.preferences(dark: dark),
      child: page,
    );
    await show(tester, a.ArcaneTheme.shadcn, themed(false));
    final Color day = ink('Page');
    await tester.pumpWidget(
      RepaintBoundary(
        key: stage,
        child: app(a.ArcaneTheme.shadcn, themed(true)),
      ),
    );
    final Color night = ink('Page'), card = ink('Card');
    expect(night, isNot(day));
    await tester.pumpAndSettle();
    expect(ink('Page'), night);
    expect(ink('Card'), card);
  });

  testWidgets('a Flutter widget in a slot shows its ink on a card', (
    tester,
  ) async {
    const Color splash = Color(0xffff00ff);
    final a.SlotRegistry<Widget> slots = a.SlotRegistry<Widget>()
      ..register<Object>(
        _guest,
        (_) => InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: splash,
          onTap: () {},
          child: const SizedBox(width: 80, height: 40, child: Text('Guest')),
        ),
      );
    await show(
      tester,
      a.ArcaneTheme.shadcn,
      const a.Card(
        child: a.PlatformSlot<Object>(
          _guest,
          Object(),
          fallback: a.Text('No guest'),
        ),
      ),
      slots: slots,
    );
    final Rect part = tester.getRect(find.text('Guest'));
    final TestGesture press = await tester.startGesture(
      part.bottomRight - const Offset(4, 4),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      (await photograph(tester)).colors(part),
      contains(splash.toARGB32()),
    );
    await press.up();
    await tester.pumpAndSettle();
  });

  testWidgets('paper takes taps inside its outline only', (tester) async {
    int behind = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox.square(
            dimension: 100,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => behind++,
                ),
                const ShapedBox(
                  color: Color(0xffffffff),
                  shape: CircleBorder(),
                  child: SizedBox.expand(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final Rect paper = tester.getRect(find.byType(ShapedBox));
    await tester.tapAt(paper.center);
    expect(behind, 0);
    await tester.tapAt(paper.topLeft + const Offset(4, 4));
    expect(behind, 1);
  });

  testWidgets('a clip cuts the child along the outline', (tester) async {
    Future<Picture> draw(Clip clip) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: stage,
              child: SizedBox.square(
                dimension: 100,
                child: ShapedBox(
                  color: const Color(0xffffffff),
                  shape: const CircleBorder(
                    side: BorderSide(color: Color(0xff0000ff), width: 4),
                  ),
                  clip: clip,
                  child: const ColoredBox(color: Color(0xffff0000)),
                ),
              ),
            ),
          ),
        ),
      );
      return photograph(tester);
    }

    final Picture whole = await draw(Clip.none);
    final Picture cut = await draw(Clip.antiAlias);
    expect(whole.at(2, 2), 0xffff0000);
    expect(cut.at(2, 2), isNot(0xffff0000));
    for (final Picture picture in <Picture>[whole, cut]) {
      expect(picture.at(50, 1), 0xff0000ff);
      expect(picture.at(50, 50), 0xffff0000);
    }
    expect(
      tester.renderObject<RenderProxyBox>(find.byType(ShapedBox)).size,
      const Size.square(100),
    );
  });
}
