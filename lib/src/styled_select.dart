import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// A place between two letters of a page.
class TextSpot {
  const TextSpot(this.run, this.part, this.offset);
  final RenderTextRun run;

  /// Which of the lines that the text itself divides.
  final int part;
  final int offset;

  @override
  bool operator ==(Object other) =>
      other is TextSpot &&
      run == other.run &&
      part == other.part &&
      offset == other.offset;
  @override
  int get hashCode => Object.hash(run, part, offset);
}

/// The letters of one [TextBit] and where they are drawn.
class _Words {
  _Words(this.lines, this.bit);
  final TextLines lines;
  final TextBit bit;
  final List<TextPiece> pieces = <TextPiece>[];

  /// Where the paragraph starts in the coordinates of the run.
  Offset origin = Offset.zero;
  int get length => bit.text.length;
  a.TextPicking get picking => bit.run.look.picking;
}

abstract class _Page with Selectable, ChangeNotifier {}

/// The selected text of a page. It runs from letter to letter in the order of
/// the widgets, as in a browser.
class PageSelection extends _Page with SelectionRegistrant {
  PageSelection(this.onDrag);

  /// Runs with the place of the pointer while it moves an end.
  final ValueChanged<Offset> onDrag;

  RenderStyledBox? _page;
  set page(RenderStyledBox value) {
    if (_page == value) return;
    _page = value;
    _epoch = -1;
  }

  // Text

  int _epoch = -1;
  List<_Words> _words = <_Words>[];
  Map<(RenderTextRun, int), int> _order = <(RenderTextRun, int), int>{};

  List<_Words> get _all {
    if (_epoch == RenderStyledBox.layoutEpoch) return _words;
    _epoch = RenderStyledBox.layoutEpoch;
    final List<_Words> words = <_Words>[];
    final Map<TextLines, Map<RenderTextRun, List<_Words>>> read =
        <TextLines, Map<RenderTextRun, List<_Words>>>{};
    void visit(RenderObject node) {
      switch (node) {
        case RenderStyledBox():
          if (node.setup.inert ||
              node.setup.piece != null ||
              node.isBlocked && !node.isPage ||
              node.tag == a.BoxTag.button ||
              node.setup.isField) {
            return;
          }
          for (final RenderBox child in node.childBoxes) {
            if (RenderStyledBox.placeOf(child) != null &&
                !node.isFoldedAway(child)) {
              visit(child);
            }
          }
        case RenderTextRun():
          final Object? stamp = RenderStyledBox.placeOf(node)?.stamp;
          if (stamp is! TextLines ||
              !node.look.visible ||
              node.look.picking == a.TextPicking.none) {
            return;
          }
          words.addAll(
            (read[stamp] ??= _read(stamp))[node] ?? const <_Words>[],
          );
        case _:
          node.visitChildren(visit);
      }
    }

    if (_page case final RenderStyledBox page) visit(page);
    _words = words;
    _order = <(RenderTextRun, int), int>{
      for (final (int index, _Words item) in words.indexed)
        (item.bit.run, item.bit.part): index,
    };
    return words;
  }

  static Map<RenderTextRun, List<_Words>> _read(TextLines lines) {
    final Map<TextBit, _Words> byBit = <TextBit, _Words>{
      for (final TextBit bit in lines.content.bits.whereType<TextBit>())
        bit: _Words(lines, bit),
    };
    final Map<RenderTextRun, Rect> reach = <RenderTextRun, Rect>{};
    for (final TextPiece piece in lines.texts) {
      if (piece.from >= piece.to) continue;
      byBit[piece.bit]!.pieces.add(piece);
      final RenderTextRun run = piece.bit.run;
      reach[run] = reach[run]?.expandToInclude(piece.rect) ?? piece.rect;
    }
    final Map<RenderTextRun, List<_Words>> found =
        <RenderTextRun, List<_Words>>{};
    for (final _Words words in byBit.values) {
      if (words.pieces.isEmpty) continue;
      words.origin = -reach[words.bit.run]!.topLeft;
      (found[words.bit.run] ??= <_Words>[]).add(words);
    }
    return found;
  }

  _Words? _wordsAt(TextSpot spot) {
    final List<_Words> all = _all;
    final int? index = _order[(spot.run, spot.part)];
    return index == null ? null : all[index];
  }

  int _compare(TextSpot one, TextSpot other) {
    final int byText = (_order[(one.run, one.part)] ?? 0).compareTo(
      _order[(other.run, other.part)] ?? 0,
    );
    return byText != 0 ? byText : one.offset.compareTo(other.offset);
  }

