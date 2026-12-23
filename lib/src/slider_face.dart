import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart' show mix;
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:arcane_ui_flutter/src/rules.dart';
import 'package:flutter/material.dart';

/// The filled part of a slider, as fractions of its track.
typedef Run = ({double from, double to});

/// What a slider draws over the native control that owns its gestures.
class SliderFace {
  const SliderFace({
    required this.height,
    required this.trackHeight,
    required this.grip,
    required this.track,
    required this.thumb,
    required this.focus,
    required this.mark,
    required this.danger,
    this.marks = 0,
    this.inset = 0,
    this.focusGap = 2,
    this.focusWidth = 2,
    this.focusRadius = 0,
    this.markWidth = 1,
    this.roundFocus = false,
    this.signs = false,
    this.pointed = false,
    this.ring,
  });

  final double height, trackHeight, inset, focusGap, focusWidth, focusRadius;
  final double markWidth;

  /// The grip is a bitmap that points at its tick. It rides on whole pixels,
  /// and the groove runs through its body.
  final bool pointed;

  /// Size of one thumb, which is centered on its value.
  final Size grip;
  final Widget Function(Run run, bool enabled) track;
  final Widget Function(Set<WidgetState> states) thumb;
  final Color focus, mark, danger;
  final bool roundFocus;

  /// Draws the focus of a thumb in place of the plain outline.
  final CustomPainter? ring;

  /// [track] and [thumb] show the disabled and invalid states themselves, and
  /// the track runs through the inset.
  final bool signs;

  /// Steps to mark under the track, or none.
  final int marks;

  factory SliderFace.of(a.ArcaneTheme theme, a.ArcaneSlider slider) {
    final MeterFace? face = MeterFace.slider(theme, slider);
    return face == null
        ? _plain(
            theme,
            Color(slider.color(theme.colors)),
            size: slider.size,
            marks: slider.showSteps && (slider.divisions ?? 101) <= 100
                ? slider.divisions!
                : 0,
          )
        : _family(
            face,
            theme,
            marks: face.minimal ? face.scale(slider) : face.marks(slider),
            filled: face.filled(slider),
            range: slider.isRange,
          );
  }

  /// The slider of a bare [a.Slider], which has neither tone nor size.
  factory SliderFace.basic(a.ArcaneTheme theme) {
    final MeterFace? face = MeterFace.resolve(theme);
    return face == null
        ? _plain(theme, Color(theme.colors.accent))
        : _family(face, theme, marks: face.classic || face.minimal ? 10 : 0);
  }
}

SliderFace _plain(
  a.ArcaneTheme theme,
  Color tone, {
  a.ComponentSize size = a.ComponentSize.md,
  int marks = 0,
}) {
  final a.Palette p = theme.colors;
  final Color ink = Color(p.progressInk(tone.toARGB32()));
  final double step = switch (size) {
    a.ComponentSize.sm => -4,
    a.ComponentSize.md => 0,
    a.ComponentSize.lg => 4,
  };
  return SliderFace(
    height: 28 + step,
    trackHeight: 6 + step / 2,
    grip: Size.square(20 + step),
    focus: Color(p.focusRing),
    mark: Color(p.muted),
    danger: Color(p.fill(a.ButtonVariant.destructive)),
    roundFocus: true,
    marks: marks,
    track: (Run run, _) => _Level(
      run,
      track: BoxDecoration(
        color: Color(p.progressTrack),
        borderRadius: BorderRadius.circular(99),
      ),
      fill: BoxDecoration(color: ink),
    ),
    thumb: (Set<WidgetState> states) => DecoratedBox(
      decoration: BoxDecoration(
        color: states.contains(WidgetState.pressed) ? ink : Color(p.surface),
        shape: BoxShape.circle,
        border: Border.all(
          color: ink,
          width: states.contains(WidgetState.hovered) ? 4 : 2,
        ),
      ),
    ),
  );
}

