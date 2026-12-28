import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart';
import 'package:flutter/rendering.dart';

/// How far something reaches above and below a baseline.
class _Rise {
  _Rise(this.up, this.down);

  /// The space of a line is shared above and below the letters in whole
  /// pixels, as browsers do.
  factory _Rise.of(TextLook look) {
    final FaceMeasures measures = look.face.measures;
    final double line = look.lineHeight;
    final double up =
        measures.ascent + ((line - measures.height) / 2).floorToDouble();
    return _Rise(up, line - up);
  }
  double up, down;
  double get height => up + down;

  void cover(double top, double bottom) {
    up = math.max(up, top);
    down = math.max(down, bottom);
  }
}

/// The part of an inline box, or of the paragraph itself, on one line.
class _Open {
  _Open(
    this.box,
    this.look,
    this.around,
    this.dx,
    this.dy, {
    this.isFirst = true,
    this.start = 0,
  }) : rise = _Rise.of(look);
  final RenderStyledBox? box;
  final TextLook look;
  final _Open? around;

  /// The way that a relative position moves it.
  final double dx, dy;
  final bool isFirst;
  final double start;

  /// How far it reaches with everything that sits on its baseline.
  final _Rise rise;

  /// How far its baseline lies below that of the box around it. Browsers add
  /// the way of that box also to what sits at the edge of the line.
  double shift = 0;
  bool hangs = false;

  double get depth => shift + (around?.depth ?? 0);
  bool get hangsSomewhere => hangs || (around?.hangsSomewhere ?? false);
}

class _Atom {
  _Atom(this.slab, this.fragment, this.x, this.around, this.margin);
  final Slab slab;
  final Fragment fragment;
  final double x;
  final _Open around;
  final Sides margin;
  double y = 0;
}

/// Half the height of a small letter, where the middle of a line lies.
double _middleOf(TextLook look) => snap(look.face.measures.xHeight / 2);

/// Gives the parts of every line their place.
class LinePlacer {
  LinePlacer(this.content, this.look, this.width, this.height, this.into);
  final InlineContent content;
  final Look look;
  final double width;
  final double? height;
  final TextLines into;

  double _y = 0;
  final List<_Open> _open = <_Open>[];
  final List<(Loose, RenderStyledBox?)> _held = <(Loose, RenderStyledBox?)>[];

  static double _wide(Iterable<Part> parts) {
    double width = 0;
    for (final Part part in parts) {
      if (!part.hangs) width += part.width;
    }
    return width;
  }

  /// Lines after the first [shown] ones keep their place without being seen.
  void place(List<List<Part>> lines, {int? shown}) {
    _open.add(_Open(null, look.text, null, 0, 0));
    for (int i = 0; i < lines.length; i++) {
      final bool isLast = i == lines.length - 1;
      _line(
        lines[i],
        isLast: isLast,
        isCut: shown != null && i == shown - 1 && !isLast,
      );
      if (shown != null && i == shown - 1) into.height = _y;
      if (shown != null && i >= shown) _hide(into.lines.last);
    }
    if (shown == null || lines.length < shown) into.height = _y;
    _settle();
  }

  void _hide(TextLine line) {
    for (final TextPiece piece in line.texts) {
      piece.seen = piece.from;
    }
  }

  /// Drops the spaces at the end of a line, or lets them hang there.
  static List<Part> _trimmed(List<Part> parts) {
    final List<Part> kept = <Part>[];
    bool atEnd = true;
    for (final Part part in parts.reversed) {
      if (!atEnd) {
        kept.add(part);
        continue;
      }
      if (part.bit is TextBit || part.bit is AtomBit) atEnd = part.vanishes;
      if (!atEnd || !part.vanishes) {
        kept.add(part);
      } else if (!part.collapses) {
        kept.add(
          Part(
            part.bit,
            part.width,
            from: part.from,
            to: part.to,
            isSpace: true,
            hangs: true,
          ),
        );
      }
    }
    return kept.reversed.toList();
  }