  /// The letter nearest to a point of the screen, in the box under it if that
  /// one has any text.
  TextSpot? spotAt(Offset global) {
    final RenderStyledBox? page = _page;
    if (page == null || !page.attached || !page.hasSize) return null;
    final Offset point = page.globalToLocal(global);
    final BoxHitTestResult hits = BoxHitTestResult();
    RenderObject node = page;
    if ((Offset.zero & page.size).contains(point) &&
        page.hitTest(hits, position: point)) {
      for (final HitTestEntry entry in hits.path) {
        if (entry.target case final RenderStyledBox box) {
          node = box;
          break;
        }
      }
    }
    final List<_Words> all = _all;
    while (true) {
      final TextSpot? found = _nearest(
        node == page
            ? all
            : all.where((_Words words) => _isIn(words.bit.run, node)),
        page,
        point,
      );
      if (found != null || node == page || node.parent == null) return found;
      node = node.parent!;
    }
  }

  static bool _isIn(RenderObject run, RenderObject box) {
    RenderObject? node = run;
    while (node != null) {
      if (node == box) return true;
      node = node.parent;
    }
    return false;
  }

  static TextSpot? _nearest(
    Iterable<_Words> words,
    RenderBox page,
    Offset point,
  ) {
    TextSpot? best;
    double bestY = double.infinity, bestX = double.infinity;
    for (final _Words item in words) {
      final Matrix4 way = item.bit.run.getTransformTo(page);
      final Matrix4? back = Matrix4.tryInvert(way);
      if (back == null) continue;
      final Offset at = MatrixUtils.transformPoint(back, point) - item.origin;
      for (final TextPiece piece in item.pieces) {
        final TextLine line = piece.line;
        final double y = _outside(at.dy, line.top, line.top + line.height);
        final double x = _outside(at.dx, piece.x, piece.x + piece.width);
        if (y > bestY || y == bestY && x >= bestX) continue;
        bestY = y;
        bestX = x;
        best = TextSpot(item.bit.run, item.bit.part, piece.indexAt(at.dx));
      }
    }
    return best;
  }

  static double _outside(double value, double low, double high) =>
      value < low ? low - value : math.max(0, value - high);

  // Range

  /// Where the selection began, and where the pointer took it.
  TextSpot? _from, _to;

  /// The word or the paragraph that a second or third click has picked.
  (TextSpot, TextSpot)? _picked;

  void _set(TextSpot? from, TextSpot? to) {
    if (_from == from && _to == to) return;
    _from = from;
    _to = to;
    refresh();
  }

  (TextSpot, TextSpot)? get _range {
    final TextSpot? from = _from, to = _to;
    if (from == null || to == null) return null;
    if (_wordsAt(from) == null || _wordsAt(to) == null) return null;
    final (TextSpot first, TextSpot last) = _compare(from, to) <= 0
        ? (from, to)
        : (to, from);
    return (
      _widened(first, forward: false, isOpen: first == last),
      _widened(last, forward: true, isOpen: first == last),
    );
  }

  /// The far edge of the text around [spot] where it is only picked as a
  /// whole. A range that just touches it leaves it out unless it [isOpen].
  TextSpot _widened(
    TextSpot spot, {
    required bool forward,
    required bool isOpen,
  }) {
    final List<_Words> all = _all;
    int index = _order[(spot.run, spot.part)]!;
    if (all[index].picking != a.TextPicking.all) return spot;
    if (!isOpen && spot.offset == (forward ? 0 : all[index].length)) {
      return spot;
    }
    final int step = forward ? 1 : -1;
    while (index + step >= 0 &&
        index + step < all.length &&
        all[index + step].picking == a.TextPicking.all) {
      index += step;
    }
    final TextBit bit = all[index].bit;
    return TextSpot(bit.run, bit.part, forward ? bit.text.length : 0);
  }

  Iterable<(_Words, TextRange)> get _selected sync* {
    final (TextSpot, TextSpot)? range = _range;
    if (range == null || range.$1 == range.$2) return;
    final int first = _order[(range.$1.run, range.$1.part)]!;
    final int last = _order[(range.$2.run, range.$2.part)]!;
    for (int i = first; i <= last; i++) {
      final _Words words = _words[i];
      final int from = i == first ? range.$1.offset : 0;
      final int to = i == last ? range.$2.offset : words.length;
      if (from < to) yield (words, TextRange(start: from, end: to));
    }
  }

