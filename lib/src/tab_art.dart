import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Stands every row of a [Wrap] of tabs on a rule that runs [bleed] past both
/// ends. The frame of the chosen tab opens a gap in it.
class RuledTabs extends SingleChildRenderObjectWidget {
  const RuledTabs({
    required this.selected,
    required this.ink,
    required this.bleed,
    required Wrap super.child,
    super.key,
  });
  final int selected;
  final Color ink;
  final double bleed;

  @override
  RenderRuledTabs createRenderObject(BuildContext context) =>
      RenderRuledTabs(selected, ink, bleed);

  @override
  void updateRenderObject(BuildContext context, RenderRuledTabs renderObject) =>
      renderObject.update(selected, ink, bleed);
}

class RenderRuledTabs extends RenderProxyBox {
  RenderRuledTabs(this._selected, this._ink, this._bleed);

  int _selected;
  Color _ink;
  double _bleed;

  void update(int selected, Color ink, double bleed) {
    if (selected == _selected && ink == _ink && bleed == _bleed) return;
    _selected = selected;
    _ink = ink;
    _bleed = bleed;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final List<Rect> tabs = <Rect>[
      for (final RenderBox tab in (child! as RenderWrap).getChildrenAsList())
        (tab.parentData! as WrapParentData).offset & tab.size,
    ];
    final Canvas canvas = context.canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    final PixelGrid grid = PixelGrid(canvas);
    final double weight = grid.level(1.5);
    final Path rules = Path();
    void rule(double from, double to, double y) => rules
      ..moveTo(from, y)
      ..lineTo(to, y);
    final double start = grid.x(-_bleed), end = grid.x(size.width + _bleed);
    final Rect? chosen = _selected < 0
        ? null
        : grid.frame(tabs[_selected]).deflate(weight / 2);
    final Set<double> rows = <double>{
      for (final Rect tab in tabs) grid.y(tab.bottom) - weight / 2,
    };
    for (final double row in rows) {
      if (chosen == null || chosen.bottom != row) {
        rule(start, end, row);
        continue;
      }
      rule(start, chosen.left, row);
      rules
        ..lineTo(chosen.left, chosen.top + 4)
        ..arcToPoint(
          Offset(chosen.left + 4, chosen.top),
          radius: const Radius.circular(4),
        )
        ..lineTo(chosen.right - 4, chosen.top)
        ..arcToPoint(
          Offset(chosen.right, chosen.top + 4),
          radius: const Radius.circular(4),
        )
        ..lineTo(chosen.right, row)
        ..lineTo(end, row);
    }
    canvas
      ..drawPath(
        rules,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = weight,
      )
      ..restore();
  }
}

/// Rows of tabs over the sheet they open. The chosen tab stands two pixels
/// over its neighbors on every side and covers the top edge of that sheet.
class ClassicTabStrip extends StatelessWidget {
  const ClassicTabStrip({
    required this.palette,
    required this.chosen,
    required this.tabs,
    super.key,
  });
  final a.ThemePalette palette;
  final int chosen;
  final List<Widget> tabs;

  /// How far the chosen tab reaches over the ones beside it.
  static const double overhang = 2;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: CustomPaint(
      painter: _SheetEdge(palette, top: true),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: _TabRows(
          front: chosen,
          children: <Widget>[
            for (final (int i, Widget tab) in tabs.indexed)
              if (i == chosen)
                _Overhang(child: tab)
              else
                Padding(padding: const EdgeInsets.only(bottom: 2), child: tab),
          ],
        ),
      ),
    ),
  );
}

/// The sheet under the tabs. [ClassicTabStrip] draws its top edge.
Widget classicTabSheet(a.ThemePalette palette, Widget child) => CustomPaint(
  foregroundPainter: _SheetEdge(palette, top: false),
  child: Container(
    color: Color(palette.card),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
    child: child,
  ),
);

