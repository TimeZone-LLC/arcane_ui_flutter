import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_flex.dart' show itemLook, spreadOf;
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';

enum _Kind { fixed, minContent, maxContent, auto, share }

/// One row or column while its size is worked out.
class _Track {
  _Track(this.low, this.high, {this.least = 0, this.most = 0, this.share = 0});

  factory _Track.of(a.Track track, Look look, double? whole) {
    (_Kind, double) side(a.Length length, {required bool isLow}) {
      if (length == a.Length.minContent) return (_Kind.minContent, 0);
      if (length == a.Length.maxContent) return (_Kind.maxContent, 0);
      final double? pixels = look.length(length, whole);
      return pixels == null ? (_Kind.auto, 0) : (_Kind.fixed, pixels);
    }

    switch (track) {
      case a.ShareTrack(:final double share, :final a.Length min):
        final (_Kind kind, double least) = side(min, isLow: true);
        return _Track(kind, _Kind.share, least: least, share: share);
      case a.SizedTrack(:final a.Length size):
        final (_Kind kind, double pixels) = side(size, isLow: true);
        return _Track(kind, kind, least: pixels, most: pixels);
      case a.BetweenTrack(:final a.Length min, :final a.Length max):
        final (_Kind low, double least) = side(min, isLow: true);
        final (_Kind high, double most) = side(max, isLow: false);
        return _Track(low, high, least: least, most: most);
      case a.FittingTrack(:final a.Length min, :final bool keepsEmpty):
        final (_Kind kind, double least) = side(min, isLow: true);
        return _Track(kind, _Kind.share, least: least, share: 1)
          ..isFitting = !keepsEmpty;
    }
  }

  final _Kind low, high;
  final double least, most, share;
  bool isFitting = false;

  /// An empty column that was only there because it would have fitted.
  bool isGone = false;
  double size = 0, limit = 0, at = 0;

  /// What the items of one step add, and what a single one of them does.
  double planned = 0, step = 0;
  bool isMet = false, hadNoLimit = false;

  bool get isFlexible => high == _Kind.share;
  bool get followsMin => low != _Kind.fixed;
  bool get followsMax => high != _Kind.fixed && !isFlexible;
}

class _Cell {
  _Cell(this.slab, this.look);
  final Slab slab;
  final Look look;
  int column = -1, row = -1, columns = 1, rows = 1;
  double shim = 0;
  Fragment? fragment;

  int start(bool across) => across ? column : row;
  int span(bool across) => across ? columns : rows;
}

/// How much room an item asks for along one axis. It may only be [cut] down to
/// the most of its tracks where the least room follows from its content.
typedef _Claim = ({double least, double min, double max, bool cut});

class _Grid {
  _Grid(this.look, this.cells, this.columns, this.rows);
  final Look look;
  final List<_Cell> cells;
  final List<_Track> columns, rows;
}

/// The lines that a span takes, or a null start where the grid may choose.
(int?, int) _resolve(a.GridSpan? span, int count) {
  if (span == null) return (null, 1);
  int index(int line) => line > 0 ? line - 1 : count + 1 + line;
  final int? line = span.line, end = span.end;
  if (line == null) return (null, math.max(1, span.cells));
  final int from = index(line);
  if (end == null) return (from, math.max(1, span.cells));
  final int to = index(end);
  if (to == from) return (from, 1);
  return to > from ? (from, to - from) : (to, from - to);
}

