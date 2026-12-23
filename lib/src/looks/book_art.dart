import 'dart:math' as math;

import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Drawings of the printed reference book.

/// Move to a whole pixel. A centered dialog stands between two of them, where
/// a pair of hairlines would run together.
void _snap(Canvas canvas) {
  final double top = canvas.getTransform()[13];
  canvas.translate(0, top.roundToDouble() - top);
}

/// The rules of a running head: two hairlines with a gap of the same weight.
class DoubleRule extends LeafRenderObjectWidget {
  const DoubleRule(this.ink, {super.key});
  final Color ink;

  @override
  RenderDoubleRule createRenderObject(BuildContext context) => RenderDoubleRule(
    ink,
    MediaQuery.devicePixelRatioOf(context),
    ModalRoute.of(context)?.animation,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderDoubleRule renderObject,
  ) => renderObject
    ..ink = ink
    ..density = MediaQuery.devicePixelRatioOf(context)
    ..entrance = ModalRoute.of(context)?.animation;
}

/// Finds its place on the screen, since a layer in between can hold the half
/// pixel of a centered dialog.
class RenderDoubleRule extends RenderBox {
  RenderDoubleRule(this._ink, this._density, this._entrance);

  Color _ink;
  set ink(Color value) {
    if (value == _ink) return;
    _ink = value;
    markNeedsPaint();
  }

  double _density;
  set density(double value) {
    if (value == _density) return;
    _density = value;
    markNeedsPaint();
  }

  /// The route may move the page into place without painting it again.
  Animation<double>? _entrance;
  set entrance(Animation<double>? value) {
    if (value == _entrance) return;
    _entrance?.removeStatusListener(_settle);
    _entrance = value;
    if (attached) _entrance?.addStatusListener(_settle);
  }

  void _settle(AnimationStatus status) {
    if (status.isCompleted) markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _entrance?.addStatusListener(_settle);
  }

  @override
  void detach() {
    _entrance?.removeStatusListener(_settle);
    super.detach();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size(constraints.maxWidth, 3));

  @override
  void performLayout() => size = computeDryLayout(constraints);

  @override
  void paint(PaintingContext context, Offset offset) {
    final double top = localToGlobal(Offset.zero).dy * _density;
    final double line = math.max(1, _density.floorToDouble()) / _density;
    final double y = offset.dy + (top.roundToDouble() - top) / _density;
    final Paint pen = Paint()..color = _ink;
    context.canvas
      ..drawRect(Rect.fromLTWH(offset.dx, y, size.width, line), pen)
      ..drawRect(Rect.fromLTWH(offset.dx, y + 2 * line, size.width, line), pen);
  }
}

/// The frame of a sheet that floats, with the rules of a running head on top.
class RunningEdge extends EdgeArt {
  const RunningEdge(this.line, this.ink);
  final Color line, ink;

  @override
  EdgeInsets get insets => const EdgeInsets.fromLTRB(1, 3, 1, 1);

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) {
    final double w = size.width, h = size.height;
    final Paint pen = Paint()..color = line;
    canvas.save();
    _snap(canvas);
    canvas
      ..drawRect(Rect.fromLTWH(0, 3, 1, h - 3), pen)
      ..drawRect(Rect.fromLTWH(w - 1, 3, 1, h - 3), pen)
      ..drawRect(Rect.fromLTWH(1, h - 1, w - 2, 1), pen)
      ..drawRect(Rect.fromLTWH(0, 0, w, 1), pen..color = ink)
      ..drawRect(Rect.fromLTWH(0, 2, w, 1), pen)
      ..restore();
  }

  @override
  bool operator ==(Object other) =>
      other is RunningEdge && other.line == line && other.ink == ink;

  @override
  int get hashCode => Object.hash(line, ink);
}

/// The heavy rules that open and close a ledger.
class LedgerEdge extends EdgeArt {
  const LedgerEdge(this.ink);
  final Color ink;

  @override
  EdgeInsets get insets => const EdgeInsets.symmetric(vertical: 2);

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) {
    final Paint pen = Paint()..color = ink;
    canvas
      ..drawRect(Rect.fromLTWH(0, 0, size.width, 2), pen)
      ..drawRect(Rect.fromLTWH(0, size.height - 2, size.width, 2), pen);
  }

  @override
  bool operator ==(Object other) => other is LedgerEdge && other.ink == ink;

  @override
  int get hashCode => ink.hashCode;
}

/// Writing lines that move with the text on them. The margin above the first
/// line stays free.
class RuledSheet extends CustomPainter {
  const RuledSheet(
    this.ink, {
    required this.top,
    required this.line,
    required this.scrolled,
  });
  final Color ink;
  final double top, line, scrolled;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint pen = Paint()..color = ink;
    double y = top + line - scrolled % line;
    if (y - line > top) y -= line;
    for (; y < size.height - 2; y += line) {
      canvas.drawRect(Rect.fromLTWH(1, y - 1, size.width - 2, 1), pen);
    }
  }

  @override
  bool shouldRepaint(RuledSheet old) =>
      old.ink != ink ||
      old.top != top ||
      old.line != line ||
      old.scrolled != scrolled;
}