  void _line(List<Part> given, {required bool isLast, required bool isCut}) {
    if (given.length == 1 && given.single.bit is SlabBit) {
      _slab((given.single.bit as SlabBit).slab);
      return;
    }
    final List<Part> parts = _trimmed(given);
    if (parts.every(
          (Part part) =>
              part.width == 0 && part.bit is! AtomBit && part.bit is! TextBit,
        ) &&
        !parts.any((Part part) => part.bit is BreakBit)) {
      _hollow(parts);
      return;
    }
    final double wide = _wide(parts);
    final bool overflows =
        (look.style.ellipsis ?? false) &&
        look.overflowX != a.BoxOverflow.visible &&
        wide > width + .02;
    final bool forced = given.lastOrNull?.bit is BreakBit;
    final double free = math.max(0, width - wide);
    double stretch = 0;
    double x = 0;
    switch (look.text.align) {
      case a.TextAlign.center:
        x = free / 2;
      case a.TextAlign.right || a.TextAlign.end:
        x = free;
      case a.TextAlign.justify when !isLast && !forced:
        int gaps = 0;
        for (final Part part in parts) {
          if (part.isSpace && !part.hangs) gaps += part.to - part.from;
        }
        if (gaps > 0) stretch = free / gaps;
      case _:
    }
    into.reach = math.max(into.reach, x + wide);

    if (_open.length > 1 || into.lines.isNotEmpty) {
      final double start = x;
      final List<_Open> before = _open.toList();
      _open
        ..clear()
        ..add(_Open(null, look.text, null, 0, 0));
      for (final _Open box in before.skip(1)) {
        _open.add(
          _Open(
            box.box,
            box.look,
            _open.last,
            box.dx,
            box.dy,
            isFirst: false,
            start: start,
          ),
        );
      }
    }
    final _Open line = _open.first;

    // Heights come first: the baseline is known once all parts are seen.
    final List<_Atom> atoms = <_Atom>[];
    final List<(_Rise, bool, void Function(double shift))> hung =
        <(_Rise, bool, void Function(double shift))>[];
    final List<void Function(double baseline, double top, double bottom)>
    later = <void Function(double baseline, double top, double bottom)>[];
    final List<TextPiece> texts = <TextPiece>[];
    final List<_Open> ended = <_Open>[];
    final int piecesFrom = into.pieces.length;
    TextBit? runBit;
    int runFrom = 0, runTo = 0;
    double runX = 0, runWidth = 0;
    _Open? runOpen;

    void flush() {
      final TextBit? bit = runBit;
      if (bit == null) return;
      final _Open open = runOpen!;
      final int from = runFrom, to = runTo;
      final double at = runX, width = runWidth;
      runBit = null;
      later.add((double baseline, double top, double bottom) {
        final TextPiece piece = TextPiece(
          bit,
          from,
          to,
          at + open.dx,
          baseline + open.depth + open.dy,
          width,
          open.box,
          stretch: stretch,
        );
        texts.add(piece);
      });
    }

    /// Passes the height of a box that ends on to the one around it.
    void seat(
      a.LineSeat seat,
      _Rise rise,
      TextLook around,
      _Rise into,
      void Function(double shift, {bool hangs}) tell,
    ) {
      switch (seat) {
        case a.LineSeat.top || a.LineSeat.bottom:
          hung.add((
            rise,
            seat == a.LineSeat.top,
            (double shift) => tell(shift, hangs: true),
          ));
        case a.LineSeat.middle:
          final double shift =
              snap((rise.up - rise.down) / 2) - _middleOf(around);
          tell(shift);
          into.cover(rise.up - shift, rise.down + shift);
        case a.LineSeat.raised || a.LineSeat.lowered:
          final double size = around.face.size;
          final double shift = seat == a.LineSeat.raised
              ? -snap(size / 3 + 1)
              : snap(size / 5 + 1);
          tell(shift);
          into.cover(rise.up - shift, rise.down + shift);
        case a.LineSeat.baseline:
          into.cover(rise.up, rise.down);
      }
    }

    void finishBox(_Open box, double end, {required bool isLast}) {
      final RenderStyledBox node = box.box!;
      final Sides frame = node.look.padding(width) + node.look.border;
      final Sides margin = marginOf(node.look, width);
      final FaceMeasures face = box.look.face.measures;
      final double from = box.start + (box.isFirst ? margin.left : 0);
      final double to = end - (isLast ? margin.right : 0);
      ended.add(box);
      final _Open around = box.around!;
      final int slot = into.pieces.length;
      into.pieces.add(
        InlinePiece(
          node,
          Rect.zero,
          around.box,
          isFirst: box.isFirst,
          isLast: isLast,
        ),
      );
      seat(
        node.look.style.lineSeat ?? a.LineSeat.baseline,
        box.rise,
        around.look,
        around.rise,
        (double shift, {bool hangs = false}) => box
          ..shift = shift
          ..hangs = hangs,
      );
      later.add((double baseline, double top, double bottom) {
        final double base = baseline + box.depth + box.dy;
        into.pieces[slot] = InlinePiece(
          node,
          Rect.fromLTRB(
            from + box.dx,
            base - face.ascent - frame.top,
            to + box.dx,
            base + face.descent + frame.bottom,
          ),
          around.box,
          isFirst: box.isFirst,
          isLast: isLast,
        );
      });
    }

    for (final Part part in parts) {
      switch (part.bit) {
        case final TextBit bit:
          if (runBit != null &&
              (!identical(runBit, bit) || runTo != part.from)) {
            flush();
          }
          if (runBit == null) {
            runBit = bit;
            runFrom = part.from;
            runX = x;
            runWidth = 0;
            runOpen = _open.last;
          }
          runTo = part.to;
          final double wide =
              part.width +
              (part.isSpace && !part.hangs
                  ? stretch * (part.to - part.from)
                  : 0);
          runWidth += wide;
          x += wide;
        case OpenBit(:final RenderStyledBox box):
          flush();
          _open.add(_openBox(box, x));
          x += part.width;
        case CloseBit():
          flush();
          x += part.width;
          finishBox(_open.removeLast(), x, isLast: true);
        case AtomBit(:final Slab slab):
          flush();
          final _Open around = _open.last;
          final _Atom atom = _Atom(
            slab,
            part.fragment!,
            x,
            around,
            marginOf(slab.look, width),
          );
          final double tall = atom.fragment.height + atom.margin.along;
          final double? base = _baselineOf(slab, atom.fragment);
          final double up = base == null ? tall : atom.margin.top + base;
          atom.y = atom.margin.top - up;
          seat(
            slab.look.style.lineSeat ?? a.LineSeat.baseline,
            _Rise(up, tall - up),
            around.look,
            around.rise,
            (double shift, {bool hangs = false}) => atom.y += shift,
          );
          atoms.add(atom);
          x += part.width;
        case LooseBit(:final RenderStyledBox box):
          flush();
          final double at = x;
          final bool inline = box.startsInline;
          final bool before =
              texts.isNotEmpty || atoms.isNotEmpty || later.isNotEmpty;
          final RenderStyledBox? holder = _holder();
          later.add((double baseline, double top, double bottom) {
            _held.add((
              Loose(box, inline ? at : 0, inline || !before ? top : bottom),
              holder,
            ));
          });
        case BreakBit() || SlabBit():
          flush();
      }
    }
    flush();
    for (final _Open box in _open.skip(1).toList().reversed) {
      finishBox(box, x, isLast: false);
    }

    final _Rise rise = line.rise;
    if (hung.isNotEmpty) {
      // What sits at the top or the bottom refers to the frames of the inline
      // boxes as well, not only to the height of their lines.
      final _Rise whole = _Rise(rise.up, rise.down);
      for (final _Open box in ended) {
        if (box.hangsSomewhere) continue;
        final FaceMeasures face = box.look.face.measures;
        final Sides border = box.box!.look.border;
        final double up = face.ascent + border.top;
        final double down = face.descent + border.bottom;
        final double lead = box.look.lineHeight - up - down;
        final double over = up + (lead / 2).floorToDouble();
        whole.cover(over - box.depth, up + down + lead - over + box.depth);
      }
      final double up = whole.up, down = whole.down;
      for (final (_Rise own, bool isTop, _) in hung) {
        if (isTop) {
          whole.down = math.max(whole.down, own.height - up);
        } else {
          whole.up = math.max(whole.up, own.height - down);
        }
      }
      for (final (_Rise own, bool isTop, void Function(double) tell) in hung) {
        final double shift = isTop ? own.up - whole.up : whole.down - own.down;
        tell(shift);
        rise.cover(own.up - shift, own.down + shift);
      }
    }
    final double top = _y, baseline = top + rise.up;
    final double bottom = baseline + rise.down;
    for (final void Function(double, double, double) action in later) {
      action(baseline, top, bottom);
    }
    _order(piecesFrom);
    final int atomsFrom = into.boxes.length;
    for (final _Atom atom in atoms) {
      _addBox(
        atom.slab,
        atom.fragment,
        atom.x + atom.margin.left + atom.around.dx,
        baseline + atom.y + atom.around.depth + atom.around.dy,
        atom.around.box,
      );
    }
    if (isCut || overflows) _cutOff(texts, atomsFrom, baseline);
    into.texts.addAll(texts);
    into.lines.add(TextLine(top, bottom - top, baseline, texts));
    into
      ..firstBaseline ??= baseline
      ..lastBaseline = baseline;
    _y = bottom;
  }