_Grid _build(
  Look look,
  List<Unit> parts,
  double? width,
  double? height,
  double columnGap,
  double rowGap,
) {
  final a.BoxStyle style = look.style;
  final List<List<String>> names = <List<String>>[
    for (final String row in style.areas ?? const <String>[])
      row.trim().split(RegExp(r'\s+')),
  ];
  final int namedColumns = names.isEmpty
      ? 0
      : names.map((List<String> row) => row.length).reduce(math.max);
  final a.Track autoColumn = style.autoColumns ?? a.Track.auto;
  final a.Track autoRow = style.autoRows ?? a.Track.auto;
  final List<a.Track> columnTracks = _expanded(
    style.columns ?? const <a.Track>[],
    look,
    width,
    columnGap,
  );
  while (columnTracks.length < namedColumns) {
    columnTracks.add(autoColumn);
  }
  final List<a.Track> rowTracks = _expanded(
    style.rows ?? const <a.Track>[],
    look,
    height,
    rowGap,
  );
  while (rowTracks.length < names.length) {
    rowTracks.add(autoRow);
  }

  final List<(int, int, _Cell)> sorted = <(int, int, _Cell)>[];
  for (final (int index, Unit unit) in parts.indexed) {
    if (unit is! SlabUnit) continue;
    final Look own = itemLook(unit.slab);
    sorted.add((own.style.order ?? 0, index, _Cell(unit.slab, own)));
  }
  sorted.sort(((int, int, _Cell) a, (int, int, _Cell) b) {
    final int order = a.$1.compareTo(b.$1);
    return order != 0 ? order : a.$2.compareTo(b.$2);
  });
  final List<_Cell> cells = <_Cell>[
    for (final (int, int, _Cell) item in sorted) item.$3,
  ];

  final Map<_Cell, (int?, int?)> wishes = <_Cell, (int?, int?)>{};
  for (final _Cell cell in cells) {
    final a.BoxStyle own = cell.look.style;
    (int?, int) column = _resolve(own.column, columnTracks.length);
    (int?, int) row = _resolve(own.row, rowTracks.length);
    if (own.area case final String area) {
      int left = -1, right = -1, top = -1, bottom = -1;
      for (int r = 0; r < names.length; r++) {
        for (int c = 0; c < names[r].length; c++) {
          if (names[r][c] != area) continue;
          if (top < 0) {
            top = r;
            left = c;
          }
          bottom = r;
          right = math.max(right, c);
        }
      }
      if (top >= 0) {
        column = (left, right - left + 1);
        row = (top, bottom - top + 1);
      }
    }
    cell
      ..columns = column.$2
      ..rows = row.$2;
    wishes[cell] = (column.$1, row.$1);
  }
  final (int before, int above) = _seat(
    cells,
    wishes,
    math.max(1, columnTracks.length),
    math.max(0, rowTracks.length),
    byColumn: style.fillByColumn ?? false,
    explicitRows: rowTracks.length,
  );

  int across = columnTracks.length + before, down = rowTracks.length + above;
  for (final _Cell cell in cells) {
    across = math.max(across, cell.column + cell.columns);
    down = math.max(down, cell.row + cell.rows);
  }
  List<_Track> tracks(
    List<a.Track> own,
    a.Track auto,
    int lead,
    int count,
    double? whole,
  ) => <_Track>[
    for (int i = 0; i < count; i++)
      _Track.of(
        i >= lead && i - lead < own.length ? own[i - lead] : auto,
        look,
        whole,
      ),
  ];

  final List<_Track> columns = tracks(
    columnTracks,
    autoColumn,
    before,
    across,
    width,
  );
  for (final (int index, _Track track) in columns.indexed) {
    if (!track.isFitting) continue;
    track.isGone = !cells.any(
      (_Cell cell) =>
          cell.column <= index && cell.column + cell.columns > index,
    );
  }
  return _Grid(
    look,
    cells,
    columns,
    tracks(rowTracks, autoRow, above, down, height),
  );
}

/// Repeats a fitting track as often as the room allows.
List<a.Track> _expanded(
  List<a.Track> tracks,
  Look look,
  double? whole,
  double gap,
) {
  if (!tracks.any((a.Track track) => track is a.FittingTrack)) {
    return List<a.Track>.of(tracks);
  }
  double others = 0;
  for (final a.Track track in tracks) {
    others += switch (track) {
      a.FittingTrack() => 0,
      a.SizedTrack(:final a.Length size) => look.lengthOr(size, whole) + gap,
      a.ShareTrack(:final a.Length min) ||
      a.BetweenTrack(:final a.Length min) => look.lengthOr(min, whole) + gap,
    };
  }
  return <a.Track>[
    for (final a.Track track in tracks)
      if (track case a.FittingTrack(:final a.Length min))
        for (
          int i = 0;
          i <
              switch (whole) {
                null => 1,
                final double whole => math.max(
                  1,
                  ((whole - others + gap + .01) /
                          math.max(1, look.lengthOr(min, whole) + gap))
                      .floor(),
                ),
              };
          i++
        )
          track
      else
        track,
  ];
}

