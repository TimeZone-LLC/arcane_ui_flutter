import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_border.dart';
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_shape.dart';
import 'package:flutter/rendering.dart';

/// A line that the cells on both sides of it share.
class SharedLine {
  const SharedLine(this.from, this.to, this.line);
  final Offset from, to;
  final a.BoxLine line;

  void paint(Canvas canvas, Offset at, Look look) {
    final double width = look.lineWidth(line);
    if (width == 0) return;
    final double half = width / 2;
    final bool isLevel = from.dy == to.dy;
    paintLine(
      canvas,
      snapRect(
        (isLevel
                ? Rect.fromLTRB(from.dx, from.dy - half, to.dx, to.dy + half)
                : Rect.fromLTRB(from.dx - half, from.dy, to.dx + half, to.dy))
            .shift(at),
        look.around.pixelRatio,
      ),
      inkOf(line.color, look.text.color),
      line.style,
      look.around.pixelRatio,
      isLevel: isLevel,
    );
  }
}

class _Cell {
  _Cell(this.box, this.row, this.column, this.rows, this.columns);
  final RenderStyledBox box;
  final int row, column, columns;
  int rows;
  Fragment? fragment;
}

class _Row {
  _Row(this.box, this.group);
  final RenderStyledBox box;
  final RenderStyledBox? group;
  final List<_Cell> cells = <_Cell>[];
  double height = 0, y = 0, baseline = 0;
}

class _Table {
  final List<RenderStyledBox> captions = <RenderStyledBox>[];
  final List<_Row> rows = <_Row>[];
  final List<_Cell> cells = <_Cell>[];
  final List<RenderStyledBox> groups = <RenderStyledBox>[];
  int columns = 0;

  /// The winning line of each edge. Upright ones by row and column, level ones
  /// by the row below them.
  final Map<(int, int), a.BoxLine> upright = <(int, int), a.BoxLine>{};
  final Map<(int, int), a.BoxLine> level = <(int, int), a.BoxLine>{};
}

_Table _read(RenderStyledBox box) {
  final _Table table = _Table();
  final List<_Row> head = <_Row>[], body = <_Row>[], foot = <_Row>[];
  void addRow(List<_Row> to, RenderStyledBox row, RenderStyledBox? group) {
    to.add(_Row(row, group));
  }

  for (final RenderBox child in box.childBoxes) {
    if (child is! RenderStyledBox) continue;
    final Flow flow = child.look.flow;
    if (flow == Flow.none) continue;
    if (flow == Flow.tableCaption) {
      table.captions.add(child);
    } else if (flow == Flow.tableRow) {
      addRow(body, child, null);
    } else {
      table.groups.add(child);
      final List<_Row> to = switch (child.tag) {
        a.BoxTag.thead => head,
        a.BoxTag.tfoot => foot,
        _ => body,
      };
      for (final RenderBox row in child.childBoxes) {
        if (row is! RenderStyledBox || row.look.flow == Flow.none) continue;
        addRow(to, row, child);
      }
    }
  }
  table.rows
    ..addAll(head)
    ..addAll(body)
    ..addAll(foot);
  final Map<(int, int), bool> taken = <(int, int), bool>{};
  for (final (int r, _Row row) in table.rows.indexed) {
    int c = 0;
    for (final RenderBox child in row.box.childBoxes) {
      if (child is! RenderStyledBox || child.look.flow == Flow.none) continue;
      while (taken[(r, c)] ?? false) {
        c++;
      }
      final _Cell cell = _Cell(
        child,
        r,
        c,
        math.min(child.rowSpan, table.rows.length - r),
        child.columnSpan,
      );
      row.cells.add(cell);
      table.cells.add(cell);
      for (int y = r; y < r + cell.rows; y++) {
        for (int x = c; x < c + cell.columns; x++) {
          taken[(y, x)] = true;
        }
      }
      c += cell.columns;
      table.columns = math.max(table.columns, c);
    }
  }
  if (box.look.style.tableLines == a.TableLines.collapse) {
    _share(table, box);
  } else {
    for (final _Cell cell in table.cells) {
      cell.box.sharedBorder = null;
    }
    box.sharedBorder = null;
  }
  return table;
}

int _rank(a.LineStyle style) => switch (style) {
  a.LineStyle.solid => 3,
  a.LineStyle.dashed => 2,
  a.LineStyle.dotted => 1,
  a.LineStyle.none => 0,
};

