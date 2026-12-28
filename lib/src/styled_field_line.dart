import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart' show transformed;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The line of a field, which browsers never make lower than the font asks.
double fieldLine(TextLook look) => math.max(
  look.lineHeight,
  look.face.measures.height + look.face.measures.gap,
);

const double fieldCaret = 1;

TextStyle fieldStyle(TextLook look, double line) => look.face.painting(
  look.color,
  height: line / look.face.size,
  shadows: look.shadows(look.color),
);

/// Builds the editor once the look of the box around it is known.
class FieldLine extends AbstractLayoutBuilder<TextLook> {
  const FieldLine({
    required this.controller,
    required this.isArea,
    required this.placeholder,
    required this.placeholderStyle,
    required this.clearable,
    required this.showsClear,
    required this.onClear,
    required this.builder,
  });
  final TextEditingController controller;

  /// Whether the text goes on over several lines, below each other.
  final bool isArea;
  final String placeholder;
  final a.BoxStyle? placeholderStyle;
  final bool clearable, showsClear;
  final VoidCallback onClear;
  @override
  final Widget Function(BuildContext context, TextLook look) builder;

  @override
  RenderFieldLine createRenderObject(BuildContext context) =>
      RenderFieldLine(controller, placeholder, placeholderStyle, isArea: isArea)
        ..clearable = clearable
        ..showsClear = showsClear
        ..onClear = onClear;

  @override
  void updateRenderObject(BuildContext context, RenderFieldLine renderObject) =>
      renderObject
        ..controller = controller
        ..isArea = isArea
        ..placeholder = placeholder
        ..placeholderStyle = placeholderStyle
        ..clearable = clearable
        ..showsClear = showsClear
        ..onClear = onClear;
}