  /// Puts dots in the place of what does not fit, or of the last words. All of
  /// it keeps its place.
  void _cutOff(List<TextPiece> texts, int atomsFrom, double baseline) {
    final TextBit? first = _firstText();
    if (first == null) return;
    const String ending = '\u2026';
    final double dots = _endingWidth(ending);
    final double room = width - dots;
    double end = 0;
    bool isFull = false;
    RenderStyledBox? last = texts.lastOrNull?.owner;
    for (final TextPiece piece in texts) {
      if (!isFull && piece.x + piece.width <= room + .02) {
        end = math.max(end, piece.x + piece.width);
        continue;
      }
      int seen = piece.from;
      if (!isFull) {
        for (int i = piece.from + 1; i <= piece.to; i++) {
          if (piece.x + piece.bit.width(piece.from, i) > room) break;
          seen = i;
        }
        end = math.max(end, piece.x + piece.bit.width(piece.from, seen));
      }
      piece.seen = seen;
      if (!isFull) last = piece.owner;
      isFull = true;
    }
    for (int i = atomsFrom; i < into.boxes.length; i++) {
      final Placed atom = into.boxes[i];
      if (atom.x + atom.fragment.width <= room + .02 && !isFull) {
        end = math.max(end, atom.x + atom.fragment.width);
      } else if (atom.x + atom.fragment.width > room + .02) {
        into.unseen.add(i);
      }
    }
    texts.add(
      TextPiece(first, 0, 0, end, baseline, dots, last, ending: ending),
    );
  }