/// Lets the cells, rows and the table agree on one line for each edge.
void _share(_Table table, RenderStyledBox box) {
  void claim(Map<(int, int), a.BoxLine> edges, (int, int) at, a.BoxLine? line) {
    if (line == null || line.style == a.LineStyle.none || line.width <= 0) {
      return;
    }
    final a.BoxLine? before = edges[at];
    if (before == null ||
        line.width > before.width ||
        (line.width == before.width &&
            _rank(line.style) > _rank(before.style))) {
      edges[at] = line;
    }
  }

  void frame(a.BoxLines? lines, int top, int bottom, int left, int right) {
    if (lines == null) return;
    for (int c = left; c < right; c++) {
      claim(table.level, (top, c), lines.top);
      claim(table.level, (bottom, c), lines.bottom);
    }
    for (int r = top; r < bottom; r++) {
      claim(table.upright, (r, left), lines.left);
      claim(table.upright, (r, right), lines.right);
    }
  }

  for (final _Cell cell in table.cells) {
    frame(
      cell.box.look.style.border,
      cell.row,
      cell.row + cell.rows,
      cell.column,
      cell.column + cell.columns,
    );
  }
  for (final (int r, _Row row) in table.rows.indexed) {
    frame(row.box.look.style.border, r, r + 1, 0, table.columns);
  }
  for (final RenderStyledBox group in table.groups) {
    final int first = table.rows.indexWhere((_Row row) => row.group == group);
    if (first < 0) continue;
    final int last = table.rows.lastIndexWhere(
      (_Row row) => row.group == group,
    );
    frame(group.look.style.border, first, last + 1, 0, table.columns);
  }
  frame(box.look.style.border, 0, table.rows.length, 0, table.columns);

  double widest(Map<(int, int), a.BoxLine> edges, Iterable<(int, int)> at) {
    double width = 0;
    for (final (int, int) key in at) {
      width = math.max(width, box.look.lineWidth(edges[key]));
    }
    return width;
  }

  for (final _Cell cell in table.cells) {
    final int bottom = cell.row + cell.rows, right = cell.column + cell.columns;
    Iterable<(int, int)> across(int row) => <(int, int)>[
      for (int c = cell.column; c < right; c++) (row, c),
    ];
    Iterable<(int, int)> along(int column) => <(int, int)>[
      for (int r = cell.row; r < bottom; r++) (r, column),
    ];
    cell.box.sharedBorder = Sides(
      widest(table.level, across(cell.row)) / 2,
      widest(table.upright, along(right)) / 2,
      widest(table.level, across(bottom)) / 2,
      widest(table.upright, along(cell.column)) / 2,
    );
  }
  Iterable<(int, int)> edge(int row) => <(int, int)>[
    for (int c = 0; c < table.columns; c++) (row, c),
  ];
  Iterable<(int, int)> side(int column) => <(int, int)>[
    for (int r = 0; r < table.rows.length; r++) (r, column),
  ];
  box.sharedBorder = Sides(
    widest(table.level, edge(0)) / 2,
    widest(table.upright, side(table.columns)) / 2,
    widest(table.level, edge(table.rows.length)) / 2,
    widest(table.upright, side(0)) / 2,
  );
}

/// The claims of a column, and the width that a cell has asked for.
class _Column {
  double min = 0, max = 0;
  double? pixels, share;
}

List<_Column> _columnsOf(_Table table) {
  final List<_Column> columns = <_Column>[
    for (int i = 0; i < table.columns; i++) _Column(),
  ];
  double? shareOf(a.Length? width, Look look) {
    if (width == null || width is a.LengthKeyword) return null;
    if (look.length(width, null) != null) return null;
    return (look.length(width, 1000) ?? 0) / 1000;
  }

  for (final _Cell cell in table.cells) {
    if (cell.columns != 1) continue;
    final _Column column = columns[cell.column];
    final Look look = cell.box.look;
    final Range own = cell.box.widths;
    final double? pixels = look.length(look.style.width, null);
    column
      ..min = math.max(column.min, own.min)
      ..max = math.max(column.max, own.max);
    if (pixels != null) {
      column.pixels = math.max(column.pixels ?? 0, math.max(pixels, own.min));
    }
    final double? share = shareOf(look.style.width, look);
    if (share != null) column.share = math.max(column.share ?? 0, share);
    final double? least = look.length(look.style.minWidth, null);
    if (least != null) {
      column
        ..min = math.max(column.min, least)
        ..max = math.max(column.max, least);
    }
  }
  for (final _Column column in columns) {
    if (column.pixels case final double pixels) {
      column.max = math.max(column.min, pixels);
    }
    column.max = math.max(column.max, column.min);
  }
  final List<_Cell> wide = <_Cell>[
    for (final _Cell cell in table.cells)
      if (cell.columns > 1) cell,
  ]..sort((_Cell a, _Cell b) => a.columns.compareTo(b.columns));
  for (final _Cell cell in wide) {
    final Range own = claimOf(cell.box);
    final List<_Column> under = columns.sublist(
      cell.column,
      cell.column + cell.columns,
    );
    double min = 0, max = 0;
    for (final _Column column in under) {
      min += column.min;
      max += column.max;
    }
    final double lackMin = own.min - min, lackMax = own.max - max;
    for (final _Column column in under) {
      final double weight = max > 0 ? column.max / max : 1 / under.length;
      if (lackMin > 0) column.min += lackMin * weight;
      if (lackMax > 0) column.max += lackMax * weight;
      column.max = math.max(column.max, column.min);
    }
  }
  return columns;
}

