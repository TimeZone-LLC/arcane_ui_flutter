import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/meter_face.dart' show PixelArt;
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/choice_face.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/control_touch.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart' show mix;
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/studio_art.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixel_art.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/material.dart';

/// [selected] is null while only some of a group is chosen. [lift] rises to 1
/// as the pointer enters the marks that answer to it.
typedef ChoiceState = ({
  bool? selected,
  bool enabled,
  bool invalid,
  bool held,
  double lift,
});

/// Box, ring or track of one choice.
Widget choiceMark(ChoiceFace f, ChoiceState s) => switch (f.style) {
  null => _plain(f, s),
  a.ButtonStyleId.arcane => Builder(
    builder: (BuildContext context) => _arcane(f, s, ControlTouch.of(context)),
  ),
  a.ButtonStyleId.studio => Builder(
    builder: (BuildContext context) =>
        studioMark(f, s, ControlTouch.of(context)),
  ),
  a.ButtonStyleId.ascii => _ascii(f, s),
  a.ButtonStyleId.minimalism => _minimalism(f, s),
  a.ButtonStyleId.win95 => _win95(f, s),
  a.ButtonStyleId.neon => _neon(f, s),
  a.ButtonStyleId.shadcn => _shadcn(f, s),
  a.ButtonStyleId.neucomic => Builder(
    builder: (BuildContext context) =>
        _comicMark(f, s, ControlTouch.of(context)),
  ),
  a.ButtonStyleId.neubrutalism => _neubrutalism(f, s),
  a.ButtonStyleId.knowledgeBase => _knowledgeBase(f, s),
};

/// Frame of a radio card or a radio drawn as a button.
Paper choiceCard(
  ChoiceFace f, {
  required bool selected,
  required bool enabled,
  required bool invalid,
  bool hover = false,
  bool held = false,
  bool focused = false,
}) {
  if (f.plain) {
    final a.Palette p = f.theme.colors;
    return Paper(
      fill: Color(selected ? p.background : p.surface),
      ink: Color(p.ink),
      shape: PaperShape(
        side: BorderSide(
          color: invalid ? f.danger : Color(selected ? p.accent : p.muted),
          width: selected || invalid ? 2 : 1,
        ),
        corners: BorderRadius.circular(f.theme.radius),
      ),
    );
  }
  final a.ThemePalette p = f.palette;
  // The shadow of a slab runs under its line, which has to stay opaque.
  final double strength = enabled || f.brutal ? 1 : .5;
  Color faded(Color color) => color.withValues(alpha: color.a * strength);
  Paper card({
    required int fill,
    required int ink,
    required Color line,
    double width = 1,
    double radius = 0,
    List<BoxShadow> shadows = const <BoxShadow>[],
  }) => Paper(
    fill: faded(Color(fill)),
    ink: Color(ink),
    shape: PaperShape(
      side: BorderSide(
        color: faded(invalid ? f.danger : line),
        width: invalid ? math.max(2, width) : width,
      ),
      corners: BorderRadius.circular(radius),
      shadows: shadows,
      slab: f.brutal,
    ),
  );
  return switch (f.style!) {
    a.ButtonStyleId.arcane => card(
      fill: selected ? p.accent : p.card,
      ink: selected ? p.accentForeground : p.foreground,
      line: Color(selected || hover ? p.mark : p.input),
      width: selected ? 2 : 1,
      radius: Skin(f.theme).cornerSm,
    ),
    a.ButtonStyleId.ascii => Paper(
      fill: Color(p.background),
      ink: Color(p.foreground),
      shape: PaperShape(
        art: CellArt(
          CellFrame(
            ink: held
                ? Color(p.success)
                : invalid
                ? f.danger
                : hover
                ? Color(p.foreground)
                : Color(selected && enabled ? p.primary : p.mutedForeground),
            rule: held || focused
                ? CellRule.twin
                : enabled
                ? CellRule.single
                : CellRule.dashed,
          ),
        ),
      ),
    ),
    // A row of a list. The chosen one stands on a heavier rule.
    a.ButtonStyleId.minimalism => Paper(
      fill: selected || hover
          ? Color(p.accent).withValues(alpha: enabled ? 1 : .5)
          : Colors.transparent,
      ink: Color(p.foreground),
      shape: PaperShape(
        art: RuleArt(
          head: BorderSide.none,
          foot: BorderSide(
            color:
                (invalid ? f.danger : Color(selected ? p.foreground : p.input))
                    .withValues(alpha: enabled ? 1 : .5),
            width: selected || invalid ? 2 : 1,
          ),
        ),
      ),
      // The heavier rule grows upwards.
      padding: EdgeInsets.only(bottom: selected || invalid ? 0 : 1),
    ),
    a.ButtonStyleId.win95 => Paper(
      fill: Color(p.card),
      ink: Color(p.foreground),
      shape: PaperShape(
        art: ClassicArt(
          p,
          selected ? ClassicEdge.pressed : ClassicEdge.raised,
          dithered: selected,
        ),
      ),
    ),
    a.ButtonStyleId.neon => card(
      fill: selected ? p.latched(p.card) : p.card,
      ink: p.foreground,
      line: Color(selected ? p.ring : p.controlLine),
      radius: 4,
    ),
    a.ButtonStyleId.shadcn => card(
      fill: selected ? p.muted : p.card,
      ink: p.foreground,
      line: Color(selected ? p.primary : p.input),
      radius: 8,
      shadows: const <BoxShadow>[
        BoxShadow(
          color: Color(0x0d000000),
          offset: Offset(0, 1),
          blurRadius: 2,
        ),
      ],
    ),
    a.ButtonStyleId.studio => studioCardFrame(
      f,
      enabled: enabled,
      selected: selected,
      invalid: invalid,
      hover: hover,
      held: held,
    ),
    a.ButtonStyleId.neucomic => _comicCard(f, selected, enabled, invalid),
    a.ButtonStyleId.neubrutalism => card(
      fill: selected ? p.primary : p.card,
      ink: selected ? p.primaryForeground : p.foreground,
      line: enabled
          ? f.ring(selected)
          : Color.alphaBlend(f.ring(false).withAlpha(128), Color(p.card)),
      width: 3,
      shadows: <BoxShadow>[
        if (selected)
          BoxShadow(color: Color(p.border), offset: const Offset(5, 5)),
      ],
    ),
    a.ButtonStyleId.knowledgeBase => card(
      fill: selected ? p.accent : p.popover,
      ink: p.foreground,
      line: Color(selected ? p.primary : p.input),
      width: selected ? 2 : 1,
    ),
  };
}

