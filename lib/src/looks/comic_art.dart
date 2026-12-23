import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/material.dart';

Path inkPath(
  Iterable<(double, double)> points, {
  Offset origin = Offset.zero,
  double scale = 1,
}) => Path()
  ..addPolygon(<Offset>[
    for (final (double x, double y) in points)
      origin + Offset(x * scale, y * scale),
  ], true);

/// The tail of a balloon from foot to foot, with straight sides down to
/// [deep] that cover the line of the balloon.
Path _tailPath(double deep) {
  final [
    (double x0, double y0),
    (double x1, double y1),
    (double x2, double y2),
    (double x3, double y3),
    (double x4, double y4),
  ] = a.ComicPrint.tail;
  return Path()
    ..moveTo(x0, deep)
    ..lineTo(x0, y0)
    ..quadraticBezierTo(x1, y1, x2, y2)
    ..quadraticBezierTo(x3, y3, x4, y4)
    ..lineTo(x4, deep);
}

/// Rows of dots over [area], as wide as the page prints them.
void printDots(
  Canvas canvas,
  Rect area,
  ComicDots dots,
  Color ink, {
  double radius = a.ComicPrint.dotRadius,
}) {
  if (dots == ComicDots.none || area.isEmpty) return;
  const double pitch = a.ComicPrint.pitch, half = pitch / 2;
  final Paint pen = Paint()
    ..color = ink
    ..strokeCap = StrokeCap.round;
  void row(double y, double start, double radius) => canvas.drawPoints(
    PointMode.points,
    <Offset>[
      for (double x = start; x < area.right + radius; x += pitch) Offset(x, y),
    ],
    pen..strokeWidth = 2 * radius,
  );
  if (dots == ComicDots.even) {
    double y = area.top + 1.5;
    for (int i = 0; y < area.bottom + radius; i++, y += half) {
      row(y, area.left + 1.5 + (i.isEven ? 0 : half), radius);
    }
  } else {
    double up = 1;
    for (
      int i = 0;
      up < math.min(a.ComicPrint.rampHeight, area.height);
      i++, up += half
    ) {
      row(
        area.bottom - up,
        area.left + (i.isEven ? half : 0),
        a.ComicPrint.rampRadius(up),
      );
    }
  }
}

/// Paper, dots and ink line of one box.
class InkBox extends Decoration {
  const InkBox({
    required this.fill,
    required this.line,
    this.weight = 2,
    this.edge = ComicEdge.control,
    this.dots = ComicDots.none,
    this.dot = const Color(0x00000000),
    this.radius = 2,
    this.dotRadius = a.ComicPrint.dotRadius,
    this.slip = 0,
    this.paper = const Color(0x00000000),
    this.sides,
  });

  InkBox.of(ComicDecoration box)
    : this(
        fill: Color(box.color!.value),
        line: Color(box.border!.color.value),
        weight: box.border!.width,
        edge: box.edge,
        dots: box.dots,
        dot: Color(box.dot),
        radius: box.edge == ComicEdge.control ? 2 : 0,
      );

  final Color fill, line, dot;
  final double weight, radius, dotRadius;
  final ComicEdge edge;
  final ComicDots dots;

  /// How far the color sits out of register with the line, and the paper that
  /// shows in the gap.
  final double slip;
  final Color paper;

  /// Width of the line on each side, where the pen does not lean as usual.
  final EdgeInsets? sides;

  @override
  EdgeInsets get padding {
    if (sides case final EdgeInsets own) return own;
    if (edge == ComicEdge.none) return EdgeInsets.zero;
    final double heavy = edge == ComicEdge.control && weight > 0
        ? weight + a.ComicPrint.lean
        : weight;
    return EdgeInsets.fromLTRB(weight, weight, heavy, heavy);
  }

