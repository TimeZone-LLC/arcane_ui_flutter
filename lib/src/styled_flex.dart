import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/rendering.dart';

/// One child of a flex box while its size is worked out.
class _Item {
  _Item(this.slab, this.look, this.margin);
  final Slab slab;
  final Look look;
  final Sides margin;
  double base = 0, least = 0, most = double.infinity, size = 0;

  /// The part of [base] that padding and lines take up.
  double frame = 0;
  double cross = 0;
  bool frozen = false;
  double mainAt = 0, crossAt = 0;
  double leadMain = 0, trailMain = 0, leadCross = 0, trailCross = 0;
  bool autoLeadMain = false,
      autoTrailMain = false,
      autoLeadCross = false,
      autoTrailCross = false;
  Fragment? fragment;

  double clamp(double value) =>
      math.max(0, math.max(least, math.min(most, value)));
  double get outerMain => size + leadMain + trailMain;
  double get outerCross => cross + leadCross + trailCross;
  double get hypothetical => clamp(base);
  double get grow => look.style.grow ?? 0;
  double get shrink => look.style.shrink ?? 1;

  /// The weight of the box where space is missing.
  double get scaledShrink => shrink * (base - frame);
}

class _Row {
  final List<_Item> items = <_Item>[];
  double cross = 0, baseline = 0, at = 0;
}

bool _isColumn(a.BoxStyle style) =>
    style.direction == a.FlexDirection.column ||
    style.direction == a.FlexDirection.columnReverse;

List<Slab> _ordered(List<Unit> parts) {
  final List<(int, int, Slab)> slabs = <(int, int, Slab)>[
    for (final (int index, Unit unit) in parts.indexed)
      if (unit is SlabUnit)
        (
          unit.slab.source == null ? 0 : unit.slab.look.style.order ?? 0,
          index,
          unit.slab,
        ),
  ];
  slabs.sort(((int, int, Slab) a, (int, int, Slab) b) {
    final int order = a.$1.compareTo(b.$1);
    return order != 0 ? order : a.$2.compareTo(b.$2);
  });
  return <Slab>[for (final (int, int, Slab) item in slabs) item.$3];
}

/// Text that stands alone in a flex box takes nothing from the style around.
Look itemLook(Slab slab) => slab.source is RenderStyledBox
    ? slab.look
    : Look(const a.BoxStyle(), slab.look.text, slab.look.around, Flow.block);

Range widthsOfFlex(RenderStyledBox box, Look look) {
  final a.BoxStyle style = look.style;
  Range range = Range.zero;
  final List<Slab> slabs = _ordered(box.parts);
  final double gap = look.lengthOr(style.columnGap, null);
  final bool column = _isColumn(style);
  for (final Slab slab in slabs) {
    final Slab item = slab.source is RenderStyledBox ? slab : _Plain(slab);
    if (column) {
      range = range.over(claimOf(item));
      continue;
    }
    final Range claim = _claimInRow(item, wraps: style.wrap ?? false);
    if (style.wrap ?? false) {
      range = Range(math.max(range.min, claim.min), range.max + claim.max);
    } else {
      range = range.beside(claim);
    }
  }
  if (!column && slabs.length > 1) {
    final double gaps = gap * (slabs.length - 1);
    range = Range(
      (style.wrap ?? false) ? range.min : range.min + gaps,
      range.max + gaps,
    );
  }
  return range;
}

/// The room that an item of a row asks for. It does not count beyond its basis
/// where it cannot grow, nor below it where it cannot shrink.
Range _claimInRow(Slab slab, {required bool wraps}) {
  final Range claim = claimOf(slab);
  final Look look = slab.look;
  final a.BoxStyle style = look.style;
  final a.Length? length = style.basis;
  final double? basis = look.length(
    length == null || length == a.Length.auto ? style.width : length,
    null,
  );
  if (basis == null) return claim;
  final double margin = marginOf(look, 0).across;
  final double base = math.max(
    basis,
    look.border.across + look.padding(0).across,
  );
  final bool followsContent =
      !look.scrolls && (style.minWidth == null || isAuto(style.minWidth));
  double fit(double wish) {
    double width = wish - margin;
    if ((style.grow ?? 0) == 0) width = math.min(width, base);
    if (style.shrink == 0) width = math.max(width, base);
    width = clampWidth(width, slab, null, double.infinity);
    return math.max(width + margin, followsContent ? claim.min : 0);
  }

  return Range(wraps ? claim.min : fit(claim.min), fit(claim.max));
}