Paper _comicCard(ChoiceFace f, bool selected, bool enabled, bool invalid) {
  final a.ComicPrint print = a.ComicPrint(f.palette);
  final InkBox box = InkBox(
    fill: Color(selected ? print.tone : f.palette.card),
    line: (invalid ? f.danger : Color(print.line)).withValues(
      alpha: enabled ? 1 : .5,
    ),
    dots: selected ? ComicDots.rising : ComicDots.none,
    dot: Color(print.dot),
  );
  return Paper(
    fill: box.fill,
    ink: Color(f.palette.foreground),
    shape: PaperShape(
      corners: BorderRadius.circular(box.radius),
      art: InkArt(box),
    ),
  );
}

int _over(int color, int under, double amount) =>
    a.PaletteGenerator.blendColors(color, under, amount);

/// Ink that reads on [fill].
Color _on(Color fill) => a.contrastRatio(fill.toARGB32(), 0xffffffff) >= 4.5
    ? Colors.white
    : Colors.black;

class _Box extends StatelessWidget {
  const _Box({
    required this.size,
    required this.fill,
    required this.line,
    this.width = 1,
    this.radius = 0,
    this.round = false,
    this.hairline = false,
    this.shadows,
    this.child,
  });
  final double size, width, radius;
  final Color fill, line;

  /// Draws the edge on whole device pixels.
  final bool round, hairline;
  final List<BoxShadow>? shadows;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: fill,
      shape: round ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: round ? null : BorderRadius.circular(radius),
      border: _edge(BorderSide(width: width, color: line), hairline),
      boxShadow: shadows,
    ),
    child: child,
  );
}

