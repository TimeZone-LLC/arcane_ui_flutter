import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/look.dart' show NativeLook;
import 'package:flutter/material.dart' hide Page;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

a.Widget _page(a.Widget child, {required bool rtl}) => a.ArcaneDirection(
  value: rtl ? a.ArcaneDirectionValue.rtl : a.ArcaneDirectionValue.ltr,
  children: <a.Widget>[child],
);

/// The drawn part of [picture], on the ground of its first pixel.
Picture _ink(Picture picture) {
  final int ground = picture.at(0, 0);
  int left = picture.width, top = picture.height, right = 0, bottom = 0;
  for (int y = 0; y < picture.height; y++) {
    for (int x = 0; x < picture.width; x++) {
      if (picture.at(x, y) == ground) continue;
      left = math.min(left, x);
      right = math.max(right, x + 1);
      top = math.min(top, y);
      bottom = math.max(bottom, y + 1);
    }
  }
  return picture.crop(
    Rect.fromLTRB(left * 1.0, top * 1.0, right * 1.0, bottom * 1.0),
  );
}

/// How far two pictures are apart, one of them [flipped].
int _gap(Picture one, Picture other, {required bool flipped}) {
  int sum = 0;
  for (int y = 0; y < math.min(one.height, other.height); y++) {
    for (int x = 0; x < math.min(one.width, other.width); x++) {
      final int first = one.at(x, y);
      final int second = other.at(flipped ? other.width - 1 - x : x, y);
      sum += ((first >> 8 & 0xff) - (second >> 8 & 0xff)).abs();
    }
  }
  return sum;
}

/// Pages that read from right to left, in every theme.
void main() {
  setUpAll(loadThemeFonts);

  Future<void> turns(
    WidgetTester tester,
    String name,
    Future<void> Function(bool rtl) pump,
  ) async {
    await pump(false);
    final Picture plain = _ink(await photograph(tester, scale: 4));
    await pump(true);
    final Picture turned = _ink(await photograph(tester, scale: 4));
    expect(plain.width, greaterThan(8), reason: name);
    expect(
      _gap(plain, turned, flipped: true),
      lessThan(_gap(plain, turned, flipped: false)),
      reason: name,
    );
  }

  testWidgets('a mark along the line points the other way', (
    WidgetTester tester,
  ) async {
    final Map<String, a.Widget> marks = <String, a.Widget>{
      for (final a.ArcaneGlyph glyph in <a.ArcaneGlyph>[
        a.ArcaneIcon.arrowRight(),
        a.ArcaneIcon.chevronLeft(),
        a.ArcaneIcon.chevronsRight(),
        a.ArcaneIcon.cornerDownRight(),
      ])
        glyph.name: glyph,
      'icon': const a.Icon.catalogue(a.ArcaneIcon.arrowRight),
      'small icon': const a.Icon.catalogue(a.ArcaneIcon.chevronRight),
      'list marker': a.ListMarker(
        glyph: a.ArcaneIcon.arrowRight(),
        color: const a.Color(0xff806040),
        size: 24,
      ),
    };
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      for (final MapEntry<String, a.Widget>(
            key: String name,
            value: a.Widget mark,
          )
          in marks.entries) {
        await turns(
          tester,
          '${theme.name} $name',
          (bool rtl) => show(tester, theme, _page(mark, rtl: rtl)),
        );
      }
    }
  });

  testWidgets('the mark of a submenu points at its list', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await turns(
        tester,
        theme.name,
        (bool rtl) => tester.pumpWidget(
          RepaintBoundary(
            key: stage,
            child: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: ColoredBox(
                color: Colors.white,
                child: Center(
                  child: NativeLook.of(theme).submenuMark(Colors.black),
                ),
              ),
            ),
          ),
        ),
      );
    }
  });

  testWidgets('printed arrows point along the line', (
    WidgetTester tester,
  ) async {
    int printed = 0;
    for (final a.ArcaneTheme theme in <a.ArcaneTheme>[
      ...a.ArcaneTheme.presets,
      a.ArcaneTheme.arcane.preferences(highContrast: true),
    ]) {
      Future<void> pump(bool rtl) => show(
        tester,
        theme,
        _page(
          a.Collection(
            children: <a.Widget>[
              const a.ArcaneBreadcrumbs(
                separator: a.BreadcrumbSeparator.arrow,
                items: <a.BreadcrumbItem>[
                  a.BreadcrumbItem(label: 'Home', href: '/'),
                  a.BreadcrumbItem(label: 'Novels'),
                ],
              ),
              a.ArcanePagination(
                currentPage: 2,
                totalPages: 5,
                variant: a.PaginationStyle.simple,
                previousText: '← Previous',
                nextText: 'Next →',
                onPageChange: (_) {},
              ),
              a.Button.primary(label: 'Borrow', onPressed: () {}),
            ],
          ),
          rtl: rtl,
        ),
      );
      Map<String, int> arrows() => <String, int>{
        for (final String arrow in <String>['←', '→'])
          arrow: find.textContaining(arrow).evaluate().length,
      };
      await pump(false);
      final Map<String, int> plain = arrows();
      await pump(true);
      final Map<String, int> turned = arrows();
      printed += plain['→']!;
      expect(turned['←'], plain['→'], reason: theme.name);
      expect(turned['→'], plain['←'], reason: theme.name);
    }
    expect(printed, greaterThan(10));
  });

  testWidgets('a counter keeps its order at the start of the line', (
    WidgetTester tester,
  ) async {
    for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
      await show(
        tester,
        theme,
        _page(
          const a.SizedBox(
            width: 300,
            child: a.Column(
              crossAxisAlignment: a.CrossAxisAlignment.stretch,
              children: <a.Widget>[
                a.Text('1 of 5', ownDirection: true),
                a.Text('صفحة 2', ownDirection: true),
              ],
            ),
          ),
          rtl: true,
        ),
      );
      RenderParagraph line(String words) => tester.renderObject(
        find.descendant(of: find.text(words), matching: find.byType(RichText)),
      );
      final RenderParagraph count = line('1 of 5');
      expect(count.textDirection, TextDirection.ltr, reason: theme.name);
      expect(
        count
            .getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: 6),
            )
            .last
            .right,
        closeTo(count.size.width, 2),
        reason: theme.name,
      );
      expect(line('صفحة 2').textDirection, TextDirection.rtl);
    }
  });
}