Range widthsOfTable(RenderStyledBox box, Look look) {
  final _Table table = _read(box);
  double min = 0, max = 0;
  for (final _Column column in _columnsOf(table)) {
    min += column.min;
    max += column.max;
  }
  for (final RenderStyledBox caption in table.captions) {
    final double least = claimOf(caption).min;
    min = math.max(min, least);
    max = math.max(max, least);
  }
  return Range(min, max);
}

List<double> _spread(List<_Column> columns, double width) {
  double sum(double Function(_Column) of) =>
      columns.fold(0, (double sum, _Column column) => sum + of(column));

  final List<double> sizes = <double>[
    for (final _Column column in columns)
      column.share == null
          ? column.min
          : math.max(column.min, width * column.share!),
  ];
  double left = width - sizes.fold<double>(0, (double a, double b) => a + b);
  if (left <= 0) {
    final double min = sum((_Column column) => column.min);
    if (min >= width) {
      return <double>[for (final _Column column in columns) column.min];
    }
    return sizes;
  }
  // Up to the widest content first, and then beyond it.
  double wanting = 0;
  for (final (int i, _Column column) in columns.indexed) {
    if (column.share == null) wanting += math.max(0, column.max - sizes[i]);
  }
  if (wanting > 0) {
    final double part = math.min(1, left / wanting);
    for (final (int i, _Column column) in columns.indexed) {
      if (column.share != null) continue;
      final double step = math.max(0, column.max - sizes[i]) * part;
      sizes[i] += step;
      left -= step;
    }
  }
  if (left > .001) {
    final List<int> free = <int>[
      for (final (int i, _Column column) in columns.indexed)
        if (column.pixels == null && column.share == null) i,
    ];
    final List<int> open = free.isNotEmpty
        ? free
        : <int>[for (int i = 0; i < columns.length; i++) i];
    final double weight = open.fold(
      0,
      (double sum, int i) => sum + columns[i].max,
    );
    for (final int i in open) {
      sizes[i] +=
          left * (weight > 0 ? columns[i].max / weight : 1 / open.length);
    }
  }
  return sizes;
}

/// Equal columns that follow only the first row.
List<double> _fixed(_Table table, double width) {
  final List<double?> sizes = List<double?>.filled(table.columns, null);
  for (final _Cell cell in table.rows.firstOrNull?.cells ?? const <_Cell>[]) {
    final Look look = cell.box.look;
    final double? own = look.length(look.style.width, width);
    if (own == null) continue;
    for (int c = cell.column; c < cell.column + cell.columns; c++) {
      sizes[c] = own / cell.columns;
    }
  }
  double used = 0;
  int open = 0;
  for (final double? size in sizes) {
    used += size ?? 0;
    if (size == null) open++;
  }
  if (open == 0) {
    return <double>[
      for (final double? size in sizes)
        used > 0 && used < width ? size! * width / used : size!,
    ];
  }
  return <double>[
    for (final double? size in sizes)
      size ?? math.max(0, (width - used) / open),
  ];
}

/// A copy of [cell] whose content moved down, since the fragment itself can
/// serve again.
Fragment _lowered(Fragment cell, double by) {
  if (by <= 0) return cell;
  final Fragment copy = Fragment(cell.source, cell.look, cell.width)
    ..height = cell.height
    ..padding = cell.padding
    ..border = cell.border
    ..innerWidth = cell.innerWidth
    ..innerHeight = cell.innerHeight
    ..children.addAll(cell.children)
    ..lines = cell.lines
    ..linesX = cell.linesX
    ..linesY = cell.linesY
    ..loose = List<Loose>.of(cell.loose)
    ..firstBaseline = cell.firstBaseline
    ..lastBaseline = cell.lastBaseline
    ..followsHeight = cell.followsHeight
    ..reachX = cell.reachX
    ..reachY = cell.reachY
    ..shared = cell.shared;
  shiftContent(copy, by);
  return copy;
}

