import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui_flutter/src/bars.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/rules.dart';
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

TextStyle _type(
  MeterFace f,
  double size,
  double height, {
  int? color,
  FontWeight weight = FontWeight.w400,
  double tracking = 0,
}) => TextStyle(
  fontFamily: f.font,
  fontFamilyFallback: faceFallback(f.font),
  leadingDistribution: faceLeading(f.font),
  fontSize: size,
  height: height,
  color: Color(color ?? f.p.foreground),
  fontWeight: weight,
  letterSpacing: tracking,
  fontFeatures: f.book ? const [FontFeature.tabularFigures()] : null,
);

Widget meterBar(MeterBar bar) {
  final f = bar.face;
  final Widget surface;
  if (f.ascii) {
    surface = _CellMeter(
      f,
      (int columns) => MeterFace.blocks(bar.value, columns),
      suffix: bar.showValue ? bar.percentage.padLeft(5) : '',
    );
  } else {
    surface = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        f.classic
            ? _blockTrack(f, amount: bar.value)
            : _barTrack(f, 0, bar.value),
        if (bar.showValue)
          Padding(
            padding: EdgeInsets.only(top: f.classic || f.studio ? 4 : 8),
            child: WholePixels.words(
              Text(
                bar.percentage,
                textAlign: TextAlign.end,
                style:
                    _type(
                      f,
                      f.classic || f.brutal
                          ? 14
                          : f.book || f.comic
                          ? 13
                          : 12,
                      f.line,
                      color:
                          f.simple || f.neon || f.book || f.arcane || f.studio
                          ? f.p.mutedForeground
                          : null,
                      weight: f.bold || f.neon
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ).copyWith(
                      fontFamily: f.valueFont,
                      fontFamilyFallback: faceFallback(f.valueFont),
                    ),
              ),
            ),
          ),
      ],
    );
  }
  return Semantics(
    label: bar.label,
    value: bar.percentage,
    excludeSemantics: true,
    child: surface,
  );
}

/// The frame of [meterBar] with a run between [from] and [to] of its track.
Widget busyMeter(MeterFace f, double from, double to) =>
    _barTrack(f, from, to, loose: true);

/// A character meter whose run stands at [at] of its way across.
Widget busyCells(MeterFace f, double at) => _CellMeter(f, (int columns) {
  const String run = '▒██████▒';
  if (columns <= run.length) return run.substring(0, columns);
  final int start = ((columns - run.length) * at).round();
  return '░' * start + run + '░' * (columns - run.length - start);
});

