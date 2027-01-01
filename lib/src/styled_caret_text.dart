import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_field_line.dart' show fieldLine;
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

/// The height of a line. The engine rounds it, and a selection would have gaps
/// between its lines if the look did not.
double caretLine(TextLook look) => fieldLine(look).roundToDouble();

/// The letters of a caret field. Kerning would move them where the color
/// changes in a word.
TextStyle caretLetters(TextLook look) => look.face.painting(
  look.color,
  height: caretLine(look) / look.face.size,
  features: const <FontFeature>[
    FontFeature.disable('kern'),
    FontFeature.disable('liga'),
    FontFeature.disable('clig'),
    FontFeature.disable('calt'),
  ],
);

typedef _Line = ({List<a.CaretPiece> pieces, TextSpan span});

/// The text of a caret field in the colors of the app.
///
/// Lines that break have their colors in the paragraph of the editor. The time
/// that a paragraph takes grows with the square of its colors, so lines that
/// do not break are drawn over an unseen one, and only those in sight.
class CaretEditing extends TextEditingController {
  CaretEditing(this._field)
    : super.fromValue(
        TextEditingValue(
          text: _field.shown ?? '',
          selection: const TextSelection.collapsed(offset: 0),
        ),
      );

  a.CaretField _field;
  set field(a.CaretField value) {
    _field = value;
    _paint = null;
    if (_drawsLines) _drawing.redraw();
  }

  bool get _drawsLines => _field.multiline && !_field.wraps;

  /// Draws the lines in sight over the editor, which is scrolled by the pixels
  /// of [scroll]. Null for a text that has its colors in the editor.
  CustomPainter? painter(
    ScrollController scroll, {
    required TextDirection direction,
    required TextAlign align,
  }) => _drawsLines
      ? _LinesPainter(this, scroll, direction: direction, align: align)
      : null;
  final _Drawing _drawing = _Drawing();

  TextLook _look = const TextLook();

  /// Whether the page is a dark one.
  bool isNight = false;
  set look(TextLook value) {
    if (_look == value) return;
    _look = value;
    _lines.clear();
    _widths.clear();
    _drawing.clear();
  }

  @override
  void dispose() {
    _drawing
      ..clear()
      ..dispose();
    super.dispose();
  }

  a.CaretPaint? _paint;
  TextRange _marked = TextRange.empty;

  /// The looks of the text on screen.
  a.CaretPaint get paint {
    final TextRange composing = value.isComposingRangeValid
        ? value.composing
        : TextRange.empty;
    if (_paint case final a.CaretPaint paint
        when identical(paint.text, text) && _marked == composing) {
      return paint;
    }
    _marked = composing;
    return _paint = _field.paint(
      text,
      over: <a.CaretInk>[
        if (!composing.isCollapsed)
          a.CaretInk(
            composing.start,
            composing.end,
            underline: const a.TextInk(),
          ),
      ],
    );
  }

  a.CaretText get caret {
    final TextSelection at = selection;
    return at.isValid
        ? a.CaretText(text, anchor: at.baseOffset, caret: at.extentOffset)
        : a.CaretText(text, caret: 0);
  }

  set caret(a.CaretText next) => value = TextEditingValue(
    text: next.text,
    selection: TextSelection(baseOffset: next.anchor, extentOffset: next.caret),
  );

