import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/styled_faces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextStyle;

/// Browsers keep lengths in steps of 1/64 pixel and drop the rest.
double snap(double value) =>
    value.isFinite ? (value * 64).truncateToDouble() / 64 : value;

/// The next step up, as for the width of text.
double snapUp(double value) => (value * 64 - 1e-3).ceilToDouble() / 64;

/// What styles can ask about the window and the device.
@immutable
class Surroundings {
  const Surroundings({
    required this.window,
    this.textScale = 1,
    this.pixelRatio = 1,
    this.reducedMotion = false,
    this.sparesMotion = false,
    this.coarsePointer = false,
    this.forcedColors = false,
    this.dark = false,
    this.night = false,
  });

  final ui.Size window;
  final double textScale, pixelRatio;
  final bool reducedMotion, coarsePointer, forcedColors, dark;

  /// Whether the page is a dark one, whatever the device prefers.
  final bool night;

  /// Whether the page leaves out transitions for less motion.
  final bool sparesMotion;
  bool get changesAtOnce => sparesMotion && reducedMotion;

  double get rem => 16 * textScale;

  bool has(a.BoxDevice device) => switch (device) {
    a.BoxDevice.reducedMotion => reducedMotion,
    a.BoxDevice.reducedTransparency => false,
    a.BoxDevice.coarsePointer => coarsePointer,
    a.BoxDevice.forcedColors => forcedColors,
    a.BoxDevice.dark => dark,
    a.BoxDevice.print => false,
    a.BoxDevice.scriptless => false,
  };

  @override
  bool operator ==(Object other) =>
      other is Surroundings &&
      window == other.window &&
      textScale == other.textScale &&
      pixelRatio == other.pixelRatio &&
      reducedMotion == other.reducedMotion &&
      sparesMotion == other.sparesMotion &&
      coarsePointer == other.coarsePointer &&
      forcedColors == other.forcedColors &&
      dark == other.dark &&
      night == other.night;
  @override
  int get hashCode => Object.hash(
    window,
    textScale,
    pixelRatio,
    reducedMotion,
    sparesMotion,
    coarsePointer,
    forcedColors,
    dark,
    night,
  );
}

/// Knows the size inside the nearest containers, for the lengths that ask.
abstract interface class ContainerSizes {
  double? get containerWidth;
  double? get containerHeight;
}

/// The exact color that a style names.
ui.Color inkOf(a.Color color, ui.Color text) => switch (color) {
  a.TextInk() => text,
  a.Tint(:final double opacity) => ui.Color(
    color.value,
  ).withValues(alpha: opacity),
  _ => ui.Color(color.value),
};

/// A line that a box draws along all text inside it.
@immutable
class TextRule {
  const TextRule(this.kind, this.color, {this.gap, this.width});
  final a.TextDecoration kind;
  final ui.Color color;
  final double? gap, width;
  @override
  bool operator ==(Object other) =>
      other is TextRule &&
      kind == other.kind &&
      color == other.color &&
      gap == other.gap &&
      width == other.width;
  @override
  int get hashCode => Object.hash(kind, color, gap, width);
}

/// The face and size of some text, without its color.
@immutable
class TypeFace {
  const TypeFace({
    this.fonts = const <String>[],
    this.size = 16,
    this.weight = 400,
    this.slant = a.FontStyle.normal,
    this.tracking = 0,
    this.tabular = false,
  });
  final List<String> fonts;
  final double size, tracking;
  final int weight;
  final a.FontStyle slant;
  final bool tabular;

  static const Map<String, List<String>> _generic = <String, List<String>>{
    'sans-serif': <String>[],
    'system-ui': <String>[],
    a.BoxStyle.controlFont: <String>[],
    '-apple-system': <String>[],
    'BlinkMacSystemFont': <String>[],
    'ui-sans-serif': <String>[],
    'ui-monospace': <String>['packages/arcane_ui_flutter/Hack', 'monospace'],
  };

  static final Map<int, List<String>> _families = <int, List<String>>{};

  List<String> get families =>
      _families[Object.hashAll(fonts)] ??= List<String>.unmodifiable(<String>[
        for (final String font in fonts)
          if (_generic[font] case final List<String> stand)
            ...stand
          else ...<String>[font, ...?faceFallback(font)],
      ]);

