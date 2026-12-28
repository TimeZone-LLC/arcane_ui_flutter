import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_fill.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/painting.dart' show Color;

/// A color without rounding, as a field of a style.
a.Color colorOf(Color color) => a.Tint(color.toARGB32() & 0xffffff, color.a);

/// One field that can change little by little.
class Blend {
  const Blend(
    this.change,
    this.isIn,
    this.read,
    this._write, {
    this.isPaint = true,
  });

  /// The transition that names it. The others follow only `all`.
  final a.BoxChange? change;
  final bool Function(a.BoxStyle style) isIn;
  final Object Function(a.BoxStyle style, TextLook text) read;
  final a.BoxStyle Function(Object value) _write;

  /// Whether the layout stays the same.
  final bool isPaint;

  a.BoxStyle write(a.BoxStyle style, Object value) =>
      style.under(_write(value));

  Object? mix(Object from, Object to, double share) =>
      from == to ? to : mixValues(from, to, share);

  static Blend _length(
    a.Length? Function(a.BoxStyle style) read,
    a.BoxStyle Function(a.Length value) write, {
    a.BoxChange? change,
    a.Length other = a.Length.auto,
    bool isPaint = false,
  }) => Blend(
    change,
    (a.BoxStyle style) => read(style) != null,
    (a.BoxStyle style, TextLook text) => read(style) ?? other,
    (Object value) => write(value as a.Length),
    isPaint: isPaint,
  );

  static Blend _number(
    double? Function(a.BoxStyle style) read,
    a.BoxStyle Function(double value) write, {
    a.BoxChange? change,
    double other = 0,
    bool isPaint = false,
  }) => Blend(
    change,
    (a.BoxStyle style) => read(style) != null,
    (a.BoxStyle style, TextLook text) => read(style) ?? other,
    (Object value) => write(value as double),
    isPaint: isPaint,
  );