  /// Outside of the ink.
  Path shell(Size size) => switch (edge) {
    ComicEdge.panel when weight > 0 => inkPath(
      a.ComicPrint.frame(size.width, size.height, weight),
    ),
    ComicEdge.stamp => inkPath(
      a.ComicPrint.stamp(size.width, size.height, inset: weight / 2),
    ),
    ComicEdge.burst => inkPath(
      a.ComicPrint.burst(),
      origin: size.center(Offset.zero),
      scale: size.shortestSide / 2 - weight,
    ),
    ComicEdge.tail => _tailPath(a.ComicPrint.tailHeight + weight + 2).transform(
      (Matrix4.identity()
            ..translateByDouble(0, size.height - weight, 0, 1)
            ..scaleByDouble(
              a.ComicPrint.quoteTail,
              -a.ComicPrint.quoteTail,
              1,
              1,
            ))
          .storage,
    ),
    _ => Path()..addRRect(_corners(size)),
  };

  RRect _corners(Size size) {
    if (edge == ComicEdge.balloon) {
      final List<Radius> corners = <Radius>[
        for (final double corner in a.ComicPrint.balloon)
          Radius.circular(math.min(corner, size.shortestSide / 2)),
      ];
      return RRect.fromRectAndCorners(
        Offset.zero & size,
        topLeft: corners[0],
        topRight: corners[1],
        bottomRight: corners[2],
        bottomLeft: corners[3],
      );
    }
    return RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(math.min(radius, size.shortestSide / 2)),
    );
  }

  bool get _cut =>
      edge == ComicEdge.stamp ||
      edge == ComicEdge.burst ||
      edge == ComicEdge.tail;

  /// The paper. It ends under the ink, or its color would fringe the line.
  Path sheet(Size size) {
    if (_cut) return shell(size);
    final RRect outer = _corners(size);
    return Path()..addRRect(weight > 0 ? outer.deflate(weight * .7) : outer);
  }

  RRect _inner(Size size) {
    final RRect outer = _corners(size);
    final EdgeInsets side = padding;
    Radius corner(Radius around, double x, double y) =>
        Radius.elliptical(math.max(0, around.x - x), math.max(0, around.y - y));
    return RRect.fromRectAndCorners(
      side.deflateRect(Offset.zero & size),
      topLeft: corner(outer.tlRadius, side.left, side.top),
      topRight: corner(outer.trRadius, side.right, side.top),
      bottomLeft: corner(outer.blRadius, side.left, side.bottom),
      bottomRight: corner(outer.brRadius, side.right, side.bottom),
    );
  }

  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    // The feet of a tail end where the line of the balloon starts.
    if (edge == ComicEdge.tail) {
      canvas.clipRect(Rect.fromLTRB(0, -.5, size.width, size.height));
    }
    paintPaper(canvas, size);
    paintDots(canvas, size);
    paintLine(canvas, size);
    canvas.restore();
  }

  void paintPaper(Canvas canvas, Size size) {
    final Path paperPath = sheet(size);
    if (slip > 0) {
      final Rect bounds = Offset.zero & size;
      canvas
        ..drawRRect(
          _corners(size).shift(Offset(slip, slip)),
          Paint()..color = fill,
        )
        ..drawPath(paperPath, Paint()..color = paper)
        ..save()
        ..clipPath(paperPath)
        ..drawRect(
          bounds.shift(Offset(slip + weight - 1, slip + weight - 1)),
          Paint()..color = fill,
        )
        ..restore();
    } else {
      canvas.drawPath(paperPath, Paint()..color = fill);
    }
  }

  void paintDots(Canvas canvas, Size size) {
    if (dots == ComicDots.none) return;
    canvas
      ..save()
      ..clipPath(_cut ? sheet(size) : (Path()..addRRect(_inner(size))));
    printDots(
      canvas,
      padding.deflateRect(Offset.zero & size),
      dots,
      dot,
      radius: dotRadius,
    );
    canvas.restore();
  }

  void paintLine(Canvas canvas, Size size) {
    if (weight <= 0 || edge == ComicEdge.none) return;
    final Paint pen = Paint()..color = line;
    if (_cut) {
      canvas.drawPath(
        shell(size),
        pen
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = weight,
      );
      return;
    }
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addPath(shell(size), Offset.zero)
        ..addRRect(_inner(size)),
      pen,
    );
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _InkPainter(this);

  InkBox _toward(InkBox other, double t) {
    final InkBox near = t < .5 ? this : other;
    return InkBox(
      fill: Color.lerp(fill, other.fill, t)!,
      line: Color.lerp(line, other.line, t)!,
      dot: near.dot,
      sides: near.sides,
      paper: near.paper,
      weight: near.weight,
      radius: near.radius,
      edge: near.edge,
      dots: near.dots,
      dotRadius: near.dotRadius,
      slip: slip + (other.slip - slip) * t,
    );
  }

  @override
  Decoration? lerpFrom(Decoration? from, double t) =>
      from is InkBox ? from._toward(this, t) : super.lerpFrom(from, t);

  @override
  bool operator ==(Object other) =>
      other is InkBox &&
      other.fill == fill &&
      other.line == line &&
      other.dot == dot &&
      other.weight == weight &&
      other.radius == radius &&
      other.edge == edge &&
      other.dots == dots &&
      other.dotRadius == dotRadius &&
      other.slip == slip &&
      other.sides == sides &&
      other.paper == paper;

  @override
  int get hashCode => Object.hash(
    fill,
    line,
    dot,
    weight,
    radius,
    edge,
    dots,
    dotRadius,
    slip,
    sides,
    paper,
  );
}

