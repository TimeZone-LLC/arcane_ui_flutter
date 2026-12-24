import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/widgets.dart' show Rect;
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

a.Length _px(double pixels) => a.Length.px(pixels);
const a.Length _zero = a.Length.zero;

a.StyledBox _box(
  a.BoxStyle style, [
  List<a.Widget> children = const <a.Widget>[],
  String? id,
]) => a.StyledBox(id: id, styles: <a.BoxStyle>[style], children: children);

a.StyledBox _block(double width, double height) =>
    _box(a.BoxStyle(width: _px(width), height: _px(height)));

const a.BoxStyle _top = a.BoxStyle(lineSeat: a.LineSeat.top);

a.StyledBox _tall(double height) => _box(a.BoxStyle(height: _px(height)));

a.StyledBox _cell(
  String id,
  List<a.Widget> children, {
  a.BoxStyle style = const a.BoxStyle(),
  int rows = 1,
}) => a.StyledBox(
  tag: a.BoxTag.td,
  id: id,
  rowSpan: rows,
  styles: <a.BoxStyle>[style],
  children: children,
);

a.StyledBox _table(a.BoxStyle style, List<List<a.Widget>> rows) => a.StyledBox(
  tag: a.BoxTag.table,
  id: 'table',
  styles: <a.BoxStyle>[style],
  children: <a.Widget>[
    a.StyledBox(
      tag: a.BoxTag.tbody,
      children: <a.Widget>[
        for (final (int index, List<a.Widget> cells) in rows.indexed)
          a.StyledBox(tag: a.BoxTag.tr, id: 'row$index', children: cells),
      ],
    ),
  ],
);