class _Track extends StatelessWidget {
  const _Track({
    required this.size,
    required this.thumb,
    required this.on,
    required this.fill,
    required this.thumbFill,
    this.line,
    this.width = 0,
    this.inset = 1,
    this.radius = 0,
    this.thumbRadius = 0,
    this.hairline = false,
    this.shadows,
  });
  final Size size, thumb;
  final bool on, hairline;
  final Color fill, thumbFill;
  final Color? line;
  final double width, inset, radius, thumbRadius;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) => Container(
    width: size.width,
    height: size.height,
    padding: EdgeInsets.all(inset),
    alignment: on
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart,
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
      border: line == null
          ? null
          : _edge(BorderSide(width: width, color: line!), hairline),
      boxShadow: shadows,
    ),
    child: Container(
      width: thumb.width,
      height: thumb.height,
      decoration: BoxDecoration(
        color: thumbFill,
        borderRadius: BorderRadius.circular(thumbRadius),
      ),
    ),
  );
}

Border _edge(BorderSide side, bool hairline) =>
    hairline ? PixelBorder.all(side) : Border.fromBorderSide(side);

Widget _dot(double size, Color ink) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
);

/// The bar of a box that stands for a partly chosen group.
Widget _dash(double size, Color ink) =>
    Container(width: size * .5, height: math.max(2, size * .12), color: ink);

Widget _icon(double size, Color ink) =>
    LucideMark(a.ArcaneIcon.check(), size: size, color: ink);

Widget _plain(ChoiceFace f, ChoiceState s) {
  final a.Palette p = f.theme.colors;
  final bool on = s.selected ?? true;
  final Color line = s.invalid
      ? f.danger
      : on
      ? f.color
      : Color(p.muted);
  final double width = s.invalid || f.theme.borderWidth > 1 ? 2 : 1.5;
  final Color ink = _on(f.color);
  if (f.toggle) {
    final double height = f.trackHeight;
    final double knob = height - 8;
    return _Track(
      size: Size(f.width, height),
      thumb: Size.square(knob),
      on: on,
      fill: on ? f.color : Color(p.background),
      line: line,
      width: width,
      inset: 4 - width,
      radius: math.min(f.theme.radius, height / 2),
      thumbRadius: math.min(math.max(0, f.theme.radius - 3), knob / 2),
      thumbFill: on ? ink : Color(p.muted),
    );
  }
  if (f.radio) {
    return _Box(
      size: f.width,
      round: true,
      fill: Color(p.surface),
      line: line,
      width: on ? 2 : width,
      child: on ? _dot(f.width * .45, f.color) : null,
    );
  }
  return _Box(
    size: f.width,
    fill: on ? f.color : Color(p.surface),
    line: line,
    width: width,
    radius: math.min(f.theme.radius, 4),
    child: switch (s.selected) {
      true => _icon(f.width - 4, ink),
      null => _dash(f.width, ink),
      false => null,
    },
  );
}

/// The mark takes a violet edge and a halo under the pointer. The keyboard
/// draws its ring around the mark as well.
Widget _arcane(ChoiceFace f, ChoiceState s, ControlTouch? touch) {
  final a.ThemePalette p = f.palette;
  final Skin skin = Skin(f.theme);
  final bool on = s.selected ?? true;
  final Color edge = Color(p.input);
  final Color tone = f.tone == a.ColorVariant.primary ? Color(p.mark) : f.color;
  final bool held = touch?.held ?? false;
  final bool lit = held || (touch?.hover ?? false);
  final Color line = s.invalid
      ? f.danger
      : on || lit
      ? tone
      : edge;
  final Color ink = Color(
    f.theme.colors.foreground(a.ButtonVariant.values.byName(f.tone.name)),
  );
  final double width = s.invalid ? 2 : 1.5;
  final double radius = f.radio
      ? f.width / 2
      : f.toggle
      ? skin.cornerSm
      // A box stays a square next to a round radio.
      : math.min(skin.cornerXs, f.width / 4);
  Widget touched(Widget mark) => CustomPaint(
    painter: lit
        ? FocusRing(
            line.withValues(alpha: held ? .45 : .2),
            radius,
            -3,
            whole: true,
          )
        : null,
    foregroundPainter: touch?.focused ?? false
        ? FocusRing.around(f.theme, radius: radius)
        : null,
    child: mark,
  );
  if (f.toggle) {
    final double knob = f.trackHeight - 6;
    return touched(
      _Track(
        size: Size(f.width, f.trackHeight),
        thumb: Size.square(knob),
        on: on,
        fill: on ? f.color : Color(p.muted),
        line: line,
        width: width,
        inset: 3 - width,
        radius: radius,
        thumbRadius: math.max(0, radius - 3),
        thumbFill: on ? ink : edge,
      ),
    );
  }
  // Whole and half pixels keep the marks sharp.
  final double cell = f.metric(1.5, 2, 2.5);
  if (f.radio) {
    return touched(
      _Box(
        size: f.width,
        round: true,
        fill: Color(p.card),
        line: line,
        width: width,
        child: on ? PixelMark(PixelArt.dot, ink: tone, cell: cell) : null,
      ),
    );
  }
  return touched(
    _Box(
      size: f.width,
      fill: on ? f.color : Color(p.card),
      line: line,
      width: width,
      radius: radius,
      child: switch (s.selected) {
        true => PixelMark(PixelArt.tick, ink: ink, cell: cell),
        null => _dash(f.width, ink),
        false => null,
      },
    ),
  );
}