class _InkPainter extends BoxPainter {
  const _InkPainter(this.box);
  final InkBox box;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    box.paint(canvas, configuration.size!);
    canvas.restore();
  }
}

/// An [InkBox] as the outline of a [Paper], which paints the fill.
class InkArt extends EdgeArt {
  const InkArt(this.box);
  final InkBox box;

  @override
  EdgeInsets get insets => box.padding;

  @override
  Path sheet(Size size) => box.sheet(size);

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) => box
    ..paintDots(canvas, size)
    ..paintLine(canvas, size);

  @override
  bool operator ==(Object other) => other is InkArt && other.box == box;

  @override
  int get hashCode => box.hashCode;
}

/// A drawing around a point, in units of its radius.
class InkMark extends CustomPainter {
  const InkMark(
    this.shapes, {
    required this.fill,
    this.first,
    this.line,
    this.weight = 1.5,
    this.turn = 0,
  });

  /// A burst with an ink line.
  InkMark.burst({
    required Color fill,
    required Color line,
    double weight = 1.5,
    double turn = 0,
    int points = 12,
    double inner = .68,
  }) : this(
         <List<(double, double)>>[
           a.ComicPrint.burst(points: points, inner: inner),
         ],
         fill: fill,
         line: line,
         weight: weight,
         turn: turn,
       );

  final List<List<(double, double)>> shapes;
  final Color fill;