/// A child without a style of its own.
class _Plain implements Slab {
  _Plain(this.of) : look = itemLook(of);
  final Slab of;
  @override
  final Look look;
  @override
  RenderBox? get source => of.source;
  @override
  bool get isReplaced => false;
  @override
  Range get widths => of.widths;
  @override
  Fragment arrange(Space space) => of.arrange(space);
}

/// Lays out the children of a flex box after the CSS algorithm and returns the
/// height of its content.
double arrangeFlex(
  Fragment into,
  List<Unit> parts, {
  required double? height,
  required double minHeight,
  required double maxHeight,
}) {
  final Look look = into.look;
  final a.BoxStyle style = look.style;
  final bool column = _isColumn(style);
  final bool reversed =
      style.direction == a.FlexDirection.rowReverse ||
      style.direction == a.FlexDirection.columnReverse;
  final bool wraps = style.wrap ?? false;
  final double width = into.innerWidth;
  final double? whole = into.innerHeight;
  final double mainGap = column
      ? look.lengthOr(style.rowGap, whole)
      : look.lengthOr(style.columnGap, width);
  final double crossGap = column
      ? look.lengthOr(style.columnGap, width)
      : look.lengthOr(style.rowGap, whole);
  final double? mainRoom = column ? height : width;
  final double? crossRoom = column ? width : height;
  final a.BoxAlign align = style.align ?? a.BoxAlign.stretch;

  final List<_Item> items = <_Item>[
    for (final Slab slab in _ordered(parts))
      _measure(
        slab.source is RenderStyledBox ? slab : _Plain(slab),
        column: column,
        width: width,
        height: whole,
        mainRoom: mainRoom,
        align: align,
        singleLine: !wraps,
      ),
  ];

  // Lines.
  final List<_Row> rows = <_Row>[];
  _Row row = _Row();
  double used = 0;
  final double limit = mainRoom ?? (column ? maxHeight : double.infinity);
  for (final _Item item in items) {
    final double outer = item.hypothetical + item.leadMain + item.trailMain;
    if (wraps && row.items.isNotEmpty && used + mainGap + outer > limit + .02) {
      rows.add(row);
      row = _Row();
      used = 0;
    }
    used += outer + (row.items.isEmpty ? 0 : mainGap);
    row.items.add(item);
  }
  if (row.items.isNotEmpty) rows.add(row);

  // The main size.
  double main = mainRoom ?? 0;
  if (mainRoom == null) {
    for (final _Row row in rows) {
      double sum = mainGap * (row.items.length - 1);
      for (final _Item item in row.items) {
        sum += item.hypothetical + item.leadMain + item.trailMain;
      }
      main = math.max(main, sum);
    }
    main = math.max(minHeight, math.min(maxHeight, main));
  }
  for (final _Row row in rows) {
    _flexLengths(row.items, main - mainGap * (row.items.length - 1));
  }

  // The cross size of every item, as if it stood alone.
  for (final _Row row in rows) {
    double up = 0, down = 0;
    for (final _Item item in row.items) {
      _layItem(
        item,
        column: column,
        width: width,
        height: whole,
        definiteMain: mainRoom != null,
        stretchTo: column && !wraps && crossRoom != null ? crossRoom : null,
        align: align,
      );
      if (!column && _alignOf(item, align) == a.BoxAlign.baseline) {
        final double base = item.fragment!.firstBaseline ?? item.cross;
        up = math.max(up, item.leadCross + base);
        down = math.max(down, item.cross - base + item.trailCross);
      } else {
        row.cross = math.max(row.cross, item.outerCross);
      }
    }
    row
      ..baseline = up
      ..cross = math.max(row.cross, up + down);
  }
  if (!wraps && rows.isNotEmpty) {
    rows.single.cross =
        crossRoom ??
        (column
            ? rows.single.cross
            : math.max(minHeight, math.min(maxHeight, rows.single.cross)));
  }

  // Lines share what is left across.
  double cross = crossGap * math.max(0, rows.length - 1);
  for (final _Row row in rows) {
    cross += row.cross;
  }
  final double crossSize =
      crossRoom ?? math.max(minHeight, math.min(maxHeight, cross));
  final double freeCross = crossSize - cross;
  final a.BoxAlign spread = style.alignContent ?? a.BoxAlign.stretch;
  double crossStart = 0, crossStep = 0;
  if (wraps && rows.isNotEmpty) {
    if (spread == a.BoxAlign.stretch && freeCross > 0) {
      for (final _Row row in rows) {
        row.cross += freeCross / rows.length;
      }
    } else {
      (crossStart, crossStep) = spreadOf(spread, freeCross, rows.length);
    }
  }
  double at = crossStart;
  for (final _Row row in rows) {
    row.at = at;
    at += row.cross + crossGap + crossStep;
  }

  for (final _Row row in rows) {
    _seatRow(
      row,
      main: main,
      mainGap: mainGap,
      column: column,
      reversed: reversed,
      width: width,
      height: whole,
      align: align,
      justify: style.justify ?? a.BoxAlign.start,
      definiteMain: mainRoom != null,
    );
  }

  final List<_Item> placed = <_Item>[for (final _Row row in rows) ...row.items];
  for (final _Item item in placed) {
    final double x = column ? item.crossAt : item.mainAt;
    final double y = column ? item.mainAt : item.crossAt;
    into.add(item.fragment!, into.contentLeft + x, into.contentTop + y);
  }
  _baselines(into, rows, column: column, align: align);
  _looseParts(
    into,
    parts,
    column: column,
    reversed: reversed,
    width: width,
    height: column ? main : crossSize,
    justify: style.justify ?? a.BoxAlign.start,
    align: align,
  );
  return column ? main : crossSize;
}

