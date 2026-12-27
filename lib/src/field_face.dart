import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart'
    show FocusRing, focusMark, keyboardInUse;
import 'package:arcane_ui_flutter/src/feedback.dart' show FieldTarget;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/book_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/neon_code.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/rules.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show FineBox;
import 'package:arcane_ui_flutter/src/text_chrome.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;

/// Decoration without any of the frames a host may set for its own fields.
const InputDecoration bareInput = InputDecoration(
  isDense: true,
  filled: false,
  hoverColor: Colors.transparent,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  contentPadding: EdgeInsets.zero,
  visualDensity: VisualDensity.standard,
  constraints: BoxConstraints(),
);

extension FieldText on a.FieldFace {
  TextStyle get textStyle => TextStyle(
    color: Color(ink),
    fontFamily: font,
    fontFamilyFallback: faceFallback(font),
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    fontSize: fontSize,
    height: lineHeight / fontSize,
    leadingDistribution: ascii
        ? TextLeadingDistribution.even
        : faceLeading(font),
    letterSpacing: 0,
    fontFeatures: book
        ? const <FontFeature>[FontFeature.liningFigures()]
        : null,
  );
}

/// Type, metrics and colors of one field. [face] is null in high contrast.
class FieldSkin {
  FieldSkin(
    this.theme,
    this.size, {
    this.multiline = false,
    this.select = false,
    this.touch = false,
    bool scenePicker = false,
    a.FieldLabelMetrics? labelMetrics,
  }) : face = theme.fieldFace(
         size,
         multiline: multiline,
         select: select,
         scenePicker: scenePicker,
         labelMetrics: labelMetrics,
       );

  final a.ArcaneTheme theme;
  final a.ButtonSize size;
  final a.FieldFace? face;
  final bool multiline, select;

  /// Grows the frame to a target for fingers.
  final bool touch;

  a.ControlConfig get _controls => theme.controls;
  a.Palette get _colors => theme.colors;
  bool get ascii => face?.ascii ?? false;
  bool get classic => face?.classic ?? false;
  bool get book => face?.book ?? false;
  bool get quiet => face?.shadcn ?? false;
  bool get neon => face?.neon ?? false;
  bool get comic => face?.comic ?? false;
  bool get brutal => face?.brutal ?? false;
  bool get ruled => face?.ruled ?? false;
  bool get arcane => face?.arcane ?? false;
  bool get studio => face?.studio ?? false;

  Color get ink => Color(face?.ink ?? _colors.ink);
  Color get fill => Color(face?.fill ?? _colors.background);

  /// Behind a value that can be read but not changed. A character frame says
  /// so with its mark.
  Color? get locked => face == null || ascii
      ? null
      : Color(
          classic
              ? face!.palette.card
              : studio
              ? face!.palette.secondaryContainer
              : face!.palette.muted,
        );
  double get radius => face?.radius ?? theme.radius;
  double get borderWidth => face?.borderWidth ?? 1;
  Iterable<int> get _grounds => <int>[
    _colors.background,
    face?.palette.card ?? _colors.surface,
  ];

  Color get edge => face == null
      ? legible(theme.borderColor, _colors.ink, _grounds, ratio: 3)
      : Color(face!.border);
  Color get focusEdge => Color(face?.focusBorder ?? _colors.focusRing);

  /// Hint inside the field.
  Color get hint => face == null
      ? Color(_colors.muted)
      : legible(face!.hint, face!.ink, <int>[
          if (face!.fill >>> 24 == 0xff) face!.fill else _colors.background,
        ]);

  /// Help below the field, which stands on the page.
  Color get help => classic
      ? ink
      : legible(face?.hint ?? _colors.muted, _colors.ink, _grounds);
  Color get alert => legible(
    comic
        ? a.ComicPrint(face!.palette).alarm
        : _colors.fill(a.ButtonVariant.destructive),
    _colors.ink,
    _grounds,
  );

