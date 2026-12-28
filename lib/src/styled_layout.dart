import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_columns.dart';
import 'package:arcane_ui_flutter/src/styled_flex.dart';
import 'package:arcane_ui_flutter/src/styled_grid.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_marker.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_table.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// What a box is offered by the one around it.
@immutable
class Space {
  const Space(
    this.width, {
    this.height,
    this.fixedWidth,
    this.fixedHeight,
    this.definite = true,
    this.shrinks = false,
    this.natural = false,
    this.minHeight = 0,
  });

  /// The inner size around the box. The height is null until it is settled.
  final double width;
  final double? height;

  /// A size that the layout around the box has settled for it.
  final double? fixedWidth, fixedHeight;

  /// Whether percentages inside may refer to [fixedHeight].
  final bool definite;

  /// Takes the width of the content instead of the one on offer.
  final bool shrinks;

  /// Asks for the height of the content, whatever height the style sets.
  final bool natural;

  /// The least height of a cell in a row.
  final double minHeight;

  @override
  bool operator ==(Object other) =>
      other is Space &&
      width == other.width &&
      height == other.height &&
      fixedWidth == other.fixedWidth &&
      fixedHeight == other.fixedHeight &&
      definite == other.definite &&
      shrinks == other.shrinks &&
      natural == other.natural &&
      minHeight == other.minHeight;
  @override
  int get hashCode => Object.hash(
    width,
    height,
    fixedWidth,
    fixedHeight,
    definite,
    shrinks,
    natural,
    minHeight,
  );
}

/// The narrowest and the widest that some content would like to be.
@immutable
class Range {
  const Range(this.min, this.max);
  static const Range zero = Range(0, 0);
  final double min, max;
  Range grown(double by) => Range(min + by, max + by);
  Range over(Range other) =>
      Range(math.max(min, other.min), math.max(max, other.max));
  Range beside(Range other) => Range(min + other.min, max + other.max);

  double fit(double room) => math.max(min, math.min(max, room));
}

/// Margins that meet and overlap.
@immutable
class Strut {
  const Strut(this.up, this.down);
  Strut.of(double margin)
    : up = math.max(0, margin),
      down = math.min(0, margin);
  static const Strut none = Strut(0, 0);
  final double up, down;
  double get sum => up + down;
  Strut meet(Strut other) =>
      Strut(math.max(up, other.up), math.min(down, other.down));
}

/// One thing that a layout can size and place.
abstract interface class Slab {
  Look get look;

  /// The render object behind it, or null for a box without a widget.
  RenderBox? get source;

  /// The widths of the content with padding and border.
  Range get widths;

  /// A picture or control that keeps its own size.
  bool get isReplaced;

  Fragment arrange(Space space);
}

/// A box that leaves the flow, and where it would have been.
class Loose {
  const Loose(
    this.box,
    this.x,
    this.y, {
    this.seatX = 0,
    this.seatY = 0,
    this.roomX = 0,
    this.roomY = 0,
  });
  final RenderStyledBox box;
  final double x, y;

  /// From 0 at the start to 1 at the end of the room around the place.
  final double seatX, seatY, roomX, roomY;

  Loose moved(double dx, double dy) => Loose(
    box,
    x + dx,
    y + dy,
    seatX: seatX,
    seatY: seatY,
    roomX: roomX,
    roomY: roomY,
  );
}

class Placed {
  const Placed(this.x, this.y, this.fragment);
  final double x, y;
  final Fragment fragment;
}

/// A laid out box. It never changes once its layout is done, so it can serve
/// again wherever the same space is on offer.
class Fragment {
  Fragment(this.source, this.look, this.width);
  final RenderBox? source;
  final Look look;
  double width, height = 0;

  Sides padding = Sides.none, border = Sides.none;

  /// The size that percentages inside refer to.
  double innerWidth = 0;
  double? innerHeight;

  final List<Placed> children = <Placed>[];
  TextLines? lines;

  /// Where the lines start.
  double linesX = 0, linesY = 0;
  List<Loose> loose = <Loose>[];

  /// The height that the content takes, with the frame.
  double natural = 0;

  double? firstBaseline, lastBaseline;
  Strut above = Strut.none, below = Strut.none;

  /// An empty box lets the margins above and below it meet.
  bool hollow = false;

  /// Whether another height around the box would change it.
  bool followsHeight = false;

  /// The reach of the content, which a box that scrolls can show.
  double reachX = 0, reachY = 0;

  /// The baseline of the mark in front of an item of a list.
  double? markBase;

  /// The part below this line opens and closes.
  double? foldAt;

  /// The height of the captions over a table, which its frame leaves out.
  double captionHeight = 0;

  /// The lines of a table whose cells share them.
  List<SharedLine> shared = const <SharedLine>[];

  BoxConstraints? foreignConstraints;