/// All numbers are those of Chromium.
void main() {
  setUpAll(loadThemeFonts);

  Future<void> expectAreas(
    WidgetTester tester,
    a.Widget box,
    Map<String, Rect> areas,
  ) async {
    await pumpBoxes(tester, <a.Widget>[box]);
    areas.forEach((String id, Rect area) {
      final Rect got = areaOf(tester, id);
      for (final (double one, double other) in <(double, double)>[
        (got.left, area.left),
        (got.top, area.top),
        (got.width, area.width),
        (got.height, area.height),
      ]) {
        expect(one, closeTo(other, .6), reason: '$id is $got, not $area');
      }
    });
  }

  testWidgets('a flex box takes missing space from what is inside of padding', (
    WidgetTester tester,
  ) async {
    final a.BoxStyle item = a.BoxStyle(height: _px(20), minWidth: _zero);
    await expectAreas(
      tester,
      _box(a.BoxStyle(display: a.BoxDisplay.flex, width: _px(300)), <a.Widget>[
        _box(item.under(a.BoxStyle(basis: _px(200))), const [], 'first'),
        _box(
          item.under(
            a.BoxStyle(
              basis: _px(300),
              padding: a.Insets.symmetric(horizontal: _px(50)),
            ),
          ),
          const [],
          'second',
        ),
      ]),
      const <String, Rect>{
        'first': Rect.fromLTWH(0, 0, 100, 20),
        'second': Rect.fromLTWH(100, 0, 200, 20),
      },
    );
  });

  testWidgets('a button between two sides fills the space', (
    WidgetTester tester,
  ) async {
    await expectAreas(
      tester,
      _box(
        a.BoxStyle(
          position: a.BoxPosition.relative,
          width: _px(300),
          height: _px(100),
        ),
        <a.Widget>[
          a.StyledBox(
            tag: a.BoxTag.button,
            id: 'button',
            styles: <a.BoxStyle>[
              a.BoxStyle(
                position: a.BoxPosition.absolute,
                left: _px(10),
                right: _px(20),
                top: _px(10),
                bottom: _px(30),
              ),
            ],
            children: const <a.Widget>[a.TextRun('a')],
          ),
        ],
      ),
      const <String, Rect>{'button': Rect.fromLTWH(10, 10, 270, 60)},
    );
  });

  final a.StyledBox eight = _box(
    const a.BoxStyle(display: a.BoxDisplay.flex, wrap: true),
    <a.Widget>[for (int i = 0; i < 8; i++) _block(50, 10)],
  );

  for (final (String name, a.BoxStyle style, double width, Rect area)
      in <(String, a.BoxStyle, double, Rect)>[
        (
          'counts an item at its basis',
          a.BoxStyle(basis: _px(200), shrink: 0),
          230,
          const Rect.fromLTWH(0, 0, 200, 20),
        ),
        (
          'counts an item at what it cannot do without',
          a.BoxStyle(basis: _px(20)),
          80,
          const Rect.fromLTWH(0, 0, 50, 80),
        ),
        (
          'counts an item that may grow at its basis',
          a.BoxStyle(basis: _px(500), shrink: 0, grow: 1),
          530,
          const Rect.fromLTWH(0, 0, 500, 10),
        ),
      ]) {
    testWidgets('a row that hugs its items $name', (WidgetTester tester) async {
      await expectAreas(
        tester,
        a.StyledBox(
          id: 'row',
          styles: const <a.BoxStyle>[
            a.BoxStyle(display: a.BoxDisplay.flex, width: a.Length.maxContent),
          ],
          children: <a.Widget>[
            _box(style, <a.Widget>[eight], 'item'),
            _box(const a.BoxStyle(shrink: 0), <a.Widget>[_block(30, 10)]),
          ],
        ),
        <String, Rect>{
          'row': Rect.fromLTWH(0, 0, width, area.height),
          'item': area,
        },
      );
    });
  }

  testWidgets('a column measures an item at its greatest width', (
    WidgetTester tester,
  ) async {
    await expectAreas(
      tester,
      a.StyledBox(
        id: 'column',
        styles: const <a.BoxStyle>[
          a.BoxStyle(
            display: a.BoxDisplay.flex,
            direction: a.FlexDirection.column,
          ),
        ],
        children: <a.Widget>[
          _box(a.BoxStyle(maxWidth: _px(200)), <a.Widget>[eight], 'item'),
          _box(const a.BoxStyle(), <a.Widget>[_block(30, 10)], 'next'),
        ],
      ),
      const <String, Rect>{
        'column': Rect.fromLTWH(0, 0, 400, 30),
        'item': Rect.fromLTWH(0, 0, 200, 20),
        'next': Rect.fromLTWH(0, 20, 400, 10),
      },
    );
  });

  group('a table', () {
    testWidgets('makes room around it for more content than its width', (
      WidgetTester tester,
    ) async {
      await expectAreas(
        tester,
        _box(const a.BoxStyle(width: a.Length.maxContent), <a.Widget>[
          _table(a.BoxStyle(width: _px(100)), <List<a.Widget>>[
            <a.Widget>[
              _cell('first', <a.Widget>[_block(80, 10)]),
              _cell('second', <a.Widget>[_block(90, 10)]),
            ],
          ]),
        ], 'around'),
        const <String, Rect>{
          'around': Rect.fromLTWH(0, 0, 170, 10),
          'second': Rect.fromLTWH(80, 0, 90, 10),
        },
      );
    });

    testWidgets('with fixed columns has cells narrower than their padding', (
      WidgetTester tester,
    ) async {
      final a.BoxStyle padded = a.BoxStyle(
        padding: a.Insets.symmetric(horizontal: _px(24)),
      );
      await expectAreas(
        tester,
        _table(
          a.BoxStyle(width: _px(100), fixedColumns: true),
          <List<a.Widget>>[
            <a.Widget>[
              _cell(
                'pixels',
                const <a.Widget>[],
                style: padded.under(a.BoxStyle(width: _px(20))),
              ),
              _cell('rest', const <a.Widget>[], style: padded),
              _cell('last', <a.Widget>[
                _tall(10),
              ], style: a.BoxStyle(width: _px(40))),
            ],
          ],
        ),
        const <String, Rect>{
          'pixels': Rect.fromLTWH(0, 0, 48, 10),
          'rest': Rect.fromLTWH(48, 0, 12, 10),
          'last': Rect.fromLTWH(60, 0, 40, 10),
        },
      );
    });

    testWidgets('without text stands on the lowest content of its first row', (
      WidgetTester tester,
    ) async {
      a.BoxStyle padded(double bottom, a.LineSeat seat) => a.BoxStyle(
        lineSeat: seat,
        padding: a.Insets.only(top: _px(5), bottom: _px(bottom)),
      );
      await expectAreas(
        tester,
        _box(
          const a.BoxStyle(
            display: a.BoxDisplay.flex,
            align: a.BoxAlign.baseline,
          ),
          <a.Widget>[
            _table(const a.BoxStyle(), <List<a.Widget>>[
              <a.Widget>[
                _cell('first', <a.Widget>[
                  _block(40, 30),
                ], style: padded(5, a.LineSeat.middle)),
                _cell('second', <a.Widget>[
                  _block(40, 40),
                ], style: padded(20, a.LineSeat.top)),
              ],
            ]),
            _box(a.BoxStyle(width: _px(10), height: _px(10)), const [], 'next'),
          ],
        ),
        const <String, Rect>{
          'table': Rect.fromLTWH(0, 0, 80, 65),
          'next': Rect.fromLTWH(80, 50, 10, 10),
        },
      );
    });

    for (final (a.BoxDisplay display, double width)
        in const <(a.BoxDisplay, double)>[
          (a.BoxDisplay.block, 571.4),
          (a.BoxDisplay.flex, 450),
          (a.BoxDisplay.grid, 450),
        ]) {
      testWidgets('in a ${display.name} box asks for its shares or not', (
        WidgetTester tester,
      ) async {
        final a.Widget table = _table(const a.BoxStyle(), <List<a.Widget>>[
          <a.Widget>[
            _cell('first', <a.Widget>[_block(100, 10)]),
            _cell('share', <a.Widget>[
              _block(50, 10),
            ], style: const a.BoxStyle(width: a.Length.percent(30))),
            _cell('last', <a.Widget>[_block(300, 10)]),
          ],
        ]);
        a.Widget page(a.BoxDisplay display) =>
            _box(a.BoxStyle(display: display, width: _px(1000)), <a.Widget>[
              _box(
                const a.BoxStyle(
                  width: a.Length.maxContent,
                  alignSelf: a.BoxAlign.start,
                ),
                <a.Widget>[table],
                'around',
              ),
            ]);
        // A box that turns into another kind measures its tables again.
        await pumpBoxes(tester, <a.Widget>[
          page(
            display == a.BoxDisplay.block
                ? a.BoxDisplay.flex
                : a.BoxDisplay.block,
          ),
        ]);
        await expectAreas(tester, page(display), <String, Rect>{
          'around': Rect.fromLTWH(0, 0, width, 10),
          'table': Rect.fromLTWH(0, 0, width, 10),
        });
      });
    }

    testWidgets('stands text on the end of a cell without any', (
      WidgetTester tester,
    ) async {
      final a.BoxStyle padded = a.BoxStyle(padding: a.Insets.all(_px(10)));
      await expectAreas(
        tester,
        _table(a.BoxStyle(width: _px(300)), <List<a.Widget>>[
          <a.Widget>[
            _cell('empty', <a.Widget>[_tall(48)], style: padded),
            _cell('text', <a.Widget>[
              _box(const a.BoxStyle(), const <a.Widget>[
                a.TextRun('x'),
              ], 'word'),
            ], style: padded.under(a.BoxStyle(width: _px(100)))),
          ],
        ]),
        const <String, Rect>{
          'table': Rect.fromLTWH(0, 0, 300, 74),
          'word': Rect.fromLTWH(210, 40, 80, 24),
        },
      );
    });

    testWidgets('ends a cell over several rows with its part of the table', (
      WidgetTester tester,
    ) async {
      a.StyledBox part(a.BoxTag tag, String id, List<a.Widget> cells) =>
          a.StyledBox(
            tag: tag,
            children: <a.Widget>[
              a.StyledBox(tag: a.BoxTag.tr, id: id, children: cells),
            ],
          );
      await expectAreas(
        tester,
        a.StyledBox(
          tag: a.BoxTag.table,
          styles: <a.BoxStyle>[a.BoxStyle(width: _px(300))],
          children: <a.Widget>[
            part(a.BoxTag.thead, 'head', <a.Widget>[
              _cell('tall', <a.Widget>[_tall(40)], rows: 2),
              _cell('short', <a.Widget>[_tall(10)]),
            ]),
            part(a.BoxTag.tbody, 'body', <a.Widget>[
              _cell('first', <a.Widget>[_tall(20)]),
              _cell('second', const [], style: a.BoxStyle(width: _px(100))),
            ]),
          ],
        ),
        const <String, Rect>{
          'head': Rect.fromLTWH(0, 0, 300, 40),
          'tall': Rect.fromLTWH(0, 0, 200, 40),
          'body': Rect.fromLTWH(0, 40, 300, 20),
          'first': Rect.fromLTWH(0, 40, 200, 20),
          'second': Rect.fromLTWH(200, 40, 100, 20),
        },
      );
    });

    for (final (String name, double? table, double? cell, Rect area)
        in const <(String, double?, double?, Rect)>[
          ('nothing', null, null, Rect.fromLTWH(0, 15, 100, 10)),
          ('the height of the cell', null, 60, Rect.fromLTWH(0, 15, 100, 30)),
          ('the height of the table', 60, null, Rect.fromLTWH(0, 15, 100, 30)),
        ]) {
      testWidgets('takes a share of $name for the content of a cell', (
        WidgetTester tester,
      ) async {
        a.Length? pixels(double? height) => height == null ? null : _px(height);
        await expectAreas(
          tester,
          _table(
            a.BoxStyle(width: _px(200), height: pixels(table)),
            <List<a.Widget>>[
              <a.Widget>[
                _cell(
                  'cell',
                  <a.Widget>[
                    _box(
                      const a.BoxStyle(height: a.Length.percent(50)),
                      <a.Widget>[_tall(10)],
                      'half',
                    ),
                  ],
                  style: a.BoxStyle(
                    width: _px(100),
                    height: pixels(cell),
                    lineSeat: a.LineSeat.middle,
                  ),
                ),
                _cell('beside', <a.Widget>[_tall(40)]),
              ],
            ],
          ),
          <String, Rect>{'half': area},
        );
      });
    }

    testWidgets('is as wide as a share of it needs', (
      WidgetTester tester,
    ) async {
      await expectAreas(
        tester,
        _table(const a.BoxStyle(), <List<a.Widget>>[
          <a.Widget>[
            _cell('share', <a.Widget>[
              _block(90, 20),
            ], style: const a.BoxStyle(width: a.Length.percent(30))),
            _cell('rest', <a.Widget>[_block(40, 20)]),
          ],
        ]),
        const <String, Rect>{
          'share': Rect.fromLTWH(0, 0, 90, 20),
          'rest': Rect.fromLTWH(90, 0, 210, 20),
        },
      );
    });

    testWidgets('gives a width in pixels before the wish of other text', (
      WidgetTester tester,
    ) async {
      final a.Widget words = _box(
        const a.BoxStyle(leading: 1.25),
        const <a.Widget>[
          a.TextRun('words that would like to stand on one line of their own'),
        ],
      );
      await expectAreas(
        tester,
        _table(a.BoxStyle(width: _px(300)), <List<a.Widget>>[
          <a.Widget>[
            _cell('fixed', <a.Widget>[
              _block(20, 20),
            ], style: _top.under(a.BoxStyle(width: _px(120)))),
            _cell('words', <a.Widget>[words], style: _top),
          ],
        ]),
        const <String, Rect>{'fixed': Rect.fromLTWH(0, 0, 120, 60)},
      );
    });

    testWidgets('with fixed columns keeps shares and widens pixels', (
      WidgetTester tester,
    ) async {
      await expectAreas(
        tester,
        _table(
          a.BoxStyle(width: _px(400), fixedColumns: true),
          <List<a.Widget>>[
            <a.Widget>[
              _cell('pixels', <a.Widget>[
                _tall(20),
              ], style: a.BoxStyle(width: _px(120))),
              _cell(
                'share',
                const <a.Widget>[],
                style: const a.BoxStyle(width: a.Length.percent(30)),
              ),
            ],
          ],
        ),
        const <String, Rect>{
          'pixels': Rect.fromLTWH(0, 0, 280, 20),
          'share': Rect.fromLTWH(280, 0, 120, 20),
        },
      );
    });

    testWidgets('shares a tall cell among the rows by their height', (
      WidgetTester tester,
    ) async {
      await expectAreas(
        tester,
        _table(a.BoxStyle(width: _px(300)), <List<a.Widget>>[
          <a.Widget>[
            _cell('tall', <a.Widget>[_tall(120)], rows: 2, style: _top),
            _cell('top', <a.Widget>[_tall(20)], style: _top),
          ],
          <a.Widget>[
            _cell('bottom', <a.Widget>[_tall(40)], style: _top),
          ],
        ]),
        const <String, Rect>{
          'row0': Rect.fromLTWH(0, 0, 300, 40),
          'row1': Rect.fromLTWH(0, 40, 300, 80),
        },
      );
    });
  });

  group('a grid', () {
    a.BoxStyle grid(List<a.Track> columns) => a.BoxStyle(
      display: a.BoxDisplay.grid,
      width: _px(300),
      columns: columns,
    );
    const a.Track share = a.Track.share(1, min: a.Length.auto);

    testWidgets('does not widen for an item that may get narrower', (
      WidgetTester tester,
    ) async {
      await expectAreas(
        tester,
        _box(grid(const <a.Track>[share, share]), <a.Widget>[
          _box(const a.BoxStyle(), <a.Widget>[_tall(20)], 'first'),
          _box(const a.BoxStyle(minWidth: _zero), <a.Widget>[
            _block(250, 20),
          ], 'second'),
        ]),
        const <String, Rect>{
          'first': Rect.fromLTWH(0, 0, 150, 20),
          'second': Rect.fromLTWH(150, 0, 150, 20),
        },
      );
    });

    testWidgets('gives the rest of a tall item to the row without a limit', (
      WidgetTester tester,
    ) async {
      await expectAreas(
        tester,
        _box(grid(const <a.Track>[share, share]), <a.Widget>[
          _box(const a.BoxStyle(row: a.GridSpan(2)), <a.Widget>[
            _tall(200),
          ], 'tall'),
          _box(const a.BoxStyle(), <a.Widget>[_tall(30)], 'short'),
        ]),
        const <String, Rect>{
          'tall': Rect.fromLTWH(0, 0, 150, 200),
          'short': Rect.fromLTWH(150, 0, 150, 30),
        },
      );
    });

    testWidgets('moves an item by a part of its own area', (
      WidgetTester tester,
    ) async {
      await expectAreas(
        tester,
        _box(
          grid(<a.Track>[a.Track.sized(_px(100)), a.Track.sized(_px(200))]),
          <a.Widget>[
            _tall(20),
            _box(
              a.BoxStyle(
                position: a.BoxPosition.relative,
                left: const a.Length.percent(50),
                width: _px(20),
              ),
              <a.Widget>[_tall(20)],
              'moved',
            ),
          ],
        ),
        const <String, Rect>{'moved': Rect.fromLTWH(200, 0, 20, 20)},
      );
    });
  });
}