  static final List<Blend> all = <Blend>[
    Blend(
      a.BoxChange.color,
      (a.BoxStyle style) => style.color != null,
      (a.BoxStyle style, TextLook text) => text.color,
      (Object value) => a.BoxStyle(color: colorOf(value as Color)),
    ),
    Blend(
      a.BoxChange.background,
      (a.BoxStyle style) => style.background != null,
      (a.BoxStyle style, TextLook text) => switch (style.background) {
        null => const Color(0x00000000),
        final a.Color color => inkOf(color, text.color),
      },
      (Object value) => a.BoxStyle(background: colorOf(value as Color)),
    ),
    Blend(
      a.BoxChange.border,
      (a.BoxStyle style) => style.border != null,
      (a.BoxStyle style, TextLook text) =>
          _lines(style.border ?? a.BoxLines.none, text.color),
      (Object value) => a.BoxStyle(border: value as a.BoxLines),
    ),
    Blend(
      a.BoxChange.outline,
      (a.BoxStyle style) => style.outline != null,
      (a.BoxStyle style, TextLook text) =>
          _line(style.outline ?? a.BoxLine.none, text.color),
      (Object value) => a.BoxStyle(outline: value as a.BoxLine),
    ),
    Blend(
      a.BoxChange.shadow,
      (a.BoxStyle style) => style.shadows != null,
      (a.BoxStyle style, TextLook text) => _Shades(<a.Shade>[
        for (final a.Shade shade in style.shadows ?? const <a.Shade>[])
          a.Shade(
            colorOf(inkOf(shade.color, text.color)),
            x: shade.x,
            y: shade.y,
            blur: shade.blur,
            spread: shade.spread,
            inset: shade.inset,
          ),
      ]),
      (Object value) => a.BoxStyle(shadows: (value as _Shades).of),
    ),
    Blend(
      a.BoxChange.transform,
      (a.BoxStyle style) => style.transform != null,
      (a.BoxStyle style, TextLook text) =>
          _Steps(style.transform ?? const <a.BoxTransform>[]),
      (Object value) => a.BoxStyle(transform: (value as _Steps).of),
    ),
    Blend(
      a.BoxChange.shift,
      (a.BoxStyle style) => style.shift != null,
      (a.BoxStyle style, TextLook text) => style.shift ?? const a.Shift(),
      (Object value) => a.BoxStyle(shift: value as a.Shift),
    ),
    _number(
      (a.BoxStyle style) => style.opacity,
      (double value) => a.BoxStyle(opacity: value),
      change: a.BoxChange.opacity,
      other: 1,
      isPaint: true,
    ),
    Blend(
      a.BoxChange.visibility,
      (a.BoxStyle style) => style.visible != null,
      (a.BoxStyle style, TextLook text) => text.visible,
      (Object value) => a.BoxStyle(visible: value as bool),
    ),
    Blend(
      a.BoxChange.filter,
      (a.BoxStyle style) => style.filter != null,
      (a.BoxStyle style, TextLook text) => style.filter ?? a.BoxFilter.none,
      (Object value) => a.BoxStyle(filter: value as a.BoxFilter),
    ),
    Blend(
      a.BoxChange.backdrop,
      (a.BoxStyle style) => style.backdrop != null,
      (a.BoxStyle style, TextLook text) => style.backdrop ?? a.BoxFilter.none,
      (Object value) => a.BoxStyle(backdrop: value as a.BoxFilter),
    ),
    Blend(
      a.BoxChange.clip,
      (a.BoxStyle style) => style.clip != null || style.clipped != null,
      (a.BoxStyle style, TextLook text) =>
          style.clip ?? (style.clipped ?? false ? Look.shut : a.BoxClip.none),
      (Object value) => a.BoxStyle(clip: value as a.BoxClip),
    ),
    Blend(
      a.BoxChange.decoration,
      (a.BoxStyle style) => style.decorationColor != null,
      (a.BoxStyle style, TextLook text) => switch (style.decorationColor) {
        null => text.color,
        final a.Color color => inkOf(color, text.color),
      },
      (Object value) => a.BoxStyle(decorationColor: colorOf(value as Color)),
    ),
    Blend(
      a.BoxChange.decorationWidth,
      (a.BoxStyle style) => style.decorationWidth != null,
      (a.BoxStyle style, TextLook text) =>
          style.decorationWidth ?? const _Unset(),
      (Object value) =>
          a.BoxStyle(decorationWidth: value is double ? value : null),
    ),
    Blend(
      null,
      (a.BoxStyle style) => style.corners != null,
      (a.BoxStyle style, TextLook text) =>
          a.BoxCorners.square.merge(style.corners),
      (Object value) => a.BoxStyle(corners: value as a.BoxCorners),
    ),
    _number(
      (a.BoxStyle style) => style.outlineGap,
      (double value) => a.BoxStyle(outlineGap: value),
      isPaint: true,
    ),
    _length(
      (a.BoxStyle style) => style.decorationGap,
      (a.Length value) => a.BoxStyle(decorationGap: value),
      other: a.Length.zero,
      isPaint: true,
    ),
    _length(
      (a.BoxStyle style) => style.width,
      (a.Length value) => a.BoxStyle(width: value),
      change: a.BoxChange.width,
    ),
    _length(
      (a.BoxStyle style) => style.height,
      (a.Length value) => a.BoxStyle(height: value),
      change: a.BoxChange.height,
    ),
    _length(
      (a.BoxStyle style) => style.minWidth,
      (a.Length value) => a.BoxStyle(minWidth: value),
    ),
    _length(
      (a.BoxStyle style) => style.minHeight,
      (a.Length value) => a.BoxStyle(minHeight: value),
    ),
    _length(
      (a.BoxStyle style) => style.maxWidth,
      (a.Length value) => a.BoxStyle(maxWidth: value),
      other: a.Length.none,
    ),
    _length(
      (a.BoxStyle style) => style.maxHeight,
      (a.Length value) => a.BoxStyle(maxHeight: value),
      other: a.Length.none,
    ),
    _length(
      (a.BoxStyle style) => style.top,
      (a.Length value) => a.BoxStyle(top: value),
      change: a.BoxChange.top,
    ),
    _length(
      (a.BoxStyle style) => style.right,
      (a.Length value) => a.BoxStyle(right: value),
      change: a.BoxChange.right,
    ),
    _length(
      (a.BoxStyle style) => style.bottom,
      (a.Length value) => a.BoxStyle(bottom: value),
      change: a.BoxChange.bottom,
    ),
    _length(
      (a.BoxStyle style) => style.left,
      (a.Length value) => a.BoxStyle(left: value),
      change: a.BoxChange.left,
    ),
    _length(
      (a.BoxStyle style) => style.rowGap,
      (a.Length value) => a.BoxStyle(rowGap: value),
      other: a.Length.zero,
    ),
    _length(
      (a.BoxStyle style) => style.columnGap,
      (a.Length value) => a.BoxStyle(columnGap: value),
      other: a.Length.zero,
    ),
    _length(
      (a.BoxStyle style) => style.basis,
      (a.Length value) => a.BoxStyle(basis: value),
    ),
    _number(
      (a.BoxStyle style) => style.grow,
      (double value) => a.BoxStyle(grow: value),
    ),
    _number(
      (a.BoxStyle style) => style.shrink,
      (double value) => a.BoxStyle(shrink: value),
      other: 1,
    ),
    Blend(
      null,
      (a.BoxStyle style) => style.margin != null,
      (a.BoxStyle style, TextLook text) => a.Insets.zero.merge(style.margin),
      (Object value) => a.BoxStyle(margin: value as a.Insets),
      isPaint: false,
    ),
    Blend(
      null,
      (a.BoxStyle style) => style.padding != null,
      (a.BoxStyle style, TextLook text) => a.Insets.zero.merge(style.padding),
      (Object value) => a.BoxStyle(padding: value as a.Insets),
      isPaint: false,
    ),
    Blend(
      null,
      (a.BoxStyle style) => style.fontSize != null,
      (a.BoxStyle style, TextLook text) => a.Length.px(text.face.size),
      (Object value) => a.BoxStyle(fontSize: value as a.Length),
      isPaint: false,
    ),
    Blend(
      null,
      (a.BoxStyle style) => style.leading != null || style.lineHeight != null,
      (a.BoxStyle style, TextLook text) => switch ((text.line, text.leading)) {
        (final double line, _) => a.Length.px(line),
        (_, final double leading) => leading,
        _ => const _Unset(),
      },
      (Object value) => a.BoxStyle(
        leading: value is double ? value : null,
        lineHeight: value is a.Length ? value : null,
      ),
      isPaint: false,
    ),
    Blend(
      null,
      (a.BoxStyle style) => style.tracking != null,
      (a.BoxStyle style, TextLook text) => a.Length.px(text.face.tracking),
      (Object value) => a.BoxStyle(tracking: value as a.Length),
      isPaint: false,
    ),
  ];
}

