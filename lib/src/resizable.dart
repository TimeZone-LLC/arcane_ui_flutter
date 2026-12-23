import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/resize_face.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart'
    show FocusRing, focusInk, keyboardInUse;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart' show coarsePointer;
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Widget nativeResizable(
  a.ResizableLayout layout,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme,
) {
  final face = ResizeFace.resolve(theme);
  final ComicDecoration? panel = comicPanel(theme);
  final across = layout.horizontal;
  final count = layout.sizes.length;
  return Container(
    height: layout.config.height,
    decoration: panel != null
        ? InkBox.of(panel)
        : face != null && face.brutal
        ? BoxDecoration(
            color: Color(face.colors.card),
            border: Border.all(width: face.frame, color: Color(face.edge)),
            boxShadow: [
              if (face.panelShadow case final shadow?)
                BoxShadow(
                  color: Color(shadow.color.value),
                  offset: Offset(shadow.offsetX, shadow.offsetY),
                ),
            ],
          )
        : null,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final length = across ? bounds.maxWidth : bounds.maxHeight;
        final available = length.isFinite
            ? length
            : MediaQuery.sizeOf(context).width;
        final handle = math.min(
          face?.width(layout.config) ?? layout.extent,
          available / count,
        );
        final target = math.min(
          (coarsePointer(context) ? null : face?.target) ?? layout.extent,
          available,
        );
        final content = available - handle * (count - 1);
        final sized = face?.sizedPane(layout.config);
        final space = sized == null ? content : available;
        double paneLength(int index) {
          if (sized == null) return content * layout.sizes[index] / 100;
          final fixed = math.min(
            content,
            available * layout.sizes[sized] / 100,
          );
          return index == sized ? fixed : content - fixed;
        }

        final dividers = <Widget>[];
        double offset = 0;
        for (var i = 0; i < count - 1; i++) {
          offset += paneLength(i);
          final alignment = ResizeFace.alignment(layout, i);
          final start = offset - (target - handle) * (1 + alignment) / 2;
          dividers.add(
            PositionedDirectional(
              start: across ? start : 0,
              end: across ? null : 0,
              top: across ? 0 : start,
              bottom: across ? 0 : null,
              width: across ? target : null,
              height: across ? null : target,
              child: _Divider(layout, i, target, space, face, handle, theme),
            ),
          );
          offset += handle;
        }
        return Stack(
          children: [
            Flex(
              direction: across ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, panel) in layout.config.panels.indexed) ...[
                  SizedBox(
                    width: across ? paneLength(i) : null,
                    height: across ? null : paneLength(i),
                    child: Offstage(
                      offstage: layout.sizes[i] == 0,
                      child: ExcludeFocus(
                        excluding: layout.sizes[i] == 0,
                        child: Semantics(
                          container: true,
                          explicitChildNodes: true,
                          label: layout.label(i),
                          child: SingleChildScrollView(
                            child: render(panel.child),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (i + 1 < count)
                    SizedBox(
                      width: across ? handle : null,
                      height: across ? null : handle,
                    ),
                ],
              ],
            ),
            ...dividers,
          ],
        );
      },
    ),
  );
}

class _Divider extends StatefulWidget {
  final a.ResizableLayout layout;
  final int index;
  final double extent, space;
  final ResizeFace? face;
  final double handle;
  final a.ArcaneTheme theme;
  const _Divider(
    this.layout,
    this.index,
    this.extent,
    this.space,
    this.face,
    this.handle,
    this.theme,
  );
  @override
  State<_Divider> createState() => _DividerState();
}

class _DividerState extends State<_Divider> {
  bool focused = false, hovered = false, held = false;
  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final i = widget.index;
    final face = widget.face;
    final alignment = ResizeFace.alignment(layout, i);
    final across = layout.horizontal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final (low, high) = layout.limits(i);
    final value = layout.sizes[i];
    final colors = widget.theme.colors;
    void drag(DragUpdateDetails details) {
      if (widget.space <= 0) return;
      layout.resize(
        i,
        details.primaryDelta! * 100 / widget.space * (across && rtl ? -1 : 1),
      );
    }

