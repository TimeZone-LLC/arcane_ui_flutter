import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_break.dart';
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_lines.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

/// One element of a paragraph, in reading order.
sealed class Bit {
  const Bit();
}

/// Text of one look once its spaces are collapsed.
final class TextBit extends Bit {
  TextBit(this.run, this.look, this.text, this.start, this.part);
  final RenderTextRun run;
  final TextLook look;
  final String text;

  /// Where it begins in the text of the whole paragraph.
  final int start;

  /// How many line breaks of the same run come before it.
  final int part;

  late final ui.Paragraph _shaped = look.face.paragraph(
    text,
    const ui.Color(0xff000000),
  );
  static final RegExp _rightToLeft = RegExp('[\u0590-\u08ff\ufb1d-\ufdff]');
  late final bool _turns = _rightToLeft.hasMatch(text);
  final Map<int, double> _edges = <int, double>{};

  TextRange wordAt(int index) => _shaped.getWordBoundary(
    ui.TextPosition(offset: math.min(index, math.max(0, text.length - 1))),
  );

  /// The next place after a word, or the last one before a word.
  int wordEdge(int from, {required bool forward}) {
    int at = from;
    while (forward ? at < text.length : at > 0) {
      final ui.TextRange word = wordAt(forward ? at : at - 1);
      at = forward ? math.max(at + 1, word.end) : math.min(at - 1, word.start);
      if (word.textInside(text).trim().isNotEmpty) break;
    }
    return at;
  }

  int letterEdge(int from, {required bool forward}) => forward
      ? from + text.substring(from).characters.first.length
      : from - text.substring(0, from).characters.last.length;

  /// The way from the start of the text to the character at [index].
  double at(int index) {
    if (index <= 0) return 0;
    if (index >= text.length) return _shaped.maxIntrinsicWidth;
    return _edges[index] ??= _edge(index);
  }

  double _edge(int index) {
    if (_turns) {
      double width = 0;
      for (final ui.TextBox box in _shaped.getBoxesForRange(0, index)) {
        width += box.right - box.left;
      }
      return width;
    }
    // Half of the tracking stands in front of each letter.
    final double half = look.face.tracking / 2;
    final List<ui.TextBox> boxes = _shaped.getBoxesForRange(index, index + 1);
    if (boxes.isEmpty) {
      final List<ui.TextBox> before = _shaped.getBoxesForRange(0, index);
      return before.isEmpty ? 0 : before.last.right - half;
    }
    return boxes.first.left - half;
  }

  double width(int from, int to) => at(to) - at(from);
}

final class OpenBit extends Bit {
  const OpenBit(this.box);
  final RenderStyledBox box;
}

final class CloseBit extends Bit {
  const CloseBit(this.box);
  final RenderStyledBox box;
}

/// A box that sits in the line like a letter.
final class AtomBit extends Bit {
  const AtomBit(this.slab);
  final Slab slab;
}

/// A block between the words takes a line of its own.
final class SlabBit extends Bit {
  const SlabBit(this.slab);
  final Slab slab;
}

final class LooseBit extends Bit {
  const LooseBit(this.box);
  final RenderStyledBox box;
}

final class BreakBit extends Bit {
  const BreakBit(this.look);
  final TextLook look;
}

/// A piece of a [Bit] that no line break can divide without need.
class Part {
  const Part(
    this.bit,
    this.width, {
    this.from = 0,
    this.to = 0,
    this.isSpace = false,
    this.hangs = false,
    this.fragment,
    this.look,
  });
  final Bit bit;
  final double width;
  final int from, to;
  final bool isSpace;

  /// Whether it stands past the end of the line without counting for it.
  final bool hangs;
  final Fragment? fragment;
  final TextLook? look;

  /// Whether a line can end without room for the space.
  bool get vanishes =>
      isSpace &&
      switch ((bit as TextBit).look.whiteSpace) {
        a.WhiteSpace.pre || a.WhiteSpace.breakSpaces => false,
        _ => true,
      };

  /// Whether the space is gone where a line ends, not only out of the way.
  bool get collapses => vanishes && !(bit as TextBit).look.keepsSpaces;
}

class _Word {
  final List<Part> parts = <Part>[];
  bool endsLine = false;
  bool isSlab = false;
  double width = 0, space = 0;