  ui.TextStyle style(
    ui.Color color, {
    double wordSpacing = 0,
    double? height,
    List<ui.Shadow> shadows = const <ui.Shadow>[],
  }) {
    final List<String> names = families;
    return ui.TextStyle(
      color: color,
      fontFamily: names.firstOrNull,
      fontFamilyFallback: names.length > 1 ? names.sublist(1) : null,
      fontSize: size,
      fontWeight: ui.FontWeight(_real.weight),
      fontStyle: _real.slanted ? ui.FontStyle.italic : ui.FontStyle.normal,
      letterSpacing: tracking,
      wordSpacing: wordSpacing,
      height: height,
      fontFeatures: features,
      shadows: shadows.isEmpty ? null : shadows,
    );
  }

  /// The same face for a widget that breaks its own lines.
  TextStyle painting(
    ui.Color color, {
    double? height,
    List<ui.FontFeature> features = const <ui.FontFeature>[],
    List<ui.Shadow>? shadows,
  }) {
    final List<String> names = families;
    return TextStyle(
      inherit: false,
      color: color,
      fontFamily: names.firstOrNull,
      fontFamilyFallback: names.skip(1).toList(),
      fontSize: size,
      fontWeight: ui.FontWeight(_real.weight),
      fontStyle: _real.slanted ? ui.FontStyle.italic : ui.FontStyle.normal,
      letterSpacing: tracking,
      height: height,
      leadingDistribution: ui.TextLeadingDistribution.even,
      textBaseline: ui.TextBaseline.alphabetic,
      fontFeatures: <ui.FontFeature>[...this.features, ...features],
      shadows: shadows,
    );
  }

  List<ui.FontFeature> get features => <ui.FontFeature>[
    if (tabular) const ui.FontFeature.tabularFigures(),
    if (tracking != 0) ...const <ui.FontFeature>[
      ui.FontFeature.disable('liga'),
      ui.FontFeature.disable('clig'),
    ],
  ];

  double get widthOfX {
    final ui.Paragraph letter = paragraph('x', const ui.Color(0xff000000));
    final double width = letter.maxIntrinsicWidth - tracking;
    letter.dispose();
    return width;
  }

  ui.Paragraph paragraph(
    String text,
    ui.Color color, {
    double wordSpacing = 0,
    double? height,
    ui.TextDirection direction = ui.TextDirection.ltr,
    List<ui.Shadow> shadows = const <ui.Shadow>[],
  }) {
    final ui.ParagraphBuilder builder =
        ui.ParagraphBuilder(ui.ParagraphStyle(textDirection: direction))
          ..pushStyle(
            style(
              color,
              wordSpacing: wordSpacing,
              height: height,
              shadows: shadows,
            ),
          );
    builder.addText(text);
    return builder.build()
      ..layout(const ui.ParagraphConstraints(width: double.infinity));
  }

  static final Map<(List<String>, int, a.FontStyle), Face> _faces =
      <(List<String>, int, a.FontStyle), Face>{};

  Face get _real {
    final List<String> names = families;
    return _faces[(names, weight, slant)] ??= Faces.pick(names, weight, slant);
  }

  static final Map<TypeFace, FaceMeasures> _measures =
      <TypeFace, FaceMeasures>{};

  FaceMeasures get measures {
    return _measures[this] ??= FaceMeasures._of(this);
  }

  /// Faces that arrive late have other measures than their stand-ins.
  static void forgetMeasures() {
    _measures.clear();
    _families.clear();
    _faces.clear();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TypeFace &&
          size == other.size &&
          weight == other.weight &&
          slant == other.slant &&
          tracking == other.tracking &&
          tabular == other.tabular &&
          listEquals(fonts, other.fonts);
  @override
  int get hashCode => Object.hash(
    size,
    weight,
    slant,
    tracking,
    tabular,
    Object.hashAll(fonts),
  );
}

/// Whole pixels above and below the baseline, as browsers round them.
class FaceMeasures {
  const FaceMeasures(
    this.ascent,
    this.descent,
    this.gap,
    this.xHeight,
    this.zero,
  );