Widget _ascii(ChoiceFace f, ChoiceState s) {
  final bool chosen = s.selected ?? true;
  final String mark = switch (s.selected) {
    _ when s.invalid && !(f.radio && chosen) => '!',
    true => f.kind == ChoiceKind.checkbox ? '×' : '●',
    null => '-',
    false => f.toggle ? '●' : ' ',
  };
  final a.ThemePalette p = f.palette;
  return SizedBox(
    width: f.width,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Builder(
        builder: (BuildContext context) => Text(
          switch (f.kind) {
            ChoiceKind.checkbox => '[$mark]',
            ChoiceKind.radio => '($mark)',
            ChoiceKind.toggle =>
              chosen == (Directionality.of(context) == TextDirection.ltr)
                  ? '────($mark)'
                  : '($mark)────',
          },
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: 'ArcaneMono',
            fontFamilyFallback: faceFallback('ArcaneMono'),
            fontSize: f.labelSize * f.zoom,
            height: 1.6,
            color: !s.enabled
                ? Color(p.mutedForeground)
                : ControlTouch.of(context)?.held ?? false
                ? Color(p.success)
                : s.invalid
                ? f.danger
                : !chosen
                ? Color(p.primary)
                : f.tone == a.ColorVariant.primary
                ? Color(p.success)
                : f.color,
          ),
        ),
      ),
    ),
  );
}

Widget _minimalism(ChoiceFace f, ChoiceState s) {
  final a.ThemePalette p = f.palette;
  final bool on = s.selected ?? true;
  // Edges turn to full ink under the pointer.
  final bool lit = s.lift > 0;
  final Color line = s.invalid ? f.danger : Color(lit ? p.foreground : p.input);
  final double width = s.invalid || lit ? 2 : 1;
  if (f.toggle) {
    return _Track(
      size: Size(f.width, f.trackHeight),
      thumb: Size.square(f.trackHeight - 6),
      on: on,
      fill: on ? f.color : Color(p.card),
      line: on && !s.invalid ? f.color : line,
      width: width,
      inset: 3 - width,
      hairline: true,
      thumbFill: on ? _on(f.color) : Color(p.input),
    );
  }
  final double size = f.width;
  if (f.radio) {
    return _Box(
      size: size,
      round: true,
      fill: Color(p.card),
      line: line,
      width: width,
      child: on ? _dot(size / 2, f.color) : null,
    );
  }
  final Color fill = on ? f.color : Color(p.card);
  final double tick = f.metric(12, 14, 16);
  final BorderSide stroke = BorderSide(color: _on(fill), width: 2);
  return _Box(
    size: size,
    fill: fill,
    line: on && !s.invalid ? fill : line,
    width: width,
    hairline: true,
    child: switch (s.selected) {
      true => FractionalTranslation(
        translation: const Offset(0, -.12),
        child: Transform.rotate(
          angle: math.pi / 4,
          child: Container(
            width: tick * .36,
            height: tick * .64,
            decoration: BoxDecoration(
              border: Border(right: stroke, bottom: stroke),
            ),
          ),
        ),
      ),
      null => _dash(size, _on(fill)),
      false => null,
    },
  );
}