/// Brackets around as many whole cells as the column has room for.
class _CellMeter extends StatelessWidget {
  const _CellMeter(this.f, this.cells, {this.suffix = ''});
  final MeterFace f;
  final String Function(int columns) cells;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final double size = MediaQuery.textScalerOf(context).scale(f.textSize);
    return LimitedBox(
      maxWidth: 240,
      child: SizedBox(
        width: double.infinity,
        height: size * f.line,
        child: CustomPaint(
          painter: _CellMeterPaint(
            this,
            _type(f, size, f.line, color: f.ink),
            Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _CellMeterPaint extends CustomPainter {
  const _CellMeterPaint(this.meter, this.style, this.rtl);
  final _CellMeter meter;
  final TextStyle style;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final double cell = style.fontSize! * .60205;
    final int columns = math.max(
      1,
      (size.width / cell + .01).floor() - 2 - meter.suffix.length,
    );
    final String run = meter.cells(columns);
    final TextPainter pen = TextPainter(
      textDirection: TextDirection.ltr,
      maxLines: 1,
      text: TextSpan(
        style: style,
        text: rtl
            ? '${meter.suffix.trim().padRight(meter.suffix.length)}'
                  '[${run.split('').reversed.join()}]'
            : '[$run]${meter.suffix}',
      ),
    )..layout();
    pen.paint(canvas, Offset(rtl ? size.width - pen.width : 0, 0));
    pen.dispose();
  }

  @override
  bool shouldRepaint(_CellMeterPaint old) =>
      old.style != style || old.rtl != rtl || old.meter != meter;
}

/// A ruler with work in progress and no motion.
Widget restingMeter(MeterFace f) => _ruler(f, 0, 1, every: 2);

/// Work of unknown length in the Studio family: blocks across the whole track,
/// which have no end that reads as a value and nothing that moves.
Widget blockedMeter(MeterFace f) =>
    CustomPaint(size: Size(double.infinity, f.barHeight), painter: _Hatch(f));

class _Hatch extends CustomPainter {
  const _Hatch(this.f);
  final MeterFace f;

  @override
  void paint(Canvas canvas, Size size) {
    final PixelGrid grid = PixelGrid(canvas);
    canvas
      ..clipRRect(
        RRect.fromRectAndRadius(
          grid.frame(Offset.zero & size),
          Radius.circular(f.barRadius),
        ),
      )
      ..drawColor(Color(f.barTrack), BlendMode.srcOver);
    final Paint paint = Paint()..color = Color(f.ink);
    for (double x = 0; x < size.width; x += 24) {
      canvas.drawRect(grid.frame(Rect.fromLTWH(x, 0, 12, size.height)), paint);
    }
  }

  @override
  bool shouldRepaint(_Hatch old) => f != old.f;
}

Widget _ruler(MeterFace f, double from, double to, {int every = 1}) => Builder(
  builder: (BuildContext context) => CustomPaint(
    size: Size(double.infinity, f.barHeight),
    painter: Ruler(
      f,
      from,
      to,
      every: every,
      rtl: Directionality.of(context) == TextDirection.rtl,
    ),
  ),
);

Widget _barTrack(MeterFace f, double from, double to, {bool loose = false}) {
  if (f.minimal) return _ruler(f, from, to);
  if (f.studio) {
    return Builder(
      builder: (BuildContext context) => CustomPaint(
        size: Size(double.infinity, f.barHeight),
        painter: LevelPaint(
          from,
          to,
          Color(f.ink),
          Color(f.barTrack),
          f.barRadius,
          Directionality.of(context) == TextDirection.rtl,
          hairline: true,
        ),
      ),
    );
  }
  return Container(
    height: f.barHeight,
    clipBehavior: f.comic ? Clip.none : Clip.hardEdge,
    padding: f.neon
        ? const EdgeInsets.all(2)
        : f.book
        ? const EdgeInsets.symmetric(vertical: 1)
        : null,
    decoration: f.comic
        ? InkBox(
            fill: Color(f.barTrack),
            line: Color(f.edge),
            weight: f.barStroke,
            dots: ComicDots.even,
            dot: Color(f.inks.grain),
            dotRadius: .8,
          )
        : BoxDecoration(
            color: Color(f.barTrack),
            borderRadius: f.barRadius > 0
                ? BorderRadius.circular(f.barRadius)
                : null,
            boxShadow: f.shadow == 0
                ? null
                : <BoxShadow>[
                    BoxShadow(
                      color: Color(f.edge),
                      offset: Offset(f.shadow, f.shadow),
                    ),
                  ],
            border: f.book
                ? Border.symmetric(
                    horizontal: BorderSide(color: Color(f.p.input)),
                  )
                : f.barStroke > 0
                ? Border.all(
                    color: Color(f.neon ? f.glass.border : f.edge),
                    width: f.barStroke,
                  )
                : null,
          ),
    child: SizedBox.expand(
      child: Builder(
        builder: (BuildContext context) {
          final bool rtl = Directionality.of(context) == TextDirection.rtl;
          return CustomPaint(
            painter: f.comic
                ? ComicFill(
                    Color(f.ink),
                    Color(f.edge),
                    from: from,
                    to: to,
                    rtl: rtl,
                  )
                : f.neon
                ? SegmentRow(f, from, to, rtl: rtl)
                : _BarFill(f, from, to, rtl, loose: loose),
          );
        },
      ),
    ),
  );
}

/// Whole blocks in a pane, up to [amount], or a run of them that is [march]
/// of the way through its march. Without either the run rests at the start.
Widget _blockTrack(MeterFace f, {double? amount, double? march}) => CustomPaint(
  foregroundPainter: ClassicBevel(f.p, ClassicEdge.pane),
  child: Container(
    height: f.barHeight,
    padding: const EdgeInsets.all(2),
    color: Color(f.barTrack),
    child: Builder(
      builder: (BuildContext context) => CustomPaint(
        size: Size.infinite,
        painter: _Blocks(
          f,
          amount: amount,
          march: march,
          rtl: Directionality.of(context) == TextDirection.rtl,
        ),
      ),
    ),
  ),
);

/// The busy bar of the Windows family, which steps from block to block.
Widget marchingMeter(MeterFace f, double? march) =>
    _blockTrack(f, march: march);

class _Blocks extends CustomPainter {
  const _Blocks(this.f, {required this.rtl, this.amount, this.march});
  final MeterFace f;
  final double? amount, march;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final double pitch = f.blockPitch;
    final int first = switch (march) {
      final double at => (at * marchSteps(f, size.width)).floor() - marchBlocks,
      null => 0,
    };
    final int last = switch (amount) {
      final double share => (share.clamp(0, 1) * size.width / pitch).ceil(),
      null => first + marchBlocks,
    };
    final Paint paint = pixelPaint(f.ink);
    canvas.clipRect(Offset.zero & size, doAntiAlias: false);
    for (int i = math.max(0, first); i < last; i++) {
      final double x = i * pitch;
      canvas.drawRect(
        Rect.fromLTWH(
          rtl ? size.width - x - f.blockWidth : x,
          0,
          f.blockWidth,
          f.blockHeight,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Blocks old) =>
      f != old.f ||
      amount != old.amount ||
      march != old.march ||
      rtl != old.rtl;
}

/// Blocks in the run of a busy bar.
const int marchBlocks = 6;

/// Steps of one march across a track of [width].
int marchSteps(MeterFace f, double width) =>
    (width / f.blockPitch).ceil() + marchBlocks;

class _BarFill extends CustomPainter {
  const _BarFill(this.f, this.from, this.to, this.rtl, {required this.loose});
  final MeterFace f;
  final double from, to;
  final bool rtl;

  /// The run travels along the track instead of starting at its edge.
  final bool loose;

  @override
  void paint(Canvas canvas, Size track) {
    final Size size = Size(track.width * (to - from), track.height);
    if (size.isEmpty) return;
    if (rtl) {
      canvas
        ..translate(track.width, 0)
        ..scale(-1, 1);
    }
    canvas.translate(track.width * from, 0);
    final paint = Paint()..color = Color(f.ink);
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    if (f.arcane) {
      paintPixelRun(canvas, rect, paint.color, start: from > 0, end: to < 1);
    } else if (f.book && (loose || to < 1)) {
      canvas.drawPath(ribbonRun(size, loose: loose), paint);
    } else if (f.shadcn) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(f.barRadius)),
        paint,
      );
    } else {
      canvas.drawRect(rect, paint);
      paint.color = Color(f.edge);
      if (f.seam > 0 && (from > 0 || to < 1)) {
        canvas.drawRect(
          Rect.fromLTWH(size.width - f.seam, 0, f.seam, size.height),
          paint,
        );
      }
      if (f.seam > 0 && from > 0) {
        canvas.drawRect(Rect.fromLTWH(0, 0, f.seam, size.height), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BarFill old) =>
      f != old.f ||
      from != old.from ||
      to != old.to ||
      rtl != old.rtl ||
      loose != old.loose;
}

/// The pie of a drive's property sheet with its figure below.
Widget _meterPie(a.ArcaneCircularProgress w, MeterFace f) {
  final PixelPie pie = f.pie(w);
  return Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: <Widget>[
      WholePixels(
        child: CustomPaint(
          size: Size(pie.width.toDouble(), pie.height.toDouble()),
          painter: PixelRuns(pie.runs),
        ),
      ),
      for (final String? words in <String?>[
        if (w.showPercentage) w.percentage,
        w.label,
      ])
        if (words != null)
          WholePixels(
            child: Text(
              words,
              textAlign: TextAlign.center,
              style: _type(f, f.percentSize, f.percentHeight),
            ),
          ),
    ],
  );
}

/// A ring of [side] that grows with its [words], given as their type size, so
/// enlarged text keeps its distance to the stroke.
class WordRing extends StatelessWidget {
  const WordRing({
    required this.side,
    required this.words,
    required this.child,
    super.key,
  });
  final double side;
  final double? words;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double growth = switch (words) {
      null => 1,
      final double size => MediaQuery.textScalerOf(context).scale(size) / size,
    };
    return SizedBox.square(
      dimension: side * growth,
      child: growth == 1
          ? child
          : FittedBox(
              child: MediaQuery.withNoTextScaling(
                child: SizedBox.square(dimension: side, child: child),
              ),
            ),
    );
  }
}

Widget meterCircle(a.ArcaneCircularProgress w, MeterFace f) {
  final double diameter = w.size;
  final percent = Text(
    w.percentage,
    style:
        _type(
          f,
          f.percentSize,
          f.percentHeight,
          weight: f.book || f.shadcn || f.studio
              ? FontWeight.w600
              : FontWeight.w700,
          color: f.neon ? f.glass.foreground : null,
        ).copyWith(
          fontFamily: f.valueFont,
          fontFamilyFallback: faceFallback(f.valueFont),
        ),
  );
  final label = Text(
    w.label ?? '',
    style: _type(
      f,
      f.labelSize,
      f.labelHeight,
      weight: f.bold ? FontWeight.w700 : FontWeight.w400,
      color: f.simple || f.studio
          ? f.p.mutedForeground
          : f.neon
          ? f.glass.mutedForeground
          : null,
    ),
  );
  final text = Column(
    mainAxisSize: MainAxisSize.min,
    spacing: f.bold ? 2 : 0,
    children: [
      if (w.showPercentage) percent,
      if (w.label != null && !f.minimal) label,
    ],
  );
  Widget face;
  if (f.classic) {
    face = _meterPie(w, f);
  } else if (f.ascii) {
    face = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: cellAdvance(16),
      children: [
        FractionalTranslation(
          translation: const Offset(0, -.095),
          child: Text(
            '○◔◑◕●'[(4 * w.amount).round()],
            style: _type(f, 32, 1, color: f.ink),
          ),
        ),
        Flexible(
          child: Text(
            [if (w.showPercentage) w.percentage, ?w.label].join(' '),
            style: _type(f, 16, 1.6, color: f.ink),
          ),
        ),
      ],
    );
  } else {
    face = Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: f.neon
          ? BoxDecoration(
              color: Color(f.barTrack),
              shape: BoxShape.circle,
              border: Border.all(color: Color(f.glass.border)),
            )
          : null,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (f.book)
            for (final double inset in <double>[0, f.ringStroke(w) - 1])
              SizedBox.square(
                dimension: math.max(0, diameter - inset * 2),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Color(f.p.input)),
                  ),
                ),
              ),
          SizedBox.square(
            dimension: f.book ? diameter - 4 : diameter,
            child: switch (_ring(w, f)) {
              final CustomPainter painter => CustomPaint(painter: painter),
              null => RingGauge(
                value: w.amount,
                stroke: f.ringStroke(w) - (f.book ? 4 : 0),
                rounded: f.shadcn,
                track: Color(f.ringTrack),
                color: Color(f.ink),
              ),
            },
          ),
          Padding(
            padding: EdgeInsets.all(
              // The corners of two lines of text would touch the ring.
              f.arcane
                  ? f.ringStroke(w) * .84 + diameter * .08 + 1
                  : f.ringStroke(w) +
                        (f.minimal || f.book
                            ? 4
                            : f.neon
                            // The figure stays clear of the ring at its widest.
                            ? MeterFace.dialInset + 5
                            : 1),
            ),
            child: FittedBox(fit: BoxFit.scaleDown, child: text),
          ),
        ],
      ),
    );
    face = WordRing(
      side: diameter,
      words: w.showPercentage || w.label != null && !f.minimal
          ? f.percentSize
          : null,
      child: face,
    );
    if (f.minimal && w.label != null) {
      face = Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [face, label],
      );
    }
  }
  return Semantics(
    label: w.label ?? 'Progress',
    value: w.percentage,
    excludeSemantics: true,
    child: Align(widthFactor: 1, heightFactor: 1, child: face),
  );
}