/// Where the first of several things starts, and the extra step between them.
(double, double) spreadOf(a.BoxAlign align, double free, int count) =>
    switch (align) {
      a.BoxAlign.end => (free, 0),
      a.BoxAlign.center => (free / 2, 0),
      a.BoxAlign.spaceBetween when count > 1 && free > 0 => (
        0,
        free / (count - 1),
      ),
      a.BoxAlign.spaceAround when free > 0 => (free / count / 2, free / count),
      a.BoxAlign.spaceEvenly when free > 0 => (
        free / (count + 1),
        free / (count + 1),
      ),
      _ => (0, 0),
    };

a.BoxAlign _alignOf(_Item item, a.BoxAlign align) =>
    item.look.style.alignSelf ?? align;

_Item _measure(
  Slab slab, {
  required bool column,
  required double width,
  required double? height,
  required double? mainRoom,
  required a.BoxAlign align,
  required bool singleLine,
}) {
  final Look look = slab.look;
  final a.BoxStyle style = look.style;
  final Sides margin = marginOf(look, width);
  final a.Insets? own = style.margin;
  final _Item item = _Item(slab, look, margin);
  if (column) {
    item
      ..leadMain = margin.top
      ..trailMain = margin.bottom
      ..leadCross = margin.left
      ..trailCross = margin.right
      ..autoLeadMain = isAuto(own?.top)
      ..autoTrailMain = isAuto(own?.bottom)
      ..autoLeadCross = isAuto(own?.left)
      ..autoTrailCross = isAuto(own?.right);
  } else {
    item
      ..leadMain = margin.left
      ..trailMain = margin.right
      ..leadCross = margin.top
      ..trailCross = margin.bottom
      ..autoLeadMain = isAuto(own?.left)
      ..autoTrailMain = isAuto(own?.right)
      ..autoLeadCross = isAuto(own?.top)
      ..autoTrailCross = isAuto(own?.bottom);
  }
  final Sides frame = look.border + look.padding(width);
  final double floor = column ? frame.along : frame.across;
  final double room = width - margin.across;

  double? asked(a.Length? length) => column
      ? (_keyword(length) ? null : look.length(length, mainRoom))
      : widthFor(length, slab, width, room);

  final double? ratio = style.aspectRatio;
  final a.BoxAlign self = style.alignSelf ?? align;
  final bool stretches =
      self == a.BoxAlign.stretch && !item.autoLeadCross && !item.autoTrailCross;

  // The cross size that proportions can refer to.
  double? definiteCross() {
    if (column) {
      final double? wide = widthFor(style.width, slab, width, room);
      if (wide != null) {
        return math.max(frame.across, clampWidth(wide, slab, width, room));
      }
      return stretches && singleLine && !slab.isReplaced
          ? math.max(frame.across, clampWidth(room, slab, width, room))
          : null;
    }
    final double? tall = look.length(style.height, height);
    if (tall != null) return clampHeight(tall, look, height);
    return stretches && singleLine && height != null && slab.isReplaced
        ? height - margin.along
        : null;
  }

  double fromRatio(double cross) => column ? cross / ratio! : cross * ratio!;

  double? contentMemo;
  double contentSize() {
    if (contentMemo case final double known) return known;
    double result;
    if (!column) {
      final double most = slab is RenderStyledBox && look.flow == Flow.table
          ? slab.claim.max
          : widthsAt(slab, width).max;
      result = clampThrough(most, look, height);
    } else {
      final double? wide = definiteCross();
      final Fragment tried = slab.arrange(
        Space(
          width,
          height: height,
          fixedWidth:
              wide ??
              (slab.isReplaced
                  ? null
                  : math.max(
                      frame.across,
                      clampWidth(
                        stretches && singleLine
                            ? room
                            : widthsAt(slab, width).fit(room),
                        slab,
                        width,
                        room,
                      ),
                    )),
          shrinks: !stretches,
          natural: true,
        ),
      );
      result = tried.height;
    }
    return contentMemo = result;
  }

  final a.Length? size = column ? style.height : style.width;
  final a.Length? basis = style.basis;
  double? base = basis == null || basis == a.Length.auto
      ? asked(size)
      : asked(basis);
  if (base == null && ratio != null) {
    final double? cross = definiteCross();
    if (cross != null) base = fromRatio(cross);
  }
  if (base == null && slab.isReplaced) {
    base = slab
        .arrange(Space(width, height: height, shrinks: true))
        .sizeAlong(column: column);
  }
  item
    ..base = math.max(floor, base ?? contentSize())
    ..frame = floor;

  final double? most = column
      ? look.length(style.maxHeight, height)
      : widthFor(style.maxWidth, slab, width, room);
  item.most = most ?? double.infinity;
  final a.Length? minimum = column ? style.minHeight : style.minWidth;
  final double? least = column
      ? (_keyword(minimum) ? null : look.length(minimum, height))
      : widthFor(minimum, slab, width, room);
  if (least != null) {
    item.least = math.max(floor, least);
  } else if (look.scrolls || (minimum != null && minimum != a.Length.auto)) {
    item.least = floor;
  } else {
    final double? specified = asked(size);
    double content;
    if (slab.isReplaced) {
      content = _ownSize(
        slab as RenderStyledBox,
        width,
        height,
        column: column,
      );
    } else {
      content = column
          ? contentSize()
          : clampThrough(widthsAt(slab, width).min, look, height);
    }
    double least = specified == null ? content : math.min(specified, content);
    least = math.min(least, item.most);
    item.least = math.max(floor, least);
  }
  return item;
}