/// Windows has no switch, so one is drawn as the check box it stands for.
Widget _win95(ChoiceFace f, ChoiceState s) {
  final a.ThemePalette p = f.palette;
  // Every box is the same on or off. Only a status colors its mark.
  final Color ink = !s.enabled
      ? disabledInk(p)
      : switch (f.tone) {
          a.ColorVariant.primary ||
          a.ColorVariant.secondary => Color(p.foreground),
          _ => f.color,
        };
  final Color field = Color(s.enabled ? p.input : p.card);
  final Widget mark = f.radio
      ? CustomPaint(
          size: Size.square(f.width),
          painter: _ClassicRing(p, field, s.selected == true, ink),
        )
      : CustomPaint(
          foregroundPainter: ClassicBevel(p, ClassicEdge.well),
          // The check of a mixed group is grey on a dithered field.
          painter: s.selected == null ? Dither(p) : null,
          child: Container(
            width: f.width,
            height: f.width,
            color: s.selected == null ? null : field,
            alignment: Alignment.center,
            child: s.selected == false
                ? null
                : CustomPaint(
                    size: PixelSign.check.size,
                    painter: SignPainter(
                      PixelSign.check,
                      s.selected == null
                          ? Color(a.ClassicEdges.of(p).shade)
                          : ink,
                    ),
                  ),
          ),
        );
  return s.invalid
      ? DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(
              color: f.danger,
              width: 2,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
          child: mark,
        )
      : mark;
}

Widget _neon(ChoiceFace f, ChoiceState s) {
  final a.ThemePalette p = f.palette;
  final bool on = s.selected ?? true;
  final Color well = Color(p.well);
  final Color rest = Color(p.controlLine);
  final Color ink = Color(
    f.theme.colors.foreground(a.ButtonVariant.values.byName(f.tone.name)),
  );
  final Color line = s.invalid
      ? f.danger
      : on || s.lift > 0
      ? f.color
      : rest;
  final double width = s.invalid ? 2 : 1;
  Color touched(Color fill, Color tone) => Color.alphaBlend(
    tone.withValues(alpha: .16 * (s.held ? 2 : s.lift)),
    fill,
  );
  final Color empty = touched(well, s.invalid ? f.danger : f.color);
  // A lever in a slot. By day the slot of a live one is dark glass.
  if (f.toggle) {
    return _Track(
      size: Size(f.width, f.trackHeight),
      thumb: Size.square(f.trackHeight - 6),
      on: on,
      fill: !on
          ? empty
          : p.isDark
          ? touched(
              Color.alphaBlend(f.color.withValues(alpha: .18), well),
              f.color,
            )
          : touched(f.color, ink),
      line: line,
      width: width,
      inset: 2 - (width - 1),
      radius: 4,
      thumbRadius: 2,
      thumbFill: !on
          ? rest
          : p.isDark
          ? f.color
          : ink,
    );
  }
  if (f.radio) {
    return _Box(
      size: f.width,
      round: true,
      fill: empty,
      line: line,
      width: width,
      child: on ? _dot(f.width / 2, f.color) : null,
    );
  }
  return _Box(
    size: f.width,
    fill: on ? touched(f.color, ink) : empty,
    line: line,
    width: width,
    radius: 3,
    child: switch (s.selected) {
      true => _Tick(f.width - 4, ink, .125, square: true),
      null => _dash(f.width, ink),
      false => null,
    },
  );
}

