import 'package:arcane_ui/arcane_ui.dart';

const double paintWidth = 240, paintHeight = 160;

Length _px(double value) => Length.px(value);
const Color _ink = Color(0xff203040);
const Color _red = Color(0xffd03020);
const Color _green = Color(0xff20a050);
const Color _blue = Color(0xff2060d0);
const Color _gold = Color(0xffe0a020);
const Color _none = Color(0x00000000);

StyledBox _box(
  double x,
  double y,
  double width,
  double height,
  BoxStyle style, [
  List<Widget> children = const <Widget>[],
]) => StyledBox(
  styles: <BoxStyle>[
    BoxStyle(
      position: BoxPosition.absolute,
      left: _px(x),
      top: _px(y),
      width: _px(width),
      height: _px(height),
    ),
    style,
  ],
  children: children,
);

List<StyledBox> _plates(List<BoxStyle> styles, {Color? background}) =>
    <StyledBox>[
      for (final (int index, BoxStyle style) in styles.indexed)
        _box(
          12.0 + index % 3 * 76,
          14.0 + index ~/ 3 * 72,
          64,
          56,
          BoxStyle(background: background).under(style),
        ),
    ];

BoxFill _down(Color from, Color to, [double degrees = 180]) =>
    LinearFill(degrees, <ColorStop>[ColorStop(from), ColorStop(to)]);