Fragment arrangeTable(RenderStyledBox box, Space space) {
  final Look look = box.look;
  final a.BoxStyle style = look.style;
  final _Table table = _read(box);
  final bool shares = style.tableLines == a.TableLines.collapse;
  final Sides border = box.sharedBorder ?? look.border;
  final Sides padding = shares ? Sides.none : look.padding(space.width);
  final Sides frame = border + padding;
  final double width = math.max(
    borderWidth(box, space, frame.across),
    style.fixedColumns ?? false ? 0 : box.widths.min,
  );
  final double inner = width - frame.across;
  final List<double> columns =
      (style.fixedColumns ?? false) &&
          (style.width != null || space.fixedWidth != null)
      ? _fixed(table, inner)
      : _spread(_columnsOf(table), inner);
  final List<double> edges = <double>[0];
  for (final double column in columns) {
    edges.add(snap(edges.last + column + 1e-4));
  }
  double wide(_Cell cell) =>
      edges[cell.column + cell.columns] - edges[cell.column];

  final Fragment into = Fragment(box, look, width)
    ..padding = padding
    ..border = border
    ..innerWidth = inner;

  double top = 0;
  for (final RenderStyledBox caption in table.captions) {
    final Fragment child = caption.arrange(Space(width));
    final Sides margin = marginOf(caption.look, width);
    into.add(child, margin.left, top + margin.top);
    top += child.height + margin.along;
  }
  into.captionHeight = top;

  // Heights of the rows.
  for (final _Row row in table.rows) {
    final Look own = row.box.look;
    double height = own.lengthOr(own.style.height, null);
    double up = 0, down = 0;
    for (final _Cell cell in row.cells) {
      final Fragment tried = cell.fragment = cell.box.arrange(
        Space(inner, fixedWidth: wide(cell), natural: true),
      );
      final double tall = math.max(
        tried.height,
        cell.box.look.lengthOr(cell.box.look.style.height, null),
      );
      if ((cell.box.look.style.lineSeat ?? a.LineSeat.baseline) ==
              a.LineSeat.baseline &&
          tried.firstBaseline != null) {
        up = math.max(up, tried.firstBaseline!);
        if (cell.rows == 1) {
          down = math.max(down, tall - tried.firstBaseline!);
        }
      } else if (cell.rows == 1) {
        height = math.max(height, tall);
      }
    }
    row
      ..baseline = up
      ..height = math.max(height, up + down);
  }
  for (final _Cell cell in table.cells) {
    if (cell.rows == 1) continue;
    double have = 0;
    for (int r = cell.row; r < cell.row + cell.rows; r++) {
      have += table.rows[r].height;
    }
    final double lack = cell.fragment!.height - have;
    if (lack > 0) table.rows[cell.row + cell.rows - 1].height += lack;
  }
  double natural = 0;
  for (final _Row row in table.rows) {
    natural += row.height;
  }
  final double? asked = borderHeight(look, space);
  final double least = math.max(
    asked ?? 0,
    look.lengthOr(style.minHeight, space.height),
  );
  final double extra = least - top - frame.along - natural;
  if (extra > 0 && natural > 0) {
    for (final _Row row in table.rows) {
      row.height += extra * row.height / natural;
    }
  }

  double y = top + frame.top;
  final Map<RenderStyledBox, Fragment> groups = <RenderStyledBox, Fragment>{};
  final Map<RenderStyledBox, double> groupTops = <RenderStyledBox, double>{};
  for (final _Row row in table.rows) {
    row.y = y;
    y += row.height;
  }
  for (final _Row row in table.rows) {
    final Fragment line = Fragment(row.box, row.box.look, inner)
      ..innerWidth = inner
      ..height = row.height;
    for (final _Cell cell in row.cells) {
      double tall = 0;
      for (int r = cell.row; r < cell.row + cell.rows; r++) {
        tall += table.rows[r].height;
      }
      final Fragment tried = cell.fragment!;
      final Fragment settled = cell.box.arrange(
        Space(inner, fixedWidth: wide(cell), fixedHeight: tall),
      );
      final double free = math.max(0, tall - tried.height);
      final double by = switch (cell.box.look.style.lineSeat ??
          a.LineSeat.baseline) {
        a.LineSeat.top => 0,
        a.LineSeat.middle => free / 2,
        a.LineSeat.bottom => free,
        a.LineSeat.baseline =>
          tried.firstBaseline == null
              ? 0
              : math.max(0, row.baseline - tried.firstBaseline!),
      };
      line.add(_lowered(settled, by), edges[cell.column], 0);
    }
    line
      ..firstBaseline = row.baseline > 0 ? row.baseline : row.height
      ..lastBaseline = line.firstBaseline;
    finishFragment(line, Space(inner), own: row.box);
    if (row.group case final RenderStyledBox group) {
      final Fragment part = groups[group] ??= Fragment(group, group.look, inner)
        ..innerWidth = inner;
      final double from = groupTops[group] ??= row.y;
      part
        ..add(line, 0, row.y - from)
        ..height = row.y + row.height - from;
    } else {
      into.add(line, frame.left, row.y);
    }
  }
  for (final MapEntry<RenderStyledBox, Fragment> entry in groups.entries) {
    finishFragment(entry.value, Space(inner), own: entry.key);
    into.add(entry.value, frame.left, groupTops[entry.key]!);
  }
  for (final RenderStyledBox group in table.groups) {
    if (!groups.containsKey(group)) {
      into.add(Fragment(group, group.look, inner), frame.left, y);
    }
  }
  into.height = math.max(y + frame.bottom, least);
  if (table.rows.isNotEmpty) {
    into
      ..firstBaseline = table.rows.first.y + table.rows.first.baseline
      ..lastBaseline = into.firstBaseline;
  }
  if (shares) {
    final List<double> tops = <double>[
      for (final _Row row in table.rows) row.y,
      y,
    ];
    final double left = frame.left;
    into.shared = <SharedLine>[
      for (final bool isLevel in const <bool>[true, false])
        for (final MapEntry<(int, int), a.BoxLine> entry
            in (isLevel ? table.level : table.upright).entries)
          if (_isEdge(table, entry.key, isLevel: isLevel))
            _join(table, look, entry.key, entry.value, (
              Offset(left + edges[entry.key.$2], tops[entry.key.$1]),
              isLevel
                  ? Offset(left + edges[entry.key.$2 + 1], tops[entry.key.$1])
                  : Offset(left + edges[entry.key.$2], tops[entry.key.$1 + 1]),
            ), isLevel: isLevel),
    ];
  }
  finishFragment(into, space, own: box);
  return into;
}

