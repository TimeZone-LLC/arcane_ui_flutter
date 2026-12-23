import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

/// Padding counts from the rules of a drawn frame, and never closes the gap.
EdgeInsets cardInsets(CardFace? face, EdgeInsets padding) =>
    face == null || !face.framed
    ? padding
    : EdgeInsets.fromLTRB(
        cellWidth / 2 + math.max(5, padding.left),
        cellHeight / 2 + math.max(6, padding.top),
        cellWidth / 2 + math.max(5, padding.right),
        cellHeight / 2 + math.max(6, padding.bottom),
      );

Widget decorateCard(CardFace face, Widget surface) {
  if (inkedCard(face)) return surface;
  if (face.framed) {
    final bool lifted = face.card?.castsShadow ?? true;
    return CellFramed(
      frame: CellFrame(
        ink: Color(face.edge),
        corner: lifted ? CellCorner.round : CellCorner.square,
        mark: lifted ? CellMark.star : null,
        shaded: lifted,
      ),
      child: surface,
    );
  }
  if (face.raised || face.etched) {
    return WholePixels.surface(
      child: CustomPaint(
        foregroundPainter: ClassicBevel(
          face.palette,
          face.raised ? ClassicEdge.raised : ClassicEdge.etched,
          inset: face.border,
        ),
        child: surface,
      ),
    );
  }
  if (face.shadows.isEmpty) return surface;
  final BorderRadius radius = BorderRadius.circular(face.radius);
  final List<BoxShadow> shadows = <BoxShadow>[
    for (final shadow in face.shadows)
      BoxShadow(
        color: Color(shadow.color.value),
        offset: Offset(shadow.offsetX, shadow.offsetY),
        blurRadius: shadow.blurRadius,
        spreadRadius: shadow.spreadRadius,
      ),
  ];
  if (face.background >>> 24 != 0xff) {
    // Keep the shadow from showing through the card.
    return shadows.fold(
      surface,
      (child, shadow) =>
          CustomPaint(painter: OuterCardShadow(radius, shadow), child: child),
    );
  }
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: radius,
      // The sheet lies on its edge, and Flutter paints the last shadow on top.
      boxShadow: face.book ? shadows.reversed.toList() : shadows,
    ),
    child: surface,
  );
}

/// A square card in an ink frame of uneven weight.
bool inkedCard(CardFace? face) =>
    face != null && face.comic && face.border > 0 && face.radius == 0;

/// Outline of the paper of a card. [side] is its frame.
OutlinedBorder cardShape(
  a.ArcaneTheme theme,
  CardFace? face,
  Color fill,
  BorderRadius corners,
  BorderSide side,
) {
  if (face != null && face.framed) return const CellField();
  if (face != null && face.brutal) {
    return PaperShape(corners: corners, side: side, slab: true);
  }
  if (face != null && face.ruled) {
    return PaperShape(
      art: RuleArt(
        head: BorderSide(color: Color(face.head), width: face.border),
        foot: BorderSide(color: Color(face.foot)),
      ),
    );
  }
  if (inkedCard(face)) {
    return PaperShape(
      art: InkArt(
        InkBox(
          fill: fill,
          line: side.color,
          weight: side.width,
          edge: ComicEdge.panel,
          radius: 0,
        ),
      ),
    );
  }
  if (face != null && face.studio && side != BorderSide.none) {
    return PaperShape(corners: corners, art: FineFrame(side, corners));
  }
  return hairlines(theme) && side != BorderSide.none
      ? PaperShape(art: FrameArt(side))
      : RoundedRectangleBorder(borderRadius: corners, side: side);
}