/// Finds a place for every item and returns the lines that were added before
/// the first column and row.
(int, int) _seat(
  List<_Cell> cells,
  Map<_Cell, (int?, int?)> wishes,
  int columnCount,
  int rowCount, {
  required bool byColumn,
  required int explicitRows,
}) {
  int before = 0, above = 0;
  for (final (int? column, int? row) in wishes.values) {
    before = math.max(before, -(column ?? 0));
    above = math.max(above, -(row ?? 0));
  }
  // The axis that fills up first is called the line here.
  int lineLength =
      (byColumn ? math.max(1, explicitRows) : columnCount) +
      (byColumn ? above : before);
  for (final _Cell cell in cells) {
    final (int? column, int? row) = wishes[cell]!;
    final int? along = byColumn ? row : column;
    final int span = byColumn ? cell.rows : cell.columns;
    lineLength = math.max(
      lineLength,
      along == null ? span : along + (byColumn ? above : before) + span,
    );
  }
  final Set<(int, int)> taken = <(int, int)>{};
  bool isFree(int line, int along, int lines, int cells) {
    for (int l = line; l < line + lines; l++) {
      for (int c = along; c < along + cells; c++) {
        if (taken.contains((l, c))) return false;
      }
    }
    return true;
  }

  void take(_Cell cell, int line, int along) {
    final int lines = byColumn ? cell.columns : cell.rows;
    final int length = byColumn ? cell.rows : cell.columns;
    for (int l = line; l < line + lines; l++) {
      for (int c = along; c < along + length; c++) {
        taken.add((l, c));
      }
    }
    cell
      ..column = byColumn ? line : along
      ..row = byColumn ? along : line;
  }

  final int leadLine = byColumn ? before : above;
  final int leadAlong = byColumn ? above : before;
  (int?, int?) wish(_Cell cell) {
    final (int? column, int? row) = wishes[cell]!;
    final int? line = byColumn ? column : row;
    final int? along = byColumn ? row : column;
    return (
      line == null ? null : line + leadLine,
      along == null ? null : along + leadAlong,
    );
  }

  for (final _Cell cell in cells) {
    final (int? line, int? along) = wish(cell);
    if (line != null && along != null) take(cell, line, along);
  }
  final Map<int, int> cursors = <int, int>{};
  for (final _Cell cell in cells) {
    final (int? line, int? along) = wish(cell);
    if (line == null || along != null) continue;
    final int lines = byColumn ? cell.columns : cell.rows;
    final int length = byColumn ? cell.rows : cell.columns;
    int at = cursors[line] ?? 0;
    while (!isFree(line, at, lines, length)) {
      at++;
    }
    take(cell, line, at);
    cursors[line] = at + length;
    lineLength = math.max(lineLength, at + length);
  }
  int line = 0, at = 0;
  for (final _Cell cell in cells) {
    final (int? fixedLine, int? along) = wish(cell);
    if (fixedLine != null) continue;
    final int lines = byColumn ? cell.columns : cell.rows;
    final int length = byColumn ? cell.rows : cell.columns;
    if (along != null) {
      if (along < at) line++;
      at = along;
      while (!isFree(line, at, lines, length)) {
        line++;
      }
    } else {
      while (at + length > lineLength || !isFree(line, at, lines, length)) {
        at++;
        if (at + length > lineLength) {
          at = 0;
          line++;
        }
      }
    }
    take(cell, line, at);
    at += length;
  }
  return (before, above);
}

