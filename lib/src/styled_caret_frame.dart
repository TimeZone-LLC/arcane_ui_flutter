import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_caret_text.dart';
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' hide Flow;

/// The box of a caret field. Unlike other fields it is as wide as a block.
class RenderCaretBox extends RenderStyledBox {
  RenderCaretBox(super.setup, {required super.vsync});

  /// Whether the text stands at the top instead of in the middle.
  bool multiline = false;

  @override
  bool get hugsContent => false;
  @override
  bool get centersContent => !multiline;
  @override
  List<Unit> get units => <Unit>[SlabUnit(_CaretSlab(this, childBoxes.single))];
}

class CaretBox extends BoxRender {
  const CaretBox({
    required this.multiline,
    required super.setup,
    required super.vsync,
    required super.children,
    super.wire,
    super.key,
  });
  final bool multiline;

  @override
  RenderCaretBox createRenderObject(BuildContext context) {
    final RenderCaretBox box = RenderCaretBox(setup, vsync: vsync)
      ..multiline = multiline;
    wire?.call(box);
    return box;
  }
}

/// Gives the text the height of its box, so that it scrolls in it.
class _CaretSlab implements Slab {
  const _CaretSlab(this._box, this.source);
  final RenderCaretBox _box;
  @override
  final RenderBox source;
  @override
  Look get look => _box.look;
  @override
  bool get isReplaced => false;
  @override
  Range get widths {
    final TypeFace face = look.text.face;
    return Range(0, (face.widthOfX * 20).ceilToDouble());
  }

  @override
  Fragment arrange(Space space) {
    final double width = math.max(0, space.fixedWidth ?? space.width);
    final double? settled = _box.multiline
        ? space.fixedHeight ?? space.height
        : null;
    final Sides rim = look.border + look.padding(width);
    final double most =
        look.length(look.style.maxHeight, null) ?? double.infinity;
    final BoxConstraints constraints = BoxConstraints(
      minWidth: width,
      maxWidth: width,
      minHeight: settled ?? 0,
      maxHeight: settled ?? math.max(0, most - rim.along),
    );
    source.layout(constraints, parentUsesSize: true);
    return Fragment(source, look, width)
      ..height = source.size.height
      ..foreignConstraints = constraints;
  }
}

/// Builds the editor once the look of the box around it is known.
class CaretFrame extends AbstractLayoutBuilder<TextLook> {
  const CaretFrame({required this.builder, super.key});
  @override
  final Widget Function(BuildContext context, TextLook look) builder;

  @override
  RenderAbstractLayoutBuilderMixin<TextLook, RenderObject> createRenderObject(
    BuildContext context,
  ) => _RenderCaretFrame();
}

class _RenderCaretFrame extends RenderBox
    with
        RenderObjectWithChildMixin<RenderBox>,
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<TextLook, RenderBox>
    implements LookFollower {
  @override
  TextLook get layoutInfo =>
      RenderStyledBox.enclosingOf(this)?.look.text ?? const TextLook();

  @override
  void followLook() => scheduleLayoutCallback();

  @override
  void performLayout() {
    runLayoutCallback();
    final RenderBox? child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(child.size);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.smallest;

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      child?.hitTest(result, position: position) ?? false;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child case final RenderBox child) context.paintChild(child, offset);
  }
}

/// The numbers beside the lines, and the dots of a [a.CaretGutter].
class CaretNumbers extends CustomPainter {
  CaretNumbers(this.gutter, this.text, this.look, this.scroll)
    : super(repaint: Listenable.merge(<Listenable>[text, scroll]));
  final a.CaretGutter gutter;
  final CaretEditing text;
  final TextLook look;
  final ScrollController scroll;

  static const double _before = 18, _after = 10, _dot = 3.5;

  /// The room for the numbers of so many lines.
  static double widthOf(int lines, TextLook look) {
    final int digits = lines < 100 ? 2 : '$lines'.length;
    final TextPainter painter = TextPainter(
      text: TextSpan(text: '0' * digits, style: _style(look, look.color)),
      textDirection: TextDirection.ltr,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return (_before + width + _after).ceilToDouble();
  }

  static TextStyle _style(TextLook look, Color ink) => look.face.painting(
    ink,
    height: caretLine(look) / look.face.size,
    features: const <FontFeature>[FontFeature.tabularFigures()],
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(
        Offset.zero & size,
        Paint()..color = inkOf(gutter.ground, look.color),
      );
    final TextPainter number = TextPainter(textDirection: TextDirection.ltr);
    final double pitch = caretLine(look);
    final double from = scroll.hasClients ? scroll.offset : 0;
    final a.CaretPaint paint = text.paint;
    final int active = paint.lineAt(text.caret.caret);
    final int first = math.max(0, (from / pitch).floor());
    for (int line = first; line < paint.lines; line++) {
      final double top = line * pitch - from;
      if (top > size.height) break;
      number
        ..text = TextSpan(
          text: '${line + 1}',
          style: _style(
            look,
            inkOf(line == active ? gutter.active : gutter.ink, look.color),
          ),
        )
        ..layout()
        ..paint(canvas, Offset(size.width - _after - number.width, top));
      if (gutter.flags[line] case final a.Color flag) {
        canvas.drawCircle(
          Offset(6 + _dot, top + pitch / 2),
          _dot,
          Paint()..color = inkOf(flag, look.color),
        );
      }
    }
    number.dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(CaretNumbers old) =>
      gutter != old.gutter || look != old.look || text != old.text;
}