  factory FaceMeasures._of(TypeFace face) {
    const ui.Color ink = ui.Color(0xff000000);
    final ui.Paragraph paragraph = face.paragraph('0', ink);
    final ui.LineMetrics line = paragraph.computeLineMetrics().first;
    final double zero = paragraph.maxIntrinsicWidth - face.tracking;
    paragraph.dispose();
    // The engine shares the line gap out to both sides of a line, but not of
    // a letter in a line with a height of its own.
    final ui.Paragraph bare = face.paragraph('0', ink, height: 1);
    final ui.Rect letter = bare.getGlyphInfoAt(0)!.graphemeClusterLayoutBounds;
    bare.dispose();
    final double extra = line.unscaledAscent + line.descent - letter.height;
    final double gap = extra > .01 ? extra : 0;
    return FaceMeasures(
      (line.unscaledAscent - gap / 2).roundToDouble(),
      (line.descent - gap / 2).roundToDouble(),
      gap.roundToDouble(),
      face.size * (_xHeights[face.fonts.firstOrNull] ?? .52),
      zero,
    );
  }

  final double ascent, descent, gap, xHeight, zero;
  double get height => ascent + descent;

  static const Map<String, double> _xHeights = <String, double>{
    'Inter': .546,
    'Hack': .547,
    'Hanken Grotesk': .494,
    'Space Grotesk': .486,
    'Space Mono': .496,
    'Source Serif 4': .475,
    'Syne': .5,
  };
}

/// The fields that reach the text of every box inside.
@immutable
class TextLook {
  const TextLook({
    this.color = const ui.Color(0xff000000),
    this.face = const TypeFace(),
    this.shades = const <a.Shade>[],
    this.leading,
    this.line,
    this.align = a.TextAlign.start,
    this.transform = a.TextTransform.none,
    this.whiteSpace = a.WhiteSpace.normal,
    this.filling = a.LineFilling.greedy,
    this.breaking = a.WordBreaking.normal,
    this.picking = a.TextPicking.auto,
    this.cursor,
    this.visible = true,
    this.catchesPointer = true,
    this.rules = const <TextRule>[],
    this.marker = a.BoxMarker.none,
    this.markerColor,
  });

  final ui.Color color;
  final TypeFace face;

  /// Behind the letters, the first one on top.
  final List<a.Shade> shades;

  /// The height of a line in pixels, or as a share of the letters. Without
  /// both it is what the font asks for.
  final double? line, leading;
  final a.TextAlign align;
  final a.TextTransform transform;
  final a.WhiteSpace whiteSpace;
  final a.LineFilling filling;
  final a.WordBreaking breaking;
  final a.TextPicking picking;
  final a.BoxCursor? cursor;
  final bool visible, catchesPointer;
  final List<TextRule> rules;
  final a.BoxMarker marker;

  /// Null takes the color of the text beside the mark.
  final a.Color? markerColor;

  /// The engine paints the last one on top, and blurs by its own measure.
  List<ui.Shadow> shadows(ui.Color color) => shades.isEmpty
      ? const <ui.Shadow>[]
      : <ui.Shadow>[
          for (final a.Shade shade in shades.reversed)
            ui.Shadow(
              color: inkOf(shade.color, color),
              offset: ui.Offset(shade.x, shade.y),
              blurRadius: math.max(0, (shade.blur / 2 - .5) / .57735),
            ),
        ];

  double get lineHeight => switch ((line, leading)) {
    (final double line, _) => line,
    (_, final double leading) => snap(snap(face.size) * leading),
    _ => face.measures.height + face.measures.gap,
  };

  bool get wraps =>
      whiteSpace != a.WhiteSpace.nowrap && whiteSpace != a.WhiteSpace.pre;
  bool get keepsSpaces =>
      whiteSpace == a.WhiteSpace.pre ||
      whiteSpace == a.WhiteSpace.preWrap ||
      whiteSpace == a.WhiteSpace.breakSpaces;
  bool get keepsLines => keepsSpaces || whiteSpace == a.WhiteSpace.preLine;