/// Small pictures of everything that a box can paint. The files of the same
/// names in `goldens/styled` show how Chromium draws them.
final Map<String, List<Widget>> paintScenes = <String, List<Widget>>{
  'border_joins': _plates(background: const Color(0xffe8ecf0), <BoxStyle>[
    const BoxStyle(
      border: BoxLines.only(
        top: BoxLine(12, _red),
        right: BoxLine(20, _green),
        bottom: BoxLine(6, _blue),
        left: BoxLine(16, _gold),
      ),
    ),
    BoxStyle(
      border: const BoxLines.only(
        top: BoxLine(12, _red),
        right: BoxLine(8, _green),
        bottom: BoxLine(6, _blue),
        left: BoxLine(4, _gold),
      ),
      corners: BoxCorners.all(_px(20)),
    ),
    BoxStyle(
      border: const BoxLines.all(BoxLine(8, Color(0x80d03020))),
      corners: BoxCorners.all(_px(14)),
    ),
    BoxStyle(
      border: const BoxLines.only(left: BoxLine(4, _blue)),
      corners: BoxCorners.all(_px(10)),
    ),
    BoxStyle(
      border: const BoxLines.only(
        top: BoxLine(1, _ink),
        right: BoxLine(1, _ink),
        bottom: BoxLine(1, _ink),
        left: BoxLine(4, _red),
      ),
      corners: BoxCorners.only(
        topRight: _px(8),
        bottomRight: const Length.percent(50),
      ),
    ),
    const BoxStyle(
      border: BoxLines.only(
        top: BoxLine(28, _red),
        right: BoxLine(32, _none),
        bottom: BoxLine(28, _none),
        left: BoxLine(32, _none),
      ),
      background: _none,
    ),
  ]),
  'border_dashes': _plates(<BoxStyle>[
    const BoxStyle(border: BoxLines.all(BoxLine(3, _red, LineStyle.dashed))),
    const BoxStyle(border: BoxLines.all(BoxLine(4, _blue, LineStyle.dotted))),
    const BoxStyle(
      border: BoxLines.only(
        top: BoxLine(1, _ink, LineStyle.dashed),
        bottom: BoxLine(1, _ink, LineStyle.dotted),
        left: BoxLine(2, _ink, LineStyle.dotted),
        right: BoxLine(2, _ink, LineStyle.dashed),
      ),
    ),
    BoxStyle(
      border: const BoxLines.all(BoxLine(2, _green, LineStyle.dashed)),
      corners: BoxCorners.all(_px(16)),
    ),
    BoxStyle(
      border: const BoxLines.all(BoxLine(4, _gold, LineStyle.dotted)),
      corners: BoxCorners.all(_px(16)),
    ),
    const BoxStyle(border: BoxLines.all(BoxLine(1, _ink, LineStyle.dashed))),
  ]),
  'shadows': _plates(background: const Color(0xffffffff), <BoxStyle>[
    const BoxStyle(shadows: <Shade>[Shade(Color(0x80000000), y: 4, blur: 12)]),
    BoxStyle(
      corners: BoxCorners.all(_px(12)),
      shadows: const <Shade>[
        Shade(Color(0xff2060d0), spread: 3),
        Shade(Color(0x66d03020), x: 6, y: 6, blur: 8, spread: 2),
      ],
    ),
    const BoxStyle(
      shadows: <Shade>[Shade(Color(0x99000000), y: 10, blur: 10, spread: -6)],
    ),
    const BoxStyle(
      shadows: <Shade>[
        Shade(Color(0xb0203040), x: 4, y: 6, blur: 8, inset: true),
      ],
    ),
    BoxStyle(
      corners: BoxCorners.all(_px(18)),
      border: const BoxLines.all(BoxLine(4, _gold)),
      shadows: const <Shade>[
        Shade(Color(0xff20a050), spread: 5, inset: true),
        Shade(Color(0x40000000), blur: 6),
      ],
    ),
    const BoxStyle(
      background: Color(0x4020a050),
      shadows: <Shade>[Shade(Color(0xff000000), x: 5, y: 5)],
    ),
  ]),
  'outlines': _plates(background: const Color(0xffe8ecf0), <BoxStyle>[
    const BoxStyle(outline: BoxLine(2, _blue), outlineGap: 3),
    BoxStyle(
      outline: const BoxLine(3, _red),
      corners: BoxCorners.all(_px(12)),
      outlineGap: 2,
    ),
    BoxStyle(
      outline: const BoxLine(4, _green),
      corners: BoxCorners.all(_px(12)),
      outlineGap: -8,
    ),
    const BoxStyle(outline: BoxLine(2, _ink, LineStyle.dashed)),
    BoxStyle(
      outline: const BoxLine(2, _red, LineStyle.dashed),
      corners: BoxCorners.all(_px(14)),
      outlineGap: 2,
    ),
  ]),
  'border_mixes': _plates(background: const Color(0xffe8ecf0), <BoxStyle>[
    const BoxStyle(
      border: BoxLines.only(
        top: BoxLine(6, _red, LineStyle.dashed),
        right: BoxLine(6, _green),
        bottom: BoxLine(6, _blue, LineStyle.dotted),
        left: BoxLine(6, _gold),
      ),
    ),
    const BoxStyle(
      border: BoxLines.only(
        top: BoxLine(10, Color(0x80d03020)),
        right: BoxLine(10, Color(0x8020a050)),
        bottom: BoxLine(10, Color(0x80d03020)),
        left: BoxLine(10, _gold),
      ),
    ),
    BoxStyle(
      border: const BoxLines.only(
        top: BoxLine(2, _red, LineStyle.dashed),
        right: BoxLine(5, _red, LineStyle.dashed),
        bottom: BoxLine(5, _red, LineStyle.dotted),
        left: BoxLine(2, _red, LineStyle.dotted),
      ),
      corners: BoxCorners.all(_px(12)),
    ),
    BoxStyle(
      border: const BoxLines.only(
        bottom: BoxLine(2, _ink),
        left: BoxLine(2, _ink),
      ),
      corners: BoxCorners.only(bottomLeft: _px(20)),
    ),
    const BoxStyle(border: BoxLines.only(bottom: BoxLine(3, _blue))),
    BoxStyle(
      border: const BoxLines.all(BoxLine(3, _green, LineStyle.dotted)),
      corners: BoxCorners.all(_px(10)),
    ),
  ]),
  'linear_fills': _plates(<BoxStyle>[
    BoxStyle(fills: <BoxFill>[_down(_red, _blue)]),
    BoxStyle(fills: <BoxFill>[_down(_red, _blue, 45)]),
    BoxStyle(fills: <BoxFill>[_down(_red, _none, 135)]),
    BoxStyle(
      fills: <BoxFill>[
        LinearFill(200, <ColorStop>[
          const ColorStop(_gold, Length.percent(20)),
          ColorStop(_green, _px(30)),
          const ColorStop(_blue, Length.percent(80)),
        ]),
      ],
    ),
    const BoxStyle(
      fills: <BoxFill>[
        LinearFill(90, <ColorStop>[
          ColorStop(_red, Length.percent(50)),
          ColorStop(_blue, Length.percent(50)),
        ]),
      ],
    ),
    const BoxStyle(
      fills: <BoxFill>[
        LinearFill(90, <ColorStop>[
          ColorStop(_red),
          ColorStop(_gold),
          ColorStop(_green),
          ColorStop(_blue),
        ]),
      ],
    ),
  ]),
  'sized_fills': _plates(<BoxStyle>[
    BoxStyle(
      background: const Color(0xfff4f6f8),
      fills: <BoxFill>[
        LinearFill(90, <ColorStop>[
          ColorStop(_blue, _px(1)),
          ColorStop(_none, _px(1)),
        ], place: FillPlace(width: _px(8), height: _px(8))),
        LinearFill(180, <ColorStop>[
          ColorStop(_red, _px(1)),
          ColorStop(_none, _px(1)),
        ], place: FillPlace(width: _px(8), height: _px(8))),
      ],
    ),
    BoxStyle(
      background: const Color(0xfff4f6f8),
      border: const BoxLines.all(BoxLine(6, Color(0x66203040))),
      fills: <BoxFill>[
        LinearFill(
          45,
          const <ColorStop>[ColorStop(_green), ColorStop(_gold)],
          place: FillPlace(
            width: _px(20),
            height: _px(14),
            x: _px(3),
            y: _px(5),
          ),
        ),
      ],
    ),
    BoxStyle(
      background: const Color(0xfff4f6f8),
      fills: <BoxFill>[
        LinearFill(
          0,
          const <ColorStop>[ColorStop(_green), ColorStop(_blue)],
          place: FillPlace(
            width: const Length.percent(50),
            height: _px(20),
            x: const Length.percent(100),
            y: const Length.percent(50),
            repeat: false,
          ),
        ),
      ],
    ),
    BoxStyle(
      border: const BoxLines.all(BoxLine(5, Color(0x80203040))),
      corners: BoxCorners.all(_px(16)),
      fills: <BoxFill>[_down(_gold, _red, 90)],
    ),
  ]),
  'radial_fills': _plates(<BoxStyle>[
    const BoxStyle(
      fills: <BoxFill>[
        RadialFill(<ColorStop>[ColorStop(_red), ColorStop(_blue)]),
      ],
    ),
    const BoxStyle(
      fills: <BoxFill>[
        RadialFill(<ColorStop>[
          ColorStop(_gold),
          ColorStop(_none, Length.percent(70)),
        ], circle: false),
      ],
    ),
    BoxStyle(
      fills: <BoxFill>[
        RadialFill(
          const <ColorStop>[ColorStop(_green), ColorStop(_none)],
          x: const Length.percent(100),
          y: Length.zero,
          width: _px(40),
          height: _px(24),
          circle: false,
        ),
      ],
    ),
    BoxStyle(
      background: const Color(0xfff4f6f8),
      fills: <BoxFill>[
        RadialFill(<ColorStop>[
          ColorStop(_ink, _px(1)),
          ColorStop(_none, _px(1)),
        ], place: FillPlace(width: _px(10), height: _px(10))),
      ],
    ),
    const BoxStyle(
      fills: <BoxFill>[
        RadialFill(
          <ColorStop>[ColorStop(_red), ColorStop(_none, Length.percent(60))],
          x: Length.percent(20),
          y: Length.percent(30),
        ),
        RadialFill(
          <ColorStop>[ColorStop(_blue), ColorStop(_none, Length.percent(60))],
          x: Length.percent(80),
          y: Length.percent(70),
        ),
      ],
    ),
  ]),
  'masks': _plates(background: _blue, <BoxStyle>[
    BoxStyle(mask: <BoxFill>[_down(const Color(0xff000000), _none)]),
    BoxStyle(
      mask: <BoxFill>[
        _down(const Color(0xff000000), _none, 90),
        _down(const Color(0xff000000), _none),
      ],
    ),
    const BoxStyle(
      mask: <BoxFill>[
        RadialFill(<ColorStop>[
          ColorStop(Color(0xff000000), Length.percent(50)),
          ColorStop(_none, Length.percent(50)),
        ]),
      ],
    ),
    const BoxStyle(
      mask: <BoxFill>[
        DrawingFill(<String>['M5 12h14M12 5l7 7-7 7']),
      ],
    ),
    const BoxStyle(
      opacity: .5,
      mask: <BoxFill>[
        LinearFill(180, <ColorStop>[
          ColorStop(_none),
          ColorStop(Color(0xff000000), Length.percent(30)),
          ColorStop(Color(0xff000000), Length.percent(70)),
          ColorStop(_none),
        ]),
      ],
    ),
  ]),
  'opacity_groups': <Widget>[
    _box(
      14,
      14,
      100,
      80,
      const BoxStyle(opacity: .5, background: _red),
      <Widget>[_box(30, 20, 100, 90, const BoxStyle(background: _blue))],
    ),
    _box(
      140,
      20,
      70,
      50,
      const BoxStyle(opacity: .4, background: _green),
      <Widget>[
        _box(20, 20, 70, 60, const BoxStyle(background: _gold, opacity: .5)),
      ],
    ),
  ],
  'filters': <Widget>[
    for (final (int index, BoxFilter filter) in const <BoxFilter>[
      BoxFilter(grayscale: 1),
      BoxFilter(brightness: 1.3),
      BoxFilter(contrast: .6),
      BoxFilter(saturation: 1.8),
      BoxFilter(blur: 4),
      BoxFilter(brightness: .7, contrast: 1.2, grayscale: .4, saturation: .5),
    ].indexed)
      _box(
        12.0 + index % 3 * 76,
        14.0 + index ~/ 3 * 72,
        64,
        56,
        BoxStyle(filter: filter, background: _gold),
        <Widget>[
          _box(0, 0, 32, 28, const BoxStyle(background: _red)),
          _box(32, 28, 32, 28, const BoxStyle(background: _blue)),
        ],
      ),
  ],
  'backdrops': <Widget>[
    _box(20, 20, 90, 120, const BoxStyle(background: _red)),
    _box(110, 20, 90, 120, const BoxStyle(background: _blue)),
    _box(
      60,
      40,
      100,
      34,
      BoxStyle(
        background: const Color(0x66ffffff),
        backdrop: const BoxFilter(blur: 6),
        corners: BoxCorners.all(_px(10)),
      ),
    ),
    _box(
      60,
      90,
      100,
      34,
      const BoxStyle(backdrop: BoxFilter(grayscale: 1, brightness: 1.4)),
    ),
  ],
  'transforms': <Widget>[
    _box(
      30,
      30,
      50,
      40,
      const BoxStyle(background: _red, transform: <BoxTransform>[Turn(30)]),
    ),
    _box(
      120,
      20,
      40,
      30,
      BoxStyle(
        background: _blue,
        transform: <BoxTransform>[
          Shift(x: _px(20), y: const Length.percent(50)),
          const Zoom(1.5),
          const Turn(-15),
        ],
        pivot: Alignment.topLeft,
      ),
      <Widget>[
        _box(
          10,
          10,
          10,
          10,
          const BoxStyle(
            background: _gold,
            transform: <BoxTransform>[Turn(45)],
          ),
        ),
      ],
    ),
    _box(
      40,
      100,
      40,
      30,
      BoxStyle(
        background: _green,
        shift: Shift(x: _px(12), y: _px(-8)),
        transform: const <BoxTransform>[Zoom.axes(1.4, .6)],
      ),
    ),
  ],
  'clips': <Widget>[
    _box(
      14,
      14,
      80,
      60,
      BoxStyle(
        overflowX: BoxOverflow.hidden,
        overflowY: BoxOverflow.hidden,
        corners: BoxCorners.all(_px(20)),
        border: const BoxLines.all(BoxLine(4, _ink)),
      ),
      <Widget>[
        _box(-10, -10, 60, 40, const BoxStyle(background: _red)),
        _box(40, 30, 60, 60, const BoxStyle(background: _blue)),
      ],
    ),
    _box(
      130,
      20,
      70,
      40,
      const BoxStyle(
        overflowX: BoxOverflow.clip,
        overflowY: BoxOverflow.visible,
        background: Color(0xffe8ecf0),
      ),
      <Widget>[_box(-20, 10, 120, 60, const BoxStyle(background: _green))],
    ),
    StyledBox(
      styles: <BoxStyle>[
        BoxStyle(
          margin: Insets.only(left: _px(20), top: _px(100)),
          width: _px(80),
          height: _px(30),
          overflowX: BoxOverflow.hidden,
          overflowY: BoxOverflow.hidden,
          background: const Color(0xffe8ecf0),
        ),
      ],
      children: <Widget>[
        // Its frame of reference lies outside of the box that cuts.
        _box(90, 110, 60, 40, const BoxStyle(background: _gold)),
        StyledBox(
          styles: <BoxStyle>[
            BoxStyle(width: _px(120), height: _px(12), background: _red),
          ],
        ),
      ],
    ),
  ],
  'layers': <Widget>[
    _box(20, 20, 60, 60, const BoxStyle(background: _red, layer: 2)),
    _box(50, 40, 60, 60, const BoxStyle(background: _blue, layer: 1)),
    _box(30, 70, 60, 60, const BoxStyle(background: _green)),
    _box(130, 20, 70, 70, const BoxStyle(background: _gold, layer: 0), <Widget>[
      _box(-10, 20, 40, 40, const BoxStyle(background: _ink, layer: -1)),
      _box(40, 40, 50, 50, const BoxStyle(background: _red, layer: 5)),
    ]),
    _box(150, 80, 60, 40, const BoxStyle(background: _blue, layer: 1)),
    StyledBox(
      styles: <BoxStyle>[
        BoxStyle(
          margin: Insets.only(top: _px(110), left: _px(110)),
          width: _px(60),
          height: _px(36),
          background: _ink,
        ),
      ],
      children: <Widget>[
        _box(100, 120, 40, 20, const BoxStyle(background: _green, layer: -1)),
      ],
    ),
  ],
  'inline_boxes': <Widget>[
    StyledBox(
      styles: <BoxStyle>[
        BoxStyle(
          padding: Insets.all(_px(12)),
          fontSize: _px(16),
          leading: 2,
          color: _none,
        ),
      ],
      children: <Widget>[
        const TextRun('one two '),
        StyledBox.text(
          'three four five six seven eight nine ten',
          styles: <BoxStyle>[
            BoxStyle(
              background: const Color(0xffcfe0ff),
              border: const BoxLines.all(BoxLine(2, _blue)),
              padding: Insets.symmetric(horizontal: _px(6), vertical: _px(2)),
              corners: BoxCorners.all(_px(8)),
            ),
          ],
        ),
        const TextRun(' eleven'),
      ],
    ),
  ],
  'rules': <Widget>[
    for (final (int index, BoxStyle style) in <BoxStyle>[
      const BoxStyle(
        decoration: TextDecoration.underline,
        decorationColor: _red,
        decorationWidth: 1,
      ),
      BoxStyle(
        decoration: TextDecoration.underline,
        decorationColor: _blue,
        decorationWidth: 2,
        decorationGap: _px(4),
      ),
      const BoxStyle(
        decoration: TextDecoration.lineThrough,
        decorationColor: _green,
        decorationWidth: 2,
      ),
      const BoxStyle(
        decoration: TextDecoration.underline,
        decorationColor: _gold,
      ),
    ].indexed)
      StyledBox(
        styles: <BoxStyle>[
          BoxStyle(
            fontSize: _px(15.0 + index),
            leading: 1.7,
            color: _none,
            margin: Insets.only(left: _px(12)),
          ),
        ],
        children: <Widget>[
          StyledBox.text('seven more', styles: <BoxStyle>[style]),
        ],
      ),
  ],
  'crossed_words': <Widget>[
    for (final (double size, TextDecoration kind, double? width)
        in const <(double, TextDecoration, double?)>[
          (24, TextDecoration.lineThrough, null),
          (30, TextDecoration.overline, 1),
          (11, TextDecoration.lineThrough, 2),
          (19, TextDecoration.overline, 3),
          (21, TextDecoration.lineThrough, 1.5),
        ])
      StyledBox(
        styles: <BoxStyle>[
          BoxStyle(
            fontSize: _px(size),
            leading: 1.3,
            color: _none,
            margin: Insets.only(left: _px(12)),
          ),
        ],
        children: <Widget>[
          StyledBox.text(
            'seven',
            styles: <BoxStyle>[
              BoxStyle(
                decoration: kind,
                decorationColor: _red,
                decorationWidth: width,
              ),
            ],
          ),
        ],
      ),
  ],
  'drawings': <Widget>[
    for (final (int index, List<String> paths) in const <List<String>>[
      <String>['M5 12h14', 'm12 5 7 7-7 7'],
      <String>['M12 2a10 10 0 1 0 10 10', 'M12 6v6l4 2'],
      <String>['M4 4c4 0 4 16 8 16s4-16 8-16', 'M4 20q4-6 8 0t8 0'],
      <String>['M3 6l3 1m0 0l-3 9a5.002 5.002 0 006.001 0M6 7l3 9'],
      <String>['M6 4H18V20H6Z', 'M9 8h.01'],
    ].indexed)
      StyledDrawing(
        paths,
        size: 60,
        stroke: index == 3 ? 1.5 : 2,
        styles: <BoxStyle>[
          BoxStyle(
            position: BoxPosition.absolute,
            left: _px(12.0 + index % 3 * 76),
            top: _px(14.0 + index ~/ 3 * 72),
            color: const <Color>[_red, _green, _blue, _ink, _gold][index],
          ),
        ],
      ),
  ],
  'drawing_fills': _plates(background: const Color(0xffe8ecf0), <BoxStyle>[
    const BoxStyle(
      fills: <BoxFill>[
        DrawingFill(<String>['m6 9 6 6 6-6'], color: _red),
      ],
    ),
    BoxStyle(
      fills: <BoxFill>[
        DrawingFill(
          const <String>['m6 9 6 6 6-6'],
          color: _blue,
          place: FillPlace(
            width: _px(20),
            height: _px(20),
            x: const Length.percent(100),
            y: const Length.percent(50),
            repeat: false,
          ),
        ),
      ],
    ),
    BoxStyle(
      fills: <BoxFill>[
        DrawingFill(
          const <String>['M0 12h24'],
          color: _green,
          place: FillPlace(width: _px(16), height: _px(16)),
        ),
      ],
    ),
  ]),
  'markers': <Widget>[
    StyledBox(
      tag: BoxTag.ul,
      styles: <BoxStyle>[
        BoxStyle(
          padding: Insets.only(left: _px(40), top: _px(8)),
          fontSize: _px(20),
          leading: 1.3,
          color: _none,
          marker: BoxMarker.disc,
          markerColor: _red,
        ),
      ],
      children: <Widget>[
        for (final BoxMarker marker in const <BoxMarker>[
          BoxMarker.disc,
          BoxMarker.circle,
          BoxMarker.square,
          BoxMarker.none,
        ])
          StyledBox(
            tag: BoxTag.li,
            styles: <BoxStyle>[BoxStyle(marker: marker)],
            children: const <Widget>[TextRun('item')],
          ),
      ],
    ),
  ],
  'shared_lines': <Widget>[
    StyledBox(
      tag: BoxTag.table,
      styles: <BoxStyle>[
        BoxStyle(
          tableLines: TableLines.collapse,
          margin: Insets.all(_px(14)),
          border: const BoxLines.all(BoxLine(3, _ink)),
        ),
      ],
      children: <Widget>[
        for (int row = 0; row < 3; row++)
          StyledBox(
            tag: BoxTag.tr,
            children: <Widget>[
              for (int cell = 0; cell < 3; cell++)
                StyledBox(
                  tag: BoxTag.td,
                  styles: <BoxStyle>[
                    BoxStyle(
                      width: _px(50),
                      height: _px(30),
                      background: row == 1 ? const Color(0xffe8ecf0) : null,
                      border: BoxLines.all(
                        BoxLine(cell == 1 ? 2 : 1, cell == 1 ? _red : _blue),
                      ),
                    ),
                  ],
                ),
            ],
          ),
      ],
    ),
  ],
  'fractions': <Widget>[
    for (int i = 0; i < 6; i++) ...<Widget>[
      _box(
        12 + i * 36.3,
        12.4 + i * .2,
        24.5,
        30.3,
        const BoxStyle(background: _blue),
      ),
      _box(
        12 + i * 36.3,
        60.4 + i * .2,
        24.5,
        30.3,
        const BoxStyle(border: BoxLines.all(BoxLine(1, _red))),
      ),
      _box(
        12 + i * 36.3,
        108.4 + i * .2,
        24.5,
        30.3,
        BoxStyle(
          border: BoxLines.all(BoxLine(1.6, _green)),
          corners: BoxCorners.all(_px(5)),
        ),
      ),
    ],
  ],
  'hidden_boxes': <Widget>[
    _box(
      14,
      14,
      80,
      60,
      const BoxStyle(background: _red, visible: false),
      <Widget>[
        _box(10, 10, 30, 30, const BoxStyle(background: _blue, visible: true)),
      ],
    ),
    _box(110, 14, 40, 40, const BoxStyle(background: _red, clipped: true)),
    _box(170, 14, 40, 40, const BoxStyle(background: _red, opacity: 0)),
  ],
};

/// The page that shows one of [paintScenes].
StyledPage paintPage(String name) => StyledPage(
  style: const BoxStyle(
    background: Color(0xfffafafa),
    fonts: <String>['Inter'],
    color: _ink,
  ),
  child: StyledBox(
    styles: <BoxStyle>[
      BoxStyle(
        width: const Length.px(paintWidth),
        height: const Length.px(paintHeight),
        display: BoxDisplay.block,
        overflowX: BoxOverflow.hidden,
        overflowY: BoxOverflow.hidden,
      ),
    ],
    children: paintScenes[name]!,
  ),
);