Widget _shadcn(ChoiceFace f, ChoiceState s) {
  final a.ThemePalette p = f.palette;
  final bool on = s.selected ?? true;
  final List<BoxShadow> shadows = <BoxShadow>[
    if (s.invalid && !f.radio)
      BoxShadow(color: f.danger.withValues(alpha: .24), spreadRadius: 3)
    else
      const BoxShadow(
        color: Color(0x0d000000),
        offset: Offset(0, 1),
        blurRadius: 2,
      ),
  ];
  final Color input = Color(p.input);
  // A mark that is on fades towards the page. The others darken.
  Color step(Color fill) => on && !f.radio
      ? Color.lerp(
          fill,
          Color(p.background),
          s.held
              ? .24
              : s.lift > 0
              ? .12
              : 0,
        )!
      : s.held
      ? Color.alphaBlend(Color(p.foreground).withValues(alpha: .12), fill)
      : fill;
  if (f.toggle) {
    final Color? edge = s.invalid
        ? f.danger
        : on
        ? null
        : s.lift > 0
        ? Color(p.foreground)
        : p.isDark
        ? f.quietLine
        : null;
    return _Track(
      size: Size(f.width, f.trackHeight),
      thumb: Size.square(f.trackHeight - 2),
      on: on,
      fill: step(
        on
            ? f.color
            : p.isDark
            ? input.withValues(alpha: input.a * .8)
            : f.quietLine,
      ),
      line: edge,
      width: 1,
      inset: edge == null ? 1 : 0,
      radius: f.trackHeight / 2,
      thumbRadius: f.trackHeight / 2,
      thumbFill: Color(
        !p.isDark
            ? p.background
            : on
            ? p.primaryForeground
            : p.foreground,
      ),
      shadows: shadows,
    );
  }
  // Opaque, so the shadow below does not darken the empty box.
  final Color quiet = Color(
    p.isDark ? _over(p.input, p.background, .3) : p.background,
  );
  final Color line = s.invalid
      ? f.danger
      : on && !f.radio
      ? step(f.color)
      : s.lift > 0
      ? Color(p.foreground)
      : f.quietLine;
  if (f.radio) {
    return _Box(
      size: f.width,
      round: true,
      fill: step(quiet),
      line: line,
      shadows: shadows,
      child: on ? _dot(f.width / 2, f.color) : null,
    );
  }
  return _Box(
    size: f.width,
    fill: step(on ? f.color : quiet),
    line: line,
    radius: 4,
    shadows: shadows,
    child: switch (s.selected) {
      true => _icon(f.metric(12, 14, 16), _on(f.color)),
      null => _dash(f.width, _on(f.color)),
      false => null,
    },
  );
}

Widget _comicMark(ChoiceFace f, ChoiceState s, ControlTouch? touch) {
  final a.ThemePalette p = f.palette;
  final a.ComicPrint print = a.ComicPrint(p);
  final bool on = s.selected ?? true;
  final bool held = s.enabled && (touch?.held ?? false);
  final bool lit = held || s.enabled && (touch?.hover ?? false);
  // The head of a table is as dark as the line, so the box turns inside out.
  final Color? head = switch (touch?.ground) {
    final Color ground
        when a.contrastRatio(ground.toARGB32(), print.line) < 3 =>
      ground,
    _ => null,
  };
  final Color line = s.invalid
      ? f.danger
      : Color(head == null ? print.line : p.card);
  final double weight =
      (s.invalid ? 3 : 2) +
      (!on || !lit
          ? 0
          : held
          ? 2
          : 1);
  final Color tint = Color(held ? p.accentHover : print.hover);
  final Color rest = lit ? tint : head ?? Color(p.card);
  Widget box(
    Size size,
    Color fill, {
    double radius = 2,
    ComicDots dots = ComicDots.none,
    double weight = 2,
    Color? line,
    Widget? child,
  }) => Container(
    width: size.width,
    height: size.height,
    alignment: Alignment.center,
    decoration: InkBox(
      fill: fill,
      line: line ?? Color(print.line),
      weight: weight,
      radius: radius,
      dots: dots,
      dot: const Color(a.ComicPrint.overprint),
    ),
    child: child,
  );
  final double side = f.width;
  Widget ringed(Widget mark, double radius) => !(touch?.focused ?? false)
      ? mark
      : CustomPaint(
          foregroundPainter: focusMark(
            f.theme,
            fill: rest,
            ground: touch?.ground,
            radius: radius,
          ),
          child: mark,
        );
  if (f.toggle) {
    // The thumb is wider than its capsule and hangs over both ends.
    final double height = f.trackHeight, thumb = height + 3;
    return ringed(
      Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          box(
            Size(side, height),
            on ? f.color : rest,
            radius: height / 2,
            dots: on ? ComicDots.even : ComicDots.none,
            weight: s.invalid ? 3 : 2,
            line: line,
          ),
          PositionedDirectional(
            start: on ? null : -2,
            end: on ? -2 : null,
            top: (height - thumb) / 2,
            child: box(
              Size.square(thumb),
              Color(
                !on
                    ? p.card
                    : held
                    ? p.accentHover
                    : print.caption,
              ),
              radius: thumb / 2,
              weight: lit ? 3 : 2,
            ),
          ),
        ],
      ),
      height / 2,
    );
  }
  if (f.radio) {
    return ringed(
      box(
        Size.square(side),
        on ? Color(p.card) : rest,
        radius: side / 2,
        weight: weight,
        line: line,
        child: on
            ? OverflowBox(
                maxWidth: side,
                maxHeight: side,
                child: Container(
                  width: side - 9 + 3,
                  height: side - 9 + 3,
                  decoration: BoxDecoration(
                    color: f.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Color(print.line), width: 1.5),
                  ),
                ),
              )
            : null,
      ),
      side / 2,
    );
  }
  final Color ink = _on(f.color);
  return ringed(
    Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        box(
          Size.square(side),
          on ? f.color : rest,
          weight: weight,
          line: line,
          child: s.selected == null
              ? Container(width: 12, height: 3, color: ink)
              : null,
        ),
        if (s.selected == true)
          PositionedDirectional(
            start: 0,
            top: -6,
            child: CustomPaint(
              size: Size.square(side + 6),
              painter: _BrushTick(ink),
            ),
          ),
      ],
    ),
    2,
  );
}