  /// Outer boxes paint first, so they stand before the ones they hold.
  void _order(int from) {
    if (into.pieces.length - from < 2) return;
    final List<InlinePiece> added = into.pieces.sublist(from);
    int depth(InlinePiece piece) {
      int depth = 0;
      RenderStyledBox? node = piece.box.host;
      while (node != null && node.look.flow == Flow.inline) {
        depth++;
        node = node.host;
      }
      return depth;
    }

    final List<(int, int, InlinePiece)> keyed =
        <(int, int, InlinePiece)>[
          for (final (int index, InlinePiece piece) in added.indexed)
            (depth(piece), index, piece),
        ]..sort(((int, int, InlinePiece) a, (int, int, InlinePiece) b) {
          final int byDepth = a.$1.compareTo(b.$1);
          return byDepth != 0 ? byDepth : a.$2.compareTo(b.$2);
        });
    into.pieces.replaceRange(from, into.pieces.length, <InlinePiece>[
      for (final (int, int, InlinePiece) item in keyed) item.$3,
    ]);
  }

  /// A line without words between two others takes no height.
  void _hollow(List<Part> parts) {
    for (final Part part in parts) {
      switch (part.bit) {
        case OpenBit(:final RenderStyledBox box):
          _open.add(_openBox(box, 0));
        case CloseBit(:final RenderStyledBox box):
          final RenderStyledBox? owner = _open.length > 1
              ? _open[_open.length - 2].box
              : null;
          into.pieces.add(
            InlinePiece(
              box,
              Rect.fromLTWH(0, _y, 0, 0),
              owner,
              isFirst: _open.last.isFirst,
              isLast: true,
            ),
          );
          _open.removeLast();
        case LooseBit(:final RenderStyledBox box):
          _held.add((Loose(box, 0, _y), _holder()));
        case _:
      }
    }
  }