bool _keyword(a.Length? length) => length is a.LengthKeyword;

/// The size of a picture that a flex box may not go below: that of its file,
/// brought to the size it has across.
double _ownSize(
  RenderStyledBox box,
  double width,
  double? height, {
  required bool column,
}) {
  final Look look = box.look;
  final Replaced content = box.content!;
  final Sides frame = look.border + look.padding(width);
  final double floor = column ? frame.along : frame.across;
  if (!content.keepsSize) return floor;
  final double? ratio = look.style.aspectRatio ?? content.ratio;
  final double? across = column
      ? look.length(look.style.width, width)
      : look.length(look.style.height, height);
  if (ratio == null || across == null) {
    return floor + (column ? content.height : content.width);
  }
  return floor +
      (column
          ? math.max(0, clampWidth(across, box, width, width) - frame.across) /
                ratio
          : math.max(0, clampHeight(across, look, height) - frame.along) *
                ratio);
}

/// Shares free space among growing items, or takes it from shrinking ones.
void _flexLengths(List<_Item> items, double room) {
  double sum = 0;
  for (final _Item item in items) {
    sum += item.hypothetical + item.leadMain + item.trailMain;
  }
  final bool growing = sum < room;
  for (final _Item item in items) {
    final double factor = growing ? item.grow : item.shrink;
    item.frozen =
        factor == 0 ||
        (growing
            ? item.base > item.hypothetical
            : item.base < item.hypothetical);
    item.size = item.frozen ? item.hypothetical : item.base;
  }
  double free() {
    double left = room;
    for (final _Item item in items) {
      left -=
          (item.frozen ? item.size : item.base) +
          item.leadMain +
          item.trailMain;
    }
    return left;
  }

  final double initial = free();
  while (items.any((_Item item) => !item.frozen)) {
    double left = free();
    double factors = 0, scaled = 0;
    for (final _Item item in items) {
      if (item.frozen) continue;
      factors += growing ? item.grow : item.shrink;
      scaled += item.scaledShrink;
    }
    if (factors < 1 && (initial * factors).abs() < left.abs()) {
      left = initial * factors;
    }
    double violation = 0;
    for (final _Item item in items) {
      if (item.frozen) continue;
      double target = item.base;
      if (left != 0) {
        if (growing) {
          target += left * item.grow / factors;
        } else if (scaled > 0) {
          target += left * item.scaledShrink / scaled;
        }
      }
      item.size = target;
      violation += item.clamp(target) - target;
    }
    for (final _Item item in items) {
      if (item.frozen) continue;
      final double clamped = item.clamp(item.size);
      final double off = clamped - item.size;
      if (violation.abs() < 1e-6 ||
          (violation > 0 && off > 0) ||
          (violation < 0 && off < 0)) {
        item
          ..frozen = true
          ..size = clamped;
      }
    }
  }
  for (final _Item item in items) {
    item.size = snap(item.size + 1e-4);
  }
}