  /// All that the box and the flow in it cover, without shadows and the like.
  late final Rect extent = _measureExtent();

  Rect _measureExtent() {
    Rect all = Offset.zero & Size(width, height);
    final bool isBox = source is RenderStyledBox;
    final bool cutsX = isBox && look.overflowX != a.BoxOverflow.visible;
    final bool cutsY = isBox && look.overflowY != a.BoxOverflow.visible;
    if (cutsX && cutsY) return all;
    for (final Placed child in children) {
      all = all.expandToInclude(
        child.fragment.extent.shift(Offset(child.x, child.y)),
      );
    }
    if (lines case final TextLines lines) {
      all = all.expandToInclude(lines.extent.shift(Offset(linesX, linesY)));
    }
    return Rect.fromLTRB(
      cutsX ? 0 : all.left,
      cutsY ? 0 : all.top,
      cutsX ? width : all.right,
      cutsY ? height : all.bottom,
    );
  }

  double sizeAlong({required bool column}) => column ? height : width;
  double get contentLeft => border.left + padding.left;
  double get contentTop => border.top + padding.top;
  Sides get frame => border + padding;

  /// Puts [child] at a place. A relative position refers to [area], or to the
  /// content of the box itself.
  void add(Fragment child, double x, double y, {Size? area}) {
    final (double dx, double dy) = _nudge(child, area);
    children.add(Placed(x + dx, y + dy, child));
    for (final Loose item in child.loose) {
      loose.add(item.moved(x + dx, y + dy));
    }
    if (child.followsHeight && innerHeight == null) followsHeight = true;
  }

  /// The way that a relative position moves a box off its place.
  (double, double) _nudge(Fragment child, Size? area) {
    if (child.source is! RenderStyledBox ||
        child.look.position != a.BoxPosition.relative) {
      return (0, 0);
    }
    return nudgeOf(
      child.look,
      area?.width ?? innerWidth,
      area?.height ?? innerHeight,
    );
  }
}

(double, double) nudgeOf(Look look, double width, double? height) {
  final a.BoxStyle style = look.style;
  final double? left = look.length(style.left, width);
  final double? right = look.length(style.right, width);
  final double? top = look.length(style.top, height);
  final double? bottom = look.length(style.bottom, height);
  return (left ?? -(right ?? 0), top ?? -(bottom ?? 0));
}

/// Margins in pixels. An automatic one counts as nothing here.
Sides marginOf(Look look, double whole) => switch (look.style.margin) {
  null => Sides.none,
  final a.Insets space => Sides(
    look.lengthOr(space.top, whole),
    look.lengthOr(space.right, whole),
    look.lengthOr(space.bottom, whole),
    look.lengthOr(space.left, whole),
  ),
};

bool isAuto(a.Length? length) => length == a.Length.auto;

/// The widths of [slab] once the shares of [whole] in its padding are known.
Range widthsAt(Slab slab, double? whole) {
  final Range range = slab.widths;
  if (whole == null || slab.source is! RenderStyledBox) return range;
  final Look look = slab.look;
  if (look.style.padding == null) return range;
  final double more = look.padding(whole).across - look.padding(0).across;
  return more == 0 ? range : range.grown(more);
}

/// The width that [value] asks for, or null where the layout decides.
double? widthFor(a.Length? value, Slab slab, double? whole, double room) {
  if (value == null) return null;
  if (value == a.Length.minContent) return widthsAt(slab, whole).min;
  if (value == a.Length.maxContent) return widthsAt(slab, whole).max;
  if (value == a.Length.fitContent) return widthsAt(slab, whole).fit(room);
  final double? pixels = slab.look.length(value, whole);
  return pixels == null ? null : math.max(0, pixels);
}

double clampWidth(
  double width,
  Slab slab,
  double? whole,
  double room, {
  double floor = 0,
}) {
  final a.BoxStyle style = slab.look.style;
  final double? most = widthFor(style.maxWidth, slab, whole, room);
  final double? least = widthFor(style.minWidth, slab, whole, room);
  final double result = most == null ? width : math.min(width, most);
  return math.max(
    result,
    least ?? (most == null ? floor : math.min(floor, most)),
  );
}

/// Limits of the height hold for the width through the proportions.
double clampThrough(double width, Look look, double? tall) {
  final double? ratio = look.style.aspectRatio;
  if (ratio == null) return width;
  final double? most = look.length(look.style.maxHeight, tall);
  final double least = look.lengthOr(look.style.minHeight, tall);
  return math.max(
    least * ratio,
    most == null ? width : math.min(width, most * ratio),
  );
}

double clampHeight(double height, Look look, double? whole) {
  final double? most = look.length(look.style.maxHeight, whole);
  final double least = look.lengthOr(look.style.minHeight, whole);
  return math.max(least, most == null ? height : math.min(height, most));
}