  TextStyle get text => switch (face) {
    null => TextStyle(
      color: ink,
      fontFamilyFallback: faceFallback(theme.font),
      fontSize: _controls.fontSize,
      height: multiline ? 1.5 : 1.25,
      letterSpacing: 0,
    ),
    final a.FieldFace f when f.studio && touch => f.textStyle.copyWith(
      fontSize: fingerLetters,
      height: math.max(f.lineHeight, 20) / fingerLetters,
    ),
    final a.FieldFace f => f.textStyle,
  };

  /// The words of an empty field.
  TextStyle get placeholder => text.copyWith(
    color: hint,
    fontWeight: face == null
        ? null
        : FontWeight.values[face!.hintWeight ~/ 100 - 1],
  );

  /// The value. A character frame that is off says so by its dashes and a
  /// Win95 well turns grey, so their words change color instead of fading.
  TextStyle value({required bool enabled}) => enabled
      ? text
      : ascii
      ? text.copyWith(color: Color(_colors.muted))
      : classic
      ? text.copyWith(color: disabledInk(face!.palette))
      : text;

  TextStyle get caption {
    final a.FieldFace? f = face;
    if (f == null) {
      return TextStyle(
        color: theme.surfaceStyle == a.SurfaceStyle.plain
            ? Color(_colors.muted)
            : ink,
        fontFamilyFallback: faceFallback(theme.font),
        fontSize: _controls.fontSize,
        letterSpacing: 0,
      );
    }
    return TextStyle(
      fontFamily: f.labelFont,
      fontFamilyFallback: faceFallback(f.labelFont),
      leadingDistribution: faceLeading(f.labelFont),
      color: ink,
      fontSize: f.labelSize,
      fontWeight: FontWeight.values[f.labelWeight ~/ 100 - 1],
      height: f.labelLineHeight / f.labelSize,
      letterSpacing: f.labelTracking,
    );
  }

  double get captionGap => face?.labelGap ?? _controls.labelGap;

  TextStyle get note => text.copyWith(
    fontFamily: ruled ? theme.typefaces.sans : null,
    fontFamilyFallback: ruled ? faceFallback(theme.typefaces.sans) : null,
    fontSize: face?.descriptionSize ?? 14,
    height: classic
        ? 16 / 14
        : studio
        ? 16 / 12
        : book || quiet
        ? 1.5
        : 1.4,
    fontStyle: book ? FontStyle.italic : null,
    fontWeight: face == null
        ? null
        : FontWeight.values[face!.descriptionWeight ~/ 100 - 1],
  );

  double get height {
    if (multiline) return 0;
    final double base = face?.height ?? theme.controlHeight(size);
    return touch ? math.max(44, base) : base;
  }

  EdgeInsets get padding {
    final a.FieldFace? f = face;
    final double line = text.fontSize! * text.height!;
    if (f == null) {
      return EdgeInsets.symmetric(
        horizontal: _controls.paddingX,
        vertical: multiline ? 10 : math.max(0, (height - line) / 2),
      );
    }
    return EdgeInsets.symmetric(
      horizontal: f.paddingX + f.borderWidth,
      vertical: multiline
          ? f.paddingY + f.borderWidth
          : math.max(
              0,
              (height - (f.select ? math.max(24.0, line) : line)) / 2,
            ),
    );
  }

  /// Room around the value and the mark of a list. In Win95 and Neon the mark
  /// fills the end of the field.
  EdgeInsetsGeometry get selectPadding => classic
      ? const EdgeInsetsDirectional.fromSTEB(6, 2, 2, 2)
      : neon
      ? EdgeInsetsDirectional.fromSTEB(
          face!.paddingX + borderWidth,
          borderWidth,
          borderWidth,
          borderWidth,
        )
      : padding;