  /// The lines as they were built last. One that is still the same keeps its
  /// object, which tells the paragraph that nothing has changed.
  Map<String, _Line> _lines = <String, _Line>{};

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) {
    if (_drawsLines) return _unseen(style);
    final a.CaretPaint paint = this.paint;
    final Map<String, _Line> lines = <String, _Line>{};
    final List<TextSpan> spans = <TextSpan>[];
    for (int i = 0; i < paint.lines; i++) {
      final bool isLast = i == paint.lines - 1;
      final String words = paint.lineText(i);
      final List<a.CaretPiece> pieces = paint.pieces(i);
      final String key = isLast ? words : '$words\n';
      _Line? line = lines[key] ?? _lines[key];
      if (line == null || !listEquals(line.pieces, pieces)) {
        line = (pieces: pieces, span: _span(words, pieces, isLast: isLast));
      }
      lines[key] = line;
      spans.add(line.span);
    }
    _lines = lines;
    return TextSpan(style: style, children: spans);
  }

  /// The letters without their colors, for the caret and the selection.
  TextSpan _unseen(TextStyle? style) {
    final TextStyle clear = (style ?? const TextStyle()).copyWith(
      color: const Color(0x00000000),
    );
    if (!text.contains('\t')) return TextSpan(style: clear, text: text);
    final List<TextSpan> spans = <TextSpan>[];
    final StringBuffer words = StringBuffer();
    void flush() {
      if (words.isNotEmpty) spans.add(TextSpan(text: words.toString()));
      words.clear();
    }

    final a.CaretPaint paint = this.paint;
    for (int i = 0; i < paint.lines; i++) {
      final String line = paint.lineText(i);
      final List<double> tabs = _tabsOf(line);
      int tab = 0;
      for (final String part in tabs.isEmpty ? <String>[line] : _apart(line)) {
        if (part != '\t') {
          words.write(part);
          continue;
        }
        flush();
        spans.add(
          TextSpan(
            text: part,
            style: TextStyle(fontSize: tabs[tab++]),
          ),
        );
      }
      if (i < paint.lines - 1) words.write('\n');
    }
    flush();
    return TextSpan(style: clear, children: spans);
  }

  TextSpan _span(
    String words,
    List<a.CaretPiece> pieces, {
    required bool isLast,
  }) {
    final String end = isLast ? '' : '\n';
    final List<double> tabs = _tabsOf(words);
    if (tabs.isEmpty && pieces.every((a.CaretPiece it) => it.ink == null)) {
      return TextSpan(text: '$words$end');
    }
    int tab = 0;
    final List<TextSpan> spans = <TextSpan>[];
    for (final a.CaretPiece piece in pieces) {
      final TextStyle? style = _styleOf(piece.ink);
      for (final String part in _apart(piece.text)) {
        spans.add(
          part == '\t'
              ? TextSpan(
                  text: part,
                  style: TextStyle(fontSize: tabs[tab++]),
                )
              : TextSpan(text: part, style: style),
        );
      }
    }
    if (!isLast) spans.add(TextSpan(text: end));
    return TextSpan(children: spans);
  }

  /// Cuts out the tabs, which are as wide as the text before them asks.
  static Iterable<String> _apart(String text) sync* {
    int from = 0;
    for (
      int at = text.indexOf('\t');
      at >= 0;
      at = text.indexOf('\t', at + 1)
    ) {
      if (at > from) yield text.substring(from, at);
      yield '\t';
      from = at + 1;
    }
    if (from < text.length) yield text.substring(from);
  }

  final Map<String, double> _widths = <String, double>{};

  /// The paragraph leaves out spaces at its end, so a letter closes it.
  double _widthOf(String words) => _widths[words] ??=
      _measured('$words|') - (_widths['|'] ??= _measured('|'));

  double _measured(String words) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: words, style: caretLetters(_look)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  /// The sizes of the tabs of a line. The engine draws a tab as a space, and a
  /// space as large as this ends at the next stop. Spacing at the start of a
  /// line would move the whole line.
  List<double> _tabsOf(String line) {
    if (!line.contains('\t')) return const <double>[];
    final List<String> parts = line.split('\t');
    final double space = _widthOf(' ');
    final double stop = space * _field.tabWidth;
    final List<double> tabs = <double>[];
    double x = 0;
    for (final String part in parts.take(parts.length - 1)) {
      if (part.isNotEmpty) x += _widthOf(part);
      // As in a browser, a tab is never narrower than half a letter.
      final double next =
          ((x + space / 2 - .01) / stop).floorToDouble() * stop + stop;
      final double tracking = _look.face.tracking;
      tabs.add(_look.face.size * (next - x - tracking) / (space - tracking));
      x = next;
    }
    return tabs;
  }

  TextStyle? _styleOf(a.CaretInk? ink) {
    if (ink == null) return null;
    final Color letters = switch (ink.color) {
      final a.Color own => inkOf(own.lit(dark: isNight), _look.color),
      null => _look.color,
    };
    return TextStyle(
      color: ink.color == null ? null : letters,
      background: switch (ink.ground) {
        final a.Color ground =>
          Paint()..color = inkOf(ground.lit(dark: isNight), letters),
        null => null,
      },
      // A second drawing of the letter makes it thicker but not wider.
      shadows: ink.strong
          ? <Shadow>[
              Shadow(color: letters, offset: Offset(_look.face.size * .03, 0)),
            ]
          : null,
      decoration: ink.underline == null ? null : TextDecoration.underline,
      decorationColor: switch (ink.underline) {
        final a.Color line => inkOf(line.lit(dark: isNight), letters),
        null => null,
      },
      decorationStyle: ink.wavy ? TextDecorationStyle.wavy : null,
    );
  }
}

typedef _Drawn = ({
  String words,
  List<a.CaretPiece> pieces,
  double width,
  TextPainter painter,
});

/// The lines that were in sight last, by their number.
class _Drawing extends ChangeNotifier {
  Map<int, _Drawn> lines = <int, _Drawn>{};

  void redraw() => notifyListeners();

  void clear() {
    for (final _Drawn line in lines.values) {
      line.painter.dispose();
    }
    lines = <int, _Drawn>{};
  }
}

class _LinesPainter extends CustomPainter {
  _LinesPainter(
    this.text,
    this.scroll, {
    required this.direction,
    required this.align,
  }) : super(
         repaint: Listenable.merge(<Listenable>[text, text._drawing, scroll]),
       );
  final CaretEditing text;
  final ScrollController scroll;
  final TextDirection direction;
  final TextAlign align;

  /// The room at the end of a line that an editor keeps for its caret.
  static const double _caret = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final a.CaretPaint paint = text.paint;
    final double pitch = caretLine(text._look);
    final double from = scroll.hasClients ? scroll.offset : 0;
    final double width = size.width - _caret;
    final Map<int, _Drawn> before = text._drawing.lines;
    final Map<int, _Drawn> now = <int, _Drawn>{};
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (
      int i = (from / pitch).floor().clamp(0, paint.lines - 1);
      i < paint.lines && i * pitch - from < size.height;
      i++
    ) {
      final String words = paint.lineText(i);
      final List<a.CaretPiece> pieces = paint.pieces(i);
      _Drawn? line = before.remove(i);
      if (line == null ||
          line.words != words ||
          line.width != width ||
          !listEquals(line.pieces, pieces)) {
        line?.painter.dispose();
        line = (
          words: words,
          pieces: pieces,
          width: width,
          painter: _painter(words, pieces)..layout(minWidth: width),
        );
      }
      line.painter.paint(canvas, Offset(0, i * pitch - from));
      now[i] = line;
    }
    canvas.restore();
    text._drawing
      ..clear()
      ..lines = now;
  }

  TextPainter _painter(String words, List<a.CaretPiece> pieces) {
    final TextStyle style = caretLetters(text._look);
    return TextPainter(
      text: TextSpan(
        style: style,
        children: <TextSpan>[text._span(words, pieces, isLast: true)],
      ),
      textDirection: direction,
      textAlign: align,
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
    );
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      text != old.text || direction != old.direction || align != old.align;
}
