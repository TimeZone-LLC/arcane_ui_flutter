import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_path.dart';
import 'package:arcane_ui_flutter/src/styled_pictures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Asks for the pictures of [style], also for a box that is out of sight.
void loadFills(a.BoxStyle style, VoidCallback onPicture) {
  for (final List<a.BoxFill>? fills in <List<a.BoxFill>?>[
    style.fills,
    style.mask,
  ]) {
    if (fills == null) continue;
    for (final a.BoxFill fill in fills) {
      if (fill is a.PictureFill) PictureShelf.find(fill.source, onPicture);
    }
  }
}

/// Paints the color of a box and the pictures over it.
class FillPainter {
  const FillPainter({
    required this.look,
    required this.box,
    required this.area,
    required this.onPicture,
    this.window,
  });
  final Look look;

  /// What gets painted.
  final RRect box;

  /// What sizes and positions refer to.
  final Rect area;

  /// The window, for fills that stay with it.
  final Rect? window;

  /// Runs when a picture has loaded.
  final VoidCallback onPicture;

  void paint(Canvas canvas) {
    final a.Color? background = look.style.background;
    if (background != null) {
      final Color color = inkOf(background, look.text.color);
      if (color.a > 0) canvas.drawRRect(box, Paint()..color = color);
    }
    final List<a.BoxFill>? fills = look.style.fills;
    if (fills == null || fills.isEmpty) return;
    for (final a.BoxFill fill in fills.reversed) {
      _paintFill(canvas, fill);
    }
  }

  /// Leaves only the part of the canvas that [fill] covers.
  void mask(Canvas canvas, a.BoxFill fill) {
    canvas.saveLayer(null, Paint()..blendMode = BlendMode.dstIn);
    _paintFill(canvas, fill);
    canvas.restore();
  }

  void _paintFill(Canvas canvas, a.BoxFill fill) {
    final a.FillPlace place = fill.place;
    final Rect area = place.pinned ? window ?? this.area : this.area;
    if (area.isEmpty) return;
    ui.Image? picture;
    if (fill is a.PictureFill) {
      picture = PictureShelf.find(fill.source, onPicture);
      if (picture == null) return;
    }
    final Size size = _sizeOf(fill, area.size, picture);
    if (size.isEmpty) return;
    final Offset at =
        area.topLeft +
        Offset(
          look.lengthOr(place.x, area.width - size.width),
          look.lengthOr(place.y, area.height - size.height),
        );
    final Rect tile = at & size;
    final Rect shown = box.outerRect;
    if (!place.repeat) {
      if (!tile.overlaps(shown)) return;
      canvas
        ..save()
        ..clipRRect(box);
      _paintTile(canvas, fill, tile, picture);
      canvas.restore();
      return;
    }
    if (tile.left <= shown.left &&
        tile.top <= shown.top &&
        tile.right >= shown.right &&
        tile.bottom >= shown.bottom &&
        fill is! a.PictureFill &&
        fill is! a.DrawingFill) {
      canvas.drawRRect(box, Paint()..shader = _shaderOf(fill, tile));
      return;
    }
    canvas
      ..save()
      ..clipRRect(box);
    final double left =
        tile.left - ((tile.left - shown.left) / size.width).ceil() * size.width;
    final double top =
        tile.top - ((tile.top - shown.top) / size.height).ceil() * size.height;
    final int columns = ((shown.right - left) / size.width).ceil();
    final int rows = ((shown.bottom - top) / size.height).ceil();
    final double ratio = look.around.pixelRatio;
    if (columns * rows > 48 && _isWhole(size, ratio)) {
      final ui.Image stamp = _stampOf(fill, size, picture, ratio);
      final Float64List grid = Float64List(16)
        ..[0] = 1 / ratio
        ..[5] = 1 / ratio
        ..[10] = 1
        ..[12] = left
        ..[13] = top
        ..[15] = 1;
      canvas.drawRect(
        shown,
        Paint()
          ..shader = ui.ImageShader(
            stamp,
            TileMode.repeated,
            TileMode.repeated,
            grid,
          ),
      );
    } else {
      for (int row = 0; row < rows; row++) {
        for (int column = 0; column < columns; column++) {
          _paintTile(
            canvas,
            fill,
            Offset(left + column * size.width, top + row * size.height) & size,
            picture,
          );
        }
      }
    }
    canvas.restore();
  }

  static bool _isWhole(Size size, double ratio) {
    bool whole(double value) =>
        (value * ratio - (value * ratio).roundToDouble()).abs() < 1e-3;
    return whole(size.width) && whole(size.height);
  }

  static final Map<(a.BoxFill, Size, double, Color), ui.Image> _stamps =
      <(a.BoxFill, Size, double, Color), ui.Image>{};

