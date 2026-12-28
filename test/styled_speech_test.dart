import 'dart:ui' show CheckedState, Tristate;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

void main() {
  setUpAll(loadThemeFonts);

  /// What a screen reader walks through, in its order.
  Future<List<SemanticsData>> readOf(
    WidgetTester tester,
    List<a.Widget> children,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpBoxes(tester, children);
    final List<SemanticsData> found = <SemanticsData>[
      for (final SemanticsNode node
          in tester.semantics.simulatedAccessibilityTraversal())
        node.getSemanticsData(),
    ];
    handle.dispose();
    return found;
  }

  Future<List<String>> wordsOf(
    WidgetTester tester,
    List<a.Widget> children,
  ) async => <String>[
    for (final SemanticsData data in await readOf(tester, children)) data.label,
  ];

  testWidgets('headings, words and links are read in their order', (
    WidgetTester tester,
  ) async {
    final List<SemanticsData> read = await readOf(tester, <a.Widget>[
      a.StyledBox.text('First', tag: a.BoxTag.h1),
      a.StyledBox(
        tag: a.BoxTag.p,
        children: <a.Widget>[
          const a.TextRun('Read '),
          a.StyledBox.text('the rules', tag: a.BoxTag.a, href: '/rules'),
          const a.TextRun(' of this place.'),
        ],
      ),
      a.StyledBox.text('Second', tag: a.BoxTag.h3),
    ]);
    expect(read.map((SemanticsData data) => data.label), <String>[
      'First',
      'Read',
      'the rules',
      'of this place.',
      'Second',
    ]);
    expect(read.map((SemanticsData data) => data.headingLevel), <int>[
      1,
      0,
      0,
      0,
      3,
    ]);
    expect(read[2].flagsCollection.isLink, isTrue);
    expect(read[2].hasAction(SemanticsAction.tap), isTrue);
  });

  testWidgets('capitals from a style are not spoken as letters', (
    WidgetTester tester,
  ) async {
    expect(
      await wordsOf(tester, <a.Widget>[
        a.StyledBox.text(
          'New here',
          tag: a.BoxTag.p,
          styles: const <a.BoxStyle>[
            a.BoxStyle(textTransform: a.TextTransform.uppercase),
          ],
        ),
      ]),
      <String>['New here'],
    );
  });

  testWidgets('a button says what it is and how it stands', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    final List<SemanticsData> read = await readOf(tester, <a.Widget>[
      a.StyledBox(
        tag: a.BoxTag.button,
        semantics: const a.BoxSemantics(label: 'Open the menu', expanded: true),
        onTap: () => taps++,
        children: const <a.Widget>[a.TextRun('Menu')],
      ),
      a.StyledBox(
        tag: a.BoxTag.button,
        disabled: true,
        onTap: () => taps++,
        children: const <a.Widget>[a.TextRun('Off')],
      ),
      a.StyledBox(
        tag: a.BoxTag.button,
        semantics: const a.BoxSemantics(disabled: true, pressed: true),
        onTap: () => taps++,
        children: const <a.Widget>[a.TextRun('Waits')],
      ),
      a.StyledBox(
        tag: a.BoxTag.button,
        semantics: const a.BoxSemantics(checked: true),
        children: const <a.Widget>[a.TextRun('Ticked')],
      ),
    ]);
    expect(read.map((SemanticsData data) => data.label), <String>[
      'Open the menu',
      'Off',
      'Waits',
      'Ticked',
    ]);
    expect(read[0].flagsCollection.isButton, isTrue);
    expect(read[0].flagsCollection.isExpanded, Tristate.isTrue);
    expect(read[0].flagsCollection.isEnabled, Tristate.isTrue);
    expect(read[1].flagsCollection.isEnabled, Tristate.isFalse);
    expect(read[1].hasAction(SemanticsAction.tap), isFalse);
    expect(read[2].flagsCollection.isEnabled, Tristate.isFalse);
    expect(read[2].flagsCollection.isToggled, Tristate.isTrue);
    expect(read[2].flagsCollection.isFocused, isNot(Tristate.none));
    expect(read[3].flagsCollection.isChecked, CheckedState.isTrue);
  });

  testWidgets('decorations and hidden boxes are passed over', (
    WidgetTester tester,
  ) async {
    expect(
      await wordsOf(tester, <a.Widget>[
        const a.StyledBox(
          semantics: a.BoxSemantics.decoration,
          children: <a.Widget>[a.TextRun('Star')],
        ),
        const a.StyledBox(
          styles: <a.BoxStyle>[a.BoxStyle(display: a.BoxDisplay.none)],
          children: <a.Widget>[a.TextRun('Gone')],
        ),
        const a.StyledBox(
          styles: <a.BoxStyle>[a.BoxStyle(visible: false)],
          children: <a.Widget>[a.TextRun('Unseen')],
        ),
        const a.StyledBox(
          inert: true,
          children: <a.Widget>[a.TextRun('Behind')],
        ),
        const a.StyledBox(children: <a.Widget>[a.TextRun('Here')]),
      ]),
      <String>['Here'],
    );
  });

  testWidgets('a picture is known by its text, a decoration is not', (
    WidgetTester tester,
  ) async {
    final List<SemanticsData> read = await readOf(tester, const <a.Widget>[
      a.StyledImage('none.png', alt: 'A house', width: 20, height: 20),
      a.StyledImage('none.png', alt: '', width: 20, height: 20),
    ]);
    expect(read.map((SemanticsData data) => data.label), <String>['A house']);
    expect(read.single.flagsCollection.isImage, isTrue);
  });

  testWidgets('a label names its field, and news are told at once', (
    WidgetTester tester,
  ) async {
    final List<SemanticsData> read = await readOf(tester, const <a.Widget>[
      a.StyledField(
        id: 'mail',
        value: 'a@b.c',
        semantics: a.BoxSemantics(label: 'Your address'),
      ),
      a.StyledBox(
        semantics: a.BoxSemantics(live: a.BoxLive.polite),
        children: <a.Widget>[a.TextRun('Sent')],
      ),
      a.StyledBox(
        semantics: a.BoxSemantics(role: a.BoxRole.alert),
        children: <a.Widget>[
          a.TextRun('No answer'),
          a.StyledBox(
            tag: a.BoxTag.button,
            children: <a.Widget>[a.TextRun('Again')],
          ),
        ],
      ),
    ]);
    expect(read[0].label, 'Your address');
    expect(read[0].value, 'a@b.c');
    expect(read[0].flagsCollection.isTextField, isTrue);
    expect(read[1].label, 'Sent');
    expect(read[1].flagsCollection.isLiveRegion, isTrue);
    expect(read[2].label, 'No answer');
    expect(read[2].flagsCollection.isLiveRegion, isTrue);
    expect(read[3].label, 'Again');
    expect(read[3].flagsCollection.isButton, isTrue);
  });

  testWidgets('a box takes its name from others', (WidgetTester tester) async {
    final List<String> words = await wordsOf(tester, const <a.Widget>[
      a.StyledBox(id: 'title', children: <a.Widget>[a.TextRun('Settings')]),
      a.StyledBox(
        tag: a.BoxTag.button,
        semantics: a.BoxSemantics(labelledBy: 'title'),
        children: <a.Widget>[a.TextRun('x')],
      ),
    ]);
    expect(words, <String>['Settings', 'Settings']);
  });

  testWidgets('a check box and a switch say how they stand', (
    WidgetTester tester,
  ) async {
    a.StyledBox control(
      a.BoxRole role,
      String text, {
      required bool checked,
      bool mixed = false,
    }) => a.StyledBox(
      tag: a.BoxTag.button,
      semantics: a.BoxSemantics(role: role, checked: checked, mixed: mixed),
      children: <a.Widget>[a.TextRun(text)],
    );
    final List<SemanticsData> read = await readOf(tester, <a.Widget>[
      control(a.BoxRole.checkbox, 'Mail', checked: true),
      control(a.BoxRole.checkbox, 'All', checked: false, mixed: true),
      control(a.BoxRole.toggle, 'Dark', checked: true),
      control(a.BoxRole.toggle, 'Loud', checked: false),
    ]);
    expect(read.map((SemanticsData data) => data.label), <String>[
      'Mail',
      'All',
      'Dark',
      'Loud',
    ]);
    expect(
      read.map((SemanticsData data) => data.flagsCollection.isChecked),
      <CheckedState>[
        CheckedState.isTrue,
        CheckedState.mixed,
        CheckedState.none,
        CheckedState.none,
      ],
    );
    expect(
      read.map((SemanticsData data) => data.flagsCollection.isToggled),
      <Tristate>[
        Tristate.none,
        Tristate.none,
        Tristate.isTrue,
        Tristate.isFalse,
      ],
    );
  });

  testWidgets('nobody hears the text that a style adds', (
    WidgetTester tester,
  ) async {
    const List<a.BoxStyle> styles = <a.BoxStyle>[
      a.BoxStyle(
        before: a.BoxPiece(a.BoxStyle(), text: '>> '),
        after: a.BoxPiece(a.BoxStyle(), text: ' <<'),
      ),
    ];
    expect(
      await wordsOf(tester, <a.Widget>[
        a.StyledBox.text('Words', tag: a.BoxTag.p, styles: styles),
        a.StyledBox.text('Go', tag: a.BoxTag.button, styles: styles),
      ]),
      <String>['Words', 'Go'],
    );
  });

  testWidgets('text struck through and a search are read like any other', (
    WidgetTester tester,
  ) async {
    expect(
      await wordsOf(tester, <a.Widget>[
        a.StyledBox(
          tag: a.BoxTag.search,
          children: <a.Widget>[
            a.StyledBox.text('12', tag: a.BoxTag.s),
            const a.TextRun(' now 9'),
          ],
        ),
      ]),
      <String>['12 now 9'],
    );
  });
}
