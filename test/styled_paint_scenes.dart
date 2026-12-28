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
  'blends': <Widget>[
    _box(
      0,
      0,
      240,
      160,
      BoxStyle(
        fills: <BoxFill>[
          _down(const Color(0xffffffff), const Color(0xff000000)),
        ],
      ),
    ),
    _box(24, 0, 24, 160, const BoxStyle(background: _red)),
    _box(120, 0, 24, 160, const BoxStyle(background: _blue)),
    for (final (int index, BoxBlend blend) in const <BoxBlend>[
      BoxBlend.multiply,
      BoxBlend.screen,
      BoxBlend.overlay,
      BoxBlend.darken,
      BoxBlend.lighten,
      BoxBlend.difference,
    ].indexed)
      _box(
        12.0 + index % 3 * 76,
        14.0 + index ~/ 3 * 72,
        64,
        56,
        BoxStyle(background: const Color(0xffe0a020), blend: blend),
        <Widget>[
          _box(32, 28, 40, 34, const BoxStyle(background: Color(0x99ffffff))),
        ],
      ),
  ],
  'blends_inside': <Widget>[
    _box(0, 0, 240, 80, const BoxStyle(background: _gold)),
    // The box around mixes it only with what is inside of it.
    _box(12, 14, 64, 56, const BoxStyle(opacity: .99), <Widget>[
      _box(8, 8, 30, 40, const BoxStyle(background: _green)),
      _box(
        20,
        16,
        40,
        20,
        const BoxStyle(background: _red, blend: BoxBlend.multiply),
      ),
    ]),
    // A box without a layer of its own lets it through to the page.
    _box(
      88,
      14,
      64,
      56,
      const BoxStyle(background: Color(0x40ffffff)),
      <Widget>[
        _box(
          20,
          16,
          40,
          20,
          const BoxStyle(background: _red, blend: BoxBlend.multiply),
        ),
      ],
    ),
    _box(
      164,
      14,
      64,
      56,
      BoxStyle(
        background: const Color(0xff80c0ff),
        blend: BoxBlend.multiply,
        opacity: .6,
        corners: BoxCorners.all(_px(16)),
      ),
    ),
    // Its content needs a layer of its own.
    _box(
      12,
      50,
      100,
      56,
      const BoxStyle(background: Color(0xff80c0ff), blend: BoxBlend.multiply),
      <Widget>[
        _box(
          10,
          10,
          40,
          30,
          const BoxStyle(
            background: Color(0x80ffffff),
            backdrop: BoxFilter(grayscale: 1),
          ),
        ),
      ],
    ),
    _box(
      130,
      96,
      90,
      50,
      BoxStyle(
        background: _blue,
        blend: BoxBlend.multiply,
        transform: const <BoxTransform>[Turn(8)],
        shadows: const <Shade>[Shade(Color(0x80000000), y: 4, blur: 6)],
      ),
    ),
  ],
  'clip_shapes': <Widget>[
    _box(
      12,
      14,
      64,
      56,
      BoxStyle(
        background: _red,
        border: const BoxLines.all(BoxLine(4, _ink)),
        shadows: const <Shade>[Shade(_ink, y: 4, blur: 6)],
        clip: BoxClip.inset(Insets.only(top: _px(10), left: _px(-8))),
      ),
    ),
    _box(
      88,
      14,
      64,
      56,
      const BoxStyle(
        background: _green,
        clip: BoxClip.inset(
          Insets.symmetric(
            vertical: Length.percent(25),
            horizontal: Length.percent(10),
          ),
        ),
      ),
      <Widget>[_box(40, 30, 60, 60, const BoxStyle(background: _gold))],
    ),
    _box(
      164,
      14,
      64,
      56,
      BoxStyle(
        background: _blue,
        clip: BoxClip.polygon(<Shift>[
          const Shift(x: Length.percent(50)),
          const Shift(x: Length.full, y: Length.percent(60)),
          Shift(x: _px(40), y: Length.full),
          Shift(x: Length.zero, y: _px(30)),
        ]),
      ),
    ),
    _box(
      12,
      86,
      64,
      56,
      BoxStyle(
        background: _gold,
        transform: const <BoxTransform>[Turn(20)],
        clip: BoxClip.inset(Insets.all(_px(8))),
      ),
      <Widget>[
        _box(
          0,
          0,
          64,
          56,
          const BoxStyle(
            background: _red,
            clip: BoxClip.polygon(<Shift>[
              Shift(),
              Shift(x: Length.full),
              Shift(y: Length.full),
            ]),
          ),
        ),
      ],
    ),
    _box(
      88,
      86,
      64,
      56,
      BoxStyle(
        background: _green,
        clip: BoxClip.inset(Insets.only(right: _px(70))),
      ),
    ),
    _box(
      164,
      86,
      64,
      56,
      BoxStyle(
        background: _blue,
        opacity: .5,
        clip: BoxClip.inset(Insets.only(bottom: _px(20))),
      ),
    ),
  ],
  'ground_reach': _plates(background: _gold, <BoxStyle>[
    BoxStyle(
      border: const BoxLines.all(BoxLine(6, Color(0x80203040))),
      groundReach: BoxReach.padding,
      corners: BoxCorners.all(_px(14)),
    ),
    BoxStyle(
      border: const BoxLines.all(BoxLine(4, _ink, LineStyle.dashed)),
      padding: Insets.all(_px(8)),
      groundReach: BoxReach.content,
    ),
    BoxStyle(
      border: const BoxLines.all(BoxLine(4, Color(0x40203040))),
      padding: Insets.all(_px(8)),
      groundReach: BoxReach.content,
      corners: BoxCorners.all(_px(20)),
    ),
    BoxStyle(
      border: const BoxLines.all(BoxLine(8, Color(0x40203040))),
      fills: <BoxFill>[_down(_red, _blue)],
      groundReach: BoxReach.padding,
    ),
    BoxStyle(
      border: const BoxLines.all(BoxLine(8, Color(0x40203040))),
      groundReach: BoxReach.padding,
      shadows: const <Shade>[Shade(Color(0x80000000), y: 4, blur: 6)],
    ),
    const BoxStyle(
      border: BoxLines.all(BoxLine(8, Color(0x40203040))),
      groundReach: BoxReach.border,
    ),
  ]),
  'filled_drawings': <Widget>[
    ...<StyledDrawing>[
      StyledDrawing(
        const <String>['M2 2h36v16H2z', 'M10 6h8v8h-8z'],
        grid: 40,
        gridHeight: 20,
        width: 60,
        height: 30,
        stroke: 0,
        fill: const TextInk(),
        styles: _drawn(0, _red),
      ),
      StyledDrawing(
        const <String>['M4 4l16 4-8 12z'],
        size: 60,
        stroke: 3,
        fill: _gold,
        corners: DrawingCorners.sharp,
        styles: _drawn(1, _ink),
      ),
      StyledDrawing(
        const <String>['M4 4l16 4-8 12z'],
        size: 60,
        stroke: 4,
        corners: DrawingCorners.cut,
        styles: _drawn(2, _blue),
      ),
      StyledDrawing(
        const <String>['M5 6h14', 'M5 18l7-8 7 8'],
        size: 60,
        stroke: 4,
        ends: DrawingEnds.flat,
        styles: _drawn(3, _green),
      ),
      StyledDrawing(
        const <String>['M5 6h14', 'M5 18l7-8 7 8'],
        size: 60,
        stroke: 4,
        ends: DrawingEnds.square,
        corners: DrawingCorners.sharp,
        styles: _drawn(4, _green),
      ),
      StyledDrawing(
        const <String>['M0 0h10v40H0z'],
        grid: 10,
        gridHeight: 40,
        width: 60,
        height: 60,
        stroke: 0,
        fill: const Color(0x802060d0),
        styles: _drawn(5, _ink),
      ),
    ],
  ],
  'round_drawings': <Widget>[
    StyledDrawing(
      const <String>['M12.5 12.5 19 19'],
      circles: const <DrawingCircle>[DrawingCircle(8, 8, 6)],
      grid: 20,
      size: 60,
      ends: DrawingEnds.flat,
      styles: _drawn(0, _ink),
    ),
    StyledDrawing(
      const <String>['M4 12h16'],
      circles: const <DrawingCircle>[
        DrawingCircle(12, 12, 9.5),
        DrawingCircle(12, 12, 4),
      ],
      size: 60,
      stroke: 1.5,
      fill: _gold,
      styles: _drawn(1, _blue),
    ),
    StyledDrawing(
      const <String>[],
      circles: const <DrawingCircle>[
        DrawingCircle(5, 5, 2.5),
        DrawingCircle(20, 5, 2.5),
        DrawingCircle(35, 5, 2.5),
      ],
      grid: 40,
      gridHeight: 10,
      width: 60,
      height: 15,
      stroke: 0,
      fill: const TextInk(),
      styles: _drawn(2, _red),
    ),
  ],
  'pieces': <Widget>[
    _box(
      12,
      14,
      64,
      56,
      BoxStyle(
        background: const Color(0xffe8ecf0),
        before: BoxPiece(
          BoxStyle(
            display: BoxDisplay.block,
            height: _px(10),
            background: _red,
          ),
        ),
        after: BoxPiece(
          BoxStyle(
            position: BoxPosition.absolute,
            right: _px(-6),
            bottom: _px(-6),
            width: _px(20),
            height: _px(20),
            background: _blue,
            corners: BoxCorners.all(_px(10)),
          ),
        ),
      ),
      <Widget>[_box(10, 4, 30, 30, const BoxStyle(background: _gold))],
    ),
    _box(
      88,
      14,
      64,
      56,
      BoxStyle(
        display: BoxDisplay.flex,
        align: BoxAlign.end,
        columnGap: _px(6),
        before: BoxPiece(
          BoxStyle(width: _px(12), height: _px(40), background: _green),
        ),
        after: BoxPiece(
          const BoxStyle(grow: 1, height: Length.full, background: _gold),
        ),
      ),
    ),
    _box(
      164,
      14,
      64,
      56,
      BoxStyle(
        layer: 0,
        background: const Color(0xffe8ecf0),
        before: BoxPiece(
          BoxStyle(
            position: BoxPosition.absolute,
            layer: -1,
            top: _px(6),
            left: _px(-6),
            width: _px(40),
            height: _px(60),
            background: _red,
          ),
        ),
      ),
      <Widget>[
        StyledBox(
          styles: <BoxStyle>[
            BoxStyle(height: _px(20), background: const Color(0x80203040)),
          ],
        ),
      ],
    ),
  ],
  'scroll_fades': <Widget>[
    for (final (int index, double height) in const <double>[
      200,
      40,
      200,
    ].indexed)
      _box(
        12.0 + index * 76,
        14,
        64,
        130,
        BoxStyle(
          overflowY: BoxOverflow.auto,
          scrollbars: false,
          background: const Color(0xffe8ecf0),
          border: const BoxLines.all(BoxLine(2, _ink)),
          scrollFade: index == 2
              ? const ScrollFade(60, until: .5)
              : const ScrollFade(40),
        ),
        <Widget>[
          StyledBox(
            styles: <BoxStyle>[
              BoxStyle(height: _px(height), background: _blue),
            ],
          ),
        ],
      ),
  ],
};

List<BoxStyle> _drawn(int index, Color color) => <BoxStyle>[
  BoxStyle(
    position: BoxPosition.absolute,
    left: _px(12.0 + index % 3 * 76),
    top: _px(14.0 + index ~/ 3 * 72),
    color: color,
  ),
];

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
