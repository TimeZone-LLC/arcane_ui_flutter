/// Tools for tests that compare a page with another renderer.
library;

import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/widgets.dart' hide Flow;

/// One styled box, field, picture or drawing, or one run of text.
class PlacedBox {
  const PlacedBox(this.tag, this.id, this.text, this.rect);

  /// The name of the element in a browser, or `#text`.
  final String tag;
  final String? id;

  /// The words of a run of text.
  final String? text;

  /// The frame around it once it is turned and moved, from the upper left
  /// corner of the page. Null while it takes no part in the layout.
  final Rect? rect;

  @override
  String toString() =>
      <Object>[tag, if (id != null) '#$id', ?text, rect ?? 'hidden'].join(' ');
}

/// Everything on the styled page at or below [root], in the order of the tree.
List<PlacedBox> styledBoxesIn(Element root) {
  final RenderObject? top = root.findRenderObject();
  if (top == null) return const <PlacedBox>[];
  final List<PlacedBox> found = <PlacedBox>[];
  RenderStyledBox? page;

  void add(
    RenderBox box,
    String tag,
    bool isShown, {
    String? id,
    String? text,
  }) {
    final RenderObject origin = page ?? top;
    final Offset scrolled = page?.scrollOffset ?? Offset.zero;
    found.add(
      PlacedBox(
        tag,
        id,
        text,
        isShown
            ? MatrixUtils.transformRect(
                box.getTransformTo(origin),
                box is RenderStyledBox ? box.borderBox : Offset.zero & box.size,
              ).shift(scrolled)
            : null,
      ),
    );
  }

  void walk(RenderObject node, {required bool isShown, bool isBody = false}) {
    bool shown = isShown;
    bool holdsBody = false;
    switch (node) {
      case RenderStyledBox() when node.isPage:
        page = node;
        holdsBody = true;
      case RenderStyledBox() when node.setup.piece != null:
        return;
      case RenderStyledBox():
        shown = shown && node.place != null;
        if (!isBody) {
          add(
            node,
            node.setup.name ?? node.tag.name,
            shown && node.look.flow != Flow.contents,
            id: node.setup.id,
          );
        }
      case RenderTextRun():
        shown =
            shown &&
            (node.parent is! RenderStyledBox ||
                RenderStyledBox.placeOf(node) != null);
        add(node, '#text', shown, text: node.text);
      case _:
        if (node.parent is RenderStyledBox) {
          shown = shown && RenderStyledBox.placeOf(node) != null;
        }
    }
    node.visitChildren(
      (RenderObject child) => walk(child, isShown: shown, isBody: holdsBody),
    );
  }

  walk(top, isShown: true);
  return found;
}
