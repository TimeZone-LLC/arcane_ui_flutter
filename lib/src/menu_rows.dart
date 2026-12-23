import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:flutter/material.dart';

/// Inks and fill of one kind of row in a menu or a command list.
class RowInk {
  const RowInk(
    this.rows,
    this.ink, {
    this.danger,
    this.dangerFill,
    this.roving = false,
    this.chosen = false,
  });

  final MenuLook rows;
  final Color ink;
  final Color? danger, dangerFill;

  /// Whether the pointer moves focus from row to row. Hover would then leave a
  /// second row lit once the arrow keys move on.
  final bool roving;
  final bool chosen;

  bool get _picked => chosen && rows.picked != null;
  Color get _rest => _picked ? rows.pickedInk ?? ink : ink;

  /// A list opened by a finger focuses its chosen row, so focus alone lights a
  /// row for the keyboard only, or where the look asks for it.
  bool lit(Set<WidgetState> states) =>
      !states.contains(WidgetState.disabled) &&
      (states.contains(WidgetState.focused) &&
              (chosen && rows.lightsChosen || keyboardInUse) ||
          states.contains(WidgetState.hovered) && !(roving && keyboardInUse) ||
          states.contains(WidgetState.pressed));

  bool _pointed(Set<WidgetState> states) =>
      rows.pointed != null &&
      (states.contains(WidgetState.hovered) || _held(states));

  bool _held(Set<WidgetState> states) =>
      rows.held != null && states.contains(WidgetState.pressed);

  /// Type of shortcuts and descriptions, a step below the label where the face
  /// has sizes between.
  TextStyle note(Set<WidgetState> states, Color muted) {
    final double size =
        rows.noteSize ??
        a.crispSize(rows.text.fontFamily ?? '', rows.text.fontSize! * 5 / 6);
    return TextStyle(
      color: lit(states) || states.contains(WidgetState.disabled)
          ? of(states)
          : rows.noteInk ?? muted,
      fontSize: size,
      height: switch (rows.noteLine) {
        final double line => line / size,
        null => null,
      },
    );
  }

  Color of(Set<WidgetState> states) {
    if (states.contains(WidgetState.disabled)) return rows.disabledInk ?? _rest;
    final Color? danger = this.danger;
    if (!lit(states)) return danger ?? _rest;
    if (_pointed(states)) return danger ?? rows.pointed!.ink;
    if (danger == null) return rows.hoverInk;
    final int under = (dangerFill ?? rows.hover).toARGB32();
    return a.contrastRatio(danger.toARGB32(), under) >= 4.5
        ? danger
        : Color(a.PaletteGenerator.contrastingForeground(under));
  }

  ButtonStyle style(
    BuildContext context,
    double target,
    Widget Function(Set<WidgetState> states) content,
  ) => ButtonStyle(
    animationDuration: Duration.zero,
    visualDensity: VisualDensity.standard,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    enableFeedback: false,
    overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
    splashFactory: NoSplash.splashFactory,
    padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(rows.padding),
    textStyle: WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) => rows.text.copyWith(
        fontWeight: chosen ? rows.chosen : null,
        shadows: states.contains(WidgetState.disabled)
            ? rows.disabledShadows
            : null,
      ),
    ),
    foregroundColor: WidgetStateProperty.resolveWith(of),
    backgroundColor: WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) => !lit(states)
          ? Colors.transparent
          : _pointed(states)
          ? danger?.withValues(alpha: _held(states) ? .24 : .14) ??
                (_held(states) ? rows.held! : rows.pointed!.fill)
          : dangerFill ?? rows.hover,
    ),
    side: WidgetStateProperty.resolveWith(
      (Set<WidgetState> states) => switch (states) {
        _ when !lit(states) => BorderSide.none,
        _ when states.byKeyboard => rows.focusBorder ?? rows.hoverBorder,
        _ => rows.hoverBorder,
      },
    ),
    shape: WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(borderRadius: rows.corners),
    ),
    minimumSize: WidgetStatePropertyAll<Size>(
      Size(
        44,
        coarsePointer(context) ? math.max(rows.height, target) : rows.height,
      ),
    ),
    backgroundBuilder: (_, Set<WidgetState> states, Widget? child) =>
        lit(states) && rows.hoverShadow != null
        ? CustomPaint(
            painter: OuterCardShadow(rows.corners, rows.hoverShadow!, tuck: 1),
            child: child,
          )
        : _picked && !lit(states)
        ? DecoratedBox(decoration: rows.picked!, child: child)
        : child!,
    foregroundBuilder: (_, Set<WidgetState> states, _) {
      final Widget body = content(states);
      return states.contains(WidgetState.disabled) && rows.disabledOpacity < 1
          ? Opacity(opacity: rows.disabledOpacity, child: body)
          : body;
    },
  );
}
