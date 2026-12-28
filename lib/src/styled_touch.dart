import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_place.dart';
import 'package:arcane_ui_flutter/src/styled_select.dart';
import 'package:arcane_ui_flutter/src/styled_shape.dart';
import 'package:arcane_ui_flutter/src/styled_stack.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart';
import 'package:flutter/rendering.dart';

/// Finds the box on top at [position], and adds it and the boxes around it.
bool hitTestStack(
  RenderStyledBox root,
  BoxHitTestResult result,
  Offset position,
) {
  if (root.place == null) return false;
  final Offset corner = root.borderBox.topLeft;
  Offset at = position - corner;
  if (root.matrix case final Matrix4 matrix) {
    final Offset? inside = _undo(matrix, at);
    if (inside == null) return false;
    at = inside;
  }
  final _Finder finder = _Finder(root, result, position);
  final RenderObject? target = finder.findStack(root, at);
  if (target == null) return false;
  RenderStyledBox.hitsForeign = target is! RenderStyledBox;
  RenderStyledBox.hitsText = result.path.any(
    (HitTestEntry entry) => entry.target is RenderEditable,
  );
  RenderObject? node = target;
  while (node != null) {
    if (node == root) {
      result.add(BoxHitTestEntry(root, position));
      return true;
    }
    if (node is RenderStyledBox) {
      final Matrix4 matrix = node.getTransformTo(root);
      final RenderStyledBox box = node;
      final Matrix4? back = Matrix4.tryInvert(
        PointerEvent.removePerspectiveTransform(matrix),
      );
      if (back != null) {
        result.addWithRawTransform(
          transform: back,
          position: position,
          hitTest: (BoxHitTestResult result, Offset at) {
            result.add(BoxHitTestEntry(box, at));
            return true;
          },
        );
      }
    }
    node = node.parent;
  }
  return true;
}

Offset? _undo(Matrix4 matrix, Offset at) {
  final Matrix4? back = Matrix4.tryInvert(matrix);
  return back == null ? null : MatrixUtils.transformPoint(back, at);
}

/// Goes through the boxes in the reverse of the order in which they paint.
class _Finder {
  _Finder(this.root, this.result, this.position);
  final RenderStyledBox root;
  final BoxHitTestResult result;
  final Offset position;

  RenderObject? findStack(RenderStyledBox box, Offset at) {
    if (clipPathOf(box)?.contains(at) == false) return null;
    final StackPlan plan = StackPlan.of(box);
    for (final RenderStyledBox child in plan.above.reversed) {
      if (_findEntry(box, at, child) case final RenderObject found) {
        return found;
      }
      // A press beside a dialog is one on the dialog, as in a browser.
      if (child.setup.isModal) return child;
    }
    if (_findInside(box, at) case final RenderObject found) return found;
    for (final RenderStyledBox child in plan.below.reversed) {
      if (_findEntry(box, at, child) case final RenderObject found) {
        return found;
      }
    }
    return _own(box, at);
  }

  RenderObject? _findEntry(
    RenderStyledBox stack,
    Offset at,
    RenderStyledBox child,
  ) {
    for (final RenderStyledBox clip in clipsBetween(stack, child)) {
      if (!clipOf(clip).contains(at - stack.offsetTo(clip))) return null;
    }
    Offset inside = at - stack.offsetTo(child);
    if (child.matrix case final Matrix4 matrix) {
      final Offset? back = _undo(matrix, inside);
      if (back == null) return null;
      inside = back;
    }
    return child.stacks
        ? findStack(child, inside)
        : _findInside(child, inside) ?? _own(child, inside);
  }

  RenderObject? _own(RenderStyledBox box, Offset at) {
    if (!_catches(box)) return null;
    if (box.inlineLines != null) return null;
    final Size size = box.place!.size;
    if (box != root && !cornersOf(box.look, Offset.zero & size).contains(at)) {
      return null;
    }
    box.isOverText = false;
    return box;
  }

  static bool _catches(RenderStyledBox box) {
    if (!box.look.text.visible || !box.look.text.catchesPointer) return false;
    if (box.isBlocked) return false;
    RenderObject? node = box;
    while (node is RenderStyledBox) {
      if (node.setup.inert) return false;
      node = node.parent;
    }
    return true;
  }

  RenderObject? _findInside(RenderStyledBox box, Offset at) {
    if (box.inlineLines case final TextLines lines) {
      return _findLines(
        lines,
        at + (box.place!.origin - box.inlineOrigin),
        box,
        box,
      );
    }
    final Fragment? fragment = box.fragment;
    if (fragment == null || box.content != null) return null;
    if (box.look.clips && !box.isPage && !clipOf(box).contains(at)) return null;
    final Offset inside = at + box.scrollOffset;
    return _findFront(fragment, inside, box) ?? _findBacks(fragment, inside);
  }