/// Stands for a value that no style sets.
class _Unset {
  const _Unset();
}

class _Shades {
  const _Shades(this.of);
  final List<a.Shade> of;
  @override
  bool operator ==(Object other) =>
      other is _Shades && listEquals(of, other.of);
  @override
  int get hashCode => Object.hashAll(of);
}

class _Steps {
  const _Steps(this.of);
  final List<a.BoxTransform> of;
  @override
  bool operator ==(Object other) => other is _Steps && listEquals(of, other.of);
  @override
  int get hashCode => Object.hashAll(of);
}

a.BoxLine _line(a.BoxLine line, Color text) =>
    a.BoxLine(line.width, colorOf(inkOf(line.color, text)), line.style);

a.BoxLines _lines(a.BoxLines lines, Color text) => a.BoxLines.only(
  top: _line(lines.top ?? a.BoxLine.none, text),
  right: _line(lines.right ?? a.BoxLine.none, text),
  bottom: _line(lines.bottom ?? a.BoxLine.none, text),
  left: _line(lines.left ?? a.BoxLine.none, text),
);

double _between(double from, double to, double share) =>
    from + (to - from) * share;

a.Color _ink(a.Color from, a.Color to, double share) =>
    colorOf(mixInk(inkOf(from, _black), inkOf(to, _black), share));

const Color _black = Color(0xff000000);

a.Length? mixLengths(a.Length? from, a.Length? to, double share) {
  final a.Length one = from ?? a.Length.zero, other = to ?? a.Length.zero;
  if (one == other) return other;
  if (one is a.LengthKeyword || other is a.LengthKeyword) return null;
  return a.Length.sum(<a.Length>[
    a.Length.times(one, 1 - share),
    a.Length.times(other, share),
  ]);
}

a.BoxLine _mixLine(a.BoxLine from, a.BoxLine to, double share) =>
    a.BoxLine(to.width, _ink(from.color, to.color, share), to.style);