  Widget selectIcon({required bool enabled}) {
    final a.FieldFace? f = face;
    if (f != null && f.ascii) {
      return ExcludeSemantics(
        child: Text(
          '⌄',
          style: text.copyWith(height: 1, color: Color(_colors.muted)),
        ),
      );
    }
    if (f != null && f.classic) {
      return ClassicDrop(f.palette, height - 4, enabled: enabled);
    }
    if (f != null && f.neon) {
      return pickerCell(
        f,
        LucideMark(
          a.ArcaneIcon.chevronDown(),
          size: 16,
          color: Color(f.palette.ring),
        ),
        height,
      );
    }
    return LucideMark(
      a.ArcaneIcon.chevronDown(),
      size: 16,
      color: f == null
          ? Color(_colors.muted)
          : Color(
              f.comic || f.brutal || f.ruled
                  ? f.ink
                  : f.palette.mutedForeground,
            ),
    );
  }

  /// The drawn frame of a character field. What opens a list keeps only its
  /// two ends.
  CellFrame cells({
    required bool enabled,
    required bool active,
    required bool hover,
    required bool invalid,
    required bool readOnly,
    bool ticked = true,
  }) => CellFrame(
    ink: !enabled
        ? Color(_colors.muted)
        : invalid
        ? alert
        : active
        ? Color(face!.palette.secondaryForeground)
        : hover
        ? ink
        : Color(select ? face!.palette.primary : _colors.muted),
    corner: CellCorner.square,
    rule: !enabled
        ? CellRule.dashed
        : active
        ? CellRule.twin
        : CellRule.single,
    mark: !enabled
        ? (select ? null : CellMark.cross)
        : invalid
        ? CellMark.alert
        : active || select
        ? null
        : readOnly
        ? CellMark.equal
        : ticked
        ? CellMark.tick
        : null,
    ends: select,
  );

  InputDecoration decoration(
    a.TextInput input,
    Widget Function(a.Widget) render, {
    required String? name,
  }) {
    final EdgeInsets room = padding;
    // The decorator adds 4px beside an icon.
    final double gap = studio
        ? 3
        : quiet
        ? 4
        : 8;
    // The target of an Arcane button already has room around its face.
    final bool inside = (arcane || studio) && input.suffix is a.Button;
    Widget affix(a.Widget value) {
      final Color? tint =
          quiet && value is! a.Button ||
              studio && value is! a.Button && value is! a.ArcaneGlyph
          ? hint
          : ascii && input.disabled
          ? Color(_colors.muted)
          : null;
      final Widget child = render(
        (quiet || studio) &&
                value is a.ArcaneGlyph &&
                value.size == a.IconSize.md
            ? value.sized(a.IconSize.sm)
            : value,
      );
      return tint == null
          ? child
          : DefaultTextStyle.merge(
              style: TextStyle(color: tint),
              child: child,
            );
    }

    // A bare field shows its label where the others show an example.
    final String? words =
        input.placeholder ?? (input.borderless ? input.label : null);
    final bool said = words != null && words == name;
    return bareInput.copyWith(
      hintText: said ? null : words,
      hintStyle: placeholder,
      hint: said
          ? _SilentHint(
              words,
              placeholder,
              lines: input is a.TextArea ? input.rows : 1,
            )
          : null,
      prefixIcon: input.prefix == null
          ? null
          : Padding(
              padding: EdgeInsetsDirectional.only(start: room.left, end: gap),
              child: affix(input.prefix!),
            ),
      suffixIcon: switch (input.suffix) {
        null => null,
        a.Button(
          icon: final a.ArcaneGlyph icon?,
          label: null,
          :final String? accessibleName,
          :final bool enabled,
          :final VoidCallback? onPressed,
        )
            when classic && icon.name == a.ArcaneIcon.x().name =>
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, end: 2),
            child: Builder(
              builder: (BuildContext context) => ClassicClear(
                face!.palette,
                height,
                label: accessibleName ?? 'Clear',
                onPressed: FieldTarget.clearing(
                  context,
                  enabled ? onPressed : null,
                ),
              ),
            ),
          ),
        final a.Widget suffix => Padding(
          // A button keeps an even margin to the frame.
          padding: EdgeInsetsDirectional.only(
            start: gap,
            end: suffix is! a.Button
                ? room.right
                : studio
                ? (touch ? 0 : 2)
                : inside
                ? 0
                : book
                ? 3
                : quiet
                ? 2
                : room.right,
          ),
          child: affix(suffix),
        ),
      },
      prefixIconConstraints: const BoxConstraints(),
      suffixIconConstraints: BoxConstraints(
        maxHeight: inside ? height : double.infinity,
      ),
      contentPadding: room,
      constraints: BoxConstraints(minHeight: height),
    );
  }
}