/// The room that [slab] asks of a box that wraps itself around it, with its
/// margins.
Range claimOf(Slab slab) {
  final Look look = slab.look;
  final a.BoxStyle style = look.style;
  final Sides margin = marginOf(look, 0);
  Range range = slab is RenderStyledBox ? slab.claim : slab.widths;
  final a.Length? width = style.width;
  final double? pixels = width == null ? null : look.length(width, null);
  final double? ratio = style.aspectRatio;
  if (pixels != null) {
    final double most = look.flow == Flow.table
        ? math.max(pixels, range.min)
        : pixels;
    range = Range(most, most);
  } else if (width == a.Length.minContent) {
    range = Range(range.min, range.min);
  } else if (width == a.Length.maxContent) {
    range = Range(range.max, range.max);
  } else if (!slab.isReplaced && ratio != null) {
    final double? height = look.length(style.height, null);
    range = height != null
        ? Range(height * ratio, height * ratio)
        : Range(
            clampThrough(range.min, look, null),
            clampThrough(range.max, look, null),
          );
  }
  bool shares(a.Length? length) =>
      length != null &&
      length is! a.LengthKeyword &&
      look.length(length, null) == null;
  final bool isControl =
      slab.isReplaced || slab is RenderStyledBox && slab.setup.isField;
  if (isControl && (shares(width) || shares(style.maxWidth))) {
    range = Range(0, range.max);
  }
  range = Range(
    clampWidth(range.min, slab, null, double.infinity),
    clampWidth(range.max, slab, null, double.infinity),
  );
  final double least = look.border.across + look.padding(0).across;
  return Range(
    math.max(0, math.max(least, range.min) + margin.across),
    math.max(0, math.max(least, range.max) + margin.across),
  );
}

/// Whether the content decides the width where nothing else does.
bool _hugs(Slab slab, Space space) =>
    space.shrinks ||
    slab.look.flow.sitsInLine ||
    slab.look.flow == Flow.table ||
    (slab is RenderStyledBox && slab.hugsContent);

double borderWidth(Slab slab, Space space, double least) {
  final Look look = slab.look;
  final a.BoxStyle style = look.style;
  if (space.fixedWidth case final double fixed) {
    return look.flow == Flow.tableCell ? fixed : math.max(fixed, least);
  }
  final double room = space.width - marginOf(look, space.width).across;
  double floor = 0;
  double? width = widthFor(style.width, slab, space.width, room);
  if (width == null) {
    final double? ratio = style.aspectRatio;
    final double? height = ratio == null ? null : borderHeight(look, space);
    if (height != null) {
      width = height * ratio!;
      if (!look.scrolls) floor = widthsAt(slab, space.width).min;
    } else {
      width = _hugs(slab, space) ? widthsAt(slab, space.width).fit(room) : room;
      if (!slab.isReplaced) width = clampThrough(width, look, space.height);
    }
  }
  return math.max(
    least,
    clampWidth(width, slab, space.width, room, floor: floor),
  );
}

/// The height that is settled before the content is laid out, if any.
double? borderHeight(Look look, Space space, {double? width}) {
  if (space.fixedHeight case final double fixed) return fixed;
  final a.BoxStyle style = look.style;
  double? height = space.natural
      ? null
      : look.length(style.height, space.height);
  if (height == null && width != null) {
    final double? ratio = style.aspectRatio;
    if (ratio != null && ratio > 0) height = snap(width / ratio);
  }
  return height == null
      ? null
      : math.max(0, clampHeight(height, look, space.height));
}

bool _asksHeight(a.Length? length, Look look) =>
    length != null &&
    length is! a.LengthKeyword &&
    look.length(length, null) == null;