  /// One tile as pixels, so that a fine pattern costs a single draw.
  ui.Image _stampOf(
    a.BoxFill fill,
    Size size,
    ui.Image? picture,
    double ratio,
  ) {
    final (a.BoxFill, Size, double, Color) key = (
      fill,
      size,
      ratio,
      look.text.color,
    );
    final ui.Image? ready = _stamps[key];
    if (ready != null) return ready;
    if (_stamps.length > 32) _stamps.clear();
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder)..scale(ratio);
    _paintTile(canvas, fill, Offset.zero & size, picture);
    final ui.Picture record = recorder.endRecording();
    final ui.Image stamp = record.toImageSync(
      (size.width * ratio).round(),
      (size.height * ratio).round(),
    );
    record.dispose();
    return _stamps[key] = stamp;
  }

  Size _sizeOf(a.BoxFill fill, Size area, ui.Image? picture) {
    final a.FillPlace place = fill.place;
    final a.DrawingFill? drawing = fill is a.DrawingFill ? fill : null;
    final double? ratio = picture != null
        ? picture.width / picture.height
        : drawing == null
        ? null
        : 1;
    if (place.fit != a.FillFit.sized) {
      if (ratio == null) return area;
      final bool byWidth =
          (place.fit == a.FillFit.contain) ==
          (area.width / area.height <= ratio);
      return byWidth
          ? Size(area.width, area.width / ratio)
          : Size(area.height * ratio, area.height);
    }
    final double? width = look.length(place.width, area.width);
    final double? height = look.length(place.height, area.height);
    if (width != null && height != null) return Size(width, height);
    if (ratio == null) return Size(width ?? area.width, height ?? area.height);
    if (width != null) return Size(width, width / ratio);
    if (height != null) return Size(height * ratio, height);
    if (drawing != null) return Size.square(drawing.grid);
    return Size(picture!.width.toDouble(), picture.height.toDouble());
  }

  void _paintTile(Canvas canvas, a.BoxFill fill, Rect tile, ui.Image? picture) {
    if (picture != null) {
      canvas.drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        tile,
        Paint()..filterQuality = FilterQuality.medium,
      );
      return;
    }
    if (fill is a.DrawingFill) {
      canvas
        ..save()
        ..clipRect(tile);
      paintDrawing(
        canvas,
        tile,
        fill.paths,
        Size.square(fill.grid),
        stroke: fill.stroke,
        color: inkOf(fill.color, look.text.color),
      );
      canvas.restore();
      return;
    }
    canvas.drawRect(tile, Paint()..shader = _shaderOf(fill, tile));
  }

  ui.Shader? _shaderOf(a.BoxFill fill, Rect tile) => switch (fill) {
    a.LinearFill() => _linear(fill, tile),
    a.RadialFill() => _radial(fill, tile),
    a.PictureFill() || a.DrawingFill() => null,
  };

  ui.Shader _linear(a.LinearFill fill, Rect tile) {
    final double angle = fill.degrees * math.pi / 180;
    final double x = math.sin(angle), y = -math.cos(angle);
    final double length = (tile.width * x).abs() + (tile.height * y).abs();
    final Offset way = Offset(x, y);
    final Offset from = tile.center - way * (length / 2);
    final _Ramp ramp = _Ramp.of(fill.stops, look, length);
    return ui.Gradient.linear(
      from + way * (ramp.start * length),
      from + way * (ramp.end * length),
      ramp.colors,
      ramp.places,
    );
  }

  ui.Shader _radial(a.RadialFill fill, Rect tile) {
    final Offset center =
        tile.topLeft +
        Offset(
          look.lengthOr(fill.x, tile.width),
          look.lengthOr(fill.y, tile.height),
        );
    final double wide = math.max(
      (center.dx - tile.left).abs(),
      (tile.right - center.dx).abs(),
    );
    final double tall = math.max(
      (center.dy - tile.top).abs(),
      (tile.bottom - center.dy).abs(),
    );
    double radiusX, radiusY;
    if (fill.width != null) {
      radiusX = look.lengthOr(fill.width, tile.width);
      radiusY = fill.circle ? radiusX : look.lengthOr(fill.height, tile.height);
    } else if (fill.circle) {
      radiusX = radiusY = math.sqrt(wide * wide + tall * tall);
    } else {
      radiusX = wide * math.sqrt2;
      radiusY = tall * math.sqrt2;
    }
    radiusX = math.max(radiusX, 1e-3);
    radiusY = math.max(radiusY, 1e-3);
    final _Ramp ramp = _Ramp.of(fill.stops, look, radiusX, fromZero: true);
    final double squeeze = radiusY / radiusX;
    final Matrix4 matrix = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(1, squeeze, 1, 1);
    return ui.Gradient.radial(
      Offset.zero,
      radiusX * ramp.end,
      ramp.colors,
      ramp.places,
      TileMode.clamp,
      matrix.storage,
    );
  }
}

/// The stops of a gradient between 0 and 1. Its own line can start before that
/// and end after it.
class _Ramp {
  const _Ramp(this.start, this.end, this.colors, this.places);

