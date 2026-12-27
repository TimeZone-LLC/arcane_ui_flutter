import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/toggle_face.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

Widget styledToggle(
  BuildContext context,
  ToggleFace face,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  FocusNode? node,
  VoidCallback? press,
) {
  final bool classic = face.classic;
  final bool book = face.skin.book;
  final bool neon = face.skin.neon;
  final bool house = face.skin.arcane;
  final bool studio = face.skin.studio;
  final bool touch = coarsePointer(context);
  final double letters = controlLetters(context, theme, face.fontSize);
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final String? label = face.label;
  final Color ink = Color(face.ink);
  final bool fades =
      face.shadcn ||
      house ||
      neon ||
      studio ||
      face.brutal ||
      book ||
      face.minimal;
  // A segment fills its track, so the track grows with it under a finger. The
  // bed of Neon keys closes around what they paint. Studio paints the target.
  final bool track = studio || face.bedded && !neon;
  final double gap = face.ascii
      ? face.fontSize * .36
      : studio
      ? face.skin.controls.labelGap
      : classic || face.shadcn
      ? 6
      : 8;
  Widget end(String bracket) => ExcludeSemantics(
    child: Text(
      bracket,
      style: face.active ? null : TextStyle(color: Color(theme.colors.muted)),
    ),
  );
  final Widget button = TextButton(
    focusNode: node,
    onPressed: press,
    // Slabs, rings and the slips of a joined row reach past their own box.
    clipBehavior: neon || studio || FocusRing.outside(theme) ? Clip.none : null,
    style:
        TextButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
          overlayColor: Colors.transparent,
          // Cells on a rule grow with it, so it runs on without a break.
          minimumSize: track && touch
              ? Size(math.max(44, face.minimum), math.max(44, face.faceHeight))
              : Size(
                  face.minimal && face.grouped && touch
                      ? math.max(face.minimum, kMinInteractiveDimension)
                      : face.minimum,
                  face.faceHeight,
                ),
          padding: EdgeInsets.symmetric(
            horizontal: face.paddingX + face.borderSize,
            // Enlarged labels stay clear of the lamp.
            vertical: neon ? 7 : 0,
          ),
          tapTargetSize: track || !keepsTapRoom(context, theme)
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
          visualDensity: VisualDensity.standard,
          foregroundColor: ink,
          disabledForegroundColor: classic
              ? disabledInk(face.palette)
              : face.ascii || fades
              ? ink
              : null,
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(face.corner),
          ),
          textStyle: TextStyle(
            fontFamily: face.font,
            fontFamilyFallback: faceFallback(face.font),
            leadingDistribution: faceLeading(face.font),
            fontSize: letters,
            height: face.line,
            letterSpacing: face.tracking,
            fontWeight: FontWeight.values[face.weight ~/ 100 - 1],
          ),
          backgroundBuilder: (context, states, child) =>
              _toggleFace(context, face, theme, states, child!),
        ).copyWith(
          foregroundColor: print != null
              ? comicInk(print, ink)
              : !face.shadcn
              ? null
              : WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.hovered) ||
                          states.contains(WidgetState.pressed)
                      ? Color(face.palette.foreground)
                      : ink,
                ),
        ),
    child: WholePixels.when(
      classic,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: gap,
        children: [
          if (face.framed) end('['),
          if (face.icon case final a.ArcaneGlyph icon)
            fitGlyph(icon, face.skin.listGlyph, render),
          if (label != null)
            Flexible(child: Text(label))
          else if (face.child != null)
            Flexible(child: render(face.child!)),
          if (face.framed) end(']'),
        ],
      ),
    ),
  );
  if (!fades) return button;
  return anchored(
    theme,
    Opacity(opacity: press == null ? .6 : 1, child: button),
  );
}