SliderFace _family(
  MeterFace f,
  a.ArcaneTheme theme, {
  int marks = 0,
  bool filled = false,
  bool range = false,
}) {
  final a.ThemePalette p = f.p;
  final Color ink = Color(f.sliderFill);
  final Color frame = Color(f.sliderFrame);
  final Color face = Color(f.thumbFill);
  final Size grip = f.ascii
      ? Size(3 * f.cell, 1.6 * f.textSize)
      : Size(f.thumbWidth, f.thumbHeight);
  final Color rail = Color(f.sliderTrack);
  SliderFace build({
    required Widget Function(Run run, bool enabled) track,
    required Widget Function(Set<WidgetState> states) thumb,
    double focusWidth = 2,
    double focusRadius = 0,
    bool roundFocus = false,
    bool signs = false,
    bool pointed = false,
    CustomPainter? ring,
  }) => SliderFace(
    height: f.sliderHeight,
    trackHeight: f.trackHeight,
    inset: f.sliderInset,
    grip: grip,
    track: track,
    thumb: thumb,
    focus: Color(f.focus),
    focusGap: f.focusInset,
    focusWidth: focusWidth,
    focusRadius: focusRadius,
    roundFocus: roundFocus,
    signs: signs,
    pointed: pointed,
    ring: ring,
    mark: Color(
      pointed
          ? p.foreground
          : f.brutal
          ? f.edge
          : p.mutedForeground,
    ),
    markWidth: f.brutal ? 3 : 1,
    danger: Color(p.destructive),
    marks: f.minimal ? 0 : marks,
  );

  final double block = math.min(f.cornerSm, grip.width / 4);
  return switch (f.style) {
    a.ButtonStyleId.arcane => build(
      focusRadius: block + f.focusInset + 2,
      track: (Run run, _) => ClipRRect(
        borderRadius: BorderRadius.circular(f.trackRadius),
        child: ColoredBox(
          color: rail,
          child: Builder(
            builder: (BuildContext context) => CustomPaint(
              painter: _PixelLevel(
                run,
                ink,
                // The pixels show just past the thumb.
                spill: range ? 0 : grip.width / 2 + f.trackHeight,
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),
      thumb: (Set<WidgetState> states) => Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: face,
          border: Border.all(color: frame, width: f.thumbStroke),
          borderRadius: BorderRadius.circular(block),
          boxShadow: <BoxShadow>[
            if (_lit(states))
              BoxShadow(
                color: Color(p.accentHover),
                spreadRadius: states.contains(WidgetState.pressed) ? 5 : 3,
              ),
          ],
        ),
        child: PixelMark(PixelArt.grip, ink: Color(f.gripInk)),
      ),
    ),
    a.ButtonStyleId.ascii => build(
      signs: true,
      track: (Run run, bool enabled) => _Cells(f, run, enabled),
      thumb: (Set<WidgetState> states) {
        final (String text, int ink) = states.contains(WidgetState.disabled)
            ? ('[×]', p.mutedForeground)
            : states.contains(WidgetState.error)
            ? ('[!]', p.destructive)
            : states.contains(WidgetState.pressed)
            ? ('>◆<', p.success)
            : _lit(states)
            ? ('<◆>', p.success)
            : ('[◆]', p.secondaryForeground);
        return ColoredBox(
          color: Color(p.background),
          child: Center(
            child: Text(
              text,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: f.font,
                fontFamilyFallback: faceFallback(f.font),
                fontSize: f.textSize,
                height: 1.6,
                letterSpacing: 0,
                fontWeight: FontWeight.w400,
                color: Color(ink),
              ),
            ),
          ),
        );
      },
    ),
    a.ButtonStyleId.minimalism => build(
      track: (Run run, _) => Builder(
        builder: (BuildContext context) => CustomPaint(
          painter: Graduation(
            from: run.from,
            to: run.to,
            steps: marks,
            ink: ink,
            track: rail,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
      thumb: (Set<WidgetState> states) {
        final bool off = states.contains(WidgetState.disabled);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: off ? Color(p.background) : face,
            border: off ? Border.all(color: ink) : null,
            boxShadow: <BoxShadow>[
              if (_lit(states)) BoxShadow(color: face, spreadRadius: 1),
            ],
          ),
        );
      },
    ),
    a.ButtonStyleId.win95 => build(
      focusWidth: 1,
      pointed: true,
      track: (Run run, _) => Builder(
        builder: (BuildContext context) => CustomPaint(
          size: Size.infinite,
          painter: _Groove(
            f,
            filled ? run : null,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
      thumb: (Set<WidgetState> states) => Stack(
        fit: StackFit.expand,
        children: <Widget>[
          CustomPaint(painter: PixelRuns(f.grip)),
          // Windows dithers the face of a thumb while it is dragged.
          if (states.contains(WidgetState.pressed))
            Padding(
              padding: EdgeInsets.fromLTRB(2, 2, 2, f.thumbWidth ~/ 2 + 1),
              child: CustomPaint(painter: Dither(p)),
            ),
        ],
      ),
    ),
    // The cap of a fader over a row of segments.
    a.ButtonStyleId.neon => build(
      ring: NeonRing(Color(f.focus), radius: f.barRadius, gap: f.focusInset),
      track: (Run run, _) => Container(
        padding: const EdgeInsets.symmetric(vertical: 2),
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: rail,
          borderRadius: BorderRadius.circular(f.barRadius),
          border: Border.all(
            color: Color(f.glass.border),
            width: f.trackStroke,
          ),
        ),
        child: Builder(
          builder: (BuildContext context) => CustomPaint(
            size: Size.infinite,
            painter: SegmentRow(
              f,
              run.from,
              run.to,
              rtl: Directionality.of(context) == TextDirection.rtl,
            ),
          ),
        ),
      ),
      thumb: (Set<WidgetState> states) {
        final Color lit = Color(f.thumbMark);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: face,
            borderRadius: BorderRadius.circular(f.barRadius),
            border: Border.all(
              color: _lit(states) ? lit : frame,
              width: f.thumbStroke,
            ),
            boxShadow: <BoxShadow>[
              if (states.contains(WidgetState.pressed)) neonHalo(lit),
            ],
          ),
          child: FractionallySizedBox(
            heightFactor: .5,
            child: Center(
              child: SizedBox(
                width: 2,
                height: double.infinity,
                child: ColoredBox(color: lit),
              ),
            ),
          ),
        );
      },
    ),
    a.ButtonStyleId.shadcn => build(
      roundFocus: true,
      track: (Run run, _) => _Level(
        run,
        track: BoxDecoration(
          color: rail,
          borderRadius: BorderRadius.circular(12),
        ),
        fill: BoxDecoration(color: ink),
      ),
      thumb: (Set<WidgetState> states) => DecoratedBox(
        decoration: BoxDecoration(
          color: face,
          shape: BoxShape.circle,
          border: Border.all(color: frame, width: f.thumbStroke),
          boxShadow: <BoxShadow>[
            const BoxShadow(
              color: Color(0x1a000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
            if (_lit(states))
              BoxShadow(
                color: Color(f.focus).withAlpha(128),
                spreadRadius: states.contains(WidgetState.pressed) ? 6 : 4,
              ),
          ],
        ),
      ),
    ),
    // A flat rail and a round thumb that darkens under the pointer.
    a.ButtonStyleId.studio => build(
      roundFocus: true,
      track: (Run run, _) => _Level(
        run,
        track: BoxDecoration(
          color: rail,
          borderRadius: BorderRadius.circular(f.trackRadius),
        ),
        fill: BoxDecoration(color: ink),
      ),
      thumb: (Set<WidgetState> states) => DecoratedBox(
        decoration: BoxDecoration(
          color: states.contains(WidgetState.pressed)
              ? mix(p.foreground, f.thumbFill, .4)
              : _lit(states)
              ? mix(p.foreground, f.thumbFill, .2)
              : face,
          shape: BoxShape.circle,
        ),
      ),
    ),
    a.ButtonStyleId.neucomic => build(
      roundFocus: true,
      track: (Run run, _) => Container(
        decoration: InkBox(fill: rail, line: frame, weight: f.trackStroke),
        child: Builder(
          builder: (BuildContext context) => CustomPaint(
            painter: ComicFill(
              ink,
              frame,
              from: run.from,
              to: run.to,
              dotRadius: 1,
              rtl: Directionality.of(context) == TextDirection.rtl,
            ),
          ),
        ),
      ),
      thumb: (Set<WidgetState> states) => Builder(
        builder: (BuildContext context) => AnimatedRotation(
          turns: _lit(states) ? 1 / 24 : 0,
          duration:
              theme.reducedMotion || MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 100),
          child: CustomPaint(
            painter: InkMark.burst(
              fill: face,
              line: frame,
              weight: f.thumbStroke,
              inner: .74,
            ),
          ),
        ),
      ),
    ),
    a.ButtonStyleId.neubrutalism => build(
      focusWidth: 3,
      track: (Run run, _) => _Level(
        run,
        track: BoxDecoration(
          color: rail,
          border: Border.all(color: frame, width: f.trackStroke),
          boxShadow: _drop(f, f.shadow),
        ),
        fill: BoxDecoration(
          color: ink,
          border: BorderDirectional(
            start: run.from > 0
                ? BorderSide(width: f.seam, color: Color(f.edge))
                : BorderSide.none,
            end: BorderSide(width: f.seam, color: Color(f.edge)),
          ),
        ),
      ),
      thumb: (Set<WidgetState> states) {
        // The slab rises under the pointer and lands on the track when held.
        final double travel = states.contains(WidgetState.pressed)
            ? f.shadow
            : states.contains(WidgetState.hovered)
            ? -2
            : 0;
        return Transform.translate(
          offset: Offset(travel, travel),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: face,
              border: Border.all(color: frame, width: f.thumbStroke),
              boxShadow: _drop(f, f.shadow - travel),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 3,
                children: <Widget>[
                  for (int groove = 0; groove < 2; groove++)
                    ColoredBox(
                      color: Color(f.edge),
                      child: const SizedBox(width: 3, height: 10),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
    a.ButtonStyleId.knowledgeBase => build(
      track: (Run run, _) => _Level(
        run,
        track: BoxDecoration(
          color: rail,
          border: Border.symmetric(
            horizontal: BorderSide(color: Color(p.input), width: f.trackStroke),
          ),
        ),
        fill: BoxDecoration(color: ink),
      ),
      thumb: (Set<WidgetState> states) => CustomPaint(
        painter: PointerThumb(
          fill: states.contains(WidgetState.pressed)
              ? Color(p.foreground)
              : face,
          paper: Color(_lit(states) ? p.accent : p.card),
        ),
      ),
    ),
  };
}

bool _lit(Set<WidgetState> states) =>
    states.contains(WidgetState.hovered) ||
    states.contains(WidgetState.pressed);

List<BoxShadow>? _drop(MeterFace f, double offset) => offset <= 0
    ? null
    : <BoxShadow>[
        BoxShadow(color: Color(f.edge), offset: Offset(offset, offset)),
      ];

/// A rail with one filled run.
class _Level extends StatelessWidget {
  const _Level(this.run, {required this.track, required this.fill});
  final Run run;
  final BoxDecoration track, fill;

  @override
  Widget build(BuildContext context) => Container(
    decoration: track,
    clipBehavior: Clip.hardEdge,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints bounds) => Stack(
        children: <Widget>[
          PositionedDirectional(
            start: bounds.maxWidth * run.from,
            width: bounds.maxWidth * (run.to - run.from),
            top: 0,
            bottom: 0,
            child: DecoratedBox(decoration: fill),
          ),
        ],
      ),
    ),
  );
}

/// A run that breaks into pixels [spill] past its value, or stops there with a
/// straight end when there is none.
class _PixelLevel extends CustomPainter {
  const _PixelLevel(
    this.run,
    this.ink, {
    required this.spill,
    required this.rtl,
  });
  final Run run;
  final Color ink;
  final double spill;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final double end = size.width * run.to;
    paintPixelRun(
      canvas,
      Rect.fromLTRB(
        size.width * run.from,
        0,
        end + math.min(end, spill),
        size.height,
      ),
      ink,
      end: spill > 0,
    );
  }

  @override
  bool shouldRepaint(_PixelLevel old) =>
      run != old.run || ink != old.ink || spill != old.spill || rtl != old.rtl;
}

/// Blocks and dots of the character rail.
class _Cells extends StatelessWidget {
  const _Cells(this.f, this.run, this.enabled);
  final MeterFace f;
  final Run run;
  final bool enabled;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CellPaint(
      f,
      run,
      enabled,
      Directionality.of(context) == TextDirection.rtl,
    ),
    size: Size.infinite,
  );
}

class _CellPaint extends CustomPainter {
  const _CellPaint(this.f, this.run, this.enabled, this.rtl);
  final MeterFace f;
  final Run run;
  final bool enabled, rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final int quiet = f.p.mutedForeground;
    final Paint paint = Paint()..color = Color(enabled ? f.asciiRule : quiet);
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final double cell = f.cell, scale = size.height / 16;
    for (double x = 0; x < size.width; x += cell / 3) {
      canvas.drawRect(Rect.fromLTWH(x, 7.5 * scale, cell / 5, 1), paint);
    }
    // The grips stand on their values, half their width into the rail.
    final double travel = size.width - 3 * cell;
    final double start = run.from == 0 ? 0 : travel * run.from + 3 * cell;
    final int count = math.max(0, (travel * run.to - start) / cell).floor();
    canvas.drawRect(
      Rect.fromLTWH(
        start,
        0,
        math.max(0, travel * run.to - start),
        size.height,
      ),
      Paint()..color = Color(f.p.background),
    );
    paint.color = Color(enabled ? f.ink : quiet);
    for (int i = 0; i < count; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          start + (i + .25) * cell,
          3 * scale,
          cell / 2,
          10 * scale,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_CellPaint old) =>
      f != old.f || run != old.run || enabled != old.enabled || rtl != old.rtl;
}

/// The sunken channel of a trackbar. It reaches past the outer ticks by half a
/// grip, and a [run] fills part of it.
class _Groove extends CustomPainter {
  const _Groove(this.f, this.run, {required this.rtl});
  final MeterFace f;
  final Run? run;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final double reach = f.sliderInset;
    final Rect channel = Rect.fromLTRB(
      -reach,
      0,
      size.width + reach,
      size.height,
    );
    canvas.drawRect(channel, pixelPaint(f.sliderTrack));
    paintClassicEdge(canvas, channel, f.p, ClassicEdge.well);
    if (run case final Run run) {
      final double from = run.from == 0 ? 2 - reach : size.width * run.from;
      final double to = size.width * run.to;
      canvas.drawRect(
        Rect.fromLTRB(
          (rtl ? size.width - to : from).roundToDouble(),
          2,
          (rtl ? size.width - from : to).roundToDouble(),
          size.height - 2,
        ),
        pixelPaint(f.sliderFill),
      );
    }
  }

  @override
  bool shouldRepaint(_Groove old) =>
      f != old.f || run != old.run || rtl != old.rtl;
}
