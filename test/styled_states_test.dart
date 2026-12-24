import 'dart:ui' show Size;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

const a.BoxStyle _low = a.BoxStyle(height: a.Length.px(20));
const a.BoxStyle _high = a.BoxStyle(height: a.Length.px(40));

a.StyledBox _follower(String id, a.BoxWhen when) => a.StyledBox(
  id: id,
  styles: <a.BoxStyle>[
    _low,
    a.BoxStyle(on: <a.BoxOn>[a.BoxOn(when, _high)]),
  ],
);

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a box follows the state of a part inside it', (
    WidgetTester tester,
  ) async {
    Future<void> show({required bool selected, bool hasPart = true}) =>
        pumpBoxes(tester, <a.Widget>[
          a.StyledBox(
            groups: const <String>['list'],
            children: <a.Widget>[
              a.StyledBox(
                id: 'around',
                styles: const <a.BoxStyle>[
                  a.BoxStyle(
                    padding: a.Insets.only(bottom: a.Length.px(5)),
                    on: <a.BoxOn>[
                      a.BoxOn(
                        a.BoxWhen.inside('part', a.BoxState.selected),
                        a.BoxStyle(
                          padding: a.Insets.only(bottom: a.Length.px(15)),
                        ),
                      ),
                    ],
                  ),
                ],
                children: <a.Widget>[
                  if (hasPart)
                    a.StyledBox(
                      groups: const <String>['part'],
                      semantics: a.BoxSemantics(selected: selected),
                      styles: const <a.BoxStyle>[_low],
                    ),
                ],
              ),
              _follower(
                'beside',
                const a.BoxWhen.inside('part', a.BoxState.selected, of: 'list'),
              ),
            ],
          ),
          _follower(
            'outside',
            const a.BoxWhen.inside('part', a.BoxState.selected, of: 'list'),
          ),
        ]);
    List<double> heights() => <double>[
      for (final String id in const <String>['around', 'beside', 'outside'])
        areaOf(tester, id).height,
    ];
    await show(selected: false);
    expect(heights(), <double>[25, 20, 20]);
    await show(selected: true);
    expect(heights(), <double>[35, 40, 20]);
    await show(selected: true, hasPart: false);
    expect(heights(), <double>[5, 20, 20]);
    await show(selected: true);
    expect(heights(), <double>[35, 40, 20]);
    await show(selected: false);
    expect(heights(), <double>[25, 20, 20]);
  });

  testWidgets('a pointer on a part reaches the boxes that follow it', (
    WidgetTester tester,
  ) async {
    await pumpBoxes(tester, <a.Widget>[
      const a.StyledBox(
        groups: <String>['list'],
        children: <a.Widget>[
          a.StyledBox(
            id: 'part',
            groups: <String>['part'],
            styles: <a.BoxStyle>[_low],
          ),
          a.StyledBox(
            id: 'beside',
            styles: <a.BoxStyle>[
              _low,
              a.BoxStyle(
                on: <a.BoxOn>[
                  a.BoxOn(
                    a.BoxWhen.inside('part', a.BoxState.hovered, of: 'list'),
                    _high,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ]);
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: areaOf(tester, 'part').center);
    await tester.pump();
    await tester.pump();
    expect(areaOf(tester, 'beside').height, 40);
    await mouse.moveTo(const Offset(200, 200));
    await tester.pump();
    expect(areaOf(tester, 'beside').height, 20);
  });

  testWidgets('a box shows what changed while it was hidden', (
    WidgetTester tester,
  ) async {
    Future<void> show(bool shown, double height) => pumpBoxes(
      tester,
      <a.Widget>[
        a.StyledBox(
          styles: <a.BoxStyle>[
            if (!shown) const a.BoxStyle(display: a.BoxDisplay.none),
          ],
          children: <a.Widget>[
            a.StyledBox(
              children: <a.Widget>[
                a.StyledBox(
                  id: 'inside',
                  styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(height))],
                ),
                a.TextRun('$height'),
                a.SizedBox(width: 10, height: height),
              ],
            ),
          ],
        ),
        const a.StyledBox(id: 'after'),
      ],
    );

    double height = 20;
    for (final List<bool> order in const <List<bool>>[
      <bool>[true, false, true],
      <bool>[false, false, true],
      <bool>[true, false, false, false, true, true],
      <bool>[false, true],
    ]) {
      for (final bool shown in order) {
        height++;
        await show(shown, height);
        expect(tester.takeException(), isNull);
        if (!shown) {
          expect(areaOf(tester, 'after').top, 0);
          continue;
        }
        expect(areaOf(tester, 'inside').height, height);
        expect(areaOf(tester, 'after').top, greaterThan(2 * height));
      }
    }
  });

  group('the states of a box', () {
    double height(WidgetTester tester, String id) => areaOf(tester, id).height;

    testWidgets('follow a mouse', (WidgetTester tester) async {
      await pumpBoxes(tester, <a.Widget>[
        a.StyledBox(
          groups: const <String>['card'],
          id: 'card',
          onTap: () {},
          children: <a.Widget>[
            _follower('hovered', a.BoxWhen.hovered),
            _follower(
              'around',
              const a.BoxWhen.around('card', a.BoxState.hovered),
            ),
            _follower(
              'pressed',
              const a.BoxWhen.around('card', a.BoxState.pressed),
            ),
            _follower(
              'both',
              const a.BoxWhen.all(<a.BoxWhen>[
                a.BoxWhen.around('card', a.BoxState.hovered),
                a.BoxWhen.not(a.BoxWhen.around('card', a.BoxState.pressed)),
              ]),
            ),
          ],
        ),
      ]);
      List<double> heights() => <double>[
        for (final String id in const <String>[
          'hovered',
          'around',
          'pressed',
          'both',
        ])
          height(tester, id),
      ];
      expect(heights(), <double>[20, 20, 20, 20]);
      final TestGesture mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: const Offset(200, 290));
      await mouse.moveTo(areaOf(tester, 'hovered').center);
      await tester.pump();
      expect(heights(), <double>[40, 40, 20, 40]);
      await mouse.down(areaOf(tester, 'hovered').center);
      await tester.pump();
      expect(heights(), <double>[40, 40, 40, 20]);
      await mouse.up();
      await tester.pump();
      expect(heights(), <double>[40, 40, 20, 40]);
      await mouse.moveTo(const Offset(200, 290));
      await tester.pump();
      expect(heights(), <double>[20, 20, 20, 20]);
      await mouse.removePointer();
    });

    testWidgets('a finger presses and leaves no hover behind', (
      WidgetTester tester,
    ) async {
      await pumpBoxes(tester, <a.Widget>[
        a.StyledBox(
          id: 'box',
          onTap: () {},
          styles: const <a.BoxStyle>[
            _low,
            a.BoxStyle(
              on: <a.BoxOn>[
                a.BoxOn(a.BoxWhen.pressed, a.BoxStyle(height: a.Length.px(30))),
                a.BoxOn(a.BoxWhen.hovered, _high),
              ],
            ),
          ],
        ),
      ]);
      final TestGesture finger = await tester.startGesture(
        areaOf(tester, 'box').center,
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(height(tester, 'box'), 30);
      await finger.up();
      await tester.pump();
      expect(height(tester, 'box'), 20);
    });

    testWidgets('follow what the semantics say', (WidgetTester tester) async {
      a.StyledBox box(String id, a.BoxWhen when, a.BoxSemantics semantics) =>
          a.StyledBox(
            id: id,
            semantics: semantics,
            styles: <a.BoxStyle>[
              _low,
              a.BoxStyle(on: <a.BoxOn>[a.BoxOn(when, _high)]),
            ],
          );
      await pumpBoxes(tester, <a.Widget>[
        box(
          'selected',
          a.BoxWhen.selected,
          const a.BoxSemantics(selected: true),
        ),
        box('checked', a.BoxWhen.checked, const a.BoxSemantics(checked: true)),
        box('invalid', a.BoxWhen.invalid, const a.BoxSemantics(invalid: true)),
        box(
          'current',
          a.BoxWhen.current,
          const a.BoxSemantics(current: a.BoxCurrent.page),
        ),
        box(
          'disabled',
          a.BoxWhen.disabled,
          const a.BoxSemantics(disabled: true),
        ),
        box('open', a.BoxWhen.open, const a.BoxSemantics(expanded: true)),
        box('plain', a.BoxWhen.selected, const a.BoxSemantics(selected: false)),
      ]);
      for (final String id in const <String>[
        'selected',
        'checked',
        'invalid',
        'current',
        'disabled',
        'open',
      ]) {
        expect(height(tester, id), 40, reason: id);
      }
      expect(height(tester, 'plain'), 20);
    });

    testWidgets('follow the window and the box around', (
      WidgetTester tester,
    ) async {
      Future<void> show(double width) => pumpBoxes(tester, <a.Widget>[
        _follower('wide', const a.BoxWhen.atLeast(500)),
        _follower('narrow', const a.BoxWhen.atMost(499)),
        a.StyledBox(
          styles: const <a.BoxStyle>[
            a.BoxStyle(
              container: 'side',
              width: a.Length.percent(50),
              padding: a.Insets.all(a.Length.px(10)),
            ),
          ],
          children: <a.Widget>[
            _follower(
              'inner',
              const a.BoxWhen.boxAtLeast(a.Length.px(230), container: 'side'),
            ),
          ],
        ),
      ], size: Size(width, 300));
      Future<List<double>> at(double width) async {
        await show(width);
        return <double>[
          for (final String id in const <String>['wide', 'narrow', 'inner'])
            height(tester, id),
        ];
      }

      expect(await at(400), <double>[20, 40, 20]);
      expect(await at(499), <double>[20, 40, 20]);
      expect(await at(500), <double>[40, 20, 40]);
      expect(await at(499), <double>[20, 40, 20]);
    });
  });
}
