import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

/// Edges of the Windows family. Each ring holds its lit color, for the left
/// and top, and its shaded one.
enum ClassicEdge {
  raised,
  pressed,
  well,
  window,
  etched,

  /// A single ring standing up, for toolbars and column headers.
  band,

  /// A single ring let in, for the panes of a status bar.
  pane;

  double get width => this == band || this == pane ? 1 : 2;

  List<(int, int)> rings(a.ClassicEdges e) => switch (this) {
    raised => <(int, int)>[(e.highlight, e.dark), (e.light, e.shade)],
    pressed => <(int, int)>[(e.dark, e.highlight), (e.shade, e.light)],
    well => <(int, int)>[(e.shade, e.highlight), (e.dark, e.light)],
    window => <(int, int)>[(e.light, e.dark), (e.highlight, e.shade)],
    etched => <(int, int)>[(e.shade, e.highlight), (e.highlight, e.shade)],
    band => <(int, int)>[(e.highlight, e.shade)],
    pane => <(int, int)>[(e.shade, e.highlight)],
  };
}

/// Paint that lands on whole pixels, as every part of this family does.
Paint pixelPaint(int color) => Paint()
  ..color = Color(color)
  ..isAntiAlias = false;

void paintClassicEdge(
  Canvas canvas,
  Rect bounds,
  a.ThemePalette palette,
  ClassicEdge edge,
) {
  Rect box = bounds;
  for (final (int lit, int shaded) in edge.rings(a.ClassicEdges.of(palette))) {
    if (box.width < 1 || box.height < 1) return;
    final Paint light = pixelPaint(lit), dark = pixelPaint(shaded);
    canvas.drawRect(Rect.fromLTWH(box.left, box.top, box.width, 1), light);
    canvas.drawRect(Rect.fromLTWH(box.left, box.top, 1, box.height), light);
    canvas.drawRect(
      Rect.fromLTWH(box.left, box.bottom - 1, box.width, 1),
      dark,
    );
    canvas.drawRect(Rect.fromLTWH(box.right - 1, box.top, 1, box.height), dark);
    box = box.deflate(1);
  }
}

class ClassicBevel extends CustomPainter {
  const ClassicBevel(this.palette, this.edge, {this.inset = 0});
  final a.ThemePalette palette;
  final ClassicEdge edge;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) => paintClassicEdge(
    canvas,
    (Offset.zero & size).deflate(inset),
    palette,
    edge,
  );

  @override
  bool shouldRepaint(ClassicBevel old) =>
      old.palette != palette || old.edge != edge || old.inset != inset;
}

/// The same edge around a [Paper], which can be [dithered] like a button that
/// stays down.
class ClassicArt extends EdgeArt {
  const ClassicArt(this.palette, this.edge, {this.dithered = false});
  final a.ThemePalette palette;
  final ClassicEdge edge;
  final bool dithered;

  @override
  EdgeInsets get insets => EdgeInsets.all(edge.width);

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) {
    if (dithered) Dither(palette).paint(canvas, size);
    paintClassicEdge(canvas, Offset.zero & size, palette, edge);
  }

  @override
  bool operator ==(Object other) =>
      other is ClassicArt &&
      other.palette == palette &&
      other.edge == edge &&
      other.dithered == dithered;

  @override
  int get hashCode => Object.hash(palette, edge, dithered);
}