  /// This look with the text fields of [style] over it. A box that starts a
  /// line of its own [resets] the lines that run along the text around it.
  TextLook under(
    a.BoxStyle style,
    Surroundings around, {
    ContainerSizes? sizes,
    bool resets = false,
  }) {
    final TypeFace face = _face(style, around, sizes);
    late final LookScale scale = LookScale(
      face: face,
      around: around,
      sizes: sizes,
      whole: face.size,
    );
    final ui.Color color = switch (style.color) {
      null || a.TextInk() => this.color,
      final a.Color own => inkOf(own, this.color),
    };
    List<TextRule> rules = resets ? const <TextRule>[] : this.rules;
    if (style.decoration case final a.TextDecoration kind
        when kind != a.TextDecoration.none) {
      rules = <TextRule>[
        ...rules,
        TextRule(
          kind,
          switch (style.decorationColor) {
            null => color,
            final a.Color own => inkOf(own, color),
          },
          gap: style.decorationGap?.resolve(scale),
          width: style.decorationWidth,
        ),
      ];
    }
    final double? line = style.lineHeight?.resolve(scale);
    final TextLook next = TextLook(
      color: color,
      face: face,
      shades: style.textShadows ?? shades,
      line: line != null
          ? math.max(0, snap(line))
          : style.leading == null
          ? this.line
          : null,
      leading: line != null ? null : style.leading ?? leading,
      align: style.textAlign ?? align,
      transform: style.textTransform ?? transform,
      whiteSpace:
          style.whiteSpace ??
          (style.lineFilling == null ? whiteSpace : wrapping(whiteSpace)),
      filling: style.lineFilling ?? filling,
      breaking: style.wordBreaking ?? breaking,
      picking: style.textPicking ?? picking,
      cursor: style.cursor ?? cursor,
      visible: style.visible ?? visible,
      catchesPointer: style.catchesPointer ?? catchesPointer,
      rules: rules,
      marker: style.marker ?? marker,
      markerColor: style.markerColor ?? markerColor,
    );
    return next == this ? this : next;
  }

  TypeFace _face(a.BoxStyle style, Surroundings around, ContainerSizes? sizes) {
    if (style.fonts == null &&
        style.fontSize == null &&
        style.weight == null &&
        style.slant == null &&
        style.tracking == null &&
        style.tabularFigures == null) {
      return face;
    }
    LookScale scale(TypeFace face) =>
        LookScale(face: face, around: around, sizes: sizes);
    final double size = switch (style.fontSize) {
      null => face.size,
      final a.Length size =>
        size.resolve(scale(face).of(face.size)) ?? face.size,
    };
    final TypeFace own = TypeFace(
      fonts: style.fonts ?? face.fonts,
      size: size,
      weight: style.weight ?? face.weight,
      slant: style.slant ?? face.slant,
      tracking: face.tracking,
      tabular: style.tabularFigures ?? face.tabular,
    );
    final double? tracking = style.tracking?.resolve(scale(own).of(null));
    return tracking == null
        ? own
        : TypeFace(
            fonts: own.fonts,
            size: own.size,
            weight: own.weight,
            slant: own.slant,
            tracking: tracking,
            tabular: own.tabular,
          );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TextLook &&
          color == other.color &&
          face == other.face &&
          listEquals(shades, other.shades) &&
          line == other.line &&
          leading == other.leading &&
          align == other.align &&
          transform == other.transform &&
          whiteSpace == other.whiteSpace &&
          filling == other.filling &&
          breaking == other.breaking &&
          picking == other.picking &&
          cursor == other.cursor &&
          visible == other.visible &&
          catchesPointer == other.catchesPointer &&
          listEquals(rules, other.rules) &&
          marker == other.marker &&
          markerColor == other.markerColor;

  /// Whether text in both looks takes the same room.
  bool measuresLike(TextLook other) =>
      face == other.face &&
      line == other.line &&
      leading == other.leading &&
      align == other.align &&
      transform == other.transform &&
      whiteSpace == other.whiteSpace &&
      filling == other.filling &&
      breaking == other.breaking &&
      (marker == a.BoxMarker.none) == (other.marker == a.BoxMarker.none);

  @override
  int get hashCode => Object.hash(
    color,
    face,
    line,
    leading,
    align,
    transform,
    whiteSpace,
    filling,
    breaking,
    picking,
    cursor,
    visible,
    catchesPointer,
    marker,
    markerColor,
  );
}

/// Measures the zero of the font only for the styles that ask for it.
class LookScale implements a.LengthScale {
  LookScale({required this.face, required this.around, this.sizes, this.whole});
  final TypeFace face;
  final Surroundings around;
  final ContainerSizes? sizes;

  @override
  final double? whole;
  @override
  double get viewportWidth => around.window.width;
  @override
  double get viewportHeight => around.window.height;
  @override
  double? get containerWidth => sizes?.containerWidth;
  @override
  double? get containerHeight => sizes?.containerHeight;
  @override
  double get rem => around.rem;
  @override
  double get em => face.size;
  @override
  double get ch => face.measures.zero;