/// The platform editor with the caret, handles and edit menu of the theme.
/// Labels, frames and notes come from [StyledField].
Widget arcaneEditor(
  BuildContext context, {
  required TextEditingController controller,
  required FocusNode? focusNode,
  required TextStyle style,
  required InputDecoration decoration,
  Key? key,
  bool enabled = true,
  bool readOnly = false,
  bool autofocus = false,
  bool obscureText = false,
  bool autocorrect = false,
  bool enableSuggestions = true,
  Iterable<String>? autofillHints,
  List<TextInputFormatter>? inputFormatters,
  TextInputType? keyboardType,
  TextInputAction? textInputAction,
  TextAlign textAlign = TextAlign.start,
  TextAlignVertical? textAlignVertical,
  int? minLines,
  int? maxLines = 1,
  ValueChanged<String>? onChanged,
  ValueChanged<String>? onSubmitted,
  VoidCallback? onEditingComplete,
  GestureTapCallback? onTap,
}) {
  final CaretLook caret = NativeLook.from(context).caret;
  final TextField editor = TextField(
    key: key,
    controller: controller,
    focusNode: focusNode,
    style: style,
    decoration: decoration,
    enabled: enabled,
    readOnly: readOnly,
    autofocus: autofocus,
    obscureText: obscureText,
    autocorrect: autocorrect,
    enableSuggestions: enableSuggestions,
    autofillHints: autofillHints,
    inputFormatters: inputFormatters,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    textAlign: textAlign,
    textAlignVertical: textAlignVertical,
    minLines: minLines,
    maxLines: maxLines,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    onEditingComplete: onEditingComplete,
    onTap: onTap,
    cursorColor: caret.caret,
    cursorErrorColor: caret.caret,
    cursorWidth: caret.width,
    cursorRadius: caret.radius,
    selectionControls: selectionControls(context),
    contextMenuBuilder: editToolbar,
  );
  return caret.marked == null
      ? editor
      : DefaultSelectionStyle.merge(
          selectionColor: caret.marked,
          child: editor,
        );
}

/// Text of a field whose marked words take the ink of the selection. The
/// platform only paints behind them, and only while the field has the focus.
class MarkedText extends TextEditingController {
  MarkedText(this.focus, {super.text});
  final FocusNode Function() focus;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) {
    final Color? ink = NativeLook.from(context).caret.markedInk;
    if (ink == null ||
        !selection.isValid ||
        selection.isCollapsed ||
        !focus().hasFocus) {
      return super.buildTextSpan(
        context: context,
        withComposing: withComposing,
        style: style,
      );
    }
    return TextSpan(
      style: style,
      children: <TextSpan>[
        TextSpan(text: selection.textBefore(text)),
        TextSpan(
          text: selection.textInside(text),
          style: TextStyle(color: ink),
        ),
        TextSpan(text: selection.textAfter(text)),
      ],
    );
  }
}

/// Help or error below a control.
class FieldNote extends StatelessWidget {
  const FieldNote(this.skin, this.message, {this.error = false, super.key});
  final FieldSkin skin;
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: error,
    child: WholePixels.words(
      Text(
        message,
        style: skin.note.copyWith(color: error ? skin.alert : skin.help),
      ),
    ),
  );
}

