import 'dart:math' as math;

/// What a column needs for its longest word and for its longest line.
typedef Room = ({double least, double most});

/// Splits [width] as `table-layout: auto` does. A column gets room for its
/// words, and the rest goes by the length of its lines.
List<double> contentShares(List<Room> parts, double width) {
  final double least = parts.fold(0, (double sum, Room p) => sum + p.least);
  final double most = parts.fold(0, (double sum, Room p) => sum + p.most);
  final double stretch = most > 0 ? math.max(1, width / most) : 1;
  final double spare = most > least
      ? ((width - least) / (most - least)).clamp(0, 1)
      : 1;
  return <double>[
    for (final Room part in parts)
      (part.least + (part.most - part.least) * spare) * stretch,
  ];
}

/// Splits [width] evenly, except that a part keeps what it [needs].
List<double> evenShares(List<double> needs, double width) {
  final Set<int> wide = <int>{};
  double even = width / needs.length;
  while (wide.length < needs.length) {
    final Iterable<int> over = <int>[
      for (final (int part, double need) in needs.indexed)
        if (!wide.contains(part) && need > even) part,
    ];
    if (over.isEmpty) break;
    wide.addAll(over);
    if (wide.length == needs.length) break;
    final double taken = wide.fold(
      0,
      (double sum, int part) => sum + needs[part],
    );
    even = (width - taken) / (needs.length - wide.length);
  }
  return <double>[
    for (final (int part, double need) in needs.indexed)
      wide.contains(part) ? need : even,
  ];
}
