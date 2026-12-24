import 'dart:math' as math;

import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';

double _gapOf(Look look, double? whole) =>
    look.length(look.style.columnGap, whole) ?? look.text.face.size;

Range widthsOfColumns(RenderStyledBox box, Look look) {
  final int count = look.style.newspaperColumns!;
  final Range one = widthsOfUnits(box.units, look);
  final double gaps = _gapOf(look, null) * (count - 1);
  return Range(one.min, one.max * count + gaps);
}

/// Sets the children in [count] columns of about the same height. A child
/// always stays in one piece.
double arrangeColumns(
  Fragment into,
  List<Unit> units,
  int count,
  double? height,
) {
  final Look look = into.look;
  final double gap = _gapOf(look, into.innerWidth);
  final double width = math.max(
    0,
    (into.innerWidth - gap * (count - 1)) / count,
  );
  final Fragment strip = Fragment(null, look, width)
    ..innerWidth = width
    ..innerHeight = into.innerHeight;
  final double tall = arrangeUnits(
    strip,
    units,
    opensTop: false,
    opensBottom: false,
  );
  final List<Placed> flow = strip.children;
  if (flow.isEmpty) {
    into.loose.addAll(strip.loose);
    return tall;
  }

  double endOf(int index) => index == flow.length - 1
      ? tall
      : flow[index].y + flow[index].fragment.height;

  /// The first child of each column, or null when they do not fit.
  List<int>? starts(double limit) {
    final List<int> starts = <int>[0];
    for (int i = 1; i < flow.length; i++) {
      final double from = starts.length == 1 ? 0 : flow[starts.last].y;
      if (endOf(i) - from > limit + .01) starts.add(i);
      if (starts.length > count) return null;
    }
    return starts;
  }

  double limit = height ?? 0;
  List<int>? columns = height == null ? null : starts(height);
  if (columns == null) {
    final List<double> heights = <double>[
      for (int from = 0; from < flow.length; from++)
        for (int to = from; to < flow.length; to++)
          endOf(to) - (from == 0 ? 0 : flow[from].y),
    ]..sort();
    for (final double tried in heights) {
      columns = starts(tried);
      if (columns != null) {
        limit = tried;
        break;
      }
    }
  }
  columns ??= const <int>[0];
  for (int i = 0; i < flow.length; i++) {
    int column = 0;
    while (column + 1 < columns.length && columns[column + 1] <= i) {
      column++;
    }
    final Placed item = flow[i];
    final double top = column == 0 ? 0 : flow[columns[column]].y;
    into.children.add(
      Placed(
        into.contentLeft + item.x + column * (width + gap),
        into.contentTop + item.y - top,
        item.fragment,
      ),
    );
    for (final Loose loose in item.fragment.loose) {
      into.loose.add(
        loose.moved(
          into.contentLeft + item.x + column * (width + gap),
          into.contentTop + item.y - top,
        ),
      );
    }
  }
  return height ?? limit;
}