  RenderObject? _findFront(Fragment item, Offset at, RenderStyledBox holder) {
    if (item.lines case final TextLines lines) {
      final RenderObject? found = _findLines(
        lines,
        at - Offset(item.linesX, item.linesY),
        null,
        holder,
      );
      if (found != null) return found;
    }
    for (final Placed child in item.children.reversed) {
      final RenderObject? found = _findItem(
        child.fragment,
        at - Offset(child.x, child.y),
        holder,
      );
      if (found != null) return found;
    }
    return null;
  }

  RenderObject? _findItem(Fragment item, Offset at, RenderStyledBox holder) {
    switch (item.source) {
      case final RenderStyledBox box:
        if (box.isLayered) return null;
        if (isWhole(box) || box.content != null) {
          return _findInside(box, at) ?? _own(box, at);
        }
        return _findFront(item, at, box);
      case final RenderBox foreign:
        final bool found = result.addWithPaintTransform(
          transform: foreign.getTransformTo(root),
          position: position,
          hitTest: (BoxHitTestResult result, Offset at) =>
              foreign.hitTest(result, position: at),
        );
        return found ? foreign : null;
      case null:
        if (item.foldAt != null &&
            !(Offset.zero & Size(item.width, item.height)).contains(at)) {
          return null;
        }
        return _findFront(item, at, holder);
    }
  }

  RenderObject? _findBacks(Fragment item, Offset at) {
    for (final Placed child in item.children.reversed) {
      final Offset inside = at - Offset(child.x, child.y);
      switch (child.fragment.source) {
        case final RenderStyledBox box:
          if (box.isLayered || isWhole(box) || box.content != null) continue;
          final RenderObject? found =
              _findBacks(child.fragment, inside) ?? _own(box, inside);
          if (found != null) return found;
        case null:
          final RenderObject? found = _findBacks(child.fragment, inside);
          if (found != null) return found;
        case _:
      }
    }
    return null;
  }

  RenderObject? _findLines(
    TextLines lines,
    Offset at,
    RenderStyledBox? layer,
    RenderStyledBox holder,
  ) {
    for (final TextPiece text in lines.texts.reversed) {
      if (layeredAround(text.owner) != layer) continue;
      if (!text.rect.contains(at)) continue;
      final RenderStyledBox? around = RenderStyledBox.enclosingOf(text.bit.run);
      final RenderStyledBox box = around?.look.flow == Flow.contents
          ? around!
          : text.owner ?? holder;
      if (!_catches(box)) continue;
      box.isOverText = canPick(box);
      return box;
    }
    for (int i = lines.boxes.length - 1; i >= 0; i--) {
      if (layeredAround(lines.owners[i]) != layer) continue;
      final Placed child = lines.boxes[i];
      final Offset inside = at - Offset(child.x, child.y);
      RenderObject? found = _findItem(
        child.fragment,
        inside,
        lines.owners[i] ?? holder,
      );
      if (found == null) {
        if (child.fragment.source case final RenderStyledBox box
            when !box.isLayered && !isWhole(box) && box.content == null) {
          found = _findBacks(child.fragment, inside) ?? _own(box, inside);
        }
      }
      if (found != null) return found;
    }
    for (final InlinePiece piece in lines.pieces.reversed) {
      if (layeredAround(piece.box) != layer) continue;
      if (piece.rect.contains(at) && _catches(piece.box)) {
        piece.box.isOverText = false;
        return piece.box;
      }
    }
    return null;
  }
}

MouseCursor cursorOf(RenderStyledBox box) => switch (box.look.text.cursor) {
  null =>
    box.isOverText || box.setup.isField
        ? SystemMouseCursors.text
        : MouseCursor.defer,
  a.BoxCursor.normal => SystemMouseCursors.basic,
  a.BoxCursor.pointer => SystemMouseCursors.click,
  a.BoxCursor.text => SystemMouseCursors.text,
  a.BoxCursor.grab => SystemMouseCursors.grab,
  a.BoxCursor.grabbing => SystemMouseCursors.grabbing,
  a.BoxCursor.notAllowed => SystemMouseCursors.forbidden,
  a.BoxCursor.zoomIn => SystemMouseCursors.zoomIn,
  a.BoxCursor.zoomOut => SystemMouseCursors.zoomOut,
  a.BoxCursor.move => SystemMouseCursors.move,
  a.BoxCursor.crosshair => SystemMouseCursors.precise,
  a.BoxCursor.resizeColumn => SystemMouseCursors.resizeColumn,
  a.BoxCursor.resizeRow => SystemMouseCursors.resizeRow,
  a.BoxCursor.resizeFalling => SystemMouseCursors.resizeUpLeftDownRight,
  a.BoxCursor.resizeRising => SystemMouseCursors.resizeUpRightDownLeft,
};