/// The ring of a family that draws its own.
CustomPainter? _ring(a.ArcaneCircularProgress w, MeterFace f) {
  final double stroke = f.ringStroke(w);
  if (f.brutal) return _SlabRing(f, w.amount, stroke);
  if (f.minimal) {
    return Dial(
      value: w.amount,
      ticks: f.ringTicks(w),
      stroke: stroke,
      ink: Color(f.ink),
      track: Color(f.ringTrack),
    );
  }
  if (f.comic) {
    return ComicRing(
      value: w.amount,
      stroke: stroke,
      fill: Color(f.ink),
      track: Color(f.ringTrack),
      line: Color(f.edge),
    );
  }
  if (!f.neon) return null;
  final int count = f.ringTicks(w);
  final int lit = (w.amount * count).ceil();
  return SegmentDial(
    count: count,
    breadth: stroke,
    inset: MeterFace.dialInset,
    shade: (int i) => Color(i < lit ? f.ink : f.ringTrack),
    key: (f, lit),
  );
}

/// A ring between ink lines on a hard slab, with a seam at both ends of
/// its run.
class _SlabRing extends CustomPainter {
  const _SlabRing(this.f, this.amount, this.stroke);

  final MeterFace f;
  final double amount, stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = size.shortestSide / 2;
    final Rect middle = Rect.fromCircle(
      center: center,
      radius: radius - stroke / 2,
    );
    OuterCardShadow(
      BorderRadius.circular(radius),
      BoxShadow(color: Color(f.edge), offset: Offset(f.shadow, f.shadow)),
      tuck: 1,
    ).paint(canvas, size);
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Color(f.ringTrack);
    canvas.drawOval(middle, paint);
    const double top = -math.pi / 2;
    final double sweep = 2 * math.pi * amount;
    canvas.drawArc(middle, top, sweep, false, paint..color = Color(f.ink));
    paint.color = Color(f.edge);
    if (amount > 0 && amount < 1) {
      paint.strokeWidth = f.seam;
      for (final double angle in <double>[top, top + sweep]) {
        final Offset ray = Offset.fromDirection(angle);
        canvas.drawLine(
          center + ray * (radius - stroke),
          center + ray * radius,
          paint,
        );
      }
    }
    paint.strokeWidth = f.ringLine;
    canvas.drawCircle(center, radius - f.ringLine / 2, paint);
    canvas.drawCircle(center, radius - stroke + f.ringLine / 2, paint);
  }

  @override
  bool shouldRepaint(_SlabRing old) =>
      f != old.f || amount != old.amount || stroke != old.stroke;
}