/// Gives every track its size after the CSS algorithm.
void _size(
  List<_Track> tracks,
  List<_Cell> cells, {
  required bool across,
  required double? room,
  required double gap,
  required _Claim Function(_Cell cell) claim,
  required bool stretches,
  bool narrowest = false,
  double minimum = 0,
}) {
  for (final _Track track in tracks) {
    track
      ..size = track.low == _Kind.fixed && !track.isGone ? track.least : 0
      ..limit = track.high == _Kind.fixed ? track.most : double.infinity;
    if (track.isGone) track.limit = 0;
    if (track.limit < track.size) track.limit = track.size;
  }
  final int shown = tracks.where((_Track track) => !track.isGone).length;
  final double gaps = gap * math.max(0, shown - 1);

  Iterable<_Track> spanned(_Cell cell) =>
      tracks.skip(cell.start(across)).take(cell.span(across));
  double inner(_Cell cell) =>
      gap *
      math.max(
        0,
        spanned(cell).where((_Track track) => !track.isGone).length - 1,
      );

  final Map<_Cell, _Claim> claims = <_Cell, _Claim>{};
  _Claim claimed(_Cell cell) => claims[cell] ??= claim(cell);

  /// Lets [of] the items in [group] grow the tracks under them, or how far
  /// those may grow.
  void grow(
    List<_Cell> group,
    double Function(_Claim claim, _Cell cell) of,
    bool Function(_Track track) takes, {
    required bool Function(_Track track) beyond,
    bool limits = false,
    bool byShare = false,
  }) {
    for (final _Track track in tracks) {
      track
        ..planned = 0
        ..isMet = false;
    }
    for (final _Cell cell in group) {
      final List<_Track> open = spanned(cell)
          .where((_Track track) => !track.isGone && takes(track))
          .toList();
      if (open.isEmpty) continue;
      double extra = of(claimed(cell), cell) - inner(cell);
      for (final _Track track in spanned(cell)) {
        extra -= limits && track.limit.isFinite ? track.limit : track.size;
      }
      for (final _Track track in open) {
        track
          ..step = 0
          ..isMet = true;
      }
      if (extra <= 0) continue;
      if (byShare) {
        final double sum = open.fold(
          0,
          (double sum, _Track track) => sum + track.share,
        );
        for (final _Track track in open) {
          track.step = extra * (sum > 0 ? track.share / sum : 1 / open.length);
        }
      } else {
        double roomOf(_Track track) => limits
            ? (track.limit.isInfinite || track.hadNoLimit ? double.infinity : 0)
            : track.limit - track.size - track.step;
        List<_Track> growing = open
            .where((_Track track) => roomOf(track) > 0)
            .toList();
        while (extra > .001 && growing.isNotEmpty) {
          final double each = extra / growing.length;
          for (final _Track track in growing) {
            final double step = math.min(each, roomOf(track));
            track.step += step;
            extra -= step;
          }
          growing = growing
              .where((_Track track) => roomOf(track) > .001)
              .toList();
        }
        if (extra > .001) {
          final List<_Track> wide = open.where(beyond).toList();
          final List<_Track> last = wide.isEmpty ? open : wide;
          for (final _Track track in last) {
            track.step += extra / last.length;
          }
        }
      }
      for (final _Track track in open) {
        track.planned = math.max(track.planned, track.step);
      }
    }
    for (final _Track track in tracks) {
      if (!track.isMet) continue;
      if (!limits) {
        track.size += track.planned;
      } else {
        track.hadNoLimit = track.limit.isInfinite;
        track.limit =
            (track.limit.isInfinite ? track.size : track.limit) + track.planned;
      }
    }
  }

  double least(_Claim claim, _Cell cell) {
    if (!claim.cut) return claim.least;
    double most = inner(cell);
    for (final _Track track in spanned(cell)) {
      if (track.high != _Kind.fixed) return claim.least;
      most += track.most;
    }
    return math.min(claim.least, most);
  }

  double min(_Claim claim, _Cell cell) => claim.min;
  double max(_Claim claim, _Cell cell) => claim.max;

  void fit(List<_Cell> group, {bool flexible = false}) {
    if (group.isEmpty) return;
    bool isOpen(_Track track) => !flexible || track.isFlexible;
    grow(
      group,
      least,
      (_Track track) => isOpen(track) && track.followsMin,
      beyond: (_Track track) => track.followsMax,
      byShare: flexible,
    );
    grow(
      group,
      min,
      (_Track track) =>
          isOpen(track) &&
          (track.low == _Kind.minContent || track.low == _Kind.maxContent),
      beyond: (_Track track) => track.followsMax,
      byShare: flexible,
    );
    grow(
      group,
      max,
      (_Track track) => isOpen(track) && track.low == _Kind.maxContent,
      beyond: (_Track track) =>
          track.followsMax && track.high != _Kind.minContent,
      byShare: flexible,
    );
    for (final _Track track in tracks) {
      if (track.limit < track.size) track.limit = track.size;
      track.hadNoLimit = false;
    }
    if (flexible) return;
    grow(
      group,
      min,
      (_Track track) => track.followsMax,
      beyond: (_Track track) => true,
      limits: true,
    );
    grow(
      group,
      max,
      (_Track track) => track.followsMax && track.high != _Kind.minContent,
      beyond: (_Track track) => true,
      limits: true,
    );
  }

  // Items in one track, then across two of them and so on. The ones that touch
  // a share of the free space come last, all together.
  final Map<int, List<_Cell>> groups = <int, List<_Cell>>{};
  final List<_Cell> flexing = <_Cell>[];
  for (final _Cell cell in cells) {
    if (spanned(cell).any((_Track track) => track.isFlexible)) {
      flexing.add(cell);
    } else {
      (groups[cell.span(across)] ??= <_Cell>[]).add(cell);
    }
  }
  for (final int span in groups.keys.toList()..sort()) {
    fit(groups[span]!);
  }
  fit(flexing, flexible: true);
  for (final _Track track in tracks) {
    if (track.limit.isInfinite) track.limit = track.size;
  }

  double free(double room) {
    double left = room - gaps;
    for (final _Track track in tracks) {
      left -= track.size;
    }
    return left;
  }

  // Tracks grow up to their limits.
  if (room != null) {
    double left = free(room);
    List<_Track> growing = tracks
        .where((_Track track) => !track.isFlexible && track.size < track.limit)
        .toList();
    while (left > .001 && growing.isNotEmpty) {
      final double each = left / growing.length;
      for (final _Track track in growing) {
        final double step = math.min(each, track.limit - track.size);
        track.size += step;
        left -= step;
      }
      growing = growing
          .where((_Track track) => track.size < track.limit - .001)
          .toList();
    }
  } else if (!narrowest) {
    for (final _Track track in tracks) {
      if (!track.isFlexible) track.size = track.limit;
    }
  }

  // Shares divide what the other tracks leave.
  final List<_Track> flexible = tracks
      .where((_Track track) => track.isFlexible && !track.isGone)
      .toList();
  if (flexible.isNotEmpty) {
    double fraction(Iterable<_Track> of, double room) {
      final Set<_Track> stiff = <_Track>{};
      while (true) {
        double left = room, sum = 0;
        for (final _Track track in of) {
          if (track.isFlexible && !stiff.contains(track)) {
            sum += track.share;
          } else {
            left -= track.size;
          }
        }
        if (sum == 0) return 0;
        final double unit = left / math.max(1, sum);
        final List<_Track> over = <_Track>[
          for (final _Track track in of)
            if (track.isFlexible &&
                !stiff.contains(track) &&
                unit * track.share < track.size - .001)
              track,
        ];
        if (over.isEmpty) return math.max(0, unit);
        stiff.addAll(over);
      }
    }

    double unit = 0;
    if (room != null) {
      unit = fraction(
        tracks.where((_Track track) => !track.isGone),
        room - gaps,
      );
    } else if (!narrowest) {
      for (final _Track track in flexible) {
        unit = math.max(unit, track.size / math.max(1, track.share));
      }
      for (final _Cell cell in cells) {
        if (!spanned(cell).any((_Track track) => track.isFlexible)) continue;
        unit = math.max(
          unit,
          fraction(spanned(cell), claimed(cell).max - inner(cell)),
        );
      }
      if (minimum > 0) {
        double sum = gaps;
        for (final _Track track in tracks) {
          sum += track.isFlexible
              ? math.max(track.size, unit * track.share)
              : track.size;
        }
        if (sum < minimum) unit = fraction(tracks, minimum - gaps);
      }
    }
    for (final _Track track in flexible) {
      track.size = math.max(track.size, unit * track.share);
    }
  }

  final double? stretchRoom = room ?? (minimum > 0 ? minimum : null);
  if (stretches && stretchRoom != null) {
    final List<_Track> auto = tracks
        .where((_Track track) => track.high == _Kind.auto && !track.isGone)
        .toList();
    final double left = free(stretchRoom);
    if (auto.isNotEmpty && left > 0) {
      for (final _Track track in auto) {
        track.size += left / auto.length;
      }
    }
  }
  for (final _Track track in tracks) {
    track.size = snap(track.size + 1e-4);
  }
}