void _layItem(
  _Item item, {
  required bool column,
  required double width,
  required double? height,
  required bool definiteMain,
  required double? stretchTo,
  required a.BoxAlign align,
}) {
  final Slab slab = item.slab;
  final Look look = item.look;
  final Sides margin = item.margin;
  final double room = math.max(0, width - margin.across);
  Space space;
  if (column) {
    double? wide = widthFor(look.style.width, slab, width, room);
    final bool stretches =
        _alignOf(item, align) == a.BoxAlign.stretch &&
        stretchTo != null &&
        !item.autoLeadCross &&
        !item.autoTrailCross &&
        look.style.width == null;
    if (wide == null) {
      if (stretches) {
        wide = room;
      } else if (slab.isReplaced) {
        wide = slab
            .arrange(Space(width, height: height, fixedHeight: item.size))
            .width;
      } else if (look.style.aspectRatio != null) {
        wide = item.size * look.style.aspectRatio!;
      } else {
        wide = widthsAt(slab, width).fit(room);
      }
    }
    space = Space(
      width,
      height: height,
      fixedWidth: math.max(0, clampWidth(wide, slab, width, room)),
      fixedHeight: item.size,
      definite: definiteMain,
    );
  } else {
    space = Space(width, height: height, fixedWidth: item.size);
  }
  final Fragment fragment = slab.arrange(space);
  item
    ..fragment = fragment
    ..cross = column ? fragment.width : fragment.height;
}