  @override
  LookScale of(double? whole) =>
      LookScale(face: face, around: around, sizes: sizes, whole: whole);
}

/// A way to fill lines asks for lines, so it takes back what kept the text in
/// one.
a.WhiteSpace wrapping(a.WhiteSpace value) => switch (value) {
  a.WhiteSpace.nowrap => a.WhiteSpace.normal,
  a.WhiteSpace.pre => a.WhiteSpace.preWrap,
  _ => value,
};

/// How a box takes part in the layout around and inside it.
enum Flow {
  block,
  inline,
  inlineBlock,
  flex,
  inlineFlex,
  grid,
  table,
  tableCaption,
  tableRows,
  tableRow,
  tableCell,

  /// Only what is in the box takes part, in the box around it.
  contents,
  none;

  bool get sitsInLine =>
      this == inline || this == inlineBlock || this == inlineFlex;
}

/// The space or the lines on the four sides of a box, in pixels.
@immutable
class Sides {
  const Sides(this.top, this.right, this.bottom, this.left);
  static const Sides none = Sides(0, 0, 0, 0);
  final double top, right, bottom, left;
  double get across => left + right;
  double get along => top + bottom;
  Sides operator +(Sides other) => Sides(
    top + other.top,
    right + other.right,
    bottom + other.bottom,
    left + other.left,
  );
}

/// All values of a box once conditions, motion and inheritance are applied.
@immutable
class Look {
  const Look(this.style, this.text, this.around, this.flow, {this.sizes});
  final a.BoxStyle style;
  final TextLook text;
  final Surroundings around;
  final ContainerSizes? sizes;

  /// Follows the tag until a style sets a display.
  final Flow flow;

  double? length(a.Length? value, double? whole) => value == null
      ? null
      : switch (value.resolve(
          LookScale(
            face: text.face,
            around: around,
            sizes: sizes,
            whole: whole,
          ),
        )) {
          final double pixels => snap(pixels),
          null => null,
        };

  double lengthOr(a.Length? value, double? whole, [double other = 0]) =>
      length(value, whole) ?? other;

  /// Percentages on every side refer to the width around the box.
  Sides padding(double whole) => switch (style.padding) {
    null => Sides.none,
    final a.Insets space => Sides(
      math.max(0, lengthOr(space.top, whole)),
      math.max(0, lengthOr(space.right, whole)),
      math.max(0, lengthOr(space.bottom, whole)),
      math.max(0, lengthOr(space.left, whole)),
    ),
  };

  Sides get border => switch (style.border) {
    null => Sides.none,
    final a.BoxLines lines => Sides(
      lineWidth(lines.top),
      lineWidth(lines.right),
      lineWidth(lines.bottom),
      lineWidth(lines.left),
    ),
  };

  /// A line covers whole device pixels, and at least one.
  double lineWidth(a.BoxLine? line) {
    if (line == null || line.style == a.LineStyle.none || line.width <= 0) {
      return 0;
    }
    final double device = line.width * around.pixelRatio;
    return (device < 1 ? 1 : device.floorToDouble()) / around.pixelRatio;
  }

  a.BoxPosition get position => style.position ?? a.BoxPosition.flow;
  bool get leavesFlow =>
      position == a.BoxPosition.absolute || position == a.BoxPosition.fixed;

  a.BoxOverflow get _x => style.overflowX ?? a.BoxOverflow.visible;
  a.BoxOverflow get _y => style.overflowY ?? a.BoxOverflow.visible;
  static bool _open(a.BoxOverflow value) =>
      value == a.BoxOverflow.visible || value == a.BoxOverflow.clip;

  /// One axis that scrolls makes the other one scroll as well.
  a.BoxOverflow get overflowX => _x == a.BoxOverflow.visible && !_open(_y)
      ? a.BoxOverflow.auto
      : _x == a.BoxOverflow.clip && !_open(_y)
      ? a.BoxOverflow.hidden
      : _x;
  a.BoxOverflow get overflowY => _y == a.BoxOverflow.visible && !_open(_x)
      ? a.BoxOverflow.auto
      : _y == a.BoxOverflow.clip && !_open(_x)
      ? a.BoxOverflow.hidden
      : _y;

  bool get clips =>
      overflowX != a.BoxOverflow.visible || overflowY != a.BoxOverflow.visible;

  /// Whether the box has a scroll position, if only for its code.
  bool get scrolls => !_open(overflowX) || !_open(overflowY);

  bool get transforms =>
      flow != Flow.inline &&
      ((style.transform?.isNotEmpty ?? false) || style.shift != null);
  bool get filters => (style.filter ?? a.BoxFilter.none) != a.BoxFilter.none;
  bool get blursBackdrop =>
      (style.backdrop ?? a.BoxFilter.none) != a.BoxFilter.none;