double _place(List<_Track> tracks, double gap, a.BoxAlign align, double room) {
  final List<_Track> shown = <_Track>[
    for (final _Track track in tracks)
      if (!track.isGone) track,
  ];
  double sum = gap * math.max(0, shown.length - 1);
  for (final _Track track in shown) {
    sum += track.size;
  }
  final (double start, double step) = spreadOf(
    align,
    room - sum,
    math.max(1, shown.length),
  );
  double at = start;
  for (final _Track track in tracks) {
    track.at = at;
    if (!track.isGone) at += track.size + gap + step;
  }
  return sum;
}

(double, double) _area(List<_Track> tracks, int from, int span) {
  final _Track first = tracks[from], last = tracks[from + span - 1];
  return (first.at, last.at + last.size - first.at);
}

/// Whether the least size of an item in [tracks] is that of its content.
bool _followsContent(_Cell cell, List<_Track> tracks, {required bool across}) {
  if (cell.look.scrolls) return false;
  final Iterable<_Track> own = tracks
      .skip(cell.start(across))
      .take(cell.span(across));
  return own.any((_Track track) => track.low == _Kind.auto) &&
      (cell.span(across) == 1 || !own.any((_Track track) => track.isFlexible));
}

_Claim _widthClaim(_Cell cell, List<_Track> tracks) {
  final Slab slab = cell.slab;
  final Look look = cell.look;
  final Range claim = slab.source is RenderStyledBox
      ? claimOf(slab)
      : slab.widths;
  final a.BoxStyle style = look.style;
  final bool isSized =
      style.width != null &&
      !isAuto(style.width) &&
      (style.width is a.LengthKeyword ||
          look.length(style.width, null) != null);
  double least = claim.min;
  bool cut = false;
  if (!isSized) {
    final a.Length? minimum = style.minWidth;
    if (minimum == a.Length.maxContent) {
      least = claim.max;
    } else if ((minimum == null || isAuto(minimum)) &&
        _followsContent(cell, tracks, across: true)) {
      cut = true;
    } else if (minimum is! a.LengthKeyword || isAuto(minimum)) {
      least =
          math.max(
            look.border.across + look.padding(0).across,
            look.lengthOr(minimum, null),
          ) +
          marginOf(look, 0).across;
    }
  }
  return (
    least: math.min(least, claim.max),
    min: claim.min,
    max: claim.max,
    cut: cut,
  );
}