  /// Ink of the first shape, when it stands out from the others.
  final Color? first, line;
  final double weight, turn;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(turn);
    final double scale = size.shortestSide / 2 - (line == null ? 0 : weight);
    for (final (int i, List<(double, double)> shape) in shapes.indexed) {
      final Path path = inkPath(shape, scale: scale);
      canvas.drawPath(path, Paint()..color = i == 0 ? first ?? fill : fill);
      if (line != null) {
        canvas.drawPath(
          path,
          Paint()
            ..color = line!
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = weight,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(InkMark old) =>
      fill != old.fill ||
      first != old.first ||
      line != old.line ||
      weight != old.weight ||
      turn != old.turn ||
      shapes.length != old.shapes.length;
}

/// The tail of a balloon. It covers the line between its feet and points at
/// the middle of its speaker.
class BalloonTail extends CustomPainter {
  const BalloonTail(this.speaker, this.fill, this.ink);

  /// Place of the speaker relative to the balloon, once both are laid out.
  final ValueGetter<Rect?> speaker;
  final Color fill, ink;

  /// Room between the speaker and the balloon.
  static const double gap = a.ComicPrint.tailHeight + 2;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect? from = speaker();
    if (from == null) return;
    const double width = a.ComicPrint.tailWidth,
        depth = a.ComicPrint.tailHeight;
    double along(double start, double length) {
      const double corner = 14;
      final double end = length - corner - width;
      return end < corner ? (length - width) / 2 : start.clamp(corner, end);
    }

    final double across = along(from.center.dx - 2, size.width);
    final double down = along(from.center.dy - width / 2, size.height);
    canvas.save();
    // The heavy sides of the balloon have a wider line to cover.
    double line = 2;
    if (from.bottom <= 0) {
      canvas.translate(across, 0);
    } else if (from.top >= size.height) {
      line = 3;
      canvas
        ..translate(across, size.height)
        ..scale(1, -1);
    } else if (from.right <= 0) {
      canvas
        ..translate(0, down + width)
        ..rotate(-math.pi / 2);
    } else if (from.left >= size.width) {
      line = 3;
      canvas
        ..translate(size.width, down)
        ..rotate(math.pi / 2);
    } else {
      canvas.restore();
      return;
    }
    final Path path = _tailPath(depth + line + 2);
    canvas
      ..translate(0, -depth)
      ..clipRect(Rect.fromLTRB(-2, -2, width + 2, depth + line))
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(BalloonTail old) =>
      speaker != old.speaker || fill != old.fill || ink != old.ink;
}

/// Stars of a rating.
class StarRow extends CustomPainter {
  const StarRow(this.stars, this.on, this.off, this.line);
  final InkStars stars;
  final Color on, off, line;

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < stars.count; i++) {
      canvas
        ..save()
        ..translate(i * stars.cell, 0);
      InkMark(
        <List<(double, double)>>[InkStars.outline],
        fill: i < stars.filled ? on : off,
        line: line,
      ).paint(canvas, Size.square(stars.cell));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(StarRow old) =>
      stars.count != old.stars.count ||
      stars.filled != old.stars.filled ||
      stars.cell != old.stars.cell ||
      on != old.on ||
      off != old.off ||
      line != old.line;
}

Widget inkStars(InkStars stars, a.ArcaneTheme theme) {
  final a.ComicPrint print = a.ComicPrint.of(theme)!;
  return Semantics(
    image: stars.label.isNotEmpty,
    label: stars.label.isEmpty ? null : stars.label,
    child: CustomPaint(
      painter: StarRow(
        stars,
        Color(print.palette.warning),
        Color(print.palette.card),
        Color(print.line),
      ),
      size: Size(stars.count * stars.cell, stars.cell),
    ),
  );
}

/// The chosen tab of a strip.
class ComicTab extends CustomPainter {
  const ComicTab({required this.fill, required this.line, required this.dot});
  final Color fill, line, dot;

  @override
  void paint(Canvas canvas, Size size) {
    final (:List<(double, double)> outside, :List<(double, double)> inside) =
        a.ComicPrint.tab(size.width, size.height);
    final Path sheet = inkPath(inside);
    canvas
      ..drawPath(
        inkPath(<(double, double)>[...outside, ...inside.reversed]),
        Paint()..color = line,
      )
      ..drawPath(sheet, Paint()..color = fill)
      ..save()
      ..clipPath(sheet);
    printDots(canvas, Offset.zero & size, ComicDots.rising, dot);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ComicTab old) =>
      fill != old.fill || line != old.line || dot != old.dot;
}

/// A rule that thins out towards its end.
class TaperedRule extends CustomPainter {
  const TaperedRule(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    inkPath(<(double, double)>[
      (0, 0),
      (size.width, size.height * .4),
      (size.width, size.height * .65),
      (0, size.height),
    ]),
    Paint()..color = ink,
  );

  @override
  bool shouldRepaint(TaperedRule old) => ink != old.ink;
}

/// A short heading in a narration box, set at a slight angle.
class CaptionTag extends StatelessWidget {
  const CaptionTag({
    required this.print,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
    this.weight = 1.5,
    super.key,
  });

  final a.ComicPrint print;
  final EdgeInsets padding;
  final double weight;
  final Widget child;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -math.pi / 180,
    child: DecoratedBox(
      decoration: InkBox.of(ComicDecoration.caption(print, weight: weight)),
      child: Padding(
        padding:
            padding +
            EdgeInsets.fromLTRB(weight, weight, weight + 1, weight + 1),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: Color(print.captionInk)),
          child: child,
        ),
      ),
    ),
  );
}