  /// The part of [space] that stays at the end of a line.
  double kept = 0;

  /// The part of [width] that is a space before the end of an inline box, and
  /// goes away at the end of a line.
  double trail = 0;

  /// What it is wider by at the end of a line, where its last letter does not
  /// lean on the next one.
  double lean = 0;

  /// The furthest point that something in it reaches. A margin below zero at
  /// the end takes back less than that.
  double peak = 0;

  void measure() {
    width = 0;
    space = 0;
    kept = 0;
    trail = 0;
    peak = 0;
    for (final Part part in parts) {
      if (part.vanishes) {
        space += part.width;
        if (!part.collapses) kept += part.width;
      } else if (part.width != 0 || part.bit is TextBit) {
        width += space + part.width;
        trail = part.bit is CloseBit ? trail + space : 0;
        space = 0;
        kept = 0;
        // Edges that follow a space may stand out of the line.
        if (trail == 0) peak = math.max(peak, width);
      }
    }
    peak += lean;
  }

  bool get breaksAnywhere => parts.any(
    (Part part) => switch (part.bit) {
      TextBit(:final TextLook look) =>
        look.breaking == a.WordBreaking.anywhere && look.wraps,
      _ => false,
    },
  );

  /// The width it needs when nothing else is in the line.
  double get narrowest {
    if (breaksAnywhere) {
      double widest = 0;
      for (final Part part in parts) {
        for (final int cut in InlineContent._cuts(part)) {
          final TextBit bit = part.bit as TextBit;
          widest = math.max(
            widest,
            bit.width(cut, InlineContent._next(bit, cut, part.to)),
          );
        }
      }
      return widest;
    }
    double row = 0, gap = 0;
    for (final Part part in parts) {
      final double width = switch (part.bit) {
        AtomBit(:final Slab slab) => claimOf(slab).min,
        _ => part.width,
      };
      if (part.vanishes) {
        gap += width;
      } else {
        // A space before the end of a box goes away with the line.
        if (part.bit is TextBit || part.bit is AtomBit) {
          row += gap;
          gap = 0;
        }
        row += width;
      }
    }
    return row + lean;
  }

  bool fits(double room) => peak <= room;
}

/// A laid out stretch of text.
class TextPiece {
  TextPiece(
    this.bit,
    this.from,
    this.to,
    this.x,
    this.baseline,
    this.width,
    this.owner, {
    this.stretch = 0,
    this.ending = '',
  });
  final TextBit bit;
  final int from, to;
  final double x, baseline, width;

  /// The inline box right around the text, or null in the paragraph itself.
  final RenderStyledBox? owner;

  /// Extra room at each space of a justified line.
  final double stretch;

  /// Dots that stand for text that did not fit.
  final String ending;

  /// The line that it stands in.
  late final TextLine line;

  /// The place in front of the letter at [index].
  double xAt(int index) {
    final int at = index.clamp(from, to);
    double x = this.x + bit.at(at) - bit.at(from);
    if (stretch != 0) {
      x += stretch * ' '.allMatches(bit.text.substring(from, at)).length;
    }
    return x;
  }

  /// The place between two letters that is nearest to [x].
  int indexAt(double x) {
    int at = from;
    for (final String letter in bit.text.substring(from, to).characters) {
      final int next = at + letter.length;
      if (x < (xAt(at) + xAt(next)) / 2) return at;
      at = next;
    }
    return to;
  }

  /// The part of the line behind the letters in [range], if it has any here.
  Rect? marked(TextRange range) {
    final int start = math.max(from, range.start),
        end = math.min(to, range.end);
    if (start >= end) return null;
    return Rect.fromLTRB(
      xAt(start),
      line.top,
      xAt(end),
      line.top + line.height,
    );
  }

  /// The end of the part that is painted.
  late int seen = to;
  bool get isSeen => seen > from || ending.isNotEmpty;

  ui.Paragraph? _painted;
  ui.Color? _color;
  List<ui.Shadow> _shadows = const <ui.Shadow>[];

  ui.Paragraph painted(ui.Color color, {required List<ui.Shadow> shadows}) {
    if (_painted case final ui.Paragraph ready
        when _color == color && listEquals(_shadows, shadows)) {
      return ready;
    }
    _color = color;
    _shadows = shadows;
    return _painted = bit.look.face.paragraph(
      bit.text.substring(from, seen) + ending,
      color,
      wordSpacing: stretch,
      shadows: shadows,
    );
  }