/// Lays out one styled box in the [space] on offer.
Fragment arrangeBox(RenderStyledBox box, Space space) {
  final Look look = box.look;
  if (box.content != null) return _arrangeReplaced(box, space);
  if (look.flow == Flow.table) return arrangeTable(box, space);
  final Sides padding = look.padding(space.width);
  final Sides border = box.sharedBorder ?? look.border;
  final Sides frame = padding + border;
  final double width = borderWidth(box, space, frame.across);
  final double innerWidth = width - frame.across;
  final double? given = borderHeight(look, space, width: width);
  final double? own = box.ownHeight;
  final double? height =
      given ??
      (own == null
          ? null
          : math.max(
              math.max(
                clampHeight(own + frame.along, look, space.height),
                space.minHeight,
              ),
              frame.along,
            ));
  box.offerSize(
    innerWidth,
    look.containsHeight ? math.max(0, height! - frame.along) : null,
  );
  final Fragment into = Fragment(box, look, width)
    ..padding = padding
    ..border = border
    ..innerWidth = innerWidth
    ..innerHeight =
        given == null || (space.fixedHeight != null && !space.definite)
        ? null
        : math.max(0, given - frame.along);
  final a.BoxStyle style = look.style;
  if (space.height == null &&
      space.fixedHeight == null &&
      (_asksHeight(style.height, look) ||
          _asksHeight(style.minHeight, look) ||
          _asksHeight(style.maxHeight, look))) {
    into.followsHeight = true;
  }

  // The limits only matter while the content decides the height.
  final double least = math.max(
    space.minHeight,
    look.lengthOr(style.minHeight, space.height),
  );
  final double most = space.fixedHeight != null
      ? double.infinity
      : look.length(style.maxHeight, space.height) ?? double.infinity;
  final double? settled = height == null
      ? null
      : math.max(0, height - frame.along);
  final double leastInside = math.max(0, least - frame.along);
  final double mostInside = math.max(0, most - frame.along);

  // A box that follows its proportions still grows with its content.
  final bool grows =
      height != null &&
      space.fixedHeight == null &&
      (style.height == null ||
          look.length(style.height, space.height) == null) &&
      !look.scrolls &&
      own == null &&
      style.minHeight == null;

  box.leastHeight = settled ?? 0;
  double content;
  switch (look.flow) {
    case Flow.flex || Flow.inlineFlex:
      content = arrangeFlex(
        into,
        box.parts,
        height: grows ? null : settled,
        minHeight: grows ? settled! : leastInside,
        maxHeight: mostInside,
      );
    case Flow.grid:
      content = arrangeGrid(
        into,
        box.parts,
        height: grows ? null : settled,
        minHeight: grows ? settled! : leastInside,
        maxHeight: mostInside,
      );
    case _:
      final int columns = style.newspaperColumns ?? 0;
      content = columns > 1
          ? arrangeColumns(into, box.units, columns, settled)
          : arrangeUnits(
              into,
              box.units,
              opensTop: frame.top == 0 && !box.opensContext,
              opensBottom:
                  frame.bottom == 0 && !box.opensContext && settled == null,
              isMarked: markerOf(box) != a.BoxMarker.none,
            );
  }
  final double natural = content + frame.along;
  double result = natural;
  if (space.fixedHeight != null) {
    result = math.max(height!, frame.along);
  } else if (height != null) {
    result = grows ? math.max(height, math.min(natural, most)) : height;
  } else {
    result = math.max(
      clampHeight(natural, look, space.height),
      space.minHeight,
    );
  }
  result = math.max(result, frame.along);
  if (result != natural) {
    if (height == null && result > natural) into.below = Strut.none;
    into.hollow = false;
  }
  into
    ..height = result
    ..natural = natural;
  if (result > natural && _centersContent(box)) {
    _shiftContent(into, (result - natural) / 2);
  }
  finishFragment(into, space, own: box);
  return into;
}

/// The content of a control without a layout of its own sits in the middle.
bool _centersContent(RenderStyledBox box) =>
    box.centersContent &&
    (box.look.flow == Flow.block || box.look.flow == Flow.inlineBlock);

void _shiftContent(Fragment into, double by) => shiftContent(into, by);

void shiftContent(Fragment into, double by) {
  if (by == 0) return;
  for (int i = 0; i < into.children.length; i++) {
    final Placed item = into.children[i];
    into.children[i] = Placed(item.x, item.y + by, item.fragment);
  }
  into.linesY += by;
  into.loose = <Loose>[for (final Loose item in into.loose) item.moved(0, by)];
  if (into.firstBaseline case final double base) into.firstBaseline = base + by;
  if (into.lastBaseline case final double base) into.lastBaseline = base + by;
}

/// Adds the margins, the boxes that left the flow, and the reach.
void finishFragment(
  Fragment into,
  Space space, {
  required RenderStyledBox own,
}) {
  final Sides margin = marginOf(into.look, space.width);
  into
    ..above = Strut.of(margin.top).meet(into.above)
    ..below = Strut.of(margin.bottom).meet(into.below);
  if (own.look.holdsAbsolute || own.isRoot) {
    settleLoose(into, everything: own.look.holdsFixed || own.isRoot);
  }
  if (own.look.scrolls || own.isRoot) _measureReach(into);
}