/// Raised edge of one tab, cut at the top corners. Only the [selected] tab
/// runs into its page without a line between them.
class ClassicTab extends CustomPainter {
  const ClassicTab(this.palette, {required this.selected});
  final a.ThemePalette palette;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final a.ClassicEdges e = a.ClassicEdges.of(palette);
    final double w = size.width, h = size.height;
    void box(double l, double t, double r, double b, int color) =>
        canvas.drawRect(Rect.fromLTRB(l, t, r, b), pixelPaint(color));
    box(1, 1, w - 1, h, palette.card);
    box(2, 0, w - 2, 1, e.highlight);
    box(2, 1, w - 2, 2, e.light);
    box(1, 1, 2, 2, e.highlight);
    box(0, 2, 1, h, e.highlight);
    box(1, 2, 2, h, e.light);
    box(w - 2, 1, w - 1, 2, e.dark);
    box(w - 2, 2, w - 1, h, e.shade);
    box(w - 1, 2, w, h, e.dark);
    if (!selected) box(2, h - 1, w - 2, h, e.shade);
  }

  @override
  bool shouldRepaint(ClassicTab old) =>
      old.palette != palette || old.selected != selected;
}

/// The raised frame of the sheet, whose first two rows of pixels belong to the
/// strip above it.
class _SheetEdge extends CustomPainter {
  const _SheetEdge(this.palette, {required this.top});
  final a.ThemePalette palette;
  final bool top;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect part = top
        ? Rect.fromLTWH(0, size.height - 2, size.width, 2)
        : Offset.zero & size;
    canvas
      ..save()
      ..clipRect(part, doAntiAlias: false);
    paintClassicEdge(
      canvas,
      top
          ? Rect.fromLTWH(0, size.height - 2, size.width, 8)
          : Rect.fromLTWH(0, -2, size.width, size.height + 2),
      palette,
      ClassicEdge.raised,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SheetEdge old) =>
      old.palette != palette || old.top != top;
}

/// Wraps the tabs into rows that fill the strip. The row of the tab in [front]
/// stands at the page, with the other rows behind it.
class _TabRows extends Wrap {
  const _TabRows({required this.front, required super.children});
  final int front;

  @override
  RenderWrap createRenderObject(BuildContext context) =>
      _RenderTabRows(textDirection: Directionality.of(context), front: front);

  @override
  void updateRenderObject(BuildContext context, _RenderTabRows renderObject) {
    super.updateRenderObject(context, renderObject);
    renderObject.front = front;
  }
}

class _RenderTabRows extends RenderWrap {
  _RenderTabRows({required super.textDirection, required this._front});

  int _front;
  set front(int value) {
    if (value == _front) return;
    _front = value;
    markNeedsLayout();
  }

  /// Each tab ends a little below the edge of the page or the row before it.
  double _lap(RenderBox tab) =>
      ClassicTabStrip.overhang * (_isFront(tab) ? 2 : 1);

  bool _isFront(RenderBox tab) =>
      _front >= 0 && tab == getChildrenAsList().elementAtOrNull(_front);

  /// Rows from the page upward.
  List<List<(RenderBox, Size)>> _rows(
    BoxConstraints bounds,
    Size Function(RenderBox, BoxConstraints) lay,
  ) {
    final BoxConstraints tab = BoxConstraints(maxWidth: bounds.maxWidth);
    final List<List<(RenderBox, Size)>> rows = <List<(RenderBox, Size)>>[];
    double room = 0;
    for (final RenderBox child in getChildrenAsList()) {
      final Size size = lay(child, tab);
      if (rows.isEmpty || size.width > room) {
        rows.add(<(RenderBox, Size)>[]);
        room = bounds.maxWidth;
      }
      rows.last.add((child, size));
      room -= size.width;
    }
    final int chosen = rows.indexWhere(
      (List<(RenderBox, Size)> row) =>
          row.any(((RenderBox, Size) tab) => _isFront(tab.$1)),
    );
    if (chosen >= 0) rows.add(rows.removeAt(chosen));
    return rows.reversed.toList();
  }

