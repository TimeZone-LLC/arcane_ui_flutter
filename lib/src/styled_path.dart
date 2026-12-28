import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:arcane_ui/arcane_ui.dart' as a;

final Map<String, Path> _read = <String, Path>{};

/// The outline that a text in the notation of an SVG path describes. It ends
/// where the text stops making sense, as in a browser.
Path pathOf(String notation) =>
    _read[notation] ??= _PathReader(notation).read();

class _PathReader {
  _PathReader(this.text);
  final String text;
  int _at = 0;
  final Path _path = Path();

  double _x = 0, _y = 0, _startX = 0, _startY = 0;

  /// The last handle, for the commands that mirror it.
  double? _handleX, _handleY;
  bool _wasCubic = false, _wasQuadratic = false;

  bool get _isDone => _at >= text.length;

  void _skip() {
    while (!_isDone) {
      final int c = text.codeUnitAt(_at);
      if (c == 0x20 || c == 0x2c || c == 0x0a || c == 0x09 || c == 0x0d) {
        _at++;
      } else {
        return;
      }
    }
  }

  static bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

  bool _hasNumber() {
    _skip();
    if (_isDone) return false;
    final int c = text.codeUnitAt(_at);
    return _isDigit(c) || c == 0x2d || c == 0x2b || c == 0x2e;
  }

  double? _number() {
    _skip();
    final int from = _at;
    void digits() {
      while (!_isDone && _isDigit(text.codeUnitAt(_at))) {
        _at++;
      }
    }

    if (!_isDone && (text[_at] == '-' || text[_at] == '+')) _at++;
    digits();
    if (!_isDone && text[_at] == '.') {
      _at++;
      digits();
    }
    if (!_isDone && (text[_at] == 'e' || text[_at] == 'E')) {
      final int mark = _at++;
      if (!_isDone && (text[_at] == '-' || text[_at] == '+')) _at++;
      final int digitsFrom = _at;
      digits();
      if (_at == digitsFrom) _at = mark;
    }
    return double.tryParse(text.substring(from, _at));
  }

  /// The flags of an arc may stand without a space between them.
  bool? _flag() {
    _skip();
    if (_isDone) return null;
    final String c = text[_at];
    if (c != '0' && c != '1') return null;
    _at++;
    return c == '1';
  }

  List<double>? _numbers(int count) {
    final List<double> values = <double>[];
    for (int i = 0; i < count; i++) {
      final double? value = _number();
      if (value == null) return null;
      values.add(value);
    }
    return values;
  }

  Path read() {
    String? command;
    while (true) {
      _skip();
      if (_isDone) return _path;
      final String c = text[_at];
      if (RegExp('[a-zA-Z]').hasMatch(c)) {
        _at++;
        command = c;
      } else if (command == null || !_hasNumber()) {
        return _path;
      }
      if (!_step(command)) return _path;
      // Further pairs after a move draw lines.
      if (command == 'M') command = 'L';
      if (command == 'm') command = 'l';
      if (command == 'z' || command == 'Z') command = null;
    }
  }