  Rect get rect {
    final FaceMeasures measures = bit.look.face.measures;
    return Rect.fromLTRB(
      x,
      baseline - measures.ascent,
      x + width,
      baseline + measures.descent,
    );
  }
}

/// The part of an inline box that lies on one line.
class InlinePiece {
  const InlinePiece(
    this.box,
    this.rect,
    this.owner, {
    required this.isFirst,
    required this.isLast,
  });
  final RenderStyledBox box;
  final Rect rect;
  final RenderStyledBox? owner;
  final bool isFirst, isLast;
}

class TextLine {
  TextLine(this.top, this.height, this.baseline, this.texts) {
    for (final TextPiece text in texts) {
      text.line = this;
    }
  }
  final double top, height, baseline;
  final List<TextPiece> texts;
}

/// A paragraph broken into lines for one width.
class TextLines {
  TextLines(this.content);
  final InlineContent content;
  double height = 0, reach = 0;
  final List<TextLine> lines = <TextLine>[];
  final List<TextPiece> texts = <TextPiece>[];
  final List<InlinePiece> pieces = <InlinePiece>[];

  /// Boxes in the lines, against the start of the paragraph.
  final List<Placed> boxes = <Placed>[];

  /// The inline box around each of [boxes].
  final List<RenderStyledBox?> owners = <RenderStyledBox?>[];
  final List<Loose> loose = <Loose>[];

  /// Which of [boxes] stand behind the dots of a line that was cut off.
  final Set<int> unseen = <int>{};
  double? firstBaseline, lastBaseline;
  bool isBlank = false;
  bool followsHeight = false;

  /// All that the lines and the boxes in them cover.
  late final Rect extent = <Rect>[
    for (final TextPiece text in texts)
      Rect.fromLTWH(text.x, text.line.top, text.width, text.line.height),
    for (final InlinePiece piece in pieces) piece.rect,
    for (final Placed box in boxes)
      box.fragment.extent.shift(Offset(box.x, box.y)),
  ].fold(Rect.zero, (Rect all, Rect part) => all.expandToInclude(part));
}

/// The text and boxes of one paragraph before they are broken into lines.
class InlineContent {
  InlineContent._(this.bits, this.text, this.look);

  final List<Bit> bits;

  /// All text in reading order. A box in it counts as one character.
  final String text;
  final Look look;

  factory InlineContent.of(List<RenderBox> children, Look look) {
    final _Collector collector = _Collector();
    for (final RenderBox child in children) {
      collector.add(child, look);
    }
    return InlineContent._(collector.bits, collector.text.toString(), look);
  }

  /// Whether nothing in it takes any room.
  late final bool isBlank = bits.every(
    (Bit bit) => switch (bit) {
      LooseBit() => true,
      OpenBit(:final RenderStyledBox box) ||
      CloseBit(:final RenderStyledBox box) => _edges(box, 0).across == 0,
      TextBit(:final String text, :final TextLook look) =>
        text.isEmpty || !look.keepsSpaces && text.trim().isEmpty,
      _ => false,
    },
  );

  bool get hasOnlySpaces => isBlank && bits.every((Bit bit) => bit is TextBit);

  late final bool _hasBoxes = bits.any(
    (Bit bit) => bit is AtomBit || bit is OpenBit || bit is SlabBit,
  );
  List<_Word>? _words;
  final Map<double, TextLines> _done = <double, TextLines>{};
  Range? _widths;

  static Sides _edges(RenderStyledBox box, double whole) =>
      box.look.padding(whole) + box.look.border + marginOf(box.look, whole);