  double _rise(List<(RenderBox, Size)> row) => <double>[
    for (final (RenderBox tab, Size size) in row) size.height - _lap(tab),
  ].reduce(math.max);

  double _height(List<List<(RenderBox, Size)>> rows) {
    double below = 0, height = 0;
    for (final List<(RenderBox, Size)> row in rows) {
      for (final (RenderBox _, Size size) in row) {
        height = math.max(height, below + size.height);
      }
      below += _rise(row);
    }
    return height;
  }

  double _width(BoxConstraints bounds, List<List<(RenderBox, Size)>> rows) =>
      rows.length > 1
      ? bounds.maxWidth
      : rows.fold<double>(
          0,
          (double _, List<(RenderBox, Size)> row) => row.fold<double>(
            0,
            (double sum, (RenderBox, Size) tab) => sum + tab.$2.width,
          ),
        );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final List<List<(RenderBox, Size)>> rows = _rows(
      constraints,
      (RenderBox tab, BoxConstraints bounds) => tab.getDryLayout(bounds),
    );
    return constraints.constrain(
      Size(_width(constraints, rows), _height(rows)),
    );
  }

  @override
  void performLayout() {
    Size lay(RenderBox tab, BoxConstraints bounds) {
      tab.layout(bounds, parentUsesSize: true);
      return tab.size;
    }

    final List<List<(RenderBox, Size)>> rows = _rows(constraints, lay);
    size = constraints.constrain(
      Size(_width(constraints, rows), _height(rows)),
    );
    double bottom = size.height;
    for (final List<(RenderBox, Size)> row in rows) {
      double spare = rows.length < 2 ? 0 : size.width.floorToDouble();
      for (final (RenderBox _, Size tab) in row) {
        spare -= tab.width;
      }
      // Steps of two pixels keep the captions centered on whole pixels.
      int steps = math.max(0, spare ~/ 2);
      double along = 0;
      for (final (int i, (RenderBox tab, Size own)) in row.indexed) {
        final int share = (steps / (row.length - i)).ceil();
        steps -= share;
        final double width = own.width + share * 2;
        if (share > 0) lay(tab, BoxConstraints.tightFor(width: width));
        (tab.parentData! as WrapParentData).offset = Offset(
          textDirection == TextDirection.rtl
              ? size.width - along - width
              : along,
          bottom - tab.size.height,
        );
        along += width;
      }
      bottom -= _rise(row);
    }
  }

  @override
  void defaultPaint(PaintingContext context, Offset offset) {
    void paint(RenderBox tab) => context.paintChild(
      tab,
      offset + (tab.parentData! as WrapParentData).offset,
    );
    final List<RenderBox> tabs = getChildrenAsList();
    tabs.where((RenderBox tab) => !_isFront(tab)).forEach(paint);
    tabs.where(_isFront).forEach(paint);
  }
}

/// Lets its child stand out by two pixels on the left and right.
class _Overhang extends SingleChildRenderObjectWidget {
  const _Overhang({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOverhang();
}

class _RenderOverhang extends RenderShiftedBox {
  _RenderOverhang() : super(null);

  static const double _out = ClassicTabStrip.overhang;

  BoxConstraints _wider(BoxConstraints bounds) => bounds.copyWith(
    minWidth: bounds.minWidth == 0 ? 0 : bounds.minWidth + _out * 2,
    maxWidth: bounds.maxWidth + _out * 2,
  );

  Size _own(Size size) => Size(size.width - _out * 2, size.height);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_own(child!.getDryLayout(_wider(constraints))));

  @override
  void performLayout() {
    final RenderBox tab = child!
      ..layout(_wider(constraints), parentUsesSize: true);
    size = constraints.constrain(_own(tab.size));
    (tab.parentData! as BoxParentData).offset = const Offset(-_out, 0);
  }
}