  bool get blends => (style.blend ?? a.BoxBlend.normal) != a.BoxBlend.normal;

  /// The shape that the box shows in, or null for all of it.
  a.BoxClip? get clip => switch (style.clip) {
    null => style.clipped ?? false ? shut : null,
    a.NoClip() => null,
    final a.BoxClip clip => clip,
  };

  /// Leaves nothing of a box.
  static const a.BoxClip shut = a.BoxClip.inset(
    a.Insets.all(a.Length.percent(50)),
  );

  /// Whether the lower end of the box fades while more lies below it.
  bool get fades => (style.scrollFade?.length ?? 0) > 0;

  /// The pictures that say how much of the box shows.
  List<a.BoxFill> get mask => style.scrollFade == null
      ? style.mask ?? const <a.BoxFill>[]
      : const <a.BoxFill>[];

  /// Whether the boxes inside can ask how large this one is.
  bool get isContainer =>
      style.container != null || style.containsHeight != null;
  bool get containsHeight => style.containsHeight ?? false;

  /// Whether absolute boxes inside are placed against this one.
  bool get holdsAbsolute =>
      position != a.BoxPosition.flow || transforms || filters || blursBackdrop;
  bool get holdsFixed => transforms || filters || blursBackdrop;

  /// Whether the box and its content paint as one layer.
  bool get stacks =>
      (style.opacity ?? 1) < 1 ||
      clip != null ||
      blends ||
      fades ||
      transforms ||
      filters ||
      blursBackdrop ||
      mask.isNotEmpty ||
      position == a.BoxPosition.fixed ||
      position == a.BoxPosition.sticky ||
      (position != a.BoxPosition.flow && style.layer != null);

  /// Whether both looks lead to the same boxes.
  bool measuresLike(Look other) {
    if (flow != other.flow ||
        around != other.around ||
        !text.measuresLike(other.text)) {
      return false;
    }
    if (identical(style, other.style)) return true;
    final a.BoxStyle a1 = style, b1 = other.style;
    return a1.under(_paintOnly) == b1.under(_paintOnly) &&
        border.isSame(other.border) &&
        transforms == other.transforms &&
        filters == other.filters &&
        blursBackdrop == other.blursBackdrop;
  }

  static final a.BoxStyle _paintOnly = _painted.under(
    const a.BoxStyle(before: a.BoxPiece(_painted), after: a.BoxPiece(_painted)),
  );
  static const a.BoxStyle _painted = a.BoxStyle(
    layer: 0,
    background: a.Color(0),
    fills: <a.BoxFill>[],
    border: a.BoxLines.none,
    corners: a.BoxCorners.square,
    shadows: <a.Shade>[],
    outline: a.BoxLine.none,
    outlineGap: 0,
    opacity: 1,
    visible: true,
    filter: a.BoxFilter.none,
    backdrop: a.BoxFilter.none,
    mask: <a.BoxFill>[],
    transform: <a.BoxTransform>[],
    shift: a.Shift(),
    pivot: a.Alignment.center,
    clipped: false,
    clip: a.BoxClip.none,
    blend: a.BoxBlend.normal,
    groundReach: a.BoxReach.border,
    scrollFade: a.ScrollFade.none,
    fit: a.BoxFit.fill,
    fitPoint: a.Shift(),
    color: a.Color(0),
    fonts: <String>[],
    fontSize: a.Length.zero,
    weight: 400,
    slant: a.FontStyle.normal,
    leading: 1,
    tracking: a.Length.zero,
    tabularFigures: false,
    textShadows: <a.Shade>[],
    decoration: a.TextDecoration.none,
    decorationColor: a.Color(0),
    decorationGap: a.Length.zero,
    decorationWidth: 0,
    cursor: a.BoxCursor.normal,
    textPicking: a.TextPicking.auto,
    catchesPointer: true,
    touchPanning: a.TouchPanning.auto,
    transitions: <a.BoxTransition>[],
    animation: a.BoxAnimation.none,
    scrollbars: true,
    holdsScrollX: false,
    holdsScrollY: false,
    marker: a.BoxMarker.none,
    markerColor: a.Color(0),
  );
}

extension on Sides {
  bool isSame(Sides other) =>
      top == other.top &&
      right == other.right &&
      bottom == other.bottom &&
      left == other.left;
}