/// A brushed tick that breaks out of its box.
class _BrushTick extends CustomPainter {
  const _BrushTick(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    inkPath(a.ComicPrint.tick, scale: size.width / 32),
    Paint()..color = ink,
  );

  @override
  bool shouldRepaint(_BrushTick old) => old.ink != ink;
}

Widget _neubrutalism(ChoiceFace f, ChoiceState s) {
  final a.ThemePalette p = f.palette;
  final bool on = s.selected ?? true;
  final Color line = s.invalid ? f.danger : f.ring(on);
  final Color ink = _on(f.color);
  final List<BoxShadow> drop = <BoxShadow>[
    BoxShadow(color: Color(p.border), offset: Offset(2 + s.lift, 2 + s.lift)),
  ];
  if (f.toggle) {
    return _Track(
      size: Size(f.width, f.trackHeight),
      thumb: Size.square(f.trackHeight - 12),
      on: on,
      fill: on ? f.color : Color(p.card),
      line: line,
      width: 3,
      inset: 3,
      thumbFill: on ? ink : Color(p.border),
      shadows: drop,
    );
  }
  final Color fill = on ? f.color : Color(p.card);
  return _Box(
    size: f.width,
    round: f.radio,
    fill: fill,
    line: line,
    width: 3,
    shadows: drop,
    child: switch (s.selected) {
      true when f.radio => _dot(f.width / 2 - 3, ink),
      true => _Tick(f.width - 8, ink, .2, square: true),
      null => _dash(f.width, ink),
      false => null,
    },
  );
}

/// The mark answers to a pointer and to the keyboard for the whole row.
Widget _knowledgeBase(ChoiceFace f, ChoiceState s) => Builder(
  builder: (BuildContext context) {
    final ControlTouch? touch = ControlTouch.of(context);
    final bool held = touch?.held ?? false;
    final bool hover = held || (touch?.hover ?? false);
    final Color ring = Color(f.theme.colors.focusRing);
    Widget mark = _bookMark(f, s, hover: hover, held: held);
    if (hover) {
      mark = CustomPaint(
        foregroundPainter: PressedBlock(held: held && !f.radio),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            shape: f.radio ? BoxShape.circle : BoxShape.rectangle,
            border: Border.all(
              color: s.invalid ? f.danger : ring,
              width: 2,
              strokeAlign: BorderSide.strokeAlignCenter,
            ),
          ),
          child: mark,
        ),
      );
    }
    return touch?.focused ?? false
        ? CustomPaint(
            foregroundPainter: FocusRing.around(
              f.theme,
              radius: f.radio ? f.width / 2 : 0,
            ),
            child: mark,
          )
        : mark;
  },
);