  List<_Word> _wordsAt(double width, {bool claims = false}) {
    if (!_hasBoxes && _words != null) return _words!;
    final List<_Word> words = <_Word>[];
    _Word current = _Word();
    int earlier = -1, last = -1;
    bool lastWraps = true;

    void close({bool endsLine = false}) {
      final _Word next = _Word();
      if (current.parts.lastOrNull case final Part part
          when !endsLine && part.bit is TextBit && !part.isSpace) {
        final TextBit bit = part.bit as TextBit;
        if (part.to < bit.text.length) {
          current.lean = _alone(bit, part.from, part.to) - part.width;
        }
      }
      if (!endsLine) {
        while (current.parts.isNotEmpty &&
            (current.parts.last.bit is OpenBit ||
                current.parts.last.bit is LooseBit)) {
          next.parts.insert(0, current.parts.removeLast());
        }
      }
      current
        ..endsLine = endsLine
        ..measure();
      words.add(current);
      current = next;
    }

    bool started() => current.parts.any((Part part) => part.bit is! OpenBit);

    for (final Bit bit in bits) {
      switch (bit) {
        case TextBit(:final String text, :final TextLook look):
          int from = 0;
          bool inSpace = false;
          void cut(int to) {
            if (to > from) {
              current.parts.add(
                Part(
                  bit,
                  bit.width(from, to),
                  from: from,
                  to: to,
                  isSpace: inSpace,
                ),
              );
            }
            from = to;
          }

          for (int i = 0; i < text.length; i++) {
            int c = text.codeUnitAt(i);
            if (c >= 0xdc00 && c <= 0xdfff) continue;
            if (c >= 0xd800 && c <= 0xdbff && i + 1 < text.length) {
              c =
                  0x10000 +
                  ((c & 0x3ff) << 10) +
                  (text.codeUnitAt(i + 1) & 0x3ff);
            }
            final bool space = c == 0x20;
            final bool breaks =
                lastWraps &&
                last >= 0 &&
                (last == 0x20
                    ? !space || look.whiteSpace == a.WhiteSpace.breakSpaces
                    : !space && canBreak(earlier, last, c));
            if (breaks && (i > 0 || started())) {
              cut(i);
              close();
            } else if (space != inSpace) {
              cut(i);
            }
            inSpace = space;
            earlier = last;
            last = c;
            lastWraps = look.wraps;
          }
          cut(text.length);
        case OpenBit(:final RenderStyledBox box):
          current.parts.add(Part(bit, _edges(box, width).left));
        case CloseBit(:final RenderStyledBox box):
          current.parts.add(Part(bit, _edges(box, width).right));
        case AtomBit(:final Slab slab):
          if (lastWraps &&
              last >= 0 &&
              started() &&
              (last == 0x20 || canBreak(earlier, last, 0xfffc))) {
            close();
          }
          if (claims) {
            current.parts.add(Part(bit, claimOf(slab).max));
          } else {
            final Fragment fragment = slab.arrange(Space(width, shrinks: true));
            current.parts.add(
              Part(
                bit,
                fragment.width + marginOf(slab.look, width).across,
                fragment: fragment,
              ),
            );
          }
          earlier = last;
          last = 0xfffc;
          lastWraps = look.text.wraps;
        case SlabBit():
          if (current.parts.isNotEmpty) close(endsLine: true);
          current
            ..isSlab = true
            ..parts.add(Part(bit, 0));
          close(endsLine: true);
          last = earlier = -1;
        case BreakBit(:final TextLook look):
          current.parts.add(Part(bit, 0, look: look));
          close(endsLine: true);
          last = earlier = -1;
        case LooseBit():
          current.parts.add(Part(bit, 0));
      }
    }
    if (current.parts.isNotEmpty) {
      if (words.isNotEmpty &&
          !words.last.endsLine &&
          current.parts.every((Part part) => part.bit is LooseBit)) {
        words.last.parts.addAll(current.parts);
      } else {
        current.measure();
        words.add(current);
      }
    }
    if (!_hasBoxes) _words = words;
    return words;
  }

  Range get widths => _widths ??= _measureWidths();

