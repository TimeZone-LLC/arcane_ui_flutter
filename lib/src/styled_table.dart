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
  bool standsOnText = false;

  /// Where things beside the row stand: on its text, else on the lowest end of
  /// the content of its cells.
  double get line {
    if (standsOnText || cells.isEmpty) return baseline;
    return height -
        cells.map((_Cell cell) => cell.fragment!.frame.bottom).reduce(math.min);
  }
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

  for (final RenderBox child in box.flowBoxes) {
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
      for (final RenderBox row in child.flowBoxes) {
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
  // A cell ends with its part of the table.
  final List<int> ends = List<int>.filled(table.rows.length, table.rows.length);
  for (int r = table.rows.length - 2; r >= 0; r--) {
    ends[r] = table.rows[r].group == table.rows[r + 1].group
        ? ends[r + 1]
        : r + 1;
  }
  for (final (int r, _Row row) in table.rows.indexed) {
    int c = 0;
    for (final RenderBox child in row.box.flowBoxes) {
      if (child is! RenderStyledBox || child.look.flow == Flow.none) continue;
      while (taken[(r, c)] ?? false) {
        c++;
      }
      final _Cell cell = _Cell(
        child,
        r,
        c,
        math.min(child.rowSpan, ends[r] - r),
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

/// The claims of a column, and the share of the table that a cell asked for.
class _Column {
  double min = 0, max = 0;
  double? pixels, share;

  bool get isFree => pixels == null && share == null;
}

double? _shareOf(Look look) {
  final a.Length? width = look.style.width;
  if (width == null || width is a.LengthKeyword) return null;
  if (look.length(width, null) != null) return null;
  return (look.length(width, 1000) ?? 0) / 1000;
}

List<_Column> _columnsOf(_Table table) {
  final List<_Column> columns = <_Column>[
    for (int i = 0; i < table.columns; i++) _Column(),
  ];
  for (final _Cell cell in table.cells) {
    if (cell.columns != 1) continue;
    final _Column column = columns[cell.column];
    final Look look = cell.box.look;
    final Range own = cell.box.widths;
    final double least = math.max(
      own.min,
      look.length(look.style.minWidth, null) ?? 0,
    );
    column
      ..min = math.max(column.min, least)
      ..max = math.max(column.max, math.max(least, own.max));
    final double? pixels = look.length(look.style.width, null);
    if (pixels != null) {
      column.pixels = math.max(column.pixels ?? 0, math.max(pixels, least));
    }
    if (_shareOf(look) case final double share) {
      column.share = math.max(column.share ?? 0, share);
    }
  }
  for (final _Column column in columns) {
    column.max = math.max(column.pixels ?? column.max, column.min);
  }
  final List<_Cell> wide = <_Cell>[
    for (final _Cell cell in table.cells)
      if (cell.columns > 1) cell,
  ]..sort((_Cell a, _Cell b) => a.columns.compareTo(b.columns));
  for (final _Cell cell in wide) {
    _claimAcross(
      cell,
      columns.sublist(cell.column, cell.column + cell.columns),
    );
  }
  double shares = 0;
  for (final _Column column in columns) {
    if (column.share case final double share) {
      column.share = math.min(share, 1 - shares);
      shares += column.share!;
    }
  }
  return columns;
}

/// Hands what [cell] needs on to the columns under it.
void _claimAcross(_Cell cell, List<_Column> under) {
  final Look look = cell.box.look;
  final Range own = claimOf(cell.box);
  final List<double> least = _spread(under, own.min);
  final List<double> most = _spread(
    under,
    own.max,
    growsFixed: look.length(look.style.width, null) != null,
  );
  for (final (int i, _Column column) in under.indexed) {
    column
      ..min = math.max(column.min, least[i])
      ..max = math.max(column.max, math.max(least[i], most[i]));
  }
  final double? share = _shareOf(look);
  if (share == null) return;
  double left = share, open = 0;
  int count = 0;
  for (final _Column column in under) {
    if (column.share case final double taken) {
      left -= taken;
    } else {
      open += column.max;
      count++;
    }
  }
  if (left <= 0) return;
  for (final _Column column in under) {
    column.share ??= open > 0 ? left * column.max / open : left / count;
  }
}

/// The width that stands for no limit in Chromium.
const double _widest = 1000000;

/// A share of the table asks for a table that is wide enough for it where
/// [sharesCount].
Range widthsOfTable(
  RenderStyledBox box,
  Look look, {
  required bool sharesCount,
}) {
  final _Table table = _read(box);
  double min = 0, max = 0, others = 0, shares = 0, whole = 0;
  final bool isFixed =
      (look.style.fixedColumns ?? false) && look.style.width != null;
  // Fixed columns that follow a share of the space take all that there is.
  if (isFixed && look.length(look.style.width, null) == null) max = _widest;
  for (final _Column column
      in isFixed ? _fixedColumnsOf(table) : _columnsOf(table)) {
    min += column.min;
    max += column.max;
    if (!sharesCount) continue;
    if (column.share case final double share when share > 0) {
      shares += share;
      whole = math.max(whole, column.max / share);
    } else {
      others += column.max;
    }
  }
  if (shares > 0 && others > 0) {
    whole = math.max(whole, shares < 1 ? others / (1 - shares) : _widest);
  }
  max = math.max(max, whole);
  for (final RenderStyledBox caption in table.captions) {
    final double least = claimOf(caption).min;
    min = math.max(min, least);
    max = math.max(max, least);
  }
  return Range(min, max);
}

/// Shares [width] among [columns] after the steps of the CSS table module:
/// shares of the table come first, then widths in pixels, then the content.
List<double> _spread(
  List<_Column> columns,
  double width, {
  bool growsFixed = true,
}) {
  final List<double> sizes = <double>[
    for (final _Column column in columns) column.min,
  ];
  double left = width - sizes.fold<double>(0, (double a, double b) => a + b);
  if (left <= 0) return sizes;

  /// Brings the columns of one kind towards their goal as far as space allows.
  bool fill(bool Function(_Column) takes, double Function(_Column) goal) {
    final List<double> steps = <double>[
      for (final (int i, _Column column) in columns.indexed)
        takes(column) ? math.max(0, goal(column) - sizes[i]) : 0,
    ];
    final double wanted = steps.fold(0, (double a, double b) => a + b);
    if (wanted <= 0) return false;
    final double part = math.min(1, left / wanted);
    for (final (int i, double step) in steps.indexed) {
      sizes[i] += step * part;
    }
    left -= wanted * part;
    return part < 1 || left <= 0;
  }

  if (fill(
        (_Column column) => column.share != null,
        (_Column column) => column.share! * width,
      ) ||
      fill(
        (_Column column) => column.share == null && column.pixels != null,
        (_Column column) => column.max,
      ) ||
      fill((_Column column) => column.isFree, (_Column column) => column.max)) {
    return sizes;
  }

  bool grow(bool Function(_Column) takes, double Function(_Column) weigh) {
    final List<int> open = <int>[
      for (final (int i, _Column column) in columns.indexed)
        if (takes(column)) i,
    ];
    if (open.isEmpty) return false;
    double weight = 0;
    for (final int i in open) {
      weight += weigh(columns[i]);
    }
    for (final int i in open) {
      sizes[i] +=
          left * (weight > 0 ? weigh(columns[i]) / weight : 1 / open.length);
    }
    return true;
  }

  grow((_Column column) => column.isFree, (_Column column) => column.max) ||
      (growsFixed &&
          grow(
            (_Column column) => column.share == null,
            (_Column column) => column.max,
          )) ||
      grow(
        (_Column column) => column.share != null,
        (_Column column) => column.share!,
      );
  return sizes;
}

/// Columns that follow only the first row, whatever is in them.
List<_Column> _fixedColumnsOf(_Table table) {
  final List<_Column> columns = <_Column>[
    for (int i = 0; i < table.columns; i++) _Column(),
  ];
  for (final _Cell cell in table.rows.firstOrNull?.cells ?? const <_Cell>[]) {
    final Look look = cell.box.look;
    final Sides border = cell.box.sharedBorder ?? look.border;
    final double? asked = look.length(look.style.width, null);
    final double? pixels = asked == null
        ? null
        : math.max(asked, border.across + look.padding(0).across);
    final double? share = _shareOf(look);
    for (int c = cell.column; c < cell.column + cell.columns; c++) {
      columns[c].share = share == null ? null : share / cell.columns;
      if (pixels == null) continue;
      columns[c].pixels = columns[c].min = columns[c].max =
          pixels / cell.columns;
    }
  }
  return columns;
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

/// The line on which [cell] stands with the others in its row. Without any text
/// that is the end of its content.
double? _baseOf(_Cell cell) {
  final Fragment tried = cell.fragment!;
  if (cell.box.look.style.lineSeat
      case a.LineSeat.top || a.LineSeat.middle || a.LineSeat.bottom) {
    return null;
  }
  if (tried.firstBaseline != null) return tried.firstBaseline;
  return tried.children.isEmpty && tried.lines == null
      ? null
      : tried.height - tried.frame.bottom;
}

/// Shares [extra] height among [rows], first among those that have content and
/// no height of their own.
void _growRows(List<_Row> rows, double extra) {
  if (extra <= 0 || rows.isEmpty) return;
  bool isOpen(_Row row) =>
      row.height > 0 &&
      row.box.look.length(row.box.look.style.height, null) == null &&
      row.cells.every(
        (_Cell cell) =>
            cell.box.look.length(cell.box.look.style.height, null) == null,
      );
  List<_Row> open = rows.where(isOpen).toList();
  if (open.isEmpty) {
    open = rows.where((_Row row) => row.height > 0).toList();
  }
  if (open.isEmpty) open = <_Row>[rows.last];
  final double sum = open.fold(0, (double a, _Row row) => a + row.height);
  for (final _Row row in open) {
    row.height += extra * (sum > 0 ? row.height / sum : 1);
  }
}

Fragment arrangeTable(RenderStyledBox box, Space space) {
  final Look look = box.look;
  final a.BoxStyle style = look.style;
  final _Table table = _read(box);
  final bool shares = style.tableLines == a.TableLines.collapse;
  final Sides border = box.sharedBorder ?? look.border;
  final Sides padding = shares ? Sides.none : look.padding(space.width);
  final Sides frame = border + padding;
  final bool isFixed =
      (style.fixedColumns ?? false) &&
      (style.width != null || space.fixedWidth != null);
  final List<_Column> claims = isFixed
      ? _fixedColumnsOf(table)
      : _columnsOf(table);
  final double width = math.max(
    borderWidth(box, space, frame.across),
    isFixed
        ? frame.across +
              claims.fold<double>(
                0,
                (double sum, _Column column) => sum + column.min,
              )
        : box.widths.min,
  );
  final double inner = width - frame.across;
  final List<double> columns = _spread(claims, inner);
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
      if (_baseOf(cell) case final double base) {
        up = math.max(up, base);
        if (cell.rows == 1) down = math.max(down, tall - base);
      } else if (cell.rows == 1) {
        height = math.max(height, tall);
      }
    }
    row
      ..standsOnText = row.cells.any(
        (_Cell cell) =>
            cell.fragment!.firstBaseline != null && _baseOf(cell) != null,
      )
      ..baseline = up
      ..height = math.max(height, up + down);
  }
  for (final _Cell cell in table.cells) {
    if (cell.rows == 1) continue;
    double have = 0;
    for (int r = cell.row; r < cell.row + cell.rows; r++) {
      have += table.rows[r].height;
    }
    _growRows(
      table.rows.sublist(cell.row, cell.row + cell.rows),
      cell.fragment!.height - have,
    );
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
  _growRows(table.rows, extra);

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
      final Look own = cell.box.look;
      final Fragment settled = cell.box.arrange(
        Space(
          inner,
          fixedWidth: wide(cell),
          fixedHeight: tall,
          definite: asked != null || own.length(own.style.height, null) != null,
        ),
      );
      final double free = math.max(0, tall - settled.natural);
      final double by = switch (cell.box.look.style.lineSeat ??
          a.LineSeat.baseline) {
        a.LineSeat.top => 0,
        a.LineSeat.middle => free / 2,
        a.LineSeat.bottom => free,
        a.LineSeat.baseline ||
        a.LineSeat.raised ||
        a.LineSeat.lowered => switch (_baseOf(cell)) {
          null => 0,
          final double base => math.max(0, row.baseline - base),
        },
      };
      line.add(_lowered(settled, by), edges[cell.column], 0);
    }
    line
      ..firstBaseline = row.line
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
      ..firstBaseline = table.rows.first.y + table.rows.first.line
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