Widget _toggleFace(
  BuildContext context,
  ToggleFace face,
  a.ArcaneTheme theme,
  Set<WidgetState> states,
  Widget child,
) {
  final bool book = face.skin.book;
  final bool neon = face.skin.neon;
  final bool keyed = neon || face.skin.arcane;
  final bool studio = face.skin.studio;
  final bool hover = states.contains(WidgetState.hovered);
  final bool held = states.contains(WidgetState.pressed);
  final bool enabled = !states.contains(WidgetState.disabled);
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final BorderSide edge = BorderSide(
    color: Color(
      keyed && (held || hover) ? theme.colors.focusRing : face.borderInk,
    ),
    width: face.borderSize,
  );
  final ComicTint? tint = print == null
      ? null
      : comicTint(print, states, chosen: face.active);
  final Color rest =
      tint?.fill ??
      Color(
        (keyed || studio) && held
            ? face.heldFill
            : hover
            ? face.hoverFill
            : face.fill,
      );
  final Color fill = face.shadcn && held
      ? Color.alphaBlend(heldWash(theme), rest)
      : rest;
  final Widget surface;
  if (face.classic) {
    surface = ClassicButton(
      palette: face.palette,
      fill: fill,
      down: face.active || held,
      dithered: face.active,
      enabled: enabled,
      child: child,
    );
  } else if (book) {
    surface = CustomPaint(
      painter: PaperSlip(
        fill: fill,
        line: hover ? Color(face.palette.primary) : edge.color,
        shared: face.follows ? Color(face.palette.primary) : null,
        joined: face.joined,
        held: held,
        rtl: Directionality.of(context) == TextDirection.rtl,
      ),
      child: child,
    );
  } else if (print != null) {
    surface = DecoratedBox(
      decoration: InkBox(
        fill: fill,
        line: edge.color,
        weight: held ? edge.width + 1 : edge.width,
        dots: tint?.dots ?? face.active ? ComicDots.rising : ComicDots.none,
        dot: Color(print.dot),
      ),
      child: child,
    );
  } else if (studio) {
    surface = DecoratedBox(
      decoration: FineBox(fill: fill, side: edge, radius: face.corner),
      child: child,
    );
  } else {
    final bool pressed = face.minimal && (face.active || held);
    final double rule = pressed ? 3 : face.rule;
    surface = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(face.corner),
        border: face.ascii && held
            ? Border.all(color: Color(face.palette.success), width: 2)
            : face.ascii && hover
            ? Border.all(color: Color(face.palette.secondaryForeground))
            : face.borderSize == 0
            ? null
            : crisp(
                theme,
                face.minimal && !enabled
                    ? DashedBorder(edge)
                    : Border.fromBorderSide(edge),
              ),
        boxShadow: [
          if (face.lifted)
            const BoxShadow(
              color: Color(0x0d000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
        ],
      ),
      child: neon
          ? CustomPaint(
              painter: NeonLamp(face.palette, on: face.active),
              child: child,
            )
          : rule == 0
          ? child
          : DecoratedBox(
              decoration: BoxDecoration(
                border: PixelBorder(
                  bottom: BorderSide(
                    color: Color(pressed ? face.ink : face.ruleInk),
                    width: rule,
                  ),
                ),
              ),
              child: child,
            ),
    );
  }
  if (neon) {
    return neonFocus(
      face.palette,
      surface,
      on: states.ringed,
      radius: face.corner,
    );
  }
  final Widget result = !states.ringed
      ? (print == null ? surface : comicFade(states, surface))
      : CustomPaint(
          foregroundPainter: focusMark(
            theme,
            fill: fill,
            border: edge.color,
            borderWidth: face.borderSize,
            radius: face.corner,
            width: 2,
            joined: face.minimal ? face.borderSize == 0 : studio && face.joined,
          ),
          child: surface,
        );
  if (book) {
    return Transform.translate(
      offset: Offset(0, held ? 1 : 0),
      transformHitTests: false,
      child: result,
    );
  }
  return face.shadow == 0
      ? result
      : SlabFace(
          theme: theme,
          ink: Color(face.skin.outlineInk),
          depth: face.shadow,
          hover: hover,
          held: held,
          sunk: face.sunk,
          child: result,
        );
}

/// Bed of joined Neon keys. The keys keep their tap padding, and the frame
/// closes around the part of them that is painted.
Widget styledToggleBed(BuildContext context, ToggleBed bed, Widget keys) {
  final ToggleFace face = bed.face;
  final double frame = face.bedPad + 1;
  final double line =
      MediaQuery.textScalerOf(context).scale(face.fontSize) * face.line;
  final double height = math.max(face.faceHeight, line + 14);
  final double spare = coarsePointer(context)
      ? math.max(0, (kMinInteractiveDimension - height) / 2)
      : 0;
  final double outside = math.max(0, frame - spare);
  return CustomPaint(
    painter: _BedFrame(
      fill: Color(face.palette.bed),
      edge: Color(face.palette.controlLine),
      inset: math.max(0, spare - frame),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: frame, vertical: outside),
      child: keys,
    ),
  );
}

class _BedFrame extends CustomPainter {
  const _BedFrame({
    required this.fill,
    required this.edge,
    required this.inset,
  });
  final Color fill, edge;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect shape = RRect.fromLTRBR(
      0,
      inset,
      size.width,
      size.height - inset,
      const Radius.circular(4),
    );
    canvas.drawRRect(shape, Paint()..color = fill);
    canvas.drawDRRect(shape, shape.deflate(1), Paint()..color = edge);
  }

  @override
  bool shouldRepaint(_BedFrame old) =>
      fill != old.fill || edge != old.edge || inset != old.inset;
}