/// Sent by the list of a field when it opens or closes.
class FieldListShown extends Notification {
  const FieldListShown({required this.shown});
  final bool shown;
}

/// A fixed label and independently painted edges leave the platform editor,
/// selection handles and dropdown traversal in charge of input.
class StyledField extends StatefulWidget {
  const StyledField({
    required this.skin,
    required this.enabled,
    required this.child,
    this.label,
    this.helper,
    this.error,
    this.invalid = false,
    this.readOnly = false,
    this.expanded = false,
    this.ticked = true,
    this.hug = false,
    this.fillColor,
    this.edgeColor,
    this.focusLabel,
    this.beside,
    this.marksFocus = true,
    this.framed = true,
    this.code,
    super.key,
  });

  /// Whether the field draws one frame around [child].
  final bool framed;

  /// Draws a window for each digit instead of one frame.
  final NeonCode? code;

  /// Puts more controls into the row of the frame.
  final Widget Function(Widget frame)? beside;
  final FieldSkin skin;
  final Color? fillColor, edgeColor;
  final bool enabled, invalid, readOnly;

  /// The list or calendar of this field is open.
  final bool expanded;

  /// Marks where text starts. The digits of a code have rules of their own.
  final bool ticked;

  /// As wide as its content instead of its column.
  final bool hug;
  final String? label, helper, error;
  final VoidCallback? focusLabel;

  /// Whether the frame marks the focus. A combo box marks its value instead.
  final bool marksFocus;
  final Widget child;

  @override
  State<StyledField> createState() => _StyledFieldState();
}

class _StyledFieldState extends State<StyledField> {
  bool hover = false, held = false, focus = false, listed = false;

  /// Whether a pointer put the focus here, and not a dialog that opened.
  bool tapped = false;

  bool get _open => widget.enabled && (widget.expanded || listed);

  bool _shown(FieldListShown note) {
    setState(() => listed = note.shown);
    return true;
  }

  void _focused(bool value) => setState(() {
    focus = value;
    // The list of a field takes the focus and gives it back.
    if (!value && !_open) tapped = false;
  });

  void _named() {
    tapped = true;
    widget.focusLabel!();
  }

  /// How far the text of a ruled sheet is scrolled.
  double scrolled = 0;