/// The size of everything that a box can scroll to.
void _measureReach(Fragment into) {
  double right = 0, bottom = 0;
  void reach(Fragment item, double x, double y) {
    if (item.source case final RenderStyledBox box
        when box.look.position == a.BoxPosition.fixed) {
      return;
    }
    right = math.max(right, x + item.width);
    bottom = math.max(bottom, y + item.height);
    if (item.look.clips && item.source != null) return;
    _reachInside(item, x, y, reach);
  }

  _reachInside(into, 0, 0, reach);
  final Sides margin = into.padding;
  // The padding at the end of the content scrolls with it.
  double contentBottom = 0, contentRight = 0;
  for (final Placed item in into.children) {
    final RenderBox? source = item.fragment.source;
    if (source is RenderStyledBox && source.look.leavesFlow) continue;
    final Sides space = marginOf(item.fragment.look, into.innerWidth);
    contentBottom = math.max(
      contentBottom,
      item.y + item.fragment.height + math.max(0, item.fragment.below.sum),
    );
    contentRight = math.max(
      contentRight,
      item.x + item.fragment.width + space.right,
    );
  }
  if (into.lines case final TextLines lines) {
    contentBottom = math.max(contentBottom, into.linesY + lines.height);
    contentRight = math.max(contentRight, into.linesX + lines.reach);
  }
  into
    ..reachX = math.max(right, contentRight + margin.right) - into.border.left
    ..reachY =
        math.max(bottom, contentBottom + margin.bottom) - into.border.top;
}

void _reachInside(
  Fragment item,
  double x,
  double y,
  void Function(Fragment, double, double) reach,
) {
  if (item.foldAt != null) return;
  for (final Placed child in item.children) {
    reach(child.fragment, x + child.x, y + child.y);
  }
  if (item.lines case final TextLines lines) {
    for (final Placed child in lines.boxes) {
      reach(
        child.fragment,
        x + item.linesX + child.x,
        y + item.linesY + child.y,
      );
    }
  }
}

/// Stacks blocks and runs of text below one another and returns the height
/// that they take. Margins at the very top and bottom may reach out of [into].
double arrangeUnits(
  Fragment into,
  List<Unit> units, {
  required bool opensTop,
  required bool opensBottom,
  bool isMarked = false,
}) {
  final double left = into.contentLeft, top = into.contentTop;
  final double width = into.innerWidth;
  double y = 0;
  Strut strut = Strut.none;
  bool atTop = true;

  double settle() {
    if (atTop) {
      atTop = false;
      if (opensTop) {
        into.above = strut;
      } else {
        y += strut.sum;
      }
    } else {
      y += strut.sum;
    }
    strut = Strut.none;
    return y;
  }

  double floating() => atTop && opensTop ? y : y + strut.sum;

  // The first line stands on one baseline with the mark in front of it.
  double push(Fragment child) {
    if (!isMarked || into.markBase != null) return 0;
    final double? base = child.firstBaseline;
    if (base == null) return 0;
    final double down = math.max(0, lineBase(into.look.text) - base);
    into.markBase = top + y + down + base;
    return down;
  }

  for (final Unit unit in units) {
    switch (unit) {
      case LooseUnit(:final RenderStyledBox box):
        final double start = switch (into.look.text.align) {
          a.TextAlign.center when box.startsInline => width / 2,
          a.TextAlign.right || a.TextAlign.end when box.startsInline => width,
          _ => 0,
        };
        into.loose.add(Loose(box, left + start, top + floating()));
      case TextUnit(:final InlineContent content):
        final TextLines lines = content.arrange(
          width,
          look: into.look,
          height: into.innerHeight,
        );
        if (lines.isBlank) {
          for (final Loose item in lines.loose) {
            into.loose.add(item.moved(left, top + floating()));
          }
          continue;
        }
        settle();
        final Fragment block = Fragment(null, into.look, width)
          ..innerWidth = width
          ..innerHeight = into.innerHeight
          ..height = lines.height
          ..lines = lines
          ..loose = lines.loose
          ..followsHeight = lines.followsHeight
          ..firstBaseline = lines.firstBaseline
          ..lastBaseline = lines.lastBaseline;
        final double at = y + push(block);
        into.add(block, left, top + at);
        _takeBaselines(into, block, top + at);
        y = at + lines.height;
      case SlabUnit(:final Slab slab):
        final Fragment child = slab.arrange(
          Space(width, height: into.innerHeight),
        );
        strut = strut.meet(child.above);
        if (child.hollow) {
          final double at = floating();
          into.add(child, left + _across(slab, child, width), top + at);
          strut = strut.meet(child.below);
          continue;
        }
        settle();
        final double at = y + push(child);
        into.add(child, left + _across(slab, child, width), top + at);
        _takeBaselines(into, child, top + at);
        y = at + child.height;
        strut = child.below;
    }
  }
  if (isMarked && into.markBase == null) {
    settle();
    into.markBase = top + lineBase(into.look.text);
    y = math.max(y, into.look.text.lineHeight);
  }
  if (atTop) {
    if (opensTop && opensBottom) {
      into
        ..hollow = true
        ..above = strut
        ..below = Strut.none;
    } else if (opensTop) {
      into.above = strut;
    } else if (opensBottom) {
      into.below = strut;
    } else {
      y += strut.sum;
    }
  } else if (opensBottom) {
    into.below = strut;
  } else {
    y += strut.sum;
  }
  return math.max(0, y);
}

