import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/press_target.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Sends a letter typed on a row of a list on to the search field above it.
/// [list] holds the focus of both.
KeyEventResult typeAhead(FocusNode list, KeyEvent event) {
  final HardwareKeyboard keyboard = HardwareKeyboard.instance;
  if (event is KeyUpEvent ||
      keyboard.isControlPressed ||
      keyboard.isAltPressed ||
      keyboard.isMetaPressed) {
    return KeyEventResult.ignored;
  }
  final bool erase = event.logicalKey == LogicalKeyboardKey.backspace;
  final String letter = event.character ?? '';
  if (!erase && !RegExp(r'^[^\s\p{C}]', unicode: true).hasMatch(letter)) {
    return KeyEventResult.ignored;
  }
  final EditableTextState? field = list.traversalDescendants
      .map(
        (FocusNode node) =>
            node.context?.findAncestorStateOfType<EditableTextState>(),
      )
      .nonNulls
      .firstOrNull;
  if (field == null || field.widget.focusNode.hasFocus) {
    return KeyEventResult.ignored;
  }
  final String words = field.textEditingValue.text;
  final String next = erase
      ? words.characters.skipLast(1).toString()
      : '$words$letter';
  field
    ..requestKeyboard()
    ..userUpdateTextEditingValue(
      TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      ),
      SelectionChangedCause.keyboard,
    );
  return KeyEventResult.handled;
}

/// Handles of the platform, or square ones for families without curves.
TextSelectionControls? selectionControls(BuildContext context) =>
    switch (Theme.of(context).platform) {
      TargetPlatform.android || TargetPlatform.fuchsia => _handles,
      _ => null,
    };

final TextSelectionControls _handles = _Handles();

class _Handles extends MaterialTextSelectionControls
    with TextSelectionHandleControls {
  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textHeight, [
    VoidCallback? onTap,
  ]) {
    final CaretLook caret = NativeLook.from(context).caret;
    if (caret.roundHandle) {
      return super.buildHandle(context, type, textHeight, onTap);
    }
    return SizedBox.fromSize(
      size: getHandleSize(textHeight),
      child: CustomPaint(
        painter: _SquareHandle(caret.handle, type),
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.translucent,
        ),
      ),
    );
  }
}

/// A tab that hangs from the line, flush with the selected edge.
class _SquareHandle extends CustomPainter {
  const _SquareHandle(this.ink, this.type);
  final Color ink;
  final TextSelectionHandleType type;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = size.width * .72;
    final double left = switch (type) {
      TextSelectionHandleType.left => size.width - side,
      TextSelectionHandleType.right => 0,
      TextSelectionHandleType.collapsed => (size.width - side) / 2,
    };
    canvas.drawRect(Rect.fromLTWH(left, 0, side, side), Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_SquareHandle old) => old.ink != ink || old.type != type;
}

/// The edit menu of a text field. iOS shows its own, which can paste without
/// asking for permission.
Widget editToolbar(BuildContext context, EditableTextState field) =>
    !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        SystemContextMenu.isSupportedByField(field)
    ? SystemContextMenu.editableText(editableTextState: field)
    : _themed(
        field.context,
        _Toolbar(field.contextMenuAnchors, field.contextMenuButtonItems),
      );

Widget selectionToolbar(BuildContext context, SelectableRegionState region) =>
    _themed(
      region.context,
      _Toolbar(region.contextMenuAnchors, region.contextMenuButtonItems),
    );

/// The menu lives in the root overlay, above the theme of the text.
Widget _themed(BuildContext text, Widget toolbar) => InheritedTheme.captureAll(
  text,
  toolbar,
  to: Navigator.maybeOf(text, rootNavigator: true)?.context,
);

class _Toolbar extends StatelessWidget {
  const _Toolbar(this.anchors, this.items);
  final TextSelectionToolbarAnchors anchors;
  final List<ContextMenuButtonItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final NativeLook look = NativeLook.from(context);
    final bool touch = coarsePointer(context);
    final Paper paper = look.paper(PaperKind.context);
    final MenuLook rows = look.menu(contextual: true);
    final Color ring = legible(
      look.theme.colors.focusRing,
      look.theme.colors.ink,
      <int>[paper.fill.toARGB32()],
      ratio: 3,
    );
    final List<Widget> choices = <Widget>[
      for (final ContextMenuButtonItem item in items)
        PressTarget(
          label: AdaptiveTextSelectionToolbar.getButtonLabel(context, item),
          onTap: item.onPressed,
          ring: FocusRing(
            rows.focusBorder?.color ?? ring,
            rows.corners.topLeft.x,
            0,
            width: rows.focusBorder?.width ?? 2,
          ),
          alignment: AlignmentDirectional.centerStart,
          builder: (Set<WidgetState> states) => _Choice(
            AdaptiveTextSelectionToolbar.getButtonLabel(context, item),
            rows,
            paper.ink,
            height: touch ? 44 : rows.height,
            active:
                states.ringed ||
                states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed),
          ),
        ),
    ];
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final Widget surface = hostSurface(
      context,
      PaperSurface(
        paper: paper,
        child: SingleChildScrollView(
          scrollDirection: touch ? Axis.horizontal : Axis.vertical,
          child: touch
              ? Row(mainAxisSize: MainAxisSize.min, children: choices)
              : IntrinsicWidth(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 144),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: choices,
                    ),
                  ),
                ),
        ),
      ),
    );
    if (!touch) {
      return Padding(
        padding: EdgeInsets.fromLTRB(8, safe.top + 8, 8, 8),
        child: CustomSingleChildLayout(
          delegate: DesktopTextSelectionToolbarLayoutDelegate(
            anchor: anchors.primaryAnchor - Offset(8, safe.top + 8),
          ),
          child: surface,
        ),
      );
    }
    final Offset origin = Offset(8, safe.top + 8);
    return Padding(
      padding: EdgeInsets.fromLTRB(8, safe.top + 8, 8, 8),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          anchorAbove: anchors.primaryAnchor - origin - const Offset(0, 8),
          anchorBelow:
              (anchors.secondaryAnchor ?? anchors.primaryAnchor) -
              origin +
              const Offset(0, 24),
        ),
        child: surface,
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice(
    this.label,
    this.rows,
    this.ink, {
    required this.height,
    required this.active,
  });

  final String label;
  final MenuLook rows;
  final Color ink;
  final double height;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: height, minWidth: 44),
    margin: rows.margin,
    padding: rows.padding,
    alignment: AlignmentDirectional.centerStart,
    decoration: BoxDecoration(
      color: active ? rows.pointed?.fill ?? rows.hover : null,
      borderRadius: rows.corners,
      border: active && rows.hoverBorder != BorderSide.none
          ? Border.fromBorderSide(rows.hoverBorder)
          : null,
    ),
    child: Text(
      label,
      style: rows.text.copyWith(
        color: active ? rows.pointed?.ink ?? rows.hoverInk : ink,
      ),
    ),
  );
}