  bool _follow(ScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical &&
        notification.metrics.pixels != scrolled) {
      setState(() => scrolled = notification.metrics.pixels);
    }
    return false;
  }

  Widget _sized(Widget frame) => switch (widget.code) {
    null => frame,
    final NeonCode code => Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: SizedBox(
        width: code.width,
        height: widget.skin.touch ? math.max(44, code.height) : code.height,
        child: frame,
      ),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final FieldSkin skin = widget.skin;
    final a.FieldFace? face = skin.face;
    final bool enabled = widget.enabled;
    final bool ruled = skin.ruled;
    final bool open = _open;
    // Two themes light a field until its list closes.
    final bool focused = enabled && focus || (ruled || skin.neon) && open;
    final bool invalid = widget.invalid || widget.error != null;
    // Others only keep the color of the focus on the edge of an open field.
    final bool lit =
        open && (skin.studio || skin.quiet || skin.arcane && widget.expanded);
    final bool pointed = hover && enabled && !focused && !lit;
    // The button of a list colors its edge for a pointer and wears a ring for
    // the keyboard.
    final bool ringless =
        skin.select &&
        !keyboardInUse &&
        (skin.studio || tapped && (skin.arcane || skin.comic || skin.book));
    final double offset =
        (focused ? face?.focusShadowOffset : face?.shadowOffset) ?? 0;
    final BorderRadius radius = BorderRadius.circular(skin.radius);
    final BoxShadow? shadow = skin.quiet
        ? const BoxShadow(
            color: Color(0x0d000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          )
        : offset > 0
        ? BoxShadow(
            color: Color(face!.shadowColor),
            offset: Offset(offset, offset),
          )
        : null;
    Color edge = invalid
        ? skin.alert
        : focused || lit
        ? skin.focusEdge
        : widget.edgeColor ?? skin.edge;
    if (pointed && !ruled) {
      edge = invalid
          ? (skin.neon ? Color.lerp(edge, skin.ink, .35)! : edge)
          : skin.neon || skin.arcane
          ? skin.focusEdge
          : skin.studio
          ? Color(face!.palette.mutedForeground)
          : Color.lerp(edge, skin.ink, .4)!;
    }
    final Color fill =
        widget.fillColor ??
        (widget.readOnly && enabled ? skin.locked : null) ??
        skin.fill;
    // Only a list answers to the press itself.
    final bool pressed = enabled && held && skin.select;
    final Color? tint = switch (a.ComicPrint.of(skin.theme)) {
      final a.ComicPrint print
          when (pointed || pressed || enabled && widget.expanded) &&
              !widget.readOnly =>
        Color(print.hover),
      _ => null,
    };
    final Color? ground = !widget.framed || widget.code != null
        ? null
        : ruled && widget.readOnly
        ? Color(focused ? face!.palette.muted : 0)
        : ruled && pointed
        ? Color(face!.palette.accent)
        : enabled || !skin.classic
        ? tint ?? fill
        : Color(face!.palette.card);
    final String? message = widget.error ?? widget.helper;
    Widget row({required Widget child}) =>
        Flexible(child: widget.beside?.call(child) ?? child);
    final Widget editor = skin.book && skin.multiline
        ? NotificationListener<ScrollNotification>(
            onNotification: _follow,
            child: CustomPaint(
              painter: RuledSheet(
                Color(face!.palette.border),
                top: skin.padding.top,
                line:
                    MediaQuery.textScalerOf(context).scale(face.fontSize) *
                    face.lineHeight /
                    face.fontSize,
                scrolled: scrolled,
              ),
              child: widget.child,
            ),
          )
        : widget.child;
    final Widget surface = DecoratedBox(
      decoration: skin.studio
          ? FineBox(fill: ground, radius: skin.radius)
          : BoxDecoration(
              borderRadius: radius,
              color: ground,
              // Keeps the fill from showing between frame and slab.
              border: skin.brutal ? Border.all(color: edge) : null,
            ),
      child: Semantics(
        label: widget.label,
        child: NotificationListener<FieldListShown>(
          onNotification: _shown,
          child: Listener(
            onPointerDown: (_) => setState(() => held = tapped = true),
            onPointerUp: (_) => setState(() => held = false),
            onPointerCancel: (_) => setState(() => held = false),
            child: GrownMarks(child: editor),
          ),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: widget.hug || widget.beside != null
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      spacing: skin.captionGap,
      children: <Widget>[
        if (widget.label case final String label)
          ExcludeSemantics(
            child: GestureDetector(
              onTap: enabled && widget.focusLabel != null ? _named : null,
              child: WholePixels.words(Text(label, style: skin.caption)),
            ),
          ),
        row(
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onFocusChange: _focused,
            child: MouseRegion(
              opaque: false,
              onEnter: (_) => setState(() => hover = true),
              onExit: (_) => setState(() => hover = false),
              child: anchored(
                skin.theme,
                _sized(
                  Opacity(
                    opacity: enabled || skin.ascii || skin.classic ? 1 : .55,
                    child: ruled
                        ? RuledFrame(
                            ink: edge,
                            tick: face!.tick,
                            weight: invalid ? 2 : 1,
                            open: focused && !widget.readOnly,
                            stroke: !enabled
                                ? RuleStroke.dotted
                                : widget.readOnly
                                ? RuleStroke.double
                                : RuleStroke.solid,
                            duration: skin.theme.transitions.fast.duration,
                            child: surface,
                          )
                        : CustomPaint(
                            painter: widget.code != null
                                ? CodeWindows(
                                    widget.code!,
                                    fill: fill,
                                    picked: NativeLook.from(context)
                                        .caret
                                        .selection,
                                    edge: edge,
                                    invalid: invalid,
                                    focused: focused,
                                  )
                                : shadow == null
                                ? null
                                : OuterCardShadow(
                                    radius,
                                    shadow,
                                    tuck: skin.brutal ? 1 : 0,
                                  ),
                            foregroundPainter:
                                !widget.framed || widget.code != null
                                ? null
                                : skin.ascii
                                ? CellFramePainter(
                                    textDirection: Directionality.of(context),
                                    skin.cells(
                                      enabled: enabled,
                                      active:
                                          enabled &&
                                          (focused ||
                                              widget.expanded ||
                                              listed ||
                                              held),
                                      hover: hover,
                                      invalid: invalid,
                                      readOnly: widget.readOnly,
                                      ticked: widget.ticked,
                                    ),
                                  )
                                : _FieldEdges(
                                    skin,
                                    edge,
                                    focused && widget.marksFocus && !ringless,
                                    invalid,
                                    pressed,
                                  ),
                            child: surface,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (message != null)
          FieldNote(skin, message, error: widget.error != null),
      ],
    );
  }
}

class _FieldEdges extends CustomPainter {
  const _FieldEdges(
    this.skin,
    this.edge,
    this.focused,
    this.invalid,
    this.held,
  );
  final FieldSkin skin;
  final Color edge;
  final bool focused, invalid, held;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    final a.FieldFace? face = skin.face;
    if (face != null && face.classic) {
      if (invalid) {
        canvas.drawRect(
          bounds.deflate(1),
          pixelPaint(edge.toARGB32())
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      } else {
        paintClassicEdge(canvas, bounds, face.palette, ClassicEdge.well);
      }
      if (focused) DottedFocus(skin.ink, inset: 3).paint(canvas, size);
      return;
    }
    if (face != null && face.comic) {
      InkBox(
        fill: Colors.transparent,
        line: edge,
        weight: skin.borderWidth + (held ? 2 : 0) + (invalid ? 1 : 0),
        radius: skin.radius,
      ).paintLine(canvas, size);
      if (focused) {
        focusMark(
          skin.theme,
          fill: Colors.transparent,
          radius: skin.radius,
        ).paint(canvas, size);
      }
      return;
    }
    if (skin.studio) {
      final BorderRadius corners = BorderRadius.circular(skin.radius);
      paintFrame(
        canvas,
        bounds,
        corners: corners,
        side: BorderSide(
          color: edge,
          width: focused || invalid ? 2 : skin.borderWidth,
        ),
      );
      if (focused && invalid) {
        FocusRing.around(skin.theme, radius: skin.radius).paint(canvas, size);
      }
      return;
    }
    final bool halo = skin.quiet;
    // An invalid Shadcn field keeps its red edge and doubles it for focus.
    final double line = invalid && (!halo || focused)
        ? math.max(2, skin.borderWidth)
        : skin.borderWidth;
    final RRect shape = BorderRadius.circular(skin.radius).toRRect(bounds);
    final Paint pen = Paint()..style = PaintingStyle.stroke;
    canvas.drawRRect(
      shape.deflate(line / 2),
      pen
        ..strokeWidth = line
        ..color = edge,
    );
    if (face != null && face.baseRule > line) {
      canvas.drawRect(
        Rect.fromLTRB(0, size.height - face.baseRule, size.width, size.height),
        Paint()..color = edge,
      );
    }
    if (halo) {
      if (!focused && !invalid) return;
      canvas.drawRRect(
        shape.inflate(1.5),
        pen
          ..strokeWidth = 3
          ..color = (invalid ? edge : Color(face!.ring)).withValues(
            alpha: focused ? .5 : .24,
          ),
      );
      return;
    }
    if (!focused) return;
    if (face != null && face.neon) {
      NeonRing(
        invalid ? edge : Color(face.ring),
        radius: skin.radius,
        gap: 0,
      ).paint(canvas, size);
      return;
    }
    final double width = skin.brutal ? 3 : 2;
    final Color ring = legible(
      face?.ring ?? skin.theme.colors.focusRing,
      skin.theme.colors.ink,
      skin._grounds,
      ratio: 3,
    );
    canvas.drawRRect(
      growShape(shape, width / 2 + (face == null ? 0 : 2)),
      pen
        ..strokeWidth = width
        ..color = ring,
    );
  }

  @override
  bool shouldRepaint(_FieldEdges old) =>
      old.skin.theme != skin.theme ||
      old.skin.size != skin.size ||
      old.edge != edge ||
      old.focused != focused ||
      old.invalid != invalid ||
      old.held != held;
}

/// The button at the end of a combo box.
class ClassicDrop extends StatelessWidget {
  const ClassicDrop(
    this.palette,
    this.height, {
    this.enabled = true,
    super.key,
  });
  final a.ThemePalette palette;
  final double height;
  final bool enabled;

  static double width(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) +
      (coarsePointer(context) ? 12 : 1);

  /// How many times over a sign of this button draws its pixels.
  static int zoom(BuildContext context) =>
      PixelIcon.zoom(MediaQuery.textScalerOf(context).scale(16));

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width(context), height),
    painter: ArrowButton(
      palette,
      AxisDirection.down,
      enabled: enabled,
      steps: 4 * zoom(context),
    ),
  );
}

/// The raised cross that empties a Win95 field, inside its well.
class ClassicClear extends StatefulWidget {
  const ClassicClear(
    this.palette,
    this.height, {
    required this.label,
    required this.onPressed,
    super.key,
  });
  final a.ThemePalette palette;

  /// Height of the whole field.
  final double height;
  final String label;
  final VoidCallback? onPressed;

  @override
  State<ClassicClear> createState() => _ClassicClearState();
}

class _ClassicClearState extends State<ClassicClear> {
  bool _held = false;

  Widget _face(BuildContext context) {
    final a.ThemePalette palette = widget.palette;
    final bool enabled = widget.onPressed != null;
    final Color ink = enabled
        ? Color(palette.foreground)
        : disabledInk(palette);
    return CustomPaint(
      painter: ArrowButton(palette, null, held: _held),
      foregroundPainter: enabled && Focus.of(context).hasFocus
          ? DottedFocus(ink, inset: 3)
          : null,
      child: Container(
        width: ClassicDrop.width(context),
        height: widget.height - 4,
        alignment: Alignment.center,
        padding: _held ? const EdgeInsets.only(left: 2, top: 2) : null,
        child: PixelSignMark(
          PixelSign.close,
          ink,
          zoom: ClassicDrop.zoom(context),
          cut: enabled ? null : engraved(palette).shadows!.single.color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    button: true,
    enabled: widget.onPressed != null,
    child: InkWell(
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      onTap: widget.onPressed,
      onHighlightChanged: (bool held) => setState(() => _held = held),
      child: Container(
        width: coarsePointer(context) ? 44 : null,
        height: widget.height,
        alignment: AlignmentDirectional.centerEnd,
        child: Builder(builder: _face),
      ),
    ),
  );
}

/// The mark of a Neon picker has a cell of its own behind a hairline.
Widget pickerCell(a.FieldFace f, Widget mark, double height) => Container(
  width: 40,
  height: height - 2 * f.borderWidth,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    border: BorderDirectional(
      start: BorderSide(color: Color(f.palette.border)),
    ),
  ),
  child: mark,
);

/// The words of an empty field when they repeat its name, so a reader says
/// them once.
class _SilentHint extends StatelessWidget {
  const _SilentHint(this.words, this.style, {required this.lines});
  final String words;
  final TextStyle style;
  final int lines;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      words,
      // The decorator styles its own hints this way.
      style: Theme.of(context).textTheme.bodyLarge!.merge(style),
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
    ),
  );
}