/// The shade a letterpress leaves inside the edge of a pressed block, and the
/// hairline cut into its face.
class PressedBlock extends CustomPainter {
  const PressedBlock({this.inlay, this.inset = 3, this.held = false});
  final Color? inlay;

  /// Distance of the hairline from the outside of the block.
  final double inset;
  final bool held;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = Offset.zero & size;
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    if (inlay case final Color ink) {
      canvas.drawRect(box.deflate(inset + .5), line..color = ink);
    }
    if (!held) return;
    canvas
      ..save()
      ..clipRect(box)
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(box.inflate(8))
          ..addRect(box.translate(0, 2)),
        Paint()
          ..color = const Color(0x57000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      )
      ..restore()
      ..drawRect(box.deflate(.5), line..color = const Color(0x29000000));
  }

  @override
  bool shouldRepaint(PressedBlock old) =>
      old.inlay != inlay || old.inset != inset || old.held != held;
}

/// A slip of paper that can be pressed in. Slips in a joined row overlap by
/// the width of their outline, so two neighbors share one line.
class PaperSlip extends CustomPainter {
  const PaperSlip({
    required this.fill,
    required this.line,
    required this.joined,
    required this.held,
    required this.rtl,
    this.shared,
  });
  final Color fill, line;

  /// Ink of the start edge when it belongs to the slip before.
  final Color? shared;
  final bool joined, held, rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final double lap = joined ? 1 : 0;
    final Size slip = Size(size.width + lap, size.height + lap);
    final Rect box = Offset.zero & slip;
    canvas
      ..save()
      ..translate(rtl ? -lap : 0, 0)
      ..drawRect(box, Paint()..color = fill)
      ..drawRect(
        box.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = line,
      );
    if (shared case final Color ink) {
      canvas.drawRect(
        Rect.fromLTWH(rtl ? slip.width - 1 : 0, 0, 1, slip.height),
        Paint()..color = ink,
      );
    }
    PressedBlock(held: held).paint(canvas, slip);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PaperSlip old) =>
      old.fill != fill ||
      old.line != line ||
      old.shared != shared ||
      old.joined != joined ||
      old.held != held ||
      old.rtl != rtl;
}

/// A pen stroke that starts low in the box and leaves it at the top.
class PenTick extends StatelessWidget {
  const PenTick(this.size, this.ink, {super.key});
  final double size;
  final Color ink;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _PenPaint(ink));
}

class _PenPaint extends CustomPainter {
  const _PenPaint(this.ink);
  final Color ink;

  static final Path _stroke = Path()
    ..moveTo(1.8, 12.4)
    ..cubicTo(4, 11, 6, 12.6, 8.2, 16.8)
    ..cubicTo(11.6, 9.6, 16, 4.4, 22.6, .6)
    ..cubicTo(17.2, 7, 13, 13.4, 9.8, 21.2)
    ..cubicTo(8.8, 23, 7.4, 23, 6.6, 21.4)
    ..cubicTo(5, 17.4, 3.8, 15, 1.8, 12.4)
    ..close();

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..scale(size.shortestSide / 24)
    ..drawPath(_stroke, Paint()..color = ink);

  @override
  bool shouldRepaint(_PenPaint old) => old.ink != ink;
}

/// A slot of two cells. The inked cell carries the tick, the other one a grip.
class TwoCellSwitch extends StatelessWidget {
  const TwoCellSwitch({
    required this.side,
    required this.on,
    required this.ink,
    required this.tick,
    required this.edge,
    required this.line,
    required this.paper,
    required this.rest,
    this.width = 1,
    super.key,
  });

  /// Side of the check box that belongs to the same size.
  final double side, width;
  final bool on;

  /// [line] is the outline and [edge] the rule between the cells.
  final Color ink, tick, edge, line, paper, rest;

  @override
  Widget build(BuildContext context) => Container(
    width: side * 2 + 10,
    height: side + 6,
    decoration: BoxDecoration(color: paper),
    foregroundDecoration: BoxDecoration(
      border: Border.all(width: width, color: line),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Container(width: 1, color: edge),
        Align(
          alignment: on
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Container(
            width: side + 4,
            height: side + 4,
            margin: const EdgeInsets.all(1),
            alignment: Alignment.center,
            color: on ? ink : rest,
            child: on
                ? PenTick((side + 4) * .62, tick)
                : Container(width: 1, height: (side + 4) * .45, color: edge),
          ),
        ),
      ],
    ),
  );
}

/// The brass pointer of a rule, which ends in a point over its scale.
class PointerThumb extends CustomPainter {
  const PointerThumb({required this.fill, required this.paper});
  final Color fill, paper;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height, tip = h - w / 2;
    final Path shape = Path()
      ..moveTo(.5, .5)
      ..lineTo(w - .5, .5)
      ..lineTo(w - .5, tip)
      ..lineTo(w / 2, h - .7)
      ..lineTo(.5, tip)
      ..close();
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas
      ..drawPath(shape, Paint()..color = fill)
      ..drawPath(shape, line..color = paper)
      ..drawLine(
        Offset(w / 2, 4),
        Offset(w / 2, tip - 1),
        line..color = Color.lerp(fill, paper, .55)!,
      );
  }

  @override
  bool shouldRepaint(PointerThumb old) =>
      old.fill != fill || old.paper != paper;
}