Range widthsOfGrid(RenderStyledBox box, Look look) {
  final double gap = look.lengthOr(look.style.columnGap, null);
  double run({required bool narrowest}) {
    final _Grid grid = _build(look, box.parts, null, null, gap, 0);
    _size(
      grid.columns,
      grid.cells,
      across: true,
      room: null,
      gap: gap,
      claim: (_Cell cell) => _widthClaim(cell, grid.columns),
      stretches: false,
      narrowest: narrowest,
    );
    return _place(grid.columns, gap, a.BoxAlign.start, 0);
  }

  return Range(run(narrowest: true), run(narrowest: false));
}

/// Lays out the children of a grid and returns the height of its content.
double arrangeGrid(
  Fragment into,
  List<Unit> parts, {
  required double? height,
  required double minHeight,
  required double maxHeight,
}) {
  final Look look = into.look;
  final a.BoxStyle style = look.style;
  final double width = into.innerWidth;
  final double columnGap = look.lengthOr(style.columnGap, width);
  final double rowGap = look.lengthOr(style.rowGap, into.innerHeight);
  final a.BoxAlign align = style.align ?? a.BoxAlign.stretch;
  final a.BoxAlign justifyItems = style.justifyItems ?? a.BoxAlign.stretch;
  final a.BoxAlign justify = style.justify ?? a.BoxAlign.stretch;
  final a.BoxAlign spread = style.alignContent ?? a.BoxAlign.stretch;

  final _Grid grid = _build(look, parts, width, height, columnGap, rowGap);
  _size(
    grid.columns,
    grid.cells,
    across: true,
    room: width,
    gap: columnGap,
    claim: (_Cell cell) => _widthClaim(cell, grid.columns),
    stretches: justify == a.BoxAlign.stretch,
  );
  _place(grid.columns, columnGap, justify, width);

  a.BoxAlign alignOf(_Cell cell) => cell.look.style.alignSelf ?? align;
  a.BoxAlign justifyOf(_Cell cell) =>
      cell.look.style.justifySelf ?? justifyItems;

  bool isStretched(_Cell cell, {required bool across}) {
    final a.BoxStyle own = cell.look.style;
    final a.Insets? margin = own.margin;
    if (across) {
      return justifyOf(cell) == a.BoxAlign.stretch &&
          !cell.slab.isReplaced &&
          (own.width == null || isAuto(own.width)) &&
          !isAuto(margin?.left) &&
          !isAuto(margin?.right) &&
          !(own.aspectRatio != null &&
              cell.look.length(own.height, null) != null);
    }
    return alignOf(cell) == a.BoxAlign.stretch &&
        !cell.slab.isReplaced &&
        (own.height == null || isAuto(own.height)) &&
        !isAuto(margin?.top) &&
        !isAuto(margin?.bottom) &&
        own.aspectRatio == null;
  }

  Fragment lay(_Cell cell, double? areaHeight) {
    final (_, double wide) = _area(grid.columns, cell.column, cell.columns);
    final Slab slab = cell.slab;
    final Sides margin = marginOf(cell.look, wide);
    final double room = math.max(0, wide - margin.across);
    return slab.arrange(
      Space(
        wide,
        height: areaHeight,
        fixedWidth: isStretched(cell, across: true)
            ? math.max(0, _clamped(room, slab, cell.look, wide, room))
            : null,
        fixedHeight: areaHeight != null && isStretched(cell, across: false)
            ? math.max(
                0,
                clampHeight(
                  math.max(0, areaHeight - margin.along),
                  cell.look,
                  areaHeight,
                ),
              )
            : null,
        shrinks: true,
      ),
    );
  }

  // Items on one baseline move down until they meet.
  final Map<int, double> lines = <int, double>{};
  for (final _Cell cell in grid.cells) {
    if (alignOf(cell) != a.BoxAlign.baseline) continue;
    final Fragment fragment = cell.fragment = lay(cell, null);
    final double base =
        marginOf(cell.look, width).top +
        (fragment.firstBaseline ?? fragment.height);
    lines[cell.row] = math.max(lines[cell.row] ?? 0, base);
  }
  for (final _Cell cell in grid.cells) {
    if (alignOf(cell) != a.BoxAlign.baseline) continue;
    final Fragment fragment = cell.fragment!;
    cell.shim =
        lines[cell.row]! -
        marginOf(cell.look, width).top -
        (fragment.firstBaseline ?? fragment.height);
  }

  _size(
    grid.rows,
    grid.cells,
    across: false,
    room: height,
    gap: rowGap,
    claim: (_Cell cell) {
      final Fragment fragment = cell.fragment ??= lay(cell, null);
      final (_, double wide) = _area(grid.columns, cell.column, cell.columns);
      final double tall = math.max(
        0,
        fragment.height + marginOf(cell.look, wide).along + cell.shim,
      );
      final Look look = cell.look;
      final a.Length? minimum = look.style.minHeight;
      final bool isSized = look.length(look.style.height, null) != null;
      final bool cut =
          !isSized &&
          (minimum == null || isAuto(minimum)) &&
          _followsContent(cell, grid.rows, across: false);
      return (
        least: isSized || cut || cell.slab.isReplaced
            ? tall
            : math.min(
                tall,
                math.max(
                      look.border.along + look.padding(wide).along,
                      look.lengthOr(minimum, null),
                    ) +
                    marginOf(look, wide).along +
                    cell.shim,
              ),
        min: tall,
        max: tall,
        cut: cut,
      );
    },
    stretches: spread == a.BoxAlign.stretch,
    minimum: minHeight,
  );
  double used = _place(grid.rows, rowGap, a.BoxAlign.start, 0);
  final double result =
      height ?? math.max(minHeight, math.min(maxHeight, used));
  used = _place(grid.rows, rowGap, spread, result);

  for (final _Cell cell in grid.cells) {
    final (double x, double wide) = _area(
      grid.columns,
      cell.column,
      cell.columns,
    );
    final (double y, double tall) = _area(grid.rows, cell.row, cell.rows);
    final Fragment? tried = cell.fragment;
    final Sides margin = marginOf(cell.look, wide);
    final bool settled =
        tried != null &&
        !tried.followsHeight &&
        (!isStretched(cell, across: false) ||
            (tried.height -
                        clampHeight(
                          math.max(0, tall - margin.along),
                          cell.look,
                          tall,
                        ))
                    .abs() <
                .001);
    final Fragment fragment = settled ? tried : lay(cell, tall);
    final double freeX = wide - fragment.width - margin.across;
    final double freeY = tall - fragment.height - margin.along;
    into.add(
      fragment,
      into.contentLeft +
          x +
          margin.left +
          _shift(
            justifyOf(cell),
            freeX,
            isAuto(cell.look.style.margin?.left),
            isAuto(cell.look.style.margin?.right),
            0,
          ),
      into.contentTop +
          y +
          margin.top +
          _shift(
            alignOf(cell),
            freeY,
            isAuto(cell.look.style.margin?.top),
            isAuto(cell.look.style.margin?.bottom),
            cell.shim,
          ),
      area: Size(wide, tall),
    );
    cell.fragment = fragment;
  }
  _baselines(into, grid, alignOf);
  _looseParts(into, parts, width, result, justifyItems, align);
  return result;
}