  Range _measureWidths() {
    double least = 0, most = 0, line = 0, space = 0, end = 0;

    // Browsers measure the words of one text together. The end of the box
    // around it then counts for the widest word, not for the last one.
    Bit? bit;
    double widest = 0;
    void flush() {
      least = math.max(least, widest);
      bit = null;
      widest = 0;
    }

    for (final _Word word in _wordsAt(0, claims: true)) {
      if (word.isSlab) {
        flush();
        final Range claim = claimOf((word.parts.first.bit as SlabBit).slab);
        least = math.max(least, claim.min);
        most = math.max(most, claim.max);
      } else {
        final Bit first = word.parts.first.bit;
        if (first != bit) flush();
        if (first is! TextBit || word.breaksAnywhere) {
          flush();
          least = math.max(least, word.narrowest);
        } else {
          double own = 0, rest = 0, gap = 0;
          bool isPlain = true, isOpen = false;
          for (final Part part in word.parts) {
            if (part.vanishes) {
              gap += part.width;
            } else if (part.bit == first) {
              own += gap + part.width;
              gap = 0;
            } else if (part.bit is CloseBit) {
              rest += part.width;
              isOpen = false;
            } else if (part.bit is OpenBit || part.bit is LooseBit) {
              isOpen = true;
            } else {
              isPlain = false;
            }
          }
          if (isPlain && !isOpen) {
            bit = first;
            widest = math.max(widest, own + word.lean);
            if (word.parts.any((Part part) => part.bit is CloseBit)) {
              widest += rest;
              flush();
            }
          } else {
            flush();
            least = math.max(least, word.narrowest);
          }
        }
      }
      line += space + word.width;
      space = word.space;
      end = word.kept - word.trail;
      if (word.endsLine) {
        most = math.max(most, line + end);
        line = 0;
        space = 0;
        end = 0;
      }
    }
    flush();
    return Range(snapUp(least), snapUp(math.max(most, line + end)));
  }

  /// Every place in [part] where a letter begins.
  static List<int> _cuts(Part part) {
    final Bit bit = part.bit;
    if (bit is! TextBit ||
        part.isSpace ||
        !bit.look.wraps ||
        bit.look.breaking == a.WordBreaking.normal) {
      return const <int>[];
    }
    final String text = bit.text;
    final List<int> cuts = <int>[];
    int at = part.from;
    for (final String letter in text.substring(part.from, part.to).characters) {
      cuts.add(at);
      at += letter.length;
    }
    return cuts;
  }

  static int _next(TextBit bit, int cut, int end) {
    final String letter = bit.text.substring(cut, end).characters.first;
    return cut + letter.length;
  }

  /// Room for the rounding of widths.
  static const double _slack = .02;

  /// Fills each line with as many words as fit.
  List<List<Part>> _fill(List<_Word> words, double width) {
    const double slack = _slack;
    final List<List<Part>> lines = <List<Part>>[];
    List<Part> line = <Part>[];
    double x = 0;
    bool hasWord = false;
    double lean = 0;
    void next() {
      if (lean != 0) {
        final Part last = line.removeLast();
        line.add(
          Part(last.bit, last.width + lean, from: last.from, to: last.to),
        );
        lean = 0;
      }
      lines.add(line);
      line = <Part>[];
      x = 0;
      hasWord = false;
    }

    for (final _Word word in words) {
      if (hasWord && !word.fits(width + slack - x)) next();
      if (!word.fits(width + slack) && _divides(word)) {
        // Letters that must not be apart from their word hold on to the ones
        // that follow.
        bool isLoose = x > 0;
        lean = 0;
        // A box that starts at the break goes along to the next line.
        void breakBefore() {
          final List<Part> open = <Part>[];
          while (line.isNotEmpty && line.last.bit is OpenBit) {
            open.insert(0, line.removeLast());
          }
          next();
          for (final Part part in open) {
            line.add(part);
            x += part.width;
          }
        }

        for (final Part part in word.parts) {
          final List<int> cuts = _cuts(part);
          if (cuts.isEmpty || x + part.width <= width + slack) {
            if (isLoose &&
                x + part.width > width + slack &&
                part.bit is TextBit &&
                !part.isSpace) {
              breakBefore();
            }
            line.add(part);
            x += part.width;
            if (part.bit case final TextBit bit) {
              isLoose = cuts.isNotEmpty || part.isSpace && bit.look.wraps;
            }
            continue;
          }
          final TextBit bit = part.bit as TextBit;
          int from = part.from;
          for (int i = 0; i < cuts.length; i++) {
            final int end = i + 1 < cuts.length ? cuts[i + 1] : part.to;
            if ((cuts[i] > from || isLoose) &&
                x + bit.width(from, end) > width + slack) {
              if (cuts[i] > from) {
                line.add(_slice(bit, from, cuts[i]));
                next();
              } else {
                breakBefore();
              }
              from = cuts[i];
              isLoose = false;
            }
          }
          isLoose = true;
          final Part last = _slice(bit, from, part.to);
          line.add(last);
          x += last.width;
        }
        hasWord = true;
      } else {
        line.addAll(word.parts);
        lean = word.lean;
        x += word.width + word.space;
        hasWord = hasWord || word.width > 0 || word.space > 0;
      }
      if (word.endsLine) next();
    }
    if (line.isNotEmpty) next();
    return lines;
  }