/// The braille cell that turns in front of the words of a busy button.
class BusyCell extends StatelessWidget {
  const BusyCell({super.key});

  @override
  Widget build(BuildContext context) {
    final a.ArcaneTheme theme = NativeLook.from(context).theme;
    final TextStyle style = DefaultTextStyle.of(context).style;
    final a.ArcaneLoadingSpinner spinner = a.ArcaneLoadingSpinner(
      size: MediaQuery.textScalerOf(context).scale(style.fontSize!) * 1.5,
      color: a.Color(style.color!.toARGB32()),
    );
    return ExcludeSemantics(
      child: MeterSpinner(
        face: MeterFace.spinner(theme, spinner),
        spinner: spinner,
        theme: theme,
        paused: theme.reducedMotion || MediaQuery.disableAnimationsOf(context),
      ),
    );
  }
}

/// Colors and stroke of a turning arc. [ink] marks a quarter of it.
typedef SpinnerArc = ({
  double size,
  double stroke,
  double turn,
  Color base,
  Color ink,
});

class MeterSpinner extends StatefulWidget {
  const MeterSpinner({
    required this.face,
    required this.spinner,
    required this.theme,
    required this.paused,
    super.key,
  });
  final MeterFace? face;
  final a.ArcaneLoadingSpinner spinner;
  final a.ArcaneTheme theme;
  final bool paused;