/// Dotted color that ends in a slanted ink line.
class ComicFill extends CustomPainter {
  const ComicFill(
    this.fill,
    this.line, {
    this.from = 0,
    this.to = 1,
    this.dotRadius = a.ComicPrint.dotRadius,
    this.rtl = false,
  });
  final Color fill, line;
  final double from, to, dotRadius;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size track) {
    final double start = track.width * from, end = track.width * to;
    if (end <= start || track.height <= 0) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & track);
    if (rtl) {
      canvas
        ..translate(track.width, 0)
        ..scale(-1, 1);
    }
    canvas.clipRect(Rect.fromLTRB(start, 0, end, track.height));
    final bool open = to < 1;
    // The cut leans by fifteen degrees.
    final double slope = track.height * .268;
    final double foot = open ? end - 6.2 : end;
    final double head = open ? foot + slope : end;
    final Path color = inkPath(<(double, double)>[
      (start, 0),
      (head, 0),
      (foot, track.height),
      (start, track.height),
    ]);
    canvas
      ..save()
      ..clipPath(color)
      ..drawPaint(Paint()..color = fill);
    printDots(
      canvas,
      Rect.fromLTRB(start, 0, end, track.height),
      ComicDots.even,
      const Color(a.ComicPrint.overprint),
      radius: dotRadius,
    );
    canvas.restore();
    if (open) {
      canvas.drawPath(
        inkPath(<(double, double)>[
          (head - 2.6, 0),
          (head, 0),
          (foot, track.height),
          (foot - 2.6, track.height),
        ]),
        Paint()..color = line,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ComicFill old) =>
      fill != old.fill ||
      line != old.line ||
      from != old.from ||
      to != old.to ||
      dotRadius != old.dotRadius ||
      rtl != old.rtl;
}

/// A ring of dotted color between two ink circles.
class ComicRing extends CustomPainter {
  const ComicRing({
    required this.value,
    required this.stroke,
    required this.fill,
    required this.track,
    required this.line,
  });
  final double value, stroke;
  final Color fill, track, line;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    final Offset middle = bounds.center;
    final double radius = size.shortestSide / 2;
    final Path ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(bounds)
      ..addOval(bounds.deflate(stroke));
    canvas
      ..save()
      ..clipPath(ring)
      ..drawPaint(Paint()..color = track);
    final double sweep = 2 * math.pi * value.clamp(0.0, 1.0);
    if (sweep > 0) {
      canvas
        ..save()
        ..clipPath(
          value >= 1
              ? (Path()..addRect(bounds))
              : (Path()
                  ..moveTo(middle.dx, middle.dy)
                  ..arcTo(bounds, -math.pi / 2, sweep, false)
                  ..close()),
        )
        ..drawPaint(Paint()..color = fill);
      printDots(
        canvas,
        bounds,
        ComicDots.even,
        const Color(a.ComicPrint.overprint),
      );
      canvas.restore();
    }
    final Paint pen = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (value > 0 && value < 1) {
      for (final double angle in <double>[0, sweep]) {
        final Offset ray = Offset(math.sin(angle), -math.cos(angle));
        canvas.drawLine(
          middle + ray * (radius - stroke),
          middle + ray * radius,
          pen,
        );
      }
    }
    canvas.restore();
    canvas
      ..drawOval(bounds.deflate(1), pen)
      ..drawOval(bounds.deflate(stroke - 1), pen);
  }

  @override
  bool shouldRepaint(ComicRing old) =>
      value != old.value ||
      stroke != old.stroke ||
      fill != old.fill ||
      track != old.track ||
      line != old.line;
}

/// Shock lines that jump around the circle in ten steps.
class ComicRays extends CustomPainter {
  const ComicRays(this.angle, this.line, this.first) : super(repaint: angle);
  final ValueNotifier<double> angle;
  final Color line, first;

  @override
  void paint(Canvas canvas, Size size) {
    const double step = math.pi / 5;
    InkMark(
      a.ComicPrint.rays(),
      fill: line,
      first: first,
      turn: (angle.value / step).floor() * step,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(ComicRays old) =>
      angle != old.angle || line != old.line || first != old.first;
}

/// The empty part of a scrollbar.
class DottedStrip extends CustomPainter {
  const DottedStrip({
    required this.paper,
    required this.dot,
    required this.line,
  });
  final Color paper, dot, line;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect area = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(area)
      ..drawRect(area, Paint()..color = paper);
    printDots(canvas, area, ComicDots.even, dot, radius: .9);
    canvas
      ..restore()
      ..drawRect(
        area.deflate(.5),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke,
      );
  }

  @override
  bool shouldRepaint(DottedStrip old) =>
      paper != old.paper || dot != old.dot || line != old.line;
}