/// The line between two crossings. The strongest line at a crossing covers it,
/// and the others end there.
SharedLine _join(
  _Table table,
  Look look,
  (int, int) at,
  a.BoxLine line,
  (Offset, Offset) ends, {
  required bool isLevel,
}) {
  double strength(a.BoxLine line, {required bool isLevel}) =>
      look.lineWidth(line) * 8 + _rank(line.style) * 2 + (isLevel ? 1 : 0);
  final double own = strength(line, isLevel: isLevel);
  double reach(int row, int column) {
    double across = 0;
    bool wins = true;
    void meet((int, int) key, {required bool level}) {
      final a.BoxLine? other = (level ? table.level : table.upright)[key];
      if (other == null || !_isEdge(table, key, isLevel: level)) return;
      if (level != isLevel) across = math.max(across, look.lineWidth(other));
      if (strength(other, isLevel: level) > own) wins = false;
    }

    meet((row, column - 1), level: true);
    meet((row, column), level: true);
    meet((row - 1, column), level: false);
    meet((row, column), level: false);
    return wins ? across / 2 : -across / 2;
  }

  final (int row, int column) = at;
  final double before = reach(row, column);
  final double after = isLevel
      ? reach(row, column + 1)
      : reach(row + 1, column);
  final Offset way = isLevel ? const Offset(1, 0) : const Offset(0, 1);
  return SharedLine(ends.$1 - way * before, ends.$2 + way * after, line);
}

/// Whether no cell spans across the edge.
bool _isEdge(_Table table, (int, int) at, {required bool isLevel}) {
  final (int row, int column) = at;
  for (final _Cell cell in table.cells) {
    if (isLevel) {
      if (cell.row < row &&
          cell.row + cell.rows > row &&
          cell.column <= column &&
          cell.column + cell.columns > column) {
        return false;
      }
    } else if (cell.column < column &&
        cell.column + cell.columns > column &&
        cell.row <= row &&
        cell.row + cell.rows > row) {
      return false;
    }
  }
  return true;
}