  int get interval => face?.interval ?? 1000;

  /// Families without a glyph or a picture turn an arc.
  SpinnerArc? get arc {
    final MeterFace? f = face;
    if (f == null) {
      final a.Palette p = theme.colors;
      return (
        size: spinner.diameter,
        stroke: (spinner.diameter / 8).clamp(0.0, 3.0),
        turn: .25,
        base: Color(p.progressTrack),
        ink: Color(spinner.color?.value ?? p.progressInk(p.accent)),
      );
    }
    if (!f.shadcn && !f.comic && !f.studio) return null;
    return (
      size: f.spinnerSize,
      stroke: f.spinnerStroke,
      turn: f.shadcn ? .75 : .25,
      base: Color(f.spinnerBase),
      ink: Color(f.spinnerInk),
    );
  }

  @override
  State<MeterSpinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<MeterSpinner>
    with SingleTickerProviderStateMixin, VisibleAnimation<MeterSpinner> {
  /// Spokes of the Neon spinner, one for each step of a turn.
  static const int _spokes = 12;

  final angle = ValueNotifier<double>(0);
  int elapsedUs = 0;
  int frame = 0;

  @override
  void didUpdateWidget(MeterSpinner old) {
    super.didUpdateWidget(old);
    if (old.paused != widget.paused || old.interval != widget.interval) {
      elapsedUs = frame = 0;
      angle.value = 0;
      last = null;
      resumeSampling();
    }
  }

  @override
  void onTick(Duration now) {
    if (!moving) return;
    final period = widget.interval * Duration.microsecondsPerMillisecond;
    elapsedUs = (elapsedUs + (now - (last ?? now)).inMicroseconds) % period;
    last = now;
    final MeterFace? f = widget.face;
    if (f == null || widget.arc != null || f.book) {
      // An arc or a lozenge only changes its paint. No layout is needed.
      angle.value = 2 * math.pi * elapsedUs / period;
      return;
    }
    // A drawn frame stays unchanged between discrete steps.
    final int steps = f.brutal
        ? 4
        : f.arcane
        ? PixelArt.orbit.length
        : f.neon
        ? _spokes
        : f.glyphs.length;
    final index = f.classic
        ? hourglassEnds.indexWhere((end) => elapsedUs < end * 1000)
        : elapsedUs * steps ~/ period;
    final next = f.classic
        ? hourglassEnds[index] * 1000
        : (index + 1) * period ~/ steps;
    deferSample(Duration(microseconds: next - elapsedUs));
    if (index != frame) setState(() => frame = index);
  }

  @override
  void dispose() {
    angle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    moving = !widget.paused;
    return watchVisibility(
      Semantics(
        label: widget.spinner.label,
        excludeSemantics: true,
        liveRegion: true,
        child: switch (widget.arc) {
          final SpinnerArc arc when widget.face?.comic == true => CustomPaint(
            size: Size.square(arc.size),
            painter: ComicRays(
              angle,
              Color(widget.face!.edge),
              Color(widget.face!.spinnerInk),
            ),
          ),
          final SpinnerArc arc => CustomPaint(
            size: Size.square(arc.size),
            painter: _ArcPaint(arc, angle),
          ),
          null => _indicator(widget.face!),
        },
      ),
    );
  }

  Widget _indicator(MeterFace f) {
    if (f.book) {
      return CustomPaint(
        size: Size.square(f.spinnerSize),
        painter: LozengeSpinner(Color(f.spinnerInk), angle, moving: moving),
      );
    }
    if (f.classic) {
      final double size = f.spinnerSize, strip = size * hourglassEnds.length;
      return SizedBox.square(
        dimension: size,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            minWidth: strip,
            maxWidth: strip,
            child: Transform.translate(
              offset: Offset(-size * frame, 0),
              child: Image.memory(
                hourglassStripFor(
                  MediaQuery.devicePixelRatioOf(context),
                  multiple: f.glasses,
                ),
                gaplessPlayback: true,
                width: strip,
                height: size,
                filterQuality: FilterQuality.none,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      );
    }
    if (f.brutal || f.arcane) {
      return CustomPaint(
        size: Size.square(f.spinnerSize),
        painter: f.brutal
            ? _BlockPaint(f, frame)
            : PixelOrbit(frame, Color(f.spinnerInk)),
      );
    }
    if (f.neon) {
      final Color ink = Color(f.spinnerInk);
      return CustomPaint(
        size: Size.square(f.spinnerSize),
        painter: SegmentDial(
          count: _spokes,
          breadth: f.spinnerSize / 4,
          turn: frame,
          shade: (int i) => ink.withValues(alpha: ink.a * i / (_spokes - 1)),
          key: ink,
        ),
      );
    }
    final scale = f.spinnerSize / 24;
    return SizedBox(
      width: scale * (f.ascii ? 9.64 : 24),
      height: scale * (f.ascii ? 25.6 : 24),
      child: Center(
        child: Text(
          f.glyphs[frame],
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: f.theme.typefaces.mono,
            fontFamilyFallback: faceFallback(f.theme.typefaces.mono),
            fontWeight: f.ascii ? FontWeight.w400 : FontWeight.w600,
            fontSize: scale * 16,
            height: 1,
            color: Color(f.spinnerInk),
          ),
        ),
      ),
    );
  }
}

/// One lit quarter that jumps from corner to corner of a block.
class _BlockPaint extends CustomPainter {
  const _BlockPaint(this.f, this.frame);

  final MeterFace f;
  final int frame;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect block = Offset.zero & size;
    final Rect inner = block.deflate(f.spinnerStroke);
    canvas.drawRect(block, Paint()..color = Color(f.spinnerBase));
    canvas.drawRect(inner, Paint()..color = Color(f.p.card));
    final Offset corner = switch (frame) {
      0 => inner.topRight,
      1 => inner.bottomRight,
      2 => inner.bottomLeft,
      _ => inner.topLeft,
    };
    canvas.drawRect(
      Rect.fromPoints(inner.center, corner),
      Paint()..color = Color(f.spinnerInk),
    );
  }

  @override
  bool shouldRepaint(_BlockPaint old) => f != old.f || frame != old.frame;
}

class _ArcPaint extends CustomPainter {
  const _ArcPaint(this.arc, this.angle) : super(repaint: angle);
  final SpinnerArc arc;
  final ValueNotifier<double> angle;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(arc.stroke / 2);
    final paint = Paint()
      ..color = arc.base
      ..style = PaintingStyle.stroke
      ..strokeWidth = arc.stroke;
    final start = angle.value - math.pi * arc.turn;
    canvas.drawArc(rect, start + math.pi / 2, math.pi * 1.5, false, paint);
    canvas.drawArc(rect, start, math.pi / 2, false, paint..color = arc.ink);
  }

  @override
  bool shouldRepaint(_ArcPaint old) => old.arc != arc || old.angle != angle;
}
