import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/control_touch.dart';
import 'package:arcane_ui_flutter/src/look.dart' show mix;
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:flutter/widgets.dart';

/// Whether [theme] is drawn with the Studio family.
bool isStudio(a.ArcaneTheme theme) =>
    theme.colors.roles != null &&
    theme.controls.buttonStyle == a.ButtonStyleId.studio;

/// Fill that a flat row or tool takes from the pointer. Null while it rests.
Color? studioWash(a.ArcaneTheme theme, Set<WidgetState> states) {
  if (states.contains(WidgetState.disabled)) return null;
  if (states.contains(WidgetState.pressed)) {
    return Color(Skin(theme).denseHeld);
  }
  return states.contains(WidgetState.hovered)
      ? Color(theme.colors.roles!.accent)
      : null;
}

/// Ink of a link under the pointer. Null while it rests.
Color? studioLinkInk(BuildContext context, a.ArcaneTheme theme) {
  if (!isStudio(theme)) return null;
  final a.ButtonFace link = theme.buttonFace(
    a.ButtonVariant.link,
    a.ButtonSize.md,
  )!;
  return switch (ControlTouch.of(context)) {
    ControlTouch(held: true) => Color(link.heldInk),
    ControlTouch(hover: true) => Color(link.hoverInk),
    _ => null,
  };
}

/// Keyboard focus lies inside the edge of a control, where neither a scroll
/// viewport nor the next row cuts it. It stands off a [fill] that would hide
/// it, unless the control is [joined] to its neighbors.
FocusRing studioRing(
  a.ArcaneTheme theme, {
  Color? fill,
  double radius = 0,
  bool joined = false,
}) {
  final int ring = theme.colors.focusRing;
  final int ground = theme.colors.background;
  final int under = fill == null
      ? ground
      : Color.alphaBlend(fill, Color(ground)).toARGB32();
  if (a.contrastRatio(ring, under) >= 3) {
    return FocusRing.inside(theme, Color(ring), radius: radius);
  }
  // The fill runs on around the line, so it reads as one shape.
  return joined
      ? FocusRing(
          focusInk(theme.colors, Color(under)),
          radius,
          1,
          width: 2,
          hairline: true,
        )
      : FocusRing.around(theme, radius: radius);
}

/// Pointer and keyboard feedback of a control without a face of its own. A
/// [bare] one leaves the answer to its child, which hears of it from
/// [ControlTouch]. [words] have no edge to lay a ring in.
Widget studioFeedback(
  a.ArcaneTheme theme,
  Set<WidgetState> states,
  Widget child, {
  required double radius,
  bool bare = false,
  bool words = false,
  bool ring = true,
}) {
  final bool enabled = !states.contains(WidgetState.disabled);
  return CustomPaint(
    foregroundPainter: !ring || !enabled || !states.ringed
        ? null
        : words
        ? FocusRing.around(theme, radius: radius)
        : studioRing(theme, radius: radius),
    child: bare || words
        ? ControlTouch(
            hover: enabled && states.contains(WidgetState.hovered),
            held: enabled && states.contains(WidgetState.pressed),
            child: child,
          )
        : DecoratedBox(
            decoration: FineBox(
              fill: studioWash(theme, states),
              radius: radius,
            ),
            child: child,
          ),
  );
}

/// A card that acts. Its paper takes the pointer, and its edge stays as it is.
Widget studioCard(
  a.ArcaneTheme theme,
  Set<WidgetState> states, {
  required Color hover,
  required double radius,
  required Widget Function(Color? tint) face,
}) {
  final a.ThemePalette p = theme.colors.roles!;
  return CustomPaint(
    foregroundPainter: states.ringed ? studioRing(theme, radius: radius) : null,
    child: face(
      states.contains(WidgetState.pressed)
          ? mix(p.foreground, hover.toARGB32(), .06)
          : states.contains(WidgetState.hovered)
          ? hover
          : null,
    ),
  );
}

/// A flat fill and its edge on whole device pixels, round corners included.
class FineBox extends Decoration {
  const FineBox({
    this.fill,
    this.side = BorderSide.none,
    this.radius = 0,
    this.corners,
  });
  final Color? fill;
  final BorderSide side;
  final double radius;

  /// Corners that differ from each other. Null rounds all of them by [radius].
  final BorderRadius? corners;

  BorderRadius get _corners => corners ?? BorderRadius.circular(radius);

  @override
  EdgeInsetsGeometry get padding => EdgeInsets.all(side.strokeInset);

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      Path()..addRRect(_corners.toRRect(rect));

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _FinePainter(this);

  @override
  bool operator ==(Object other) =>
      other is FineBox &&
      other.fill == fill &&
      other.side == side &&
      other._corners == _corners;

  @override
  int get hashCode => Object.hash(fill, side, _corners);
}

class _FinePainter extends BoxPainter {
  const _FinePainter(this.box);
  final FineBox box;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) =>
      paintFrame(
        canvas,
        offset & (configuration.size ?? Size.zero),
        corners: box._corners,
        side: box.side,
        fill: box.fill,
      );
}

/// The outline of a panel, drawn as the edge of a [FineBox] is.
class FineFrame extends EdgeArt {
  const FineFrame(this.side, this.corners);
  final BorderSide side;
  final BorderRadius corners;

  @override
  EdgeInsets get insets => EdgeInsets.all(side.strokeInset);

  /// The paper ends under the line, which may move by half a pixel.
  @override
  Path sheet(Size size) => Path()
    ..addRRect(
      corners.toRRect(Offset.zero & size).deflate(side.strokeInset / 2),
    );

  @override
  void paint(Canvas canvas, Size size, {TextDirection? textDirection}) =>
      paintFrame(canvas, Offset.zero & size, corners: corners, side: side);

  @override
  bool operator ==(Object other) =>
      other is FineFrame && other.side == side && other.corners == corners;

  @override
  int get hashCode => Object.hash(side, corners);
}