/// A value between two others, or null where there is none.
Object? mixValues(Object from, Object to, double share) {
  switch ((from, to)) {
    case (final Color one, final Color other):
      return mixInk(one, other, share.clamp(0, 1).toDouble());
    case (final double one, final double other):
      return _between(one, other, share);
    case (final bool one, final bool other):
      return share <= 0 ? one : (share >= 1 ? other : one || other);
    case (final a.Length one, final a.Length other):
      return mixLengths(one, other, share);
    case (final a.Shift one, final a.Shift other):
      final a.Length? x = mixLengths(one.x, other.x, share);
      final a.Length? y = mixLengths(one.y, other.y, share);
      return x == null || y == null ? null : a.Shift(x: x, y: y);
    case (final a.BoxFilter one, final a.BoxFilter other):
      return a.BoxFilter(
        blur: _between(one.blur, other.blur, share).clamp(0, 1e4).toDouble(),
        brightness: _between(one.brightness, other.brightness, share),
        contrast: _between(one.contrast, other.contrast, share),
        grayscale: _between(one.grayscale, other.grayscale, share),
        saturation: _between(one.saturation, other.saturation, share),
      );
    case (final a.BoxLine one, final a.BoxLine other):
      return _mixLine(one, other, share);
    case (final a.BoxLines one, final a.BoxLines other):
      return a.BoxLines.only(
        top: _mixLine(one.top!, other.top!, share),
        right: _mixLine(one.right!, other.right!, share),
        bottom: _mixLine(one.bottom!, other.bottom!, share),
        left: _mixLine(one.left!, other.left!, share),
      );
    case (final a.Insets one, final a.Insets other):
      final a.Length? top = mixLengths(one.top, other.top, share);
      final a.Length? right = mixLengths(one.right, other.right, share);
      final a.Length? bottom = mixLengths(one.bottom, other.bottom, share);
      final a.Length? left = mixLengths(one.left, other.left, share);
      if (top == null || right == null || bottom == null || left == null) {
        return null;
      }
      return a.Insets.only(top: top, right: right, bottom: bottom, left: left);
    case (final a.InsetClip one, final a.InsetClip other):
      final Object? sides = mixValues(one.sides, other.sides, share);
      return sides == null ? null : a.InsetClip(sides as a.Insets);
    case (final a.PolygonClip one, final a.PolygonClip other):
      return _mixPoints(one.points, other.points, share);
    case (final a.BoxCorners one, final a.BoxCorners other):
      return a.BoxCorners.only(
        topLeft: mixLengths(one.topLeft, other.topLeft, share),
        topRight: mixLengths(one.topRight, other.topRight, share),
        bottomRight: mixLengths(one.bottomRight, other.bottomRight, share),
        bottomLeft: mixLengths(one.bottomLeft, other.bottomLeft, share),
      );
    case (final _Shades one, final _Shades other):
      return _mixShades(one, other, share);
    case (final _Steps one, final _Steps other):
      return _mixSteps(one, other, share);
    case _:
      return null;
  }
}

/// Shapes with the same number of points blend point by point.
a.BoxClip? _mixPoints(List<a.Shift> from, List<a.Shift> to, double share) {
  if (from.length != to.length) return null;
  final List<a.Shift> points = <a.Shift>[];
  for (int i = 0; i < to.length; i++) {
    final Object? point = mixValues(from[i], to[i], share);
    if (point == null) return null;
    points.add(point as a.Shift);
  }
  return a.PolygonClip(points);
}

_Shades? _mixShades(_Shades from, _Shades to, double share) {
  final int count = from.of.length > to.of.length
      ? from.of.length
      : to.of.length;
  final List<a.Shade> shades = <a.Shade>[];
  for (int i = 0; i < count; i++) {
    final a.Shade? one = i < from.of.length ? from.of[i] : null;
    final a.Shade? other = i < to.of.length ? to.of[i] : null;
    final bool inset = (other ?? one)!.inset;
    if (one != null && other != null && one.inset != other.inset) return null;
    final a.Shade none = a.Shade(const a.Color(0x00000000), inset: inset);
    final a.Shade start = one ?? none, end = other ?? none;
    shades.add(
      a.Shade(
        _ink(start.color, end.color, share.clamp(0, 1).toDouble()),
        x: _between(start.x, end.x, share),
        y: _between(start.y, end.y, share),
        blur: _between(start.blur, end.blur, share).clamp(0, 1e4).toDouble(),
        spread: _between(start.spread, end.spread, share),
        inset: inset,
      ),
    );
  }
  return _Shades(shades);
}

/// Lists of the same kinds of steps blend step by step. One that is shorter
/// counts as ending with steps that do nothing.
_Steps? _mixSteps(_Steps from, _Steps to, double share) {
  final int count = from.of.length > to.of.length
      ? from.of.length
      : to.of.length;
  final List<a.BoxTransform> steps = <a.BoxTransform>[];
  for (int i = 0; i < count; i++) {
    final a.BoxTransform known = i < to.of.length ? to.of[i] : from.of[i];
    final a.BoxTransform still = switch (known) {
      a.Shift() => const a.Shift(),
      a.Turn() => const a.Turn(0),
      a.Zoom() => const a.Zoom(1),
    };
    final a.BoxTransform one = i < from.of.length ? from.of[i] : still;
    final a.BoxTransform other = i < to.of.length ? to.of[i] : still;
    switch ((one, other)) {
      case (a.Shift(), a.Shift()):
        final Object? shift = mixValues(one, other, share);
        if (shift == null) return null;
        steps.add(shift as a.Shift);
      case (a.Turn(degrees: final double b), a.Turn(degrees: final double c)):
        steps.add(a.Turn(_between(b, c, share)));
      case (
        a.Zoom(x: final double x1, y: final double y1),
        a.Zoom(x: final double x2, y: final double y2),
      ):
        steps.add(
          a.Zoom.axes(_between(x1, x2, share), _between(y1, y2, share)),
        );
      case _:
        return null;
    }
  }
  return _Steps(steps);
}