/// A surface of [fill] inside whole pixel edges.
class ClassicBox extends StatelessWidget {
  const ClassicBox({
    required this.palette,
    required this.edge,
    required this.child,
    this.fill,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final a.ThemePalette palette;
  final ClassicEdge edge;
  final Color? fill;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => WholePixels.surface(
    child: CustomPaint(
      painter: PixelFill(
        fill ?? Color(edge == ClassicEdge.well ? palette.input : palette.card),
      ),
      foregroundPainter: ClassicBevel(palette, edge),
      child: Padding(
        padding: padding + EdgeInsets.all(edge.width),
        child: child,
      ),
    ),
  );
}

/// The face of a push button. Its label drops by a pixel while it is [down],
/// and a button that stays down is [dithered].
class ClassicButton extends StatelessWidget {
  const ClassicButton({
    required this.palette,
    required this.fill,
    required this.child,
    this.down = false,
    this.dithered = false,
    this.enabled = true,
    this.flat = false,
    super.key,
  });

  final a.ThemePalette palette;
  final Color fill;
  final bool down, dithered, enabled;

  /// One edge instead of two, for the quiet buttons of a toolbar.
  final bool flat;
  final Widget child;

  @override
  Widget build(BuildContext context) => WholePixels.surface(
    child: CustomPaint(
      painter: dithered ? Dither(palette) : PixelFill(fill),
      foregroundPainter: ClassicBevel(palette, switch ((flat, down)) {
        (true, true) => ClassicEdge.pane,
        (true, false) => ClassicEdge.band,
        (false, true) => ClassicEdge.pressed,
        (false, false) => ClassicEdge.raised,
      }),
      child: Transform.translate(
        offset: down ? const Offset(1, 1) : Offset.zero,
        transformHitTests: false,
        child: enabled
            ? child
            : DefaultTextStyle.merge(style: engraved(palette), child: child),
      ),
    ),
  );
}

/// Alternating pixels, which stand for a color the display could not mix.
class Dither extends CustomPainter {
  const Dither(this.palette);
  final a.ThemePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final int columns = size.width.ceil(), rows = size.height.ceil();
    final Float32List points = Float32List(
      2 * ((columns + 1) ~/ 2 * ((rows + 1) ~/ 2) + columns ~/ 2 * (rows ~/ 2)),
    );
    int next = 0;
    for (int y = 0; y < rows; y++) {
      for (int x = y % 2; x < columns; x += 2) {
        points[next++] = x + .5;
        points[next++] = y + .5;
      }
    }
    final Rect area = Offset.zero & size;
    canvas.save();
    canvas.clipRect(area, doAntiAlias: false);
    canvas.drawRect(area, pixelPaint(palette.card));
    canvas.drawRawPoints(
      PointMode.points,
      points,
      pixelPaint(a.ClassicEdges.of(palette).dither(palette))..strokeWidth = 1,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(Dither old) => old.palette != palette;
}

/// The dotted rectangle around the text of a focused control.
class DottedFocus extends CustomPainter {
  const DottedFocus(this.color, {this.inset = 0});
  final Color color;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = (Offset.zero & size).deflate(inset);
    // Whole pixels of text may measure a hair less.
    final int right = (box.width + .01).floor() - 1;
    final int bottom = (box.height + .01).floor() - 1;
    if (right < 1 || bottom < 1) return;
    final Paint ink = pixelPaint(color.toARGB32());
    void dot(int x, int y) {
      if ((x + y).isEven) {
        canvas.drawRect(Rect.fromLTWH(box.left + x, box.top + y, 1, 1), ink);
      }
    }

    for (int x = 0; x <= right; x++) {
      dot(x, 0);
      dot(x, bottom);
    }
    for (int y = 1; y < bottom; y++) {
      dot(0, y);
      dot(right, y);
    }
  }

  @override
  bool shouldRepaint(DottedFocus old) =>
      old.color != color || old.inset != inset;
}

/// The box in front of a tree node, with a minus once it is [open].
class TreeBox extends StatelessWidget {
  const TreeBox(this.palette, {required this.open, this.fill, super.key});
  final a.ThemePalette palette;
  final bool open;
  final Color? fill;

  static const double side = 11;

  @override
  Widget build(BuildContext context) => WholePixels(
    child: CustomPaint(
      size: const Size.square(side),
      painter: _TreeBoxPainter(
        Color(a.ClassicEdges.of(palette).branch(palette)),
        fill ?? Color(palette.input),
        Color(palette.foreground),
        open: open,
      ),
    ),
  );
}

class _TreeBoxPainter extends CustomPainter {
  const _TreeBoxPainter(this.edge, this.fill, this.ink, {required this.open});
  final Color edge, fill, ink;
  final bool open;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = Offset.zero & size;
    canvas.drawRect(box, pixelPaint(edge.toARGB32()));
    canvas.drawRect(box.deflate(1), pixelPaint(fill.toARGB32()));
    final Paint mark = pixelPaint(ink.toARGB32());
    canvas.drawRect(const Rect.fromLTWH(3, 5, 5, 1), mark);
    if (!open) canvas.drawRect(const Rect.fromLTWH(5, 3, 1, 5), mark);
  }

  @override
  bool shouldRepaint(_TreeBoxPainter old) =>
      old.edge != edge ||
      old.fill != fill ||
      old.ink != ink ||
      old.open != open;
}

/// The dotted line that hangs a tree row from the node above it.
class TreeLimb extends CustomPainter {
  const TreeLimb(this.color, {required this.last, required this.rtl});
  final Color color;
  final bool last, rtl;