class RenderFieldLine extends RenderBox
    with
        RenderObjectWithChildMixin<RenderBox>,
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<TextLook, RenderBox>
    implements LookFollower {
  RenderFieldLine(
    this._controller,
    this._placeholder,
    this._placeholderStyle, {
    required bool isArea,
  }) : _isArea = isArea;

  bool _isArea;
  set isArea(bool value) {
    if (_isArea == value) return;
    _isArea = value;
    markNeedsLayout();
  }

  double _lineOf(TextLook look) => _isArea ? look.lineHeight : fieldLine(look);

  TextEditingController _controller;
  set controller(TextEditingController value) {
    if (_controller == value) return;
    if (attached) _controller.removeListener(_textChanged);
    _controller = value;
    if (attached) _controller.addListener(_textChanged);
  }

  void _textChanged() {
    if (hasSize && _clearRoom != size.width - _editorWidth) markNeedsLayout();
    markNeedsPaint();
  }

  bool _clearable = false;
  set clearable(bool value) {
    if (_clearable == value) return;
    _clearable = value;
    markNeedsLayout();
  }

  bool _showsClear = false;
  set showsClear(bool value) {
    if (_showsClear == value) return;
    _showsClear = value;
    markNeedsPaint();
  }

  VoidCallback? onClear;
  late final _ClearMark _mark = _ClearMark(this);
  bool get _marks => _showsClear && _clearRoom > 0;

  /// The text ends before the button, also while it is out of sight.
  double get _clearRoom => _clearable && _controller.text.isNotEmpty ? 10 : 0;
  double _editorWidth = 0;

  String _placeholder;
  set placeholder(String value) {
    if (_placeholder == value) return;
    _placeholder = value;
    markNeedsPaint();
  }

  a.BoxStyle? _placeholderStyle;
  set placeholderStyle(a.BoxStyle? value) {
    if (_placeholderStyle == value) return;
    _placeholderStyle = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller.addListener(_textChanged);
  }

  @override
  void detach() {
    _controller.removeListener(_textChanged);
    _mark.dispose();
    super.detach();
  }

  RenderStyledBox? get _box => RenderStyledBox.enclosingOf(this);
  TextLook get _look => _box?.look.text ?? const TextLook();

  @override
  TextLook get layoutInfo => _look;

  @override
  void followLook() => scheduleLayoutCallback();

  /// The room for twenty letters that browsers give a field.
  double get _width {
    final TypeFace face = _look.face;
    final double x = face.widthOfX;
    final double letter = math.max(x, x.roundToDouble());
    if (_isArea) return (letter * 20).ceilToDouble();
    return (letter * 19 + face.measures.ascent).ceilToDouble();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _width;
  @override
  double computeMaxIntrinsicWidth(double height) => _width;
  @override
  double computeMinIntrinsicHeight(double width) => fieldLine(_look);
  @override
  double computeMaxIntrinsicHeight(double width) => fieldLine(_look);
  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size(constraints.maxWidth, fieldLine(_look)));

  double get _baseline => _baseOf(_look);

  /// The first baseline of text in that look, from the upper edge.
  double _baseOf(TextLook look) {
    final FaceMeasures face = look.face.measures;
    return ((_lineOf(look) - face.height) / 2).floorToDouble() + face.ascent;
  }

  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) => _baseline;

  Offset _childAt = Offset.zero;

  /// The room that the editor keeps for its caret behind the text.
  static const double _caretRoom = fieldCaret + 1;

  /// A text on several lines is as high as they are, and the box around it
  /// scrolls.
  void _layArea() {
    runLayoutCallback();
    final RenderBox child = this.child!;
    final double width = constraints.hasBoundedWidth
        ? constraints.maxWidth + _caretRoom
        : math.max(
            constraints.minWidth + _caretRoom,
            child.getMaxIntrinsicWidth(double.infinity),
          );
    child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    size = constraints.constrain(Size(width - _caretRoom, child.size.height));
    _editorWidth = size.width;
    _placeChild(child);
  }

  void _placeChild(RenderBox child) {
    final double own =
        child.getDistanceToBaseline(TextBaseline.alphabetic) ?? _baseline;
    _childAt = Offset(-_look.face.tracking / 2, _baseline - own);
  }

  @override
  void performLayout() {
    if (_isArea) {
      _layArea();
      return;
    }
    size = computeDryLayout(constraints);
    _editorWidth = math.max(0, size.width - _clearRoom);
    runLayoutCallback();
    final RenderBox? child = this.child;
    if (child == null) return;
    child.layout(
      BoxConstraints(maxHeight: size.height).tighten(width: _editorWidth),
      parentUsesSize: true,
    );
    _placeChild(child);
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.translateByDouble(_childAt.dx, _childAt.dy, 0, 1);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final double reach = _box?.look.around.coarsePointer ?? false ? 28 : 12;
    if (_marks && position.dx > size.width - reach) {
      result.add(HitTestEntry<_ClearMark>(_mark));
      return true;
    }
    return result.addWithPaintOffset(
      offset: _childAt,
      position: position,
      hitTest: (BoxHitTestResult result, Offset at) =>
          child?.hitTest(result, position: at) ?? false,
    );
  }

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_controller.text.isEmpty && _placeholder.isNotEmpty) {
      _paintPlaceholder(context.canvas, offset);
    }
    if (child case final RenderBox child) {
      context.paintChild(child, offset + _childAt);
    }
    if (_marks) _mark.paint(context.canvas, offset & size, _look.color);
  }

  static TextAlign _sideOf(TextLook look) => switch (look.align) {
    a.TextAlign.center => TextAlign.center,
    a.TextAlign.end || a.TextAlign.right => TextAlign.right,
    _ => TextAlign.left,
  };

  void _paintPlaceholder(Canvas canvas, Offset offset) {
    final RenderStyledBox? box = _box;
    if (box == null) return;
    TextLook look = _look;
    double opacity = 1;
    if (_placeholderStyle case final a.BoxStyle own) {
      final a.BoxStyle style = box.resolve(own);
      look = look.under(style, box.look.around, sizes: box);
      opacity = style.opacity ?? 1;
    }
    if (!look.visible) return;
    final TextPainter painter =
        TextPainter(
          text: TextSpan(
            text: transformed(_placeholder, look.transform),
            style: fieldStyle(look, _lineOf(look)),
          ),
          textDirection: TextDirection.ltr,
          textAlign: _isArea ? _sideOf(look) : TextAlign.left,
          maxLines: _isArea ? null : 1,
        )..layout(
          minWidth: _isArea ? size.width : 0,
          maxWidth: _isArea ? size.width : double.infinity,
        );
    final double own = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final double free = math.max(0, size.width - painter.width);
    final double left = switch (_sideOf(look)) {
      TextAlign.center => free / 2,
      TextAlign.right => free,
      _ => 0,
    };
    final Rect frame = offset & size;
    canvas
      ..save()
      ..clipRect(frame);
    if (opacity < 1) {
      canvas.saveLayer(
        frame,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    painter.paint(
      canvas,
      offset + Offset(left - look.face.tracking / 2, _baseOf(look) - own),
    );
    if (opacity < 1) canvas.restore();
    canvas.restore();
    painter.dispose();
  }
}

/// The button at the end of a search field that empties it.
class _ClearMark extends MouseTrackerAnnotation implements HitTestTarget {
  _ClearMark(this._line) : super(cursor: SystemMouseCursors.basic);
  final RenderFieldLine _line;
  TapGestureRecognizer? _tap;

  void paint(Canvas canvas, Rect line, Color ink) {
    final Offset center = line.centerRight - const Offset(5.5, 0);
    final Paint paint = Paint()
      ..color = ink.withValues(alpha: ink.a * .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const Offset down = Offset(2.4, 2.4), up = Offset(2.4, -2.4);
    canvas
      ..drawLine(center - down, center + down, paint)
      ..drawLine(center - up, center + up, paint);
  }

  @override
  void handleEvent(PointerEvent event, HitTestEntry entry) {
    if (event is! PointerDownEvent || event.buttons != kPrimaryButton) return;
    (_tap ??= TapGestureRecognizer(
      debugOwner: this,
    )..onTap = () => _line.onClear?.call()).addPointer(event);
  }

  void dispose() {
    _tap?.dispose();
    _tap = null;
  }

  @override
  bool get validForMouseTracker => _line.attached;
}
