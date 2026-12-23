import 'package:arcane_ui/meter_face.dart' show PixelArt;
import 'package:flutter/material.dart';

/// Fills the cells of [art] in [area], without soft edges between them.
void paintPixels(
  Canvas canvas,
  PixelArt art,
  Rect area,
  Color ink, {
  bool mirrored = false,
}) {
  final double width = area.width / art.columns;
  final double height = area.height / art.rows;
  final Path cells = Path();
  for (final (int row, List<int> columns) in art.cells.indexed) {
    for (final int column in columns) {
      final int x = mirrored ? art.columns - 1 - column : column;
      cells.addRect(
        Rect.fromLTWH(
          area.left + x * width,
          area.top + row * height,
          width,
          height,
        ),
      );
    }
  }
  canvas.drawPath(cells, _pen(ink));
}

/// A bar that breaks into pixels at its loose ends.
void paintPixelRun(
  Canvas canvas,
  Rect run,
  Color ink, {
  bool start = false,
  bool end = true,
}) {
  if (run.isEmpty) return;
  final double grain = run.height;
  final Rect solid = Rect.fromLTRB(
    start ? run.left + grain : run.left,
    run.top,
    end ? run.right - grain : run.right,
    run.bottom,
  );
  canvas
    ..save()
    ..clipRect(run, doAntiAlias: false);
  if (solid.width > 0) canvas.drawRect(solid, _pen(ink));
  if (start) {
    paintPixels(
      canvas,
      PixelArt.edge,
      Rect.fromLTWH(run.left, run.top, grain, grain),
      ink,
      mirrored: true,
    );
  }
  if (end) {
    paintPixels(
      canvas,
      PixelArt.edge,
      Rect.fromLTWH(run.right - grain, run.top, grain, grain),
      ink,
    );
  }
  canvas.restore();
}

Paint _pen(Color ink) => Paint()
  ..color = ink
  ..isAntiAlias = false;

/// A mark in squares of [cell] logical pixels.
class PixelMark extends StatelessWidget {
  const PixelMark(this.art, {required this.ink, this.cell = 2, super.key});
  final PixelArt art;
  final Color ink;
  final double cell;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(art.columns * cell, art.rows * cell),
    painter: _MarkPaint(art, ink),
  );
}

class _MarkPaint extends CustomPainter {
  const _MarkPaint(this.art, this.ink);
  final PixelArt art;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) =>
      paintPixels(canvas, art, Offset.zero & size, ink);

  @override
  bool shouldRepaint(_MarkPaint old) => art != old.art || ink != old.ink;
}

/// The bar under the chosen tab.
class PixelRun extends StatelessWidget {
  const PixelRun({required this.ink, super.key});
  final Color ink;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _RunPaint(ink));
}

class _RunPaint extends CustomPainter {
  const _RunPaint(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) =>
      paintPixelRun(canvas, Offset.zero & size, ink, start: true);

  @override
  bool shouldRepaint(_RunPaint old) => ink != old.ink;
}

/// The blocks of the spinner while the block at [lit] leads.
class PixelOrbit extends CustomPainter {
  const PixelOrbit(this.lit, this.ink);
  final int lit;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final double cell = size.shortestSide / PixelArt.orbitSide;
    for (final (int i, (int column, int row)) in PixelArt.orbit.indexed) {
      canvas.drawRect(
        Rect.fromLTWH(column * cell, row * cell, 2 * cell, 2 * cell),
        _pen(ink.withValues(alpha: ink.a * PixelArt.orbitOpacity(i, lit))),
      );
    }
  }

  @override
  bool shouldRepaint(PixelOrbit old) => lit != old.lit || ink != old.ink;
}

/// A block without its corner pixels.
class NotchedBlock extends OutlinedBorder {
  const NotchedBlock(this.notch);
  final double notch;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addPolygon(<Offset>[
        rect.topLeft + Offset(notch, 0),
        rect.topRight + Offset(-notch, 0),
        rect.topRight + Offset(-notch, notch),
        rect.topRight + Offset(0, notch),
        rect.bottomRight + Offset(0, -notch),
        rect.bottomRight + Offset(-notch, -notch),
        rect.bottomRight + Offset(-notch, 0),
        rect.bottomLeft + Offset(notch, 0),
        rect.bottomLeft + Offset(notch, -notch),
        rect.bottomLeft + Offset(0, -notch),
        rect.topLeft + Offset(0, notch),
        rect.topLeft + Offset(notch, notch),
      ], true);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  NotchedBlock copyWith({BorderSide? side}) => this;

  @override
  NotchedBlock scale(double t) => NotchedBlock(notch * t);

  @override
  bool operator ==(Object other) =>
      other is NotchedBlock && other.notch == notch;

  @override
  int get hashCode => notch.hashCode;
}