/// Places the items of one line and stretches those that ask for it.
void _seatRow(
  _Row row, {
  required double main,
  required double mainGap,
  required bool column,
  required bool reversed,
  required double width,
  required double? height,
  required a.BoxAlign align,
  required a.BoxAlign justify,
  required bool definiteMain,
}) {
  double free = main - mainGap * (row.items.length - 1);
  int autos = 0;
  for (final _Item item in row.items) {
    free -= item.outerMain;
    if (item.autoLeadMain) autos++;
    if (item.autoTrailMain) autos++;
  }
  if (autos > 0 && free > 0) {
    final double each = free / autos;
    for (final _Item item in row.items) {
      if (item.autoLeadMain) item.leadMain += each;
      if (item.autoTrailMain) item.trailMain += each;
    }
    free = 0;
  }
  final (double start, double step) = spreadOf(justify, free, row.items.length);
  double at = start;
  for (final _Item item in row.items) {
    final double from = at + (reversed ? item.trailMain : item.leadMain);
    // A reversed line runs from the far end.
    item.mainAt = reversed ? main - from - item.size : from;
    at += item.outerMain + mainGap + step;

    final a.BoxAlign self = _alignOf(item, align);
    final a.BoxStyle style = item.look.style;
    if (self == a.BoxAlign.stretch &&
        !item.autoLeadCross &&
        !item.autoTrailCross) {
      if (column) {
        if (style.width == null && !item.slab.isReplaced) {
          final double room = math.max(
            0,
            row.cross - item.leadCross - item.trailCross,
          );
          final double target = clampWidth(room, item.slab, width, room);
          if ((target - item.cross).abs() > .01) {
            item
              ..fragment = item.slab.arrange(
                Space(
                  width,
                  height: height,
                  fixedWidth: target,
                  fixedHeight: item.size,
                  definite: definiteMain,
                ),
              )
              ..cross = target;
          }
        }
      } else if (style.height == null ||
          item.look.length(style.height, height) == null &&
              style.height == a.Length.auto) {
        final double room = math.max(
          0,
          row.cross - item.leadCross - item.trailCross,
        );
        final double target = math.max(0, clampHeight(room, item.look, height));
        final Fragment fragment = item.fragment!;
        if ((target - item.cross).abs() > .001 || fragment.followsHeight) {
          item
            ..fragment = item.slab.arrange(
              Space(
                width,
                height: height,
                fixedWidth: item.size,
                fixedHeight: target,
              ),
            )
            ..cross = item.fragment!.height;
        }
      }
    }
    final double left = row.cross - item.outerCross;
    if (item.autoLeadCross || item.autoTrailCross) {
      if (left > 0 && item.autoLeadCross) {
        item.leadCross += item.autoTrailCross ? left / 2 : left;
      }
      item.crossAt = row.at + item.leadCross;
      continue;
    }
    item.crossAt =
        row.at +
        item.leadCross +
        switch (self) {
          a.BoxAlign.end => left,
          a.BoxAlign.center => left / 2,
          a.BoxAlign.baseline when !column =>
            row.baseline -
                item.leadCross -
                (item.fragment!.firstBaseline ?? item.cross),
          _ => 0,
        };
  }
}

void _baselines(
  Fragment into,
  List<_Row> rows, {
  required bool column,
  required a.BoxAlign align,
}) {
  if (rows.isEmpty) return;
  _Item first = rows.first.items.first;
  if (!column) {
    for (final _Item item in rows.first.items) {
      if (_alignOf(item, align) == a.BoxAlign.baseline) {
        first = item;
        break;
      }
    }
  }
  final _Item last = rows.last.items.last;
  double base(_Item item, double? own) =>
      into.contentTop +
      (column ? item.mainAt : item.crossAt) +
      (own ?? item.fragment!.height);
  into
    ..firstBaseline = base(first, first.fragment!.firstBaseline)
    ..lastBaseline = base(last, last.fragment!.lastBaseline);
}

/// A box that left the flow would stand alone in the flex box.
void _looseParts(
  Fragment into,
  List<Unit> parts, {
  required bool column,
  required bool reversed,
  required double width,
  required double height,
  required a.BoxAlign justify,
  required a.BoxAlign align,
}) {
  for (final Unit unit in parts) {
    if (unit is! LooseUnit) continue;
    double seat(a.BoxAlign align) => switch (align) {
      a.BoxAlign.end => 1,
      a.BoxAlign.center ||
      a.BoxAlign.spaceAround ||
      a.BoxAlign.spaceEvenly => .5,
      _ => 0,
    };
    double main = seat(justify);
    if (reversed) main = 1 - main;
    final double cross = seat(unit.box.look.style.alignSelf ?? align);
    into.loose.add(
      Loose(
        unit.box,
        into.contentLeft,
        into.contentTop,
        seatX: column ? cross : main,
        seatY: column ? main : cross,
        roomX: width,
        roomY: height,
      ),
    );
  }
}