  static const double start = 11, reach = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = pixelPaint(color.toARGB32());
    final double middle = (size.height / 2).floorToDouble();
    void dot(double x, double y) => canvas.drawRect(
      Rect.fromLTWH(rtl ? size.width - x - 1 : x, y, 1, 1),
      paint,
    );
    for (double y = 0; y < (last ? middle + 1 : size.height); y += 2) {
      dot(start, y);
    }
    for (double x = 0; x < reach; x += 2) {
      dot(start + x, middle);
    }
  }

  @override
  bool shouldRepaint(TreeLimb old) =>
      old.color != color || old.last != last || old.rtl != rtl;
}

/// A drawing out of runs of pixels, each [zoom] logical pixels large.
class PixelRuns extends CustomPainter {
  const PixelRuns(this.runs, {this.zoom = 1, this.ink, this.cut});
  final List<PixelRun> runs;
  final int zoom;

  /// Replaces the colors of the drawing.
  final Color? ink;

  /// The lit edge of a drawing that is cut into the face.
  final Color? cut;

  @override
  void paint(Canvas canvas, Size size) {
    void draw(double shift, Color? only) {
      final Paint paint = pixelPaint(0);
      for (final PixelRun run in runs) {
        paint.color = only ?? Color(run.color);
        canvas.drawRect(
          Rect.fromLTWH(
            shift + run.x * zoom,
            shift + run.y * zoom,
            (run.width * zoom).toDouble(),
            zoom.toDouble(),
          ),
          paint,
        );
      }
    }

    if (cut case final Color light?) draw(1, light);
    draw(0, ink);
  }

  @override
  bool shouldRepaint(PixelRuns old) =>
      old.runs != runs || old.zoom != zoom || old.ink != ink || old.cut != cut;
}