  Set<RenderTextRun> _marked = <RenderTextRun>{};

  /// Tells the text what of it is selected, and the region where the ends are.
  void refresh() {
    final RenderStyledBox? page = _page;
    if (page == null || !page.attached) return;
    if (_range == null && _from != null) {
      _from = null;
      _to = null;
    }
    final Map<RenderTextRun, Map<int, TextRange>> marks =
        <RenderTextRun, Map<int, TextRange>>{};
    for (final (_Words words, TextRange range) in _selected) {
      (marks[words.bit.run] ??= <int, TextRange>{})[words.bit.part] = range;
    }
    for (final RenderTextRun run in _marked) {
      if (!marks.containsKey(run)) run.selected = const <int, TextRange>{};
    }
    for (final MapEntry<RenderTextRun, Map<int, TextRange>> mark
        in marks.entries) {
      mark.key.selected = mark.value;
    }
    _marked = marks.keys.toSet();
    final SelectionGeometry next = _measure();
    if (next == _value) return;
    _value = next;
    page.markNeedsPaint();
    notifyListeners();
  }

  bool _waits = false;

  /// Follows the text once the frame that moves it is done.
  void refreshLater() {
    if (_waits || _from == null) return;
    _waits = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _waits = false;
      refresh();
    }, debugLabel: 'PageSelection.refresh');
  }

  SelectionGeometry _value = const SelectionGeometry(
    status: SelectionStatus.none,
    hasContent: true,
  );
  @override
  SelectionGeometry get value => _value;

  SelectionPoint? _pointAt(TextSpot spot, {required bool isStart}) {
    final _Words? words = _wordsAt(spot);
    if (words == null) return null;
    TextPiece piece = words.pieces.first;
    for (final TextPiece item in words.pieces) {
      if (item.from <= spot.offset && (isStart || item.from < spot.offset)) {
        piece = item;
      }
    }
    final double height = piece.line.height;
    return SelectionPoint(
      localPosition: MatrixUtils.transformPoint(
        words.bit.run.getTransformTo(_page),
        Offset(piece.xAt(spot.offset), piece.line.top + height) + words.origin,
      ),
      lineHeight: height,
      handleType: TextSelectionHandleType.collapsed,
    );
  }

  SelectionGeometry _measure() {
    final (TextSpot, TextSpot)? range = _range;
    if (range == null) {
      return const SelectionGeometry(
        status: SelectionStatus.none,
        hasContent: true,
      );
    }
    final bool turned = _compare(_from!, _to!) > 0;
    final bool isEmpty = range.$1 == range.$2;
    SelectionPoint? end(TextSpot spot, {required bool isLeft}) {
      final SelectionPoint? point = _pointAt(spot, isStart: isLeft);
      return point == null
          ? null
          : SelectionPoint(
              localPosition: point.localPosition,
              lineHeight: point.lineHeight,
              handleType: isEmpty
                  ? TextSelectionHandleType.collapsed
                  : isLeft
                  ? TextSelectionHandleType.left
                  : TextSelectionHandleType.right,
            );
    }

    return SelectionGeometry(
      status: isEmpty ? SelectionStatus.collapsed : SelectionStatus.uncollapsed,
      hasContent: true,
      startSelectionPoint: end(_from!, isLeft: !turned),
      endSelectionPoint: end(_to!, isLeft: turned),
      selectionRects: <Rect>[
        for (final (_Words words, TextRange range) in _selected)
          for (final TextPiece piece in words.pieces)
            if (piece.marked(range) case final Rect rect)
              MatrixUtils.transformRect(
                words.bit.run.getTransformTo(_page),
                rect.shift(words.origin),
              ),
      ],
    );
  }

  // Events

  (TextSpot, TextSpot)? _unitAt(TextSpot spot, TextGranularity unit) {
    final _Words? words = _wordsAt(spot);
    if (words == null) return null;
    final TextBit bit = words.bit;
    switch (unit) {
      case TextGranularity.character:
        return (spot, spot);
      case TextGranularity.word:
        final TextRange word = bit.wordAt(spot.offset);
        return (
          TextSpot(bit.run, bit.part, word.start),
          TextSpot(bit.run, bit.part, word.end),
        );
      case TextGranularity.line:
        final TextPiece piece = words.pieces.lastWhere(
          (TextPiece piece) => piece.from <= spot.offset,
          orElse: () => words.pieces.first,
        );
        final List<_Words> line = <_Words>[
          for (final _Words item in _all)
            if (item.lines == words.lines &&
                item.pieces.any((TextPiece other) => other.line == piece.line))
              item,
        ];
        TextPiece on(_Words item, {required bool isFirst}) {
          final Iterable<TextPiece> pieces = item.pieces.where(
            (TextPiece other) => other.line == piece.line,
          );
          return isFirst ? pieces.first : pieces.last;
        }

        return (
          TextSpot(
            line.first.bit.run,
            line.first.bit.part,
            on(line.first, isFirst: true).from,
          ),
          TextSpot(
            line.last.bit.run,
            line.last.bit.part,
            on(line.last, isFirst: false).to,
          ),
        );
      case TextGranularity.paragraph:
        return _span(_all.where((_Words item) => item.lines == words.lines));
      case TextGranularity.document:
        return _span(_all);
    }
  }

  static (TextSpot, TextSpot)? _span(Iterable<_Words> words) => words.isEmpty
      ? null
      : (
          TextSpot(words.first.bit.run, words.first.bit.part, 0),
          TextSpot(words.last.bit.run, words.last.bit.part, words.last.length),
        );

  Offset? _pointer;

  /// Follows the pointer again after the page has moved below it.
  void repeat() {
    if (_pointer case final Offset pointer) _drag(pointer, _unit);
  }

  void release() => _pointer = null;

  TextGranularity _unit = TextGranularity.character;

  void _drag(Offset global, TextGranularity unit) {
    _pointer = global;
    _unit = unit;
    final TextSpot? spot = spotAt(global);
    if (spot == null) return;
    final (TextSpot, TextSpot)? picked = _picked;
    if (unit == TextGranularity.character || picked == null) {
      _set(_from ?? spot, spot);
      return;
    }
    final (TextSpot from, TextSpot to) = _unitAt(spot, unit) ?? (spot, spot);
    _compare(from, picked.$1) < 0
        ? _set(picked.$2, from)
        : _set(picked.$1, _compare(to, picked.$2) > 0 ? to : picked.$2);
  }

  void _pick(Offset global, TextGranularity unit) {
    final TextSpot? spot = spotAt(global);
    final (TextSpot, TextSpot)? range = spot == null
        ? null
        : _unitAt(spot, unit);
    _picked = range;
    _set(range?.$1, range?.$2);
  }

  /// The next letter, word, line or end of the page from [spot].
  TextSpot _step(TextSpot spot, TextGranularity unit, {required bool forward}) {
    final List<_Words> all = _all;
    final int index = _order[(spot.run, spot.part)]!;
    final _Words words = all[index];
    TextSpot beyond() {
      final int next = index + (forward ? 1 : -1);
      if (next < 0 || next >= all.length) return spot;
      final TextBit bit = all[next].bit;
      return TextSpot(bit.run, bit.part, forward ? 0 : bit.text.length);
    }

    if (unit == TextGranularity.character || unit == TextGranularity.word) {
      if (spot.offset == (forward ? words.length : 0)) return beyond();
      return TextSpot(
        spot.run,
        spot.part,
        unit == TextGranularity.word
            ? words.bit.wordEdge(spot.offset, forward: forward)
            : words.bit.letterEdge(spot.offset, forward: forward),
      );
    }
    final (TextSpot, TextSpot)? span = _unitAt(spot, unit);
    return span == null ? spot : (forward ? span.$2 : span.$1);
  }

  void _extend(TextSpot Function(TextSpot spot) move, {required bool isEnd}) {
    final (TextSpot, TextSpot)? range = _range;
    if (range == null) return;
    isEnd ? _set(_from, move(_to!)) : _set(move(_from!), _to);
  }

  @override
  SelectionResult dispatchSelectionEvent(SelectionEvent event) {
    switch (event) {
      case SelectionEdgeUpdateEvent(
        :final Offset globalPosition,
        :final TextGranularity granularity,
      ):
        if (event.type == SelectionEventType.endEdgeUpdate) {
          _drag(globalPosition, granularity);
          onDrag(globalPosition);
        } else {
          final TextSpot? spot = spotAt(globalPosition);
          if (spot != null) {
            _picked = null;
            _set(spot, _to ?? spot);
          }
        }
      case ClearSelectionEvent():
        _picked = null;
        _pointer = null;
        _set(null, null);
      case SelectAllSelectionEvent():
        final (TextSpot, TextSpot)? all = _span(_all);
        _set(all?.$1, all?.$2);
      case SelectWordSelectionEvent(:final Offset globalPosition):
        _pick(globalPosition, TextGranularity.word);
      case SelectParagraphSelectionEvent(:final Offset globalPosition):
        _pick(globalPosition, TextGranularity.paragraph);
      case GranularlyExtendSelectionEvent(
        :final bool forward,
        :final bool isEnd,
        :final TextGranularity granularity,
      ):
        _extend(
          (TextSpot spot) => _step(spot, granularity, forward: forward),
          isEnd: isEnd,
        );
      case DirectionallyExtendSelectionEvent(
        :final double dx,
        :final bool isEnd,
        :final SelectionExtendDirection direction,
      ):
        _extend(
          (TextSpot spot) => switch (direction) {
            SelectionExtendDirection.forward => _step(
              spot,
              TextGranularity.character,
              forward: true,
            ),
            SelectionExtendDirection.backward => _step(
              spot,
              TextGranularity.character,
              forward: false,
            ),
            SelectionExtendDirection.nextLine => _lineFrom(spot, dx, 1),
            SelectionExtendDirection.previousLine => _lineFrom(spot, dx, -1),
          },
          isEnd: isEnd,
        );
    }
    return SelectionResult.end;
  }

  TextSpot _lineFrom(TextSpot spot, double dx, int step) {
    final SelectionPoint? point = _pointAt(spot, isStart: true);
    final RenderStyledBox? page = _page;
    if (point == null || page == null) return spot;
    final double middle = point.localPosition.dy - point.lineHeight / 2;
    return spotAt(
          Offset(
            dx,
            page.localToGlobal(Offset(0, middle + step * point.lineHeight)).dy,
          ),
        ) ??
        spot;
  }

  // Content

  @override
  SelectedContent? getSelectedContent() {
    final StringBuffer text = StringBuffer();
    _Words? before;
    for (final (_Words words, TextRange range) in _selected) {
      if (before != null &&
          (before.lines != words.lines || words.bit.part > 0)) {
        text.write('\n');
      }
      text.write(range.textInside(words.bit.text));
      before = words;
    }
    return text.isEmpty ? null : SelectedContent(plainText: text.toString());
  }

  @override
  int get contentLength =>
      _all.fold(0, (int sum, _Words words) => sum + words.length);

  @override
  SelectedContentRange? getSelection() {
    final TextSpot? from = _from, to = _to;
    if (from == null || to == null || _range == null) return null;
    int place(TextSpot spot) {
      int sum = spot.offset;
      for (final _Words words in _words.take(_order[(spot.run, spot.part)]!)) {
        sum += words.length;
      }
      return sum;
    }

    return SelectedContentRange(startOffset: place(from), endOffset: place(to));
  }

  // Handles

  LayerLink? _startLink, _endLink;

  @override
  void pushHandleLayers(LayerLink? startHandle, LayerLink? endHandle) {
    if (_startLink == startHandle && _endLink == endHandle) return;
    _startLink = startHandle;
    _endLink = endHandle;
    if (_page case final RenderStyledBox page when page.attached) {
      page.markNeedsPaint();
    }
  }

  /// Marks the places that the handles of a touch screen follow.
  void paintHandles(PaintingContext context, Offset offset) {
    if (_from == null) return;
    if (_epoch != RenderStyledBox.layoutEpoch) refreshLater();
    void mark(LayerLink? link, SelectionPoint? point) {
      if (link == null || point == null) return;
      context.pushLayer(
        LeaderLayer(link: link, offset: offset + point.localPosition),
        (PaintingContext context, Offset offset) {},
        Offset.zero,
      );
    }

    mark(_startLink, _value.startSelectionPoint);
    mark(_endLink, _value.endSelectionPoint);
  }

  // Place

  @override
  List<Rect> get boundingBoxes => <Rect>[Offset.zero & size];
  @override
  Size get size => _page?.hasSize ?? false ? _page!.size : Size.zero;
  @override
  Matrix4 getTransformTo(RenderObject? ancestor) =>
      _page?.getTransformTo(ancestor) ?? Matrix4.identity();
}

/// Whether the reader can select the text of [box] on its page.
bool canPick(RenderStyledBox box) {
  if (box.look.text.picking == a.TextPicking.none) return false;
  RenderStyledBox? node = box;
  while (node != null) {
    if (node.isPage) return true;
    if (node.tag == a.BoxTag.button || node.setup.isField) return false;
    node = node.enclosing;
  }
  return false;
}
