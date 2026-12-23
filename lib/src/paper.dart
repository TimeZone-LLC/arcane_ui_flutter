import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/shaped_box.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

/// Fill, ink, outline and insets of a surface that floats above the page.
class Paper {
  const Paper({
    required this.fill,
    required this.ink,
    this.shape = const PaperShape(),
    this.padding = EdgeInsets.zero,
  });

  final Color fill, ink;
  final PaperShape shape;
  final EdgeInsets padding;

  /// Space from the outside of the outline to the content.
  EdgeInsets get insets => shape.dimensions + padding;

  Paper withPadding(EdgeInsets padding) =>
      Paper(fill: fill, ink: ink, shape: shape, padding: padding);

  Paper withCorners(BorderRadius corners) => Paper(
    fill: fill,
    ink: ink,
    padding: padding,
    shape: PaperShape(
      side: shape.side,
      corners: corners,
      shadows: shape.shadows,
      art: shape.art,
      slab: shape.slab,
    ),
  );
}

/// Rounded corners of a panel, on the sides that do not meet the window.
BorderRadius dockedCorners(
  a.PanelPlacement placement,
  Radius corner,
  TextDirection direction,
) => switch (placement) {
  a.PanelPlacement.center => BorderRadius.all(corner),
  a.PanelPlacement.top => BorderRadius.vertical(bottom: corner),
  a.PanelPlacement.bottom => BorderRadius.vertical(top: corner),
  a.PanelPlacement.left => BorderRadius.horizontal(right: corner),
  a.PanelPlacement.right => BorderRadius.horizontal(left: corner),
  a.PanelPlacement.start => BorderRadiusDirectional.horizontal(
    end: corner,
  ).resolve(direction),
  a.PanelPlacement.end => BorderRadiusDirectional.horizontal(
    start: corner,
  ).resolve(direction),
};

class PaperSurface extends StatelessWidget {
  const PaperSurface({
    required this.paper,
    required this.child,
    this.style,
    super.key,
  });

  final Paper paper;
  final TextStyle? style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final TextStyle page =
        style ?? Theme.of(context).textTheme.bodyLarge ?? const TextStyle();
    final Widget surface = ShapedBox(
      color: paper.fill,
      shape: paper.shape,
      child: DefaultTextStyle(
        style: page.copyWith(color: paper.ink),
        child: IconTheme.merge(
          data: IconThemeData(color: paper.ink),
          child: Padding(padding: paper.insets, child: child),
        ),
      ),
    );
    return a.isBitmapFace(page.fontFamily ?? '')
        ? WholePixels.surface(child: surface)
        : surface;
  }
}

/// Drawn outline that a plain border cannot express.
abstract class EdgeArt {
  const EdgeArt();
  EdgeInsets get insets;
  void paint(Canvas canvas, Size size, {TextDirection? textDirection});

  /// The paper under the drawing, unless it fills the corners of the shape.
  Path? sheet(Size size) => null;
}

/// Outline of a [Paper]. Shadows stay outside the shape, as in CSS, so a
/// translucent fill never darkens.
class PaperShape extends OutlinedBorder {
  const PaperShape({
    super.side,
    this.corners = BorderRadius.zero,
    this.shadows = const <BoxShadow>[],
    this.art,
    this.slab = false,
  });

  final BorderRadius corners;

  /// From the lowest layer to the highest.
  final List<BoxShadow> shadows;
  final EdgeArt? art;

  /// An opaque side on a hard shadow. The fill and the shadow both run under
  /// the side, so neither leaves a hairline along it.
  final bool slab;

  @override
  EdgeInsets get dimensions =>
      art?.insets ?? EdgeInsets.all(math.max(side.strokeInset, 0));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      art?.sheet(rect.size)?.shift(rect.topLeft) ??
      (Path()..addRRect(
        corners.toRRect(rect).deflate(slab ? side.strokeInset / 2 : 0),
      ));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(corners.toRRect(rect).deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.save();
    canvas.translate(rect.left, rect.top);
    for (final BoxShadow shadow in shadows) {
      OuterCardShadow(
        corners,
        shadow,
        tuck: slab ? 1 : 0,
      ).paint(canvas, rect.size);
    }
    art?.paint(canvas, rect.size, textDirection: textDirection);
    canvas.restore();
    if (art != null || side.style == BorderStyle.none || side.width == 0) {
      return;
    }
    final RRect outer = corners.toRRect(rect);
    canvas.drawDRRect(
      outer,
      outer.deflate(side.width),
      Paint()..color = side.color,
    );
  }

  /// Menus merge a border side of their own into the shape they are given.
  @override
  PaperShape copyWith({BorderSide? side}) => this;

  @override
  PaperShape scale(double t) => PaperShape(
    side: side.scale(t),
    corners: corners * t,
    shadows: <BoxShadow>[
      for (final BoxShadow shadow in shadows) shadow.scale(t),
    ],
    art: art,
    slab: slab,
  );

  @override
  bool operator ==(Object other) =>
      other is PaperShape &&
      other.side == side &&
      other.corners == corners &&
      other.art == art &&
      other.slab == slab &&
      listEquals(other.shadows, shadows);

  @override
  int get hashCode =>
      Object.hash(side, corners, art, slab, Object.hashAll(shadows));
}

/// A rule above and one below, without sides.
class RuleArt extends EdgeArt {
  const RuleArt({required this.head, required this.foot});
  final BorderSide head, foot;

  @override
  EdgeInsets get insets => EdgeInsets.only(top: head.width, bottom: foot.width);

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) =>
      PixelBorder(top: head, bottom: foot).paint(canvas, Offset.zero & size);

  @override
  bool operator ==(Object other) =>
      other is RuleArt && other.head == head && other.foot == foot;

  @override
  int get hashCode => Object.hash(head, foot);
}

/// The same side all round, on whole device pixels.
class FrameArt extends EdgeArt {
  const FrameArt(this.side);
  final BorderSide side;

  @override
  EdgeInsets get insets => EdgeInsets.all(side.width);

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) =>
      PixelBorder.all(side).paint(canvas, Offset.zero & size);

  @override
  bool operator ==(Object other) => other is FrameArt && other.side == side;

  @override
  int get hashCode => side.hashCode;
}