Widget _bookMark(
  ChoiceFace f,
  ChoiceState s, {
  required bool hover,
  required bool held,
}) {
  final a.ThemePalette p = f.palette;
  final bool on = s.selected ?? true;
  final Color paper = held ? mix(p.primary, p.popover, .22) : Color(p.popover);
  // The secondary paper color would not show as ink.
  final bool blank = f.tone == a.ColorVariant.secondary;
  final Color ink = blank ? Color(p.foreground) : f.color;
  final Color line = s.invalid
      ? f.danger
      : on
      ? ink
      : Color(p.input);
  final double width = s.invalid ? 2 : 1;
  if (f.toggle) {
    return TwoCellSwitch(
      side: f.trackHeight - 6,
      on: on,
      ink: ink,
      tick: blank
          ? Color(p.background)
          : Color(
              f.theme.colors.foreground(
                a.ButtonVariant.values.byName(f.tone.name),
              ),
            ),
      edge: Color(p.input),
      line: line,
      paper: paper,
      rest: Color(p.accent),
      width: width,
    );
  }
  if (f.radio) {
    return _Box(
      size: f.width,
      round: true,
      fill: paper,
      line: line,
      width: width,
      child: on ? _dot(f.width / 2, ink) : null,
    );
  }
  return _Box(
    size: f.width,
    fill: paper,
    line: line,
    width: width,
    child: switch (s.selected) {
      true => OverflowBox(
        maxWidth: f.width * 1.3,
        maxHeight: f.width * 1.3,
        child: PenTick(f.width * 1.3, ink),
      ),
      null => _dash(f.width, ink),
      false => null,
    },
  );
}

/// A drawn tick. [weight] is the stroke as a part of the box.
class _Tick extends StatelessWidget {
  const _Tick(this.size, this.ink, this.weight, {this.square = false});
  final double size, weight;
  final Color ink;
  final bool square;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _TickPaint(ink, weight, square),
  );
}

class _TickPaint extends CustomPainter {
  const _TickPaint(this.ink, this.weight, this.square);
  final Color ink;
  final double weight;
  final bool square;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    canvas.drawPath(
      Path()
        ..moveTo(s * .18, s * .52)
        ..lineTo(s * .42, s * .76)
        ..lineTo(s * .84, s * .24),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, s * weight)
        ..strokeJoin = square ? StrokeJoin.miter : StrokeJoin.round
        ..strokeCap = square ? StrokeCap.square : StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_TickPaint old) =>
      old.ink != ink || old.weight != weight || old.square != square;
}

/// The stepped 12 px ring of a Windows option button, with its 4 px dot.
class _ClassicRing extends CustomPainter {
  const _ClassicRing(this.palette, this.field, this.selected, this.ink);
  final a.ThemePalette palette;
  final bool selected;
  final Color field, ink;

  static const List<int> _widths = <int>[
    4, 8, 10, 10, 12, 12, 12, 12, 10, 10, 8, 4, //
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final a.ClassicEdges e = a.ClassicEdges.of(palette);
    final Paint paint = pixelPaint(0);
    for (int y = 0; y < 12; y++) {
      final int start = (12 - _widths[y]) ~/ 2;
      for (int x = start; x < 12 - start; x++) {
        final int u = x < 6 ? x : 11 - x;
        final int v = y < 6 ? y : 11 - y;
        final bool outer = u == start || v == (12 - _widths[x]) ~/ 2;
        final bool inner =
            u == 1 || v == 1 || u == 2 && v <= 3 || v == 2 && u <= 3;
        final bool top = x + y < 11;
        paint.color = outer
            ? Color(top ? e.shade : e.highlight)
            : inner
            ? Color(top ? e.dark : e.light)
            : field;
        canvas.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), paint);
      }
    }
    if (!selected) return;
    canvas.translate(4, 4);
    SignPainter(PixelSign.dot, ink).paint(canvas, PixelSign.dot.size);
  }

  @override
  bool shouldRepaint(_ClassicRing old) =>
      palette != old.palette ||
      field != old.field ||
      selected != old.selected ||
      ink != old.ink;
}