  bool _step(String command) {
    final bool near = command == command.toLowerCase();
    final double fromX = near ? _x : 0, fromY = near ? _y : 0;
    bool cubic = false, quadratic = false;
    switch (command.toUpperCase()) {
      case 'M':
        final List<double>? v = _numbers(2);
        if (v == null) return false;
        _x = _startX = fromX + v[0];
        _y = _startY = fromY + v[1];
        _path.moveTo(_x, _y);
      case 'L':
        final List<double>? v = _numbers(2);
        if (v == null) return false;
        _line(fromX + v[0], fromY + v[1]);
      case 'H':
        final double? x = _number();
        if (x == null) return false;
        _line(fromX + x, _y);
      case 'V':
        final double? y = _number();
        if (y == null) return false;
        _line(_x, fromY + y);
      case 'C':
        final List<double>? v = _numbers(6);
        if (v == null) return false;
        _curve(
          fromX + v[0],
          fromY + v[1],
          fromX + v[2],
          fromY + v[3],
          fromX + v[4],
          fromY + v[5],
        );
        cubic = true;
      case 'S':
        final List<double>? v = _numbers(4);
        if (v == null) return false;
        _curve(
          _wasCubic ? 2 * _x - _handleX! : _x,
          _wasCubic ? 2 * _y - _handleY! : _y,
          fromX + v[0],
          fromY + v[1],
          fromX + v[2],
          fromY + v[3],
        );
        cubic = true;
      case 'Q':
        final List<double>? v = _numbers(4);
        if (v == null) return false;
        _bend(fromX + v[0], fromY + v[1], fromX + v[2], fromY + v[3]);
        quadratic = true;
      case 'T':
        final List<double>? v = _numbers(2);
        if (v == null) return false;
        _bend(
          _wasQuadratic ? 2 * _x - _handleX! : _x,
          _wasQuadratic ? 2 * _y - _handleY! : _y,
          fromX + v[0],
          fromY + v[1],
        );
        quadratic = true;
      case 'A':
        final List<double>? radii = _numbers(3);
        final bool? large = radii == null ? null : _flag();
        final bool? sweep = large == null ? null : _flag();
        final List<double>? end = sweep == null ? null : _numbers(2);
        if (end == null) return false;
        final double x = fromX + end[0], y = fromY + end[1];
        if (radii![0] == 0 || radii[1] == 0) {
          _line(x, y);
        } else {
          _path.arcToPoint(
            Offset(x, y),
            radius: Radius.elliptical(radii[0].abs(), radii[1].abs()),
            rotation: radii[2],
            largeArc: large!,
            clockwise: sweep!,
          );
          _x = x;
          _y = y;
        }
      case 'Z':
        _path.close();
        _x = _startX;
        _y = _startY;
      case _:
        return false;
    }
    _wasCubic = cubic;
    _wasQuadratic = quadratic;
    return true;
  }

  void _line(double x, double y) {
    _path.lineTo(x, y);
    _x = x;
    _y = y;
  }

  void _curve(double x1, double y1, double x2, double y2, double x, double y) {
    _path.cubicTo(x1, y1, x2, y2, x, y);
    _handleX = x2;
    _handleY = y2;
    _x = x;
    _y = y;
  }

  void _bend(double x1, double y1, double x, double y) {
    _path.quadraticBezierTo(x1, y1, x, y);
    _handleX = x1;
    _handleY = y1;
    _x = x;
    _y = y;
  }
}

/// Draws [circles] and then [paths] into the middle of [rect], as large as they
/// fit there with the lines and the ground of each one over those before it.
void paintDrawing(
  Canvas canvas,
  Rect rect,
  List<String> paths,
  Size grid, {
  List<a.DrawingCircle> circles = const <a.DrawingCircle>[],
  required double stroke,
  required Color color,
  a.DrawingEnds ends = a.DrawingEnds.round,
  a.DrawingCorners corners = a.DrawingCorners.round,
  Color? fill,
}) {
  if (rect.isEmpty || grid.isEmpty) return;
  final double scale = math.min(
    rect.width / grid.width,
    rect.height / grid.height,
  );
  final Offset at = rect.center - grid.center(Offset.zero) * scale;
  final Paint line = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = stroke * scale
    ..strokeCap = switch (ends) {
      a.DrawingEnds.round => StrokeCap.round,
      a.DrawingEnds.flat => StrokeCap.butt,
      a.DrawingEnds.square => StrokeCap.square,
    }
    ..strokeJoin = switch (corners) {
      a.DrawingCorners.round => StrokeJoin.round,
      a.DrawingCorners.sharp => StrokeJoin.miter,
      a.DrawingCorners.cut => StrokeJoin.bevel,
    };
  final Float64List matrix = Float64List(16)
    ..[0] = scale
    ..[5] = scale
    ..[10] = 1
    ..[12] = at.dx
    ..[13] = at.dy
    ..[15] = 1;
  for (final Path outline in <Path>[
    for (final a.DrawingCircle(:double x, :double y, :double radius) in circles)
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: radius)),
    ...paths.map(pathOf),
  ]) {
    final Path shape = outline.transform(matrix);
    if (fill != null) canvas.drawPath(shape, Paint()..color = fill);
    if (stroke > 0) canvas.drawPath(shape, line);
  }
}