void _takeBaselines(Fragment into, Fragment child, double y) {
  into.firstBaseline ??= switch (child.firstBaseline) {
    final double base => y + base,
    null => null,
  };
  if (child.lastBaseline case final double base) into.lastBaseline = y + base;
}

/// Where a block sits between the edges of the box around it.
double _across(Slab slab, Fragment child, double width) {
  final Look look = slab.look;
  final Sides margin = marginOf(look, width);
  final a.Insets? own = look.style.margin;
  final bool start = isAuto(own?.left), end = isAuto(own?.right);
  final double free = width - child.width - margin.across;
  if (free <= 0) return margin.left;
  return margin.left + (start ? (end ? free / 2 : free) : 0);
}

/// Places the boxes that refer to the edges of [into].
void settleLoose(Fragment into, {required bool everything}) {
  final List<Loose> waiting = into.loose;
  into.loose = <Loose>[];
  final double width = into.width - into.border.across;
  final double height = into.height - into.border.along;
  while (waiting.isNotEmpty) {
    final Loose item = waiting.removeAt(0);
    final RenderBox? source = into.source;
    final bool isRoot = source is RenderStyledBox && source.isRoot;
    final bool isFixed = item.box.look.position == a.BoxPosition.fixed;
    // What lies over the page refers to the window, whatever turns around it.
    if (isFixed && !(item.box.setup.floats ? isRoot : everything)) {
      into.loose.add(item);
      continue;
    }
    final Size frame = isFixed && isRoot
        ? source.fixedFrame ?? Size(width, height)
        : Size(width, height);
    final (Fragment child, double x, double y) = arrangeLoose(
      item.moved(-into.border.left, -into.border.top),
      frame.width,
      frame.height,
    );
    final int before = into.loose.length;
    into.children.add(Placed(x + into.border.left, y + into.border.top, child));
    for (final Loose inner in child.loose) {
      into.loose.add(inner.moved(x + into.border.left, y + into.border.top));
    }
    if (into.loose.length > before && everything) {
      waiting.addAll(into.loose.sublist(before));
      into.loose.removeRange(before, into.loose.length);
    }
  }
}

/// Sizes and places a box between the edges of a frame.
(Fragment, double, double) arrangeLoose(
  Loose item,
  double width,
  double height,
) {
  final RenderStyledBox box = item.box;
  final Look look = box.look;
  final a.BoxStyle style = look.style;
  final double? left = look.length(style.left, width);
  final double? right = look.length(style.right, width);
  final double? top = look.length(style.top, height);
  final double? bottom = look.length(style.bottom, height);
  final Sides margin = marginOf(look, width);
  final a.Insets? own = style.margin;

  final double roomX = left == null && right == null
      ? switch (item.seatX) {
          0 => width - item.x,
          1 => item.x + item.roomX,
          _ =>
            2 *
                math.min(
                  item.x + item.roomX / 2,
                  width - item.x - item.roomX / 2,
                ),
        }
      : width - (left ?? 0) - (right ?? 0);
  final double offered = math.max(0, roomX - margin.across);
  final double? wanted = widthFor(style.width, box, width, offered);
  final bool spans = left != null && right != null && !box.isReplaced;
  final double? tall = look.length(style.height, height);
  final bool stands = top != null && bottom != null && !box.isReplaced;
  double? fixedHeight = tall == null
      ? null
      : math.max(0, clampHeight(tall, look, height));
  if (fixedHeight == null &&
      stands &&
      (style.aspectRatio == null || !(spans || wanted != null)) &&
      !_isContentHeight(style.height)) {
    fixedHeight = math.max(
      0,
      clampHeight(height - top - bottom - margin.along, look, height),
    );
  }
  double? fixedWidth;
  if (!box.isReplaced) {
    double chosen, floor = 0;
    if (wanted != null) {
      chosen = wanted;
    } else if (style.aspectRatio != null && fixedHeight != null) {
      chosen = fixedHeight * style.aspectRatio!;
      if (!look.scrolls) floor = widthsAt(box, width).min;
    } else if (spans) {
      chosen = offered;
    } else {
      chosen = widthsAt(box, width).fit(offered);
    }
    fixedWidth = math.max(
      0,
      clampWidth(chosen, box, width, offered, floor: floor),
    );
  }
  final Fragment child = box.arrange(
    Space(
      width,
      height: height,
      fixedWidth: fixedWidth,
      fixedHeight: box.isReplaced ? null : fixedHeight,
      shrinks: true,
    ),
  );

  double place(
    double? low,
    double? high,
    double size,
    double whole,
    double before,
    double after,
    bool autoBefore,
    bool autoAfter,
    double rest,
    double seat,
    double room,
  ) {
    if (low == null && high == null) {
      return rest + before + seat * (room - size - before - after);
    }
    if (low != null && high != null) {
      final double free = whole - low - high - size - before - after;
      if (autoBefore && autoAfter) {
        return low + (free > 0 ? free / 2 : 0);
      }
      if (autoBefore) return low + free;
      return low + before;
    }
    return low != null ? low + before : whole - high! - size - after;
  }

  final double x = place(
    left,
    right,
    child.width,
    width,
    margin.left,
    margin.right,
    isAuto(own?.left),
    isAuto(own?.right),
    item.x,
    item.seatX,
    item.roomX,
  );
  final double y = place(
    top,
    bottom,
    child.height,
    height,
    margin.top,
    margin.bottom,
    isAuto(own?.top),
    isAuto(own?.bottom),
    item.y,
    item.seatY,
    item.roomY,
  );
  return (child, x, y);
}