/// A toolbar drawing in place of a line glyph of [size]. It is cut into the
/// face where the words around it are.
class PixelIconMark extends StatelessWidget {
  const PixelIconMark(this.icon, {required this.size, this.color, super.key});
  final PixelIcon icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final TextStyle words = DefaultTextStyle.of(context).style;
    final Color? cut = words.shadows?.firstOrNull?.color;
    final Color? ink = color ?? words.color;
    final int zoom = PixelIcon.zoom(size);
    final double side = (PixelIcon.side * zoom).toDouble();
    // Stands where a glyph would when its column is stretched.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(
        dimension: PixelIcon.box(size),
        child: Center(
          child: WholePixels(
            child: CustomPaint(
              size: Size.square(side),
              painter: PixelRuns(
                cut == null ? icon.runs : icon.strokes,
                zoom: zoom,
                ink: icon.inked || cut != null ? ink : null,
                cut: cut,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ink and shadow of words that are cut into the face.
TextStyle engraved(a.ThemePalette palette) => TextStyle(
  color: disabledInk(palette),
  shadows: <Shadow>[
    Shadow(
      color: Color(
        palette.isDark
            ? a.ClassicEdges.of(palette).dark
            : a.ClassicEdges.of(palette).highlight,
      ),
      offset: const Offset(1, 1),
    ),
  ],
);

Color disabledInk(a.ThemePalette palette) => Color(
  palette.isDark
      ? a.PaletteGenerator.blendColors(palette.foreground, palette.card, .5)
      : a.ClassicEdges.of(palette).shade,
);

/// The small triangle of scroll bars, combo boxes and submenus.
void paintClassicArrow(
  Canvas canvas,
  Offset center,
  AxisDirection direction,
  Color ink, {
  int steps = 4,
}) {
  final Paint paint = pixelPaint(ink.toARGB32());
  final double x = center.dx.floorToDouble(), y = center.dy.floorToDouble();
  final int tip = steps ~/ 2;
  for (int step = 0; step < steps; step++) {
    final double across = 1 + 2.0 * step;
    final double start = -step - 1.0;
    final double back = step.toDouble() - tip, ahead = steps - 1.0 - tip - step;
    canvas.drawRect(switch (direction) {
      AxisDirection.up => Rect.fromLTWH(x + start, y + back, across, 1),
      AxisDirection.down => Rect.fromLTWH(x + start, y + ahead, across, 1),
      AxisDirection.left => Rect.fromLTWH(x + back, y + start, 1, across),
      AxisDirection.right => Rect.fromLTWH(x + ahead, y + start, 1, across),
    }, paint);
  }
}

/// A plain face without a soft rim between two pixels.
class PixelFill extends CustomPainter {
  const PixelFill(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..color = color
      ..isAntiAlias = false,
  );

  @override
  bool shouldRepaint(PixelFill old) => old.color != color;
}

/// A raised button with a triangle on it, or an empty one.
class ArrowButton extends CustomPainter {
  const ArrowButton(
    this.palette,
    this.direction, {
    this.held = false,
    this.enabled = true,
    this.steps = 4,
  });
  final a.ThemePalette palette;
  final AxisDirection? direction;
  final bool held, enabled;

  /// Rows of the triangle.
  final int steps;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = Offset.zero & size;
    canvas.drawRect(box, pixelPaint(palette.card));
    if (held) {
      final int shade = a.ClassicEdges.of(palette).shade;
      canvas.drawRect(box, pixelPaint(shade));
      canvas.drawRect(box.deflate(1), pixelPaint(palette.card));
    } else {
      paintClassicEdge(canvas, box, palette, ClassicEdge.window);
    }
    final AxisDirection? direction = this.direction;
    if (direction == null) return;
    final Offset center =
        size.center(Offset.zero) + (held ? const Offset(1, 1) : Offset.zero);
    if (!enabled) {
      paintClassicArrow(
        canvas,
        center + const Offset(1, 1),
        direction,
        engraved(palette).shadows!.single.color,
        steps: steps,
      );
    }
    paintClassicArrow(
      canvas,
      center,
      direction,
      enabled ? Color(palette.foreground) : disabledInk(palette),
      steps: steps,
    );
  }

  @override
  bool shouldRepaint(ArrowButton old) =>
      old.palette != palette ||
      old.direction != direction ||
      old.held != held ||
      old.enabled != enabled ||
      old.steps != steps;
}

/// The check, bullet and cross of the system, on a grid of their own size.
enum PixelSign {
  check(7, <String>[
    '......#',
    '.....##',
    '#...###',
    '##.###.',
    '#####..',
    '.###...',
    '..#....',
  ]),
  bullet(6, <String>[
    '..##..',
    '.####.',
    '######',
    '######',
    '.####.',
    '..##..',
  ]),
  dot(4, <String>['.##.', '####', '####', '.##.']),
  close(8, <String>[
    '##....##',
    '.##..##.',
    '..####..',
    '...##...',
    '..####..',
    '.##..##.',
    '##....##',
  ]);

  final int width;
  final List<String> rows;
  const PixelSign(this.width, this.rows);

  Size get size => Size(width.toDouble(), rows.length.toDouble());
}

class SignPainter extends CustomPainter {
  const SignPainter(this.sign, this.ink, {this.cut, this.zoom = 1});
  final PixelSign sign;
  final Color ink;
  final Color? cut;
  final int zoom;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(zoom.toDouble());
    void draw(Color color, double shift) {
      final Paint paint = pixelPaint(color.toARGB32());
      for (final (int y, String row) in sign.rows.indexed) {
        for (final Match run in RegExp('#+').allMatches(row)) {
          canvas.drawRect(
            Rect.fromLTWH(
              shift + run.start,
              shift + y,
              (run.end - run.start).toDouble(),
              1,
            ),
            paint,
          );
        }
      }
    }

    if (cut case final Color light?) draw(light, 1);
    draw(ink, 0);
  }

  @override
  bool shouldRepaint(SignPainter old) =>
      old.sign != sign || old.ink != ink || old.cut != cut || old.zoom != zoom;
}

/// [sign] with each of its pixels drawn [zoom] times over, on whole pixels.
class PixelSignMark extends StatelessWidget {
  const PixelSignMark(
    this.sign,
    this.ink, {
    this.cut,
    this.zoom = 1,
    super.key,
  });
  final PixelSign sign;
  final Color ink;
  final Color? cut;
  final int zoom;

  @override
  Widget build(BuildContext context) => WholePixels(
    child: CustomPaint(
      size: sign.size * zoom.toDouble(),
      painter: SignPainter(sign, ink, cut: cut, zoom: zoom),
    ),
  );
}