double _clamped(
  double width,
  Slab slab,
  Look look,
  double whole,
  double room,
) => slab.source is RenderStyledBox
    ? clampWidth(width, slab, whole, room)
    : width;

double _shift(
  a.BoxAlign align,
  double free,
  bool autoBefore,
  bool autoAfter,
  double shim,
) {
  if (autoBefore || autoAfter) {
    if (free <= 0) return 0;
    return autoBefore ? (autoAfter ? free / 2 : free) : 0;
  }
  return switch (align) {
    a.BoxAlign.end => free,
    a.BoxAlign.center => free / 2,
    a.BoxAlign.baseline => shim,
    _ => 0,
  };
}

void _baselines(
  Fragment into,
  _Grid grid,
  a.BoxAlign Function(_Cell cell) alignOf,
) {
  if (grid.cells.isEmpty) return;
  _Cell? first, last;
  for (final _Cell cell in grid.cells) {
    if (first == null ||
        cell.row < first.row ||
        (cell.row == first.row &&
            alignOf(cell) == a.BoxAlign.baseline &&
            alignOf(first) != a.BoxAlign.baseline)) {
      first = cell;
    }
    if (last == null || cell.row >= last.row) last = cell;
  }
  double? of(_Cell cell, {required bool isFirst}) {
    for (final Placed item in into.children) {
      if (!identical(item.fragment, cell.fragment)) continue;
      final double? own = isFirst
          ? item.fragment.firstBaseline
          : item.fragment.lastBaseline;
      return item.y + (own ?? item.fragment.height);
    }
    return null;
  }

  into
    ..firstBaseline = of(first!, isFirst: true)
    ..lastBaseline = of(last!, isFirst: false);
}

void _looseParts(
  Fragment into,
  List<Unit> parts,
  double width,
  double height,
  a.BoxAlign justify,
  a.BoxAlign align,
) {
  double seat(a.BoxAlign align) => switch (align) {
    a.BoxAlign.end => 1,
    a.BoxAlign.center => .5,
    _ => 0,
  };
  for (final Unit unit in parts) {
    if (unit is! LooseUnit) continue;
    into.loose.add(
      Loose(
        unit.box,
        into.contentLeft,
        into.contentTop,
        seatX: seat(unit.box.look.style.justifySelf ?? justify),
        seatY: seat(unit.box.look.style.alignSelf ?? align),
        roomX: width,
        roomY: height,
      ),
    );
  }
}