bool _isContentHeight(a.Length? height) =>
    height == a.Length.fitContent ||
    height == a.Length.minContent ||
    height == a.Length.maxContent;

/// A picture or drawing keeps its proportions while its limits allow it.
Fragment _arrangeReplaced(RenderStyledBox box, Space space) {
  final Look look = box.look;
  final a.BoxStyle style = look.style;
  final Sides padding = look.padding(space.width), border = look.border;
  final Sides frame = padding + border;
  final Replaced content = box.content!;
  final double room = space.width - marginOf(look, space.width).across;
  final double? ratio = style.aspectRatio ?? content.ratio;
  // Proportions of a file hold for the picture without its frame.
  final Sides out = style.aspectRatio == null ? frame : Sides.none;

  double fromHeight(double height) =>
      math.max(0, height - out.along) * ratio! + out.across;
  double fromWidth(double width) =>
      math.max(0, width - out.across) / ratio! + out.along;

  double limitWidth(double width) =>
      math.max(frame.across, clampWidth(width, box, space.width, room));
  double limitHeight(double height) =>
      math.max(frame.along, clampHeight(height, look, space.height));

  double? width = space.fixedWidth;
  double? height = space.fixedHeight;
  width ??= switch (widthFor(style.width, box, space.width, room)) {
    final double own => limitWidth(own),
    null => null,
  };
  height ??= switch (look.length(style.height, space.height)) {
    final double own => limitHeight(own),
    null => null,
  };
  if (width == null && height == null) {
    final double wide = content.width + frame.across;
    final double tall = content.height + frame.along;
    if (ratio == null) {
      width = limitWidth(wide);
      height = limitHeight(tall);
    } else {
      width = limitWidth(wide);
      height = fromWidth(width);
      final double limited = limitHeight(height);
      if (limited != height) {
        height = limited;
        width = limitWidth(fromHeight(height));
      }
    }
  } else if (width == null) {
    width = limitWidth(
      ratio == null ? content.width + frame.across : fromHeight(height!),
    );
  } else {
    height ??= limitHeight(
      ratio == null ? content.height + frame.along : fromWidth(width),
    );
  }
  final Fragment into = Fragment(box, look, snap(width))
    ..padding = padding
    ..border = border
    ..height = snap(height!)
    ..innerWidth = width - frame.across
    ..innerHeight = height - frame.along;
  if (space.height == null && _asksHeight(style.height, look)) {
    into.followsHeight = true;
  }
  final Sides margin = marginOf(look, space.width);
  into
    ..above = Strut.of(margin.top)
    ..below = Strut.of(margin.bottom);
  box.arrangeContent(into);
  return into;
}

/// The outermost box lays out [child] for its parent. Flutter only lets the
/// parent itself ask for a baseline, unless it checks sizes.
double? _baselineOf(RenderBox child) {
  final bool checks = RenderObject.debugCheckingIntrinsics;
  assert(() {
    RenderObject.debugCheckingIntrinsics = true;
    return true;
  }());
  try {
    return child.getDistanceToBaseline(TextBaseline.alphabetic, onlyReal: true);
  } finally {
    assert(() {
      RenderObject.debugCheckingIntrinsics = checks;
      return true;
    }());
  }
}

/// A child of some other widget. Its own layout decides how large it is.
class ForeignSlab implements Slab {
  ForeignSlab(this.source, this.look);
  @override
  final RenderBox source;
  @override
  final Look look;
  @override
  bool get isReplaced => false;

  Range? _widths;
  @override
  Range get widths => _widths ??= _measure();

  Range _measure() {
    try {
      return Range(
        snapUp(source.getMinIntrinsicWidth(double.infinity)),
        snapUp(source.getMaxIntrinsicWidth(double.infinity)),
      );
    } on FlutterError {
      // Builders that follow their constraints have no width to ask for.
      return const Range(0, 1e6);
    }
  }

  @override
  Fragment arrange(Space space) => _lay(
    BoxConstraints(
      minWidth: space.fixedWidth ?? 0,
      maxWidth: space.fixedWidth ?? math.max(0, space.width),
      minHeight: space.fixedHeight ?? 0,
      maxHeight: space.fixedHeight ?? double.infinity,
    ),
  );