/// A ribbon along the reading direction. Its far end is notched, and with
/// [loose] the near end as well.
Path ribbonRun(Size size, {bool loose = false}) {
  final double w = size.width, h = size.height;
  final double notch = math.min(7, w / 2);
  return Path()
    ..moveTo(0, 0)
    ..lineTo(w, 0)
    ..lineTo(w - notch, h / 2)
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..lineTo(loose ? notch : 0, h / 2)
    ..close();
}

/// A bookmark that hangs from the top edge of the page it marks.
class RibbonMark extends StatelessWidget {
  const RibbonMark({
    required this.width,
    required this.height,
    required this.ink,
    super.key,
  });
  final double width, height;
  final Color ink;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(width, height), painter: _RibbonPaint(ink));
}

class _RibbonPaint extends CustomPainter {
  const _RibbonPaint(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 4)
      ..lineTo(0, size.height)
      ..close(),
    Paint()..color = ink,
  );

  @override
  bool shouldRepaint(_RibbonPaint old) => old.ink != ink;
}

/// Three lozenges that take ink one after the other. [turn] runs from 0 to
/// 2 pi, and the first one stays inked while [moving] is false.
class LozengeSpinner extends CustomPainter {
  const LozengeSpinner(this.ink, this.turn, {required this.moving})
    : super(repaint: turn);
  final Color ink;
  final ValueNotifier<double> turn;
  final bool moving;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = size.width * .24;
    final Paint pen = Paint();
    for (int i = 0; i < 3; i++) {
      final double phase = (turn.value / (2 * math.pi) - i / 6) % 1;
      final double wet = !moving
          ? (i == 0 ? 1 : 0)
          : (phase < .2 ? phase / .2 : (.6 - phase) / .2).clamp(0, 1);
      final Rect box = Rect.fromCircle(center: Offset.zero, radius: side / 2);
      canvas
        ..save()
        ..translate(size.width * (i * 2 + 1) / 6, size.height / 2)
        ..rotate(math.pi / 4)
        ..drawRect(
          box,
          pen
            ..style = PaintingStyle.fill
            ..color = ink.withValues(alpha: ink.a * wet),
        )
        ..drawRect(
          box.deflate(.5),
          pen
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = ink,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(LozengeSpinner old) =>
      old.ink != ink || old.turn != turn || old.moving != moving;
}

/// An index tab. The current one stands on its sheet with an open foot and
/// carries the bookmark. The others rest on the rule in [foot].
class IndexTab extends CustomPainter {
  const IndexTab({
    required this.fill,
    required this.line,
    required this.rtl,
    this.foot,
    this.ribbon,
    this.ribbonLength = 19,
    this.held = false,
  });
  final Color fill, line;
  final Color? foot, ribbon;
  final double ribbonLength;
  final bool rtl, held;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    // The open foot reaches over the rule when the row lands between pixels.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, foot == null ? h + .5 : h),
      Paint()..color = fill,
    );
    if (held) const PressedBlock(held: true).paint(canvas, size);
    canvas.drawPath(
      Path()
        ..moveTo(.5, h)
        ..lineTo(.5, .5)
        ..lineTo(w - .5, .5)
        ..lineTo(w - .5, h),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = line,
    );
    if (foot case final Color ink) {
      canvas.drawRect(Rect.fromLTWH(0, h - 1, w, 1), Paint()..color = ink);
    }
    if (ribbon case final Color ink) {
      canvas
        ..save()
        ..translate(rtl ? 6 : w - 14, -3);
      _RibbonPaint(ink).paint(canvas, Size(8, ribbonLength));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(IndexTab old) =>
      old.fill != fill ||
      old.line != line ||
      old.foot != foot ||
      old.ribbon != ribbon ||
      old.ribbonLength != ribbonLength ||
      old.rtl != rtl ||
      old.held != held;
}

/// The rule that a row of index tabs stands on.
Widget indexTabStrip(Color rule, Widget tabs) => SizedBox(
  width: double.infinity,
  child: CustomPaint(painter: _TabRule(rule), child: tabs),
);

/// The sheet under the tabs. [indexTabStrip] draws its top edge.
Widget indexTabSheet(Color fill, Color rule, Widget child) => Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: fill,
    border: Border(
      left: BorderSide(color: rule),
      right: BorderSide(color: rule),
      bottom: BorderSide(color: rule),
    ),
  ),
  child: child,
);

class _TabRule extends CustomPainter {
  const _TabRule(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTWH(0, size.height - 1, size.width, 1),
    Paint()..color = ink,
  );

  @override
  bool shouldRepaint(_TabRule old) => old.ink != ink;
}