  factory _Ramp.of(
    List<a.ColorStop> stops,
    Look look,
    double length, {
    bool fromZero = false,
  }) {
    final List<Color> colors = <Color>[
      for (final a.ColorStop stop in stops) inkOf(stop.color, look.text.color),
    ];
    if (colors.isEmpty) colors.add(const Color(0x00000000));
    final List<double?> read = <double?>[
      for (final a.ColorStop stop in stops)
        switch (look.length(stop.at, length)) {
          final double at => length == 0 ? 0 : at / length,
          null => null,
        },
    ];
    if (read.isEmpty) read.add(0);
    read
      ..first ??= 0
      ..last ??= 1;
    double least = read.first!;
    for (int i = 1; i < read.length; i++) {
      if (read[i] case final double at) read[i] = least = math.max(least, at);
    }
    final List<double> at = <double>[];
    for (int i = 0; i < read.length; i++) {
      if (read[i] case final double value) {
        at.add(value);
        continue;
      }
      int next = i;
      while (read[next] == null) {
        next++;
      }
      final double before = at.last;
      at.add(before + (read[next]! - before) / (next - i + 1));
    }
    final double from = fromZero ? 0 : math.min(0, at.first);
    final double end = math.max(1, at.last);
    final List<Color> outColors = <Color>[];
    final List<double> outPlaces = <double>[];
    void add(double place, Color color) {
      outColors.add(color);
      outPlaces.add(((place - from) / (end - from)).clamp(0, 1));
    }

    if (at.first > from) add(from, colors.first);
    for (int i = 0; i < colors.length; i++) {
      add(at[i], colors[i]);
      if (i + 1 < colors.length) {
        _blend(at[i], colors[i], at[i + 1], colors[i + 1], add);
      }
    }
    if (at.last < end || colors.length == 1) add(end, colors.last);
    return _Ramp(from, end, outColors, outPlaces);
  }

  /// A browser blends colors by the share in which they are seen, and Flutter
  /// blends color and opacity apart. Steps in between make up for it.
  static void _blend(
    double from,
    Color one,
    double to,
    Color other,
    void Function(double place, Color color) add,
  ) {
    if (one.a == other.a || to <= from) return;
    if (one.a == 0 || other.a == 0) {
      if (one.a == 0) add(from, other.withValues(alpha: 0));
      if (other.a == 0) add(to, one.withValues(alpha: 0));
      return;
    }
    const int steps = 8;
    for (int i = 1; i < steps; i++) {
      add(from + (to - from) * i / steps, mixInk(one, other, i / steps));
    }
  }

  final double start, end;
  final List<Color> colors;
  final List<double> places;
}

/// The color between two others, weighed by their opacity.
Color mixInk(Color one, Color other, double share) {
  final double alpha = one.a + (other.a - one.a) * share;
  if (alpha <= 0) return const Color(0x00000000);
  double part(double a, double b) =>
      ((a * one.a * (1 - share) + b * other.a * share) / alpha)
          .clamp(0, 1)
          .toDouble();
  return Color.from(
    alpha: alpha.clamp(0, 1).toDouble(),
    red: part(one.r, other.r),
    green: part(one.g, other.g),
    blue: part(one.b, other.b),
  );
}

/// The filters of a browser in their order: blur, then the colors.
ui.ImageFilter? filterOf(a.BoxFilter filter, {required bool backdrop}) {
  ui.ImageFilter? result = filter.blur > 0
      ? ui.ImageFilter.blur(
          sigmaX: filter.blur,
          sigmaY: filter.blur,
          tileMode: backdrop ? TileMode.mirror : TileMode.decal,
        )
      : null;
  void add(List<double> matrix) {
    final ui.ImageFilter step = ColorFilter.matrix(matrix);
    result = result == null
        ? step
        : ui.ImageFilter.compose(outer: step, inner: result!);
  }

  if (filter.brightness != 1) {
    final double b = filter.brightness;
    add(<double>[b, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, 1, 0]);
  }
  if (filter.contrast != 1) {
    final double c = filter.contrast, o = 127.5 * (1 - c);
    add(<double>[c, 0, 0, 0, o, 0, c, 0, 0, o, 0, 0, c, 0, o, 0, 0, 0, 1, 0]);
  }
  if (filter.grayscale != 0) {
    add(
      _saturated(1 - math.min(1, filter.grayscale), red: .2126, green: .7152),
    );
  }
  if (filter.saturation != 1) {
    add(_saturated(filter.saturation, red: .213, green: .715));
  }
  return result;
}

List<double> _saturated(
  double share, {
  required double red,
  required double green,
}) {
  final double blue = 1 - red - green, rest = 1 - share;
  return <double>[
    red * rest + share, green * rest, blue * rest, 0, 0, //
    red * rest, green * rest + share, blue * rest, 0, 0, //
    red * rest, green * rest, blue * rest + share, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}