  Fragment _lay(BoxConstraints constraints) {
    source.layout(constraints, parentUsesSize: true);
    final Size size = source.size;
    final double? base = _baselineOf(source);
    return Fragment(source, look, size.width)
      ..height = size.height
      ..foreignConstraints = constraints
      ..firstBaseline = base
      ..lastBaseline = base;
  }
}

/// The text of a field with several lines, which fills it and can be larger.
class AreaSlab extends ForeignSlab {
  AreaSlab(RenderBox source, this.box) : super(source, box.look);
  final RenderStyledBox box;

  @override
  Fragment arrange(Space space) => _lay(
    BoxConstraints(
      minWidth: space.width,
      maxWidth: look.text.wraps ? space.width : double.infinity,
      minHeight: box.leastHeight,
    ),
  );
}

/// Several blocks that a widget does not name, such as the part of a details
/// box that opens and closes.
class FoldSlab implements Slab {
  FoldSlab(this.look, this.units, this.share);
  @override
  final Look look;
  final List<Unit> units;

  /// From 0 when closed to 1 when open.
  final double Function() share;

  @override
  RenderBox? get source => null;
  @override
  bool get isReplaced => false;
  @override
  Range get widths => widthsOfUnits(units, look);

  @override
  Fragment arrange(Space space) {
    final double open = share();
    final Fragment into = Fragment(null, look, space.width)
      ..innerWidth = space.width;
    final double height = arrangeUnits(
      into,
      units,
      opensTop: false,
      opensBottom: false,
    );
    into
      ..height = snap(height * open)
      ..foldAt = open < 1 ? 0 : null;
    return into;
  }
}

/// One step in the flow of a block.
sealed class Unit {
  const Unit();
}

final class SlabUnit extends Unit {
  const SlabUnit(this.slab);
  final Slab slab;
}

final class TextUnit extends Unit {
  const TextUnit(this.content);
  final InlineContent content;
}

final class LooseUnit extends Unit {
  const LooseUnit(this.box);
  final RenderStyledBox box;
}

/// Text or boxes of a line that stand as one item in a flex row or a grid.
class TextSlab implements Slab {
  TextSlab(this.content, this.look);
  final InlineContent content;
  @override
  final Look look;
  @override
  RenderBox? get source => null;
  @override
  bool get isReplaced => false;
  @override
  Range get widths => content.widths;

  @override
  Fragment arrange(Space space) {
    final double width =
        space.fixedWidth ??
        (space.shrinks ? widths.fit(space.width) : space.width);
    final TextLines lines = content.arrange(width, look: look);
    return Fragment(null, look, width)
      ..innerWidth = width
      ..height = space.fixedHeight ?? lines.height
      ..lines = lines
      ..loose = lines.loose
      ..firstBaseline = lines.firstBaseline
      ..lastBaseline = lines.lastBaseline;
  }
}

Range widthsOfUnits(List<Unit> units, Look look) {
  Range range = Range.zero;
  for (final Unit unit in units) {
    switch (unit) {
      case SlabUnit(:final Slab slab):
        range = range.over(claimOf(slab));
      case TextUnit(:final InlineContent content):
        range = range.over(content.widths);
      case LooseUnit():
    }
  }
  return range;
}

/// The widths of a styled box with its frame, apart from its own width style.
Range widthsOf(RenderStyledBox box, {bool sharesCount = true}) {
  final Look look = box.look;
  final double frame =
      (box.sharedBorder ?? look.border).across + look.padding(0).across;
  if (box.content case final Replaced content) {
    final double? ratio = look.style.aspectRatio ?? content.ratio;
    double width = content.width;
    final double? tall = look.length(look.style.height, null);
    if (tall != null && ratio != null) {
      width =
          math.max(0, tall - look.border.along - look.padding(0).along) * ratio;
    }
    return Range(width + frame, width + frame);
  }
  if (look.isContainer) return Range(frame, frame);
  if (look.flow == Flow.table) {
    // Reading the table settles the lines that its cells share.
    final Range inner = widthsOfTable(box, look, sharesCount: sharesCount);
    return Range(snapUp(inner.min), snapUp(inner.max)).grown(
      (box.sharedBorder ?? look.border).across +
          (look.style.tableLines == a.TableLines.collapse
              ? 0
              : look.padding(0).across),
    );
  }
  final Range inner = switch (look.flow) {
    Flow.flex || Flow.inlineFlex => widthsOfFlex(box, look),
    Flow.grid => widthsOfGrid(box, look),
    _ when (look.style.newspaperColumns ?? 0) > 1 => widthsOfColumns(box, look),
    _ => widthsOfUnits(box.units, look),
  };
  return Range(snapUp(inner.min), snapUp(inner.max)).grown(frame);
}