  /// Letters that stand at the end of a line in the middle of a word do not
  /// lean on the ones that follow.
  static Part _slice(TextBit bit, int from, int to) =>
      Part(bit, _alone(bit, from, to), from: from, to: to);

  static double _alone(TextBit bit, int from, int to) => bit.look.face
      .paragraph(bit.text.substring(from, to), const ui.Color(0xff000000))
      .maxIntrinsicWidth;

  static bool _divides(_Word word) => word.parts.any(
    (Part part) => switch (part.bit) {
      TextBit(:final TextLook look) =>
        look.wraps && look.breaking != a.WordBreaking.normal,
      _ => false,
    },
  );

  TextLines arrange(double width, {required Look look, double? height}) {
    return _done[width] ??= _arrange(width, look, height);
  }

  TextLines _arrange(double width, Look look, double? height) {
    final TextLines into = TextLines(this);
    final List<_Word> words = _wordsAt(width);
    if (isBlank) {
      into.isBlank = true;
      _placeBlank(into);
      return into;
    }
    List<List<Part>> lines = _fill(words, width);
    final int? most = look.style.maxLines;
    if (look.text.wraps &&
        look.text.filling != a.LineFilling.greedy &&
        (most == null || lines.length <= most)) {
      lines = _shared(words, lines, width);
    }
    LinePlacer(this, look, width, height, into).place(lines, shown: most);
    return into;
  }

  /// Shares the words up to the first forced break between their lines, so
  /// that as little room as possible stays free at the ends. Balanced text does
  /// so for up to six lines. Pretty text only helps a last word that stands
  /// alone, with the four lines at the end.
  List<List<Part>> _shared(
    List<_Word> words,
    List<List<Part>> lines,
    double width,
  ) {
    final bool balances = look.text.filling == a.LineFilling.balance;
    int count = words.indexWhere((_Word word) => word.endsLine);
    count = count < 0 ? words.length : count + 1;
    final List<int> starts = <int>[0];
    double x = 0;
    for (int i = 0; i < count; i++) {
      final _Word word = words[i];
      if (word.isSlab || word.peak > width + _slack) return lines;
      if (i > starts.last && !word.fits(width + _slack - x)) {
        starts.add(i);
        x = 0;
      }
      x += word.width + word.space;
    }
    if (starts.length < 2) return lines;
    double wide(int from, int to) {
      double x = 0;
      for (int i = from; i < to; i++) {
        x += i + 1 < to ? words[i].width + words[i].space : words[i].peak;
      }
      return x;
    }

    if (balances
        ? starts.length > 6
        : count - starts.last > 1 || wide(starts.last, count) >= width / 3) {
      return lines;
    }
    final int kept = balances ? 0 : math.max(0, starts.length - 4);
    final int first = starts[kept], size = count - first;
    final List<double> cost = List<double>.filled(size + 1, double.infinity);
    final List<int> back = List<int>.filled(size + 1, 0);
    cost[0] = 0;
    for (int end = 1; end <= size; end++) {
      for (int from = end - 1; from >= 0; from--) {
        final double free = width + _slack - wide(first + from, first + end);
        if (free < 0) break;
        final bool isLast = end == size;
        double own = isLast && !balances ? 0 : free * free;
        // A last word of its own is the last resort.
        if (isLast && end - from == 1) own += 1e9;
        if (cost[from] + own < cost[end]) {
          cost[end] = cost[from] + own;
          back[end] = from;
        }
      }
    }
    final List<int> ends = <int>[];
    for (int at = size; at > 0; at = back[at]) {
      ends.insert(0, at);
    }
    int from = first;
    return <List<Part>>[
      ...lines.take(kept),
      for (final int end in ends)
        ..._fill(words.sublist(from, from = first + end), double.infinity),
      ...lines.skip(starts.length),
    ];
  }