    final toggle = layout.collapsible(i) ? () => layout.toggle(i) : null;
    String percent(double n) => '${n.round()}%';
    return Semantics(
      label: 'Resize ${layout.label(i)}',
      value: percent(value),
      slider: true,
      increasedValue: value < high ? percent(layout.adjusted(i, 5)) : null,
      decreasedValue: value > low ? percent(layout.adjusted(i, -5)) : null,
      onIncrease: value < high ? () => layout.resize(i, 5) : null,
      onDecrease: value > low ? () => layout.resize(i, -5) : null,
      onTap: toggle,
      child: Focus(
        onFocusChange: (v) => setState(() => focused = v),
        onKeyEvent: (_, event) {
          if (event is KeyUpEvent) return KeyEventResult.ignored;
          final name = {
            LogicalKeyboardKey.arrowLeft: 'ArrowLeft',
            LogicalKeyboardKey.arrowRight: 'ArrowRight',
            LogicalKeyboardKey.arrowUp: 'ArrowUp',
            LogicalKeyboardKey.arrowDown: 'ArrowDown',
            LogicalKeyboardKey.home: 'Home',
            LogicalKeyboardKey.end: 'End',
            LogicalKeyboardKey.enter: 'Enter',
          }[event.logicalKey];
          if (name == null || (event is KeyRepeatEvent && name == 'Enter')) {
            return KeyEventResult.ignored;
          }
          return layout.keyPress(i, name, rtl: rtl)
              ? KeyEventResult.handled
              : KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: across
              ? SystemMouseCursors.resizeColumn
              : SystemMouseCursors.resizeRow,
          onEnter: (_) => setState(() => hovered = true),
          onExit: (_) => setState(() => hovered = false),
          child: Listener(
            onPointerDown: (_) => setState(() => held = true),
            onPointerUp: (_) => setState(() => held = false),
            onPointerCancel: (_) => setState(() => held = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onDoubleTap: toggle,
              onHorizontalDragUpdate: across ? drag : null,
              onVerticalDragUpdate: across ? null : drag,
              child: CustomPaint(
                foregroundPainter:
                    !focused || !keyboardInUse || face?.studio == true
                    ? null
                    : face != null && face.classic
                    ? DottedFocus(Color(face.palette.foreground))
                    : FocusRing.inside(
                        widget.theme,
                        focusInk(colors, Color(colors.background)),
                      ),
                child: Container(
                  width: across ? widget.extent : null,
                  height: across ? null : widget.extent,
                  alignment: across
                      ? AlignmentDirectional(alignment, 0)
                      : Alignment(0, alignment),
                  child: face != null
                      ? _grip(
                          face,
                          across,
                          layout.config.showGrip,
                          widget.handle,
                          hovered:
                              hovered || face.neon && focused && keyboardInUse,
                          held: held,
                          ringed: focused && keyboardInUse,
                        )
                      : _plainGrip(
                          widget.theme,
                          across,
                          layout.config.handleSize,
                          layout.config.showGrip,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Themes without a face get a rule with a thicker stretch to hold.
Widget _plainGrip(a.ArcaneTheme theme, bool across, double width, bool show) =>
    Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: across ? 1 : double.infinity,
          height: across ? double.infinity : 1,
          color: Color(theme.borderColor),
        ),
        if (show)
          Container(
            width: across ? width : 36,
            height: across ? 36 : width,
            color: Color(theme.colors.ink),
          ),
      ],
    );

/// The line between two Studio panes. The keyboard makes it [reach] past both
/// of its sides.
class _SplitLine extends CustomPainter {
  const _SplitLine(this.ink, {required this.across, required this.reach});
  final Color ink;
  final bool across;
  final double reach;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTRB(
      across ? -reach : 0,
      across ? 0 : -reach,
      size.width + (across ? reach : 0),
      size.height + (across ? 0 : reach),
    ),
    Paint()
      ..color = ink
      ..isAntiAlias = false,
  );

  @override
  bool shouldRepaint(_SplitLine old) =>
      ink != old.ink || across != old.across || reach != old.reach;
}

Widget _grip(
  ResizeFace face,
  bool across,
  bool show,
  double width, {
  required bool hovered,
  required bool held,
  required bool ringed,
}) {
  if (face.studio) {
    final a.ThemePalette p = face.colors;
    return CustomPaint(
      size: across
          ? Size(width, double.infinity)
          : Size(double.infinity, width),
      painter: _SplitLine(
        Color(
          held || ringed
              ? p.ring
              : hovered
              ? p.mutedForeground
              : face.track,
        ),
        across: across,
        reach: ringed ? 1 : 0,
      ),
    );
  }
  if (face.ticked) {
    // Three strokes cross the hairline between the panes.
    return SizedBox(
      width: across ? width : double.infinity,
      height: across ? double.infinity : width,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: across ? 1 : double.infinity,
            height: across ? double.infinity : 1,
            decoration: PixelBlock(Color(face.edge)),
          ),
          if (show)
            TickGrip(
              Color(face.tick),
              depth: face.breadth,
              axis: across ? Axis.vertical : Axis.horizontal,
            ),
        ],
      ),
    );
  }
  // The gutter of a book takes the ink of its rules while it is dragged.
  final bool lit = hovered || held;
  final bool inked = face.book && held;
  final Color ink = Color(face.colors.ring);
  final Color paper = Color(face.colors.background);
  final Color line = lit && (face.book || face.neon)
      ? ink
      : Color(face.outline);
  final BorderSide side = face.gutterEdge > 0
      ? BorderSide(color: line, width: face.gutterEdge)
      : BorderSide.none;
  final Widget dots = Flex(
    direction: across ? Axis.vertical : Axis.horizontal,
    mainAxisSize: MainAxisSize.min,
    spacing: face.spacing,
    children: [
      for (int i = 0; i < 3; i++)
        Container(
          width: 2,
          height: 2,
          decoration: BoxDecoration(
            color: inked ? paper : Color(face.dot),
            shape: face.simple || face.neon
                ? BoxShape.circle
                : BoxShape.rectangle,
          ),
        ),
    ],
  );
  // The grip lies over the lines of its gutter.
  final Widget bar = DecoratedBox(
    decoration: BoxDecoration(
      color: inked
          ? ink
          : face.book && lit
          ? paper
          : Color(face.track),
      border: across
          ? BorderDirectional(start: side, end: side)
          : Border(top: side, bottom: side),
    ),
    child: Container(
      width: across ? width : double.infinity,
      height: across ? double.infinity : width,
      alignment: Alignment.center,
      foregroundDecoration: face.classic
          ? ShapeDecoration(
              shape: PaperShape(
                art: ClassicArt(face.palette, ClassicEdge.raised),
              ),
            )
          : null,
      child: !show
          ? null
          : OverflowBox(
              maxWidth: across ? face.breadth : null,
              maxHeight: across ? null : face.breadth,
              child: Container(
                width: across ? face.breadth : face.length,
                height: across ? face.length : face.breadth,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: face.book ? null : Color(face.fill),
                  border: face.stroke == 0 || face.book
                      ? null
                      : Border.all(color: line, width: face.stroke),
                  borderRadius: BorderRadius.circular(face.corner),
                ),
                child: face.ascii
                    ? ExcludeSemantics(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '⣿',
                            style: TextStyle(
                              fontFamily: 'ArcaneMono',
                              fontFamilyFallback: faceFallback('ArcaneMono'),
                              height: 1,
                              fontSize: 16,
                              color: Color(face.dot),
                            ),
                          ),
                        ),
                      )
                    : dots,
              ),
            ),
    ),
  );
  return face.rail == 0
      ? bar
      : CustomPaint(
          painter: CellRulePainter(
            face.neon && lit ? ink : Color(face.edge),
            weight: face.rail,
            dash: face.ascii ? 7 : 0,
            gap: face.ascii ? 3 : 0,
          ),
          child: bar,
        );
}