  void _slab(Slab slab) {
    final Fragment child = slab.arrange(Space(width, height: height));
    final double top = _y + child.above.sum;
    final Sides own = marginOf(slab.look, width);
    _addBox(slab, child, own.left, top, _open.last.box);
    _y = top + child.height + child.below.sum;
    into
      ..firstBaseline ??= child.firstBaseline == null
          ? null
          : top + child.firstBaseline!
      ..lastBaseline = child.lastBaseline == null
          ? into.lastBaseline
          : top + child.lastBaseline!;
  }

  void _addBox(
    Slab slab,
    Fragment fragment,
    double x,
    double y,
    RenderStyledBox? owner,
  ) {
    double dx = 0, dy = 0;
    if (slab is RenderStyledBox &&
        slab.look.position == a.BoxPosition.relative) {
      (dx, dy) = nudgeOf(slab.look, width, height);
    }
    into.boxes.add(Placed(x + dx, y + dy, fragment));
    into.owners.add(owner);
    if (fragment.followsHeight) into.followsHeight = true;
    for (final Loose item in fragment.loose) {
      _held.add((item.moved(x + dx, y + dy), _holder()));
    }
  }

  _Open _openBox(RenderStyledBox box, double start) {
    final _Open around = _open.last;
    final Look look = box.look;
    double dx = around.dx, dy = around.dy;
    if (look.position == a.BoxPosition.relative) {
      final (double x, double y) = nudgeOf(look, width, height);
      dx += x;
      dy += y;
    }
    return _Open(box, look.text, around, dx, dy, start: start);
  }

  RenderStyledBox? _holder() {
    for (final _Open open in _open.reversed) {
      if (open.box != null && open.box!.look.holdsAbsolute) return open.box;
    }
    return null;
  }

  static double? _baselineOf(Slab slab, Fragment fragment) {
    if (slab.isReplaced) return null;
    if (slab.source is! RenderStyledBox) return fragment.lastBaseline;
    return switch (slab.look.flow) {
      Flow.inlineFlex => fragment.firstBaseline ?? fragment.height,
      _ when slab.look.scrolls => null,
      _ => fragment.lastBaseline,
    };
  }

  double _endingWidth(String ending) {
    final TextBit? bit = _firstText();
    if (bit == null) return 0;
    return bit.look.face
        .paragraph(ending, const Color(0xff000000))
        .maxIntrinsicWidth;
  }

  TextBit? _firstText() {
    for (final Bit bit in content.bits) {
      if (bit is TextBit) return bit;
    }
    return null;
  }

  /// Gives the boxes that left the flow to the inline box that holds them, or
  /// on to the block around the paragraph.
  void _settle() {
    for (final (Loose item, RenderStyledBox? holder) in _held) {
      if (holder == null ||
          item.box.look.position == a.BoxPosition.fixed &&
              !holder.look.holdsFixed) {
        into.loose.add(item);
        continue;
      }
      Rect? frame;
      for (final InlinePiece piece in into.pieces) {
        if (piece.box != holder) continue;
        frame = frame == null ? piece.rect : frame.expandToInclude(piece.rect);
      }
      frame ??= Rect.zero;
      final Sides border = holder.look.border;
      frame = Rect.fromLTRB(
        frame.left + border.left,
        frame.top + border.top,
        frame.right - border.right,
        frame.bottom - border.bottom,
      );
      final (Fragment child, double x, double y) = arrangeLoose(
        item.moved(-frame.left, -frame.top),
        frame.width,
        frame.height,
      );
      into.boxes.add(Placed(frame.left + x, frame.top + y, child));
      into.owners.add(holder);
    }
  }
}