  void _placeBlank(TextLines into) {
    final List<RenderStyledBox> open = <RenderStyledBox>[];
    for (final Bit bit in bits) {
      switch (bit) {
        case OpenBit(:final RenderStyledBox box):
          into.pieces.add(
            InlinePiece(
              box,
              Rect.zero,
              open.lastOrNull,
              isFirst: true,
              isLast: true,
            ),
          );
          open.add(box);
        case CloseBit():
          open.removeLast();
        case LooseBit(:final RenderStyledBox box):
          into.loose.add(Loose(box, 0, 0));
        case _:
      }
    }
  }
}

/// Reads the children of a paragraph and collapses the spaces between them.
class _Collector {
  final List<Bit> bits = <Bit>[];
  final StringBuffer text = StringBuffer();
  final Map<RenderTextRun, int> _parts = <RenderTextRun, int>{};
  bool _afterSpace = true;

  static final RegExp _spaces = RegExp(r'[ \t\n\r\f]');

  void add(RenderBox child, Look around) {
    switch (child) {
      case RenderTextRun():
        _addText(child, child.look);
      case RenderStyledBox():
        final Look look = child.look;
        if (look.flow == Flow.none) return;
        if (look.flow == Flow.contents) {
          for (final RenderBox inner in child.childBoxes) {
            add(inner, look);
          }
        } else if (look.leavesFlow) {
          bits.add(LooseBit(child));
        } else if (look.flow == Flow.inline && child.content == null) {
          bits.add(OpenBit(child));
          for (final RenderBox inner in child.childBoxes) {
            add(inner, look);
          }
          bits.add(CloseBit(child));
        } else if (look.flow.sitsInLine) {
          _addBox(AtomBit(child));
        } else {
          bits.add(SlabBit(child));
          text.write('\n');
          _afterSpace = true;
        }
      case _:
        _addBox(AtomBit(ForeignSlab(child, around)));
    }
  }

  void _addBox(AtomBit bit) {
    bits.add(bit);
    text.write('\ufffc');
    _afterSpace = false;
  }

  void _addText(RenderTextRun run, TextLook look) {
    final String source = transformed(run.text, look.transform);
    if (look.keepsSpaces) {
      final List<String> lines = source.replaceAll('\r\n', '\n').split('\n');
      for (int i = 0; i < lines.length; i++) {
        if (i > 0) {
          bits.add(BreakBit(look));
          text.write('\n');
        }
        _emit(run, look, _untabbed(lines[i]));
      }
      if (source.isNotEmpty) _afterSpace = false;
      return;
    }
    final StringBuffer line = StringBuffer();
    void flush() {
      _emit(run, look, line.toString());
      line.clear();
    }

    for (int i = 0; i < source.length; i++) {
      final String letter = source[i];
      if (letter == '\n' && look.keepsLines) {
        flush();
        bits.add(BreakBit(look));
        text.write('\n');
        _afterSpace = true;
      } else if (_spaces.hasMatch(letter)) {
        if (!_afterSpace) line.write(' ');
        _afterSpace = true;
      } else {
        line.write(letter);
        _afterSpace = false;
      }
    }
    flush();
  }

  void _emit(RenderTextRun run, TextLook look, String shown) {
    if (shown.isEmpty) return;
    final int part = _parts.update(
      run,
      (int count) => count + 1,
      ifAbsent: () => 0,
    );
    bits.add(TextBit(run, look, shown, text.length, part));
    text.write(shown);
  }

  /// Tabs lead to the next multiple of eight characters.
  static String _untabbed(String line) {
    if (!line.contains('\t')) return line;
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < line.length; i++) {
      if (line[i] == '\t') {
        out.write(' ' * (8 - out.length % 8));
      } else {
        out.write(line[i]);
      }
    }
    return out.toString();
  }
}

final RegExp _wordStart = RegExp(
  r'(^|[\s\-(\[{"\u201c\u2018/])(\p{L})',
  unicode: true,
);

String transformed(String text, a.TextTransform transform) =>
    switch (transform) {
      a.TextTransform.none => text,
      a.TextTransform.uppercase => text.toUpperCase(),
      a.TextTransform.lowercase => text.toLowerCase(),
      a.TextTransform.capitalize => text.replaceAllMapped(
        _wordStart,
        (Match match) => '${match[1]}${match[2]!.toUpperCase()}',
      ),
    };
