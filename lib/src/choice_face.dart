import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart' show cellAdvance;
import 'package:arcane_ui_flutter/src/choice_marks.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/control_touch.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/selectable_text.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show isStudio;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

enum ChoiceKind { checkbox, radio, toggle }

bool get _touch =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// In a group, the empty space around a label can belong to its hit area.
/// A gap is never credited to both neighbours. Give the shorter row first
/// claim on space next to an explanation or a disabled control.
class CheckboxInsets extends InheritedWidget {
  final EdgeInsets padding;
  final a.Flex? group;
  const CheckboxInsets(
    this.padding, {
    this.group,
    required super.child,
    super.key,
  });

  static bool matches(a.Flex box) =>
      _touch &&
      box.effectiveDirection == a.FlexDirection.column &&
      box.mainAxisSize == a.MainAxisSize.min &&
      box.effectiveMainAxisAlignment == a.MainAxisAlignment.start &&
      box.children.isNotEmpty &&
      box.children.every(
        (item) => item is a.ArcaneCheckbox && item.label?.isNotEmpty == true,
      );

  static a.Flex? paddedGroup(a.Widget? child) {
    // A max-width constraint can sit between the padding and the group.
    if (child is a.Container &&
        child.padding == null &&
        child.margin == null &&
        child.height == null &&
        child.decoration == null &&
        child.color == null &&
        child.alignment == null &&
        child.constraints?.minHeight == 0 &&
        child.constraints?.maxHeight == double.infinity) {
      child = child.child;
    }
    return child is a.Flex && matches(child) ? child : null;
  }

  /// Space each row takes over from the gaps around it. Rows too low for a
  /// finger get half a gap on both sides, so the labels keep one pitch.
  static List<EdgeInsets> rows(
    BuildContext context,
    a.Flex group,
    a.ArcaneTheme theme,
  ) {
    final outer = context.dependOnInheritedWidgetOfExactType<CheckboxInsets>();
    final insets = outer?.group == group ? outer!.padding : EdgeInsets.zero;
    final items = group.children.cast<a.ArcaneCheckbox>();
    final bool even =
        isStudio(theme) ||
        theme.controls.buttonStyle == a.ButtonStyleId.win95 &&
            items.every((a.ArcaneCheckbox item) => item.description != null);
    int priority(a.ArcaneCheckbox item) =>
        item.disabled || item.onChanged == null
        ? 0
        : item.description != null
        ? 1
        : 2;
    double share(int i, int neighbour, double edge) {
      final bool outside = neighbour < 0 || neighbour >= items.length;
      if (even) {
        return math.max(outside ? edge : 0, group.effectiveSpacing / 2);
      }
      if (outside) return edge;
      final rank = priority(items[i]).compareTo(priority(items[neighbour]));
      return group.effectiveSpacing *
          (rank == 0
              ? .5
              : rank > 0
              ? 1
              : 0);
    }

    return [
      for (var i = 0; i < items.length; i++)
        EdgeInsets.only(
          top: share(i, i - 1, insets.top),
          bottom: share(i, i + 1, insets.bottom),
        ),
    ];
  }

  // Shadcn uses one-em labels. Even after assigning the gaps to short
  // labels, a 48px target can add height to the group. Spend any unused
  // inset below a disabled last row before growing the panel.
  static Widget lastRow(
    a.ArcaneTheme theme,
    a.Flex group,
    List<EdgeInsets> rows,
    Widget child,
  ) {
    final items = group.children.cast<a.ArcaneCheckbox>();
    final edge = rows.last;
    return LayoutBuilder(
      key: child.key,
      builder: (context, bounds) {
        final painter = TextPainter(
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        );
        var remaining = edge.bottom;
        for (final (index, item) in items.indexed) {
          if (remaining <= 0) break;
          if (item.disabled ||
              item.onChanged == null ||
              item.description != null) {
            continue;
          }
          final face = ChoiceFace(
            theme,
            ChoiceKind.checkbox,
            item.size,
            item.color,
            zoom: ChoiceFace.zoomOf(context),
          );
          painter.text = TextSpan(
            text: item.label,
            style: face
                .label(true)
                .copyWith(
                  fontFamily: theme.font,
                  fontFamilyFallback: faceFallback(theme.font),
                ),
          );
          painter.layout(
            maxWidth: math.max(0, bounds.maxWidth - face.slot - face.gap),
          );
          final natural =
              math.max(painter.height, face.width) + rows[index].vertical;
          remaining -= math.max(0, kMinInteractiveDimension - natural);
        }
        painter.dispose();
        return CheckboxInsets(
          edge.copyWith(bottom: math.max(0, remaining)),
          child: child,
        );
      },
    );
  }

  @override
  bool updateShouldNotify(CheckboxInsets oldWidget) =>
      padding != oldWidget.padding || group != oldWidget.group;
}

/// The native control owns focus, touch, dragging, group navigation and
/// semantics. This replaces the part that is seen.
class ChoiceFace {
  ChoiceFace(this.theme, this.kind, this.size, this.tone, {this.zoom = 1})
    : style = theme.colors.roles == null ? null : theme.controls.buttonStyle,
      color = Color(
        theme.colors.fill(a.ButtonVariant.values.byName(tone.name)),
      );

  final a.ArcaneTheme theme;

  /// Null in high contrast.
  final a.ButtonStyleId? style;
  final ChoiceKind kind;
  final a.ComponentSize size;
  final a.ColorVariant tone;
  final Color color;

  /// Scale of the text around a mark that is set in characters.
  final double zoom;

  static double zoomOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) / 16;

  a.ThemePalette get palette => theme.colors.roles!;
  bool get plain => style == null;

  /// The mark answers the pointer and the keyboard, and its row stays quiet.
  bool get onMark => brutal || book || shadcn || comic || neon || studio;

  bool get arcane => style == a.ButtonStyleId.arcane;
  bool get studio => style == a.ButtonStyleId.studio;
  bool get ascii => style == a.ButtonStyleId.ascii;
  bool get classic => style == a.ButtonStyleId.win95;
  bool get minimal => style == a.ButtonStyleId.minimalism;
  bool get neon => style == a.ButtonStyleId.neon;
  bool get comic => style == a.ButtonStyleId.neucomic;
  bool get brutal => style == a.ButtonStyleId.neubrutalism;
  bool get shadcn => style == a.ButtonStyleId.shadcn;
  bool get book => style == a.ButtonStyleId.knowledgeBase;
  bool get radio => kind == ChoiceKind.radio;
  bool get toggle => kind == ChoiceKind.toggle;
  bool get inkCheckbox => kind == ChoiceKind.checkbox && (comic || brutal);

  double metric(double sm, double md, double lg) => switch (size) {
    a.ComponentSize.sm => sm,
    a.ComponentSize.md => md,
    a.ComponentSize.lg => lg,
  };

  /// Type size of the label, which the characters of a mark share.
  double get labelSize => switch (style) {
    a.ButtonStyleId.arcane || a.ButtonStyleId.studio => theme.controls.fontSize,
    a.ButtonStyleId.ascii => metric(14, 16, 18),
    a.ButtonStyleId.knowledgeBase => metric(14, 15, 17),
    a.ButtonStyleId.neon || a.ButtonStyleId.neucomic => 15,
    _ => 14,
  };

  double get width {
    // Three cells for a mark in brackets, and four more for the switch.
    if (ascii) return cellAdvance(labelSize * zoom) * (toggle ? 7 : 3);
    if (classic) return radio ? 12 : 13;
    if (plain) return toggle ? metric(34, 40, 48) : metric(16, 18, 22);
    if (arcane) return toggle ? metric(32, 40, 48) : metric(16, 20, 24);
    if (toggle) {
      if (comic) return metric(40, 48, 56);
      if (brutal) return metric(52, 60, 72);
      if (neon) return metric(36, 44, 52);
      if (book) return metric(38, 42, 50);
      return metric(28, 32, 40);
    }
    if (brutal) return metric(22, 26, 32);
    if (comic) return metric(20, 24, 28);
    if (neon) return metric(16, 20, 24);
    if (studio) return metric(14, 16, 18);
    return metric(14, 16, 20);
  }

  /// Whether a row is as tall as a fingertip. A locked row keeps the pitch of
  /// the rows around it in Minimalism and ShadCN.
  bool _reach(bool enabled) =>
      _touch && (enabled || minimal || shadcn || studio);

  double checkboxHeight(bool enabled, EdgeInsets padding) {
    final minimum = ascii
        ? 44.0
        : classic
        ? 16.0
        : studio
        ? _firstLine
        : width;
    return _reach(enabled)
        ? math.max(minimum, _checkTarget - padding.vertical)
        : minimum;
  }

  double get _checkTarget => studio ? 44 : kMinInteractiveDimension;

  /// The label of a row and the note [gap] below it. Win95 dots one rectangle
  /// around both, so they come as one.
  ({Widget? title, Widget? note}) captions(
    BuildContext context,
    String label,
    String? description,
    bool enabled, {
    required double gap,
    String? semanticsLabel,
    bool chosen = false,
    Paper? on,
  }) {
    final Widget? title = label.isEmpty
        ? null
        : _caption(
            context,
            label,
            enabled,
            semanticsLabel: semanticsLabel,
            chosen: chosen,
            on: on,
          );
    final Widget? note = description == null
        ? null
        : Padding(
            padding: EdgeInsets.only(top: gap),
            child: _caption(
              context,
              description,
              enabled,
              description: true,
              on: on,
            ),
          );
    if (!classic || title == null) return (title: title, note: note);
    return (
      title: _ClassicCaption(
        ink: this.label(enabled, on: on).color!,
        child: note == null
            ? title
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[title, note],
              ),
      ),
      // A tile without a note would center its words.
      note: note == null ? null : const SizedBox.shrink(),
    );
  }

  Widget _caption(
    BuildContext context,
    String value,
    bool enabled, {
    bool description = false,
    String? semanticsLabel,
    bool chosen = false,
    Paper? on,
  }) {
    final TextStyle style = label(
      enabled,
      description: description,
      on: on,
    ).copyWith(fontWeight: minimal && chosen ? FontWeight.w700 : null);
    final Widget words = fractionalBlock(
      context,
      a.TextStyle(fontSize: style.fontSize, height: style.height),
      ascii && !description
          ? Builder(
              builder: (BuildContext context) {
                final ControlTouch? touch = ControlTouch.of(context);
                return Text(
                  value,
                  semanticsLabel: semanticsLabel,
                  style: style.copyWith(
                    color: touch?.held ?? false
                        ? Color(palette.success)
                        : touch?.hover ?? false
                        ? Color(palette.primary)
                        : null,
                  ),
                );
              },
            )
          : Text(value, semanticsLabel: semanticsLabel, style: style),
    );
    return WholePixels.when(classic, child: words);
  }

  double get checkboxDescriptionGap => ascii
      ? 3.2
      : classic || studio
      ? 2
      : shadcn
      ? 0
      : 4;

  /// Room between the edge of a radio card and its words. Three families draw
  /// the [frame] inside it.
  EdgeInsets cardInsets(EdgeInsets frame, {required bool roomy}) =>
      _outside(frame) +
      EdgeInsets.symmetric(
        horizontal: (roomy ? 14 : 10) + (ascii ? 6 : 0),
        vertical: switch (style) {
          a.ButtonStyleId.ascii => roomy ? 18 : 12,
          a.ButtonStyleId.win95 => roomy ? 10 : 6,
          a.ButtonStyleId.studio => roomy ? 8 : 4,
          a.ButtonStyleId.shadcn => roomy ? 12 : 8,
          _ => roomy ? 12 : 6,
        },
      );

  EdgeInsets _outside(EdgeInsets frame) =>
      ascii || classic || minimal ? EdgeInsets.zero : frame;

  // Material uses a 40px compact checkbox/radio and a 60px switch.
  double get slot => math.max(toggle ? 60 : 40, width);
  double get gap {
    final base = switch (style) {
      a.ButtonStyleId.win95 => 6.0,
      a.ButtonStyleId.ascii => 9.625,
      a.ButtonStyleId.neon => 10.0,
      a.ButtonStyleId.neucomic => toggle ? 14.0 : 10.0,
      a.ButtonStyleId.neubrutalism => 10.0,
      _ => 8.0,
    };
    // The native control already reserves the slot, including any extra
    // width needed by large switches. Start the label after the painted face.
    return base + width - slot;
  }

  // A trailing SwitchListTile uses the native switch's own width. Its
  // minLeadingWidth setting only applies when the switch leads the label.
  double get trailingGap => gap + slot - 60;

  /// The same gap in the width of the tile, which reserves 32px at the least.
  double get trailingSpace => math.max(trailingGap, 32 - 60);

  /// Least height between the [insets] of a radio card. A finger gets 44px
  /// inside the [frame].
  double cardHeight(EdgeInsets frame, EdgeInsets insets) =>
      _touch ? math.max(0, 44 + _outside(frame).vertical - insets.vertical) : 0;

  double get radioPadding => comic && _touch ? 4 : 0;
  double get descriptionGap => comic || brutal
      ? 3.2
      : shadcn
      ? 0
      : 2;

  double get trackHeight {
    if (plain || arcane || comic || neon) return metric(20, 24, 28);
    if (brutal) return metric(28, 32, 38);
    if (book) return metric(20, 22, 26);
    return metric(16, 18, 22);
  }

  // The entire labelled row remains one hit target. The label can grow
  // beyond the stylesheet minimum when the user enlarges text.
  double get toggleHeight {
    if (_touch || plain || ascii) return math.max(44, trackHeight);
    return classic ? 16 : trackHeight;
  }

  double get radioHeight {
    if (_touch || plain || ascii) return 44;
    if (classic) return 16;
    if (shadcn) return 20;
    return studio ? _firstLine : math.max(width, _firstLine);
  }

  /// Ring of a mark, black on every bright fill.
  Color ring(bool on) =>
      Color(on ? palette.slabLine(palette.primary) : palette.border);
  Color get _input => Color(palette.input);
  Color get quietLine {
    // CSS color-mix interpolates the premultiplied channels.
    final weight = palette.isDark ? .72 : .6;
    final alpha = _input.a * weight + 1 - weight;
    return Color.lerp(
      Color(palette.foreground),
      _input.withValues(alpha: 1),
      _input.a * weight / alpha,
    )!.withValues(alpha: alpha);
  }

  /// The error hue, moved until it stands out from the page.
  Color get danger => comic
      ? Color(a.ComicPrint(palette).alarm)
      : legible(
          theme.colors.fill(a.ButtonVariant.destructive),
          theme.colors.ink,
          <int>[theme.colors.background, theme.colors.surface],
          ratio: brutal ? 4.5 : 3,
        );

  /// Height of one line of a label.
  double get _firstLine => labelSize * _lineHeight(false);

  double _lineHeight(bool description) {
    if (plain || comic && !description) return 1.5;
    if (classic) return 16 / 14;
    if (book || arcane) return description ? 1.5 : 1.45;
    if (studio) return description ? 1.5 : Skin(theme).denseLeading;
    if (brutal) return description || kind == ChoiceKind.checkbox ? 1.4 : 1.5;
    if (toggle) {
      if (comic || minimal) return 1.5;
      if (shadcn) return 20 / 14;
      return ascii ? 1.6 : 1.4;
    }
    if (ascii) return 1.6;
    if (description) {
      if (comic) return radio ? 1.35 : 1.4;
      return 1.5;
    }
    if (shadcn) return 20 / 14;
    return minimal ? 1.5 : 1.4;
  }

  /// The row may stand [on] a card with a fill and an ink of its own.
  TextStyle label(bool enabled, {bool description = false, Paper? on}) {
    if (plain) {
      return TextStyle(
        fontFamilyFallback: faceFallback(theme.font),
        fontSize: description || size == a.ComponentSize.sm ? 14 : 16,
        height: _lineHeight(description),
        color: Color(description ? theme.colors.muted : theme.colors.ink)
            .withValues(alpha: enabled ? 1 : .5),
      );
    }
    final TextStyle text = _label(enabled, description);
    if (on == null || on.fill.a == 0 || classic && !enabled) return text;
    if (brutal && on.fill.toARGB32() == palette.primary) {
      final double strength = description ? .8 : 1;
      return text.copyWith(
        color: on.ink.withValues(alpha: text.color!.a * strength),
      );
    }
    final int ink = text.color!.withValues(alpha: 1).toARGB32();
    return text.copyWith(
      color: legible(ink, on.ink.toARGB32(), <int>[
        on.fill.toARGB32(),
      ]).withValues(alpha: text.color!.a),
    );
  }

  a.FieldFace get _field => theme.fieldFace(a.ButtonSize.md)!;

  String? _font(bool description) => ascii
      ? 'ArcaneMono'
      : brutal && !description
      ? theme.typefaces.controlOrSans
      : null;

  TextStyle _label(bool enabled, bool description) => TextStyle(
    fontFamily: _font(description),
    fontFamilyFallback: faceFallback(_font(description)),
    fontSize: description
        ? math.min(_field.descriptionSize, labelSize)
        : labelSize,
    fontStyle: description && book ? FontStyle.italic : null,
    fontWeight: description
        ? FontWeight.values[_field.descriptionWeight ~/ 100 - 1]
        : brutal
        ? FontWeight.w700
        : neon || comic || shadcn
        ? FontWeight.w500
        : FontWeight.w400,
    height: _lineHeight(description),
    leadingDistribution: minimal ? TextLeadingDistribution.even : null,
    letterSpacing: 0,
    shadows: classic && !enabled ? engraved(palette).shadows : null,
    color: classic && !enabled
        ? disabledInk(palette)
        : Color(
            description && !classic || ascii && !enabled
                ? palette.mutedForeground
                : palette.foreground,
          ).withValues(alpha: enabled || ascii ? 1 : .5),
  );

  /// Room of a bare mark in the line of the title beside it.
  Size get _titleLine => Size(width, 20);

  /// Lets the target of such a mark, [field], reach over the title. Hit tests
  /// stop at the edge of the row, so the row has to be as tall as the target.
  Widget leading(Widget field) =>
      _touch ? _Reach(size: Size(width, 44), child: field) : field;

  /// Carries the focus ring of the row around its [mark].
  Widget _ringed(ControlTouch? touch, Widget mark) => CustomPaint(
    foregroundPainter: touch?.focused ?? false
        ? FocusRing.around(
            theme,
            radius: kind != ChoiceKind.checkbox
                ? width
                : minimal
                ? 0
                : 4,
          )
        : null,
    child: mark,
  );

  /// The mark darkens under the pointer.
  Widget _darkening(
    BuildContext context,
    Widget Function(double lift, {bool held}) mark,
  ) {
    final ControlTouch? touch = ControlTouch.of(context);
    final bool held = touch?.held ?? false;
    final bool active = held || (touch?.hover ?? false);
    return _ringed(touch, mark(active ? 1 : 0, held: held));
  }

  /// A Neon mark answers the pointer and carries the focus of its row.
  Widget _answering(
    BuildContext context,
    Widget Function(double lift, {bool held}) mark,
  ) {
    final ControlTouch? touch = ControlTouch.of(context);
    return neonFocus(
      palette,
      mark(touch?.hover ?? false ? 1 : 0, held: touch?.held ?? false),
      on: touch?.focused ?? false,
      radius: radio ? width / 2 : (toggle ? 4 : 3),
    );
  }

  /// Follows the first line of a label as its text is enlarged. A mark that
  /// is set in characters grows with it.
  Widget _level(Widget mark) => ascii || zoom <= 1
      ? mark
      : Padding(
          padding: EdgeInsets.only(top: _firstLine * (zoom - 1) / 2),
          child: mark,
        );

  Widget decorate(
    Widget control, {
    required bool? selected,
    required bool enabled,
    bool invalid = false,
    bool trailing = false,
    bool compact = false,
    bool leads = false,
    bool hasDescription = false,
    EdgeInsets padding = EdgeInsets.zero,
    Color? ground,
  }) {
    Widget markAt(double lift, {bool held = false}) => ExcludeSemantics(
      child: IgnorePointer(
        child: anchored(
          theme,
          Opacity(
            opacity: enabled || classic || ascii ? 1 : .5,
            child: Padding(
              // The odd pixel of a Win95 check box goes above it. Centered, it
              // would leave the mark between two rows and off its words.
              padding: EdgeInsets.only(top: classic && !radio ? 1 : 0),
              child: WholePixels.when(
                classic,
                child: choiceMark(this, (
                  selected: selected,
                  enabled: enabled,
                  invalid: invalid,
                  held: held,
                  lift: lift,
                )),
              ),
            ),
          ),
        ),
      ),
    );
    final mark = (minimal || ascii) && enabled
        ? Builder(
            builder: (BuildContext context) {
              final ControlTouch? touch = ControlTouch.of(context);
              return _ringed(
                touch,
                markAt(minimal && (touch?.hover ?? false) ? 1 : 0),
              );
            },
          )
        : neon && enabled
        ? Builder(
            builder: (BuildContext context) => _answering(context, markAt),
          )
        : brutal && enabled
        ? _LiveMark(
            reducedMotion: theme.reducedMotion,
            ring: FocusRing.around(
              theme,
              color: focusInk(
                theme.colors,
                ground ?? Color(theme.colors.background),
              ),
              radius: radio ? width / 2 : 0,
            ),
            builder: markAt,
          )
        : shadcn && enabled
        ? Builder(builder: (context) => _darkening(context, markAt))
        : markAt(0);
    final Widget hidden = Opacity(
      opacity: 0,
      alwaysIncludeSemantics: true,
      child: control,
    );
    // A lone mark takes no more room than its drawing under a mouse, and a
    // switch no more than a finger needs. The native control around it keeps
    // the pointer, the keys and the focus.
    if (compact &&
        !classic &&
        (!_touch || shadcn || toggle && (arcane || minimal))) {
      return SizedBox(
        width: _touch ? math.max(44, width) : width,
        height: _touch
            ? (shadcn ? 44 : 48)
            : ascii
            ? 44
            : shadcn
            ? 20
            : toggle
            ? trackHeight
            : width,
        child: Stack(
          alignment: AlignmentDirectional.centerStart,
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned.fill(
              child: shadcn
                  ? OverflowBox(
                      maxWidth: double.infinity,
                      maxHeight: double.infinity,
                      child: hidden,
                    )
                  : hidden,
            ),
            mark,
          ],
        ),
      );
    }
    if (compact) {
      final bool reach = leads && _touch;
      return Stack(
        alignment: reach ? AlignmentDirectional.topStart : Alignment.center,
        children: [
          // The switch of Material is wider than the face over it, which has
          // to line up with the fields around it.
          if (comic && toggle)
            SizedBox(
              width: math.max(48, width),
              height: 48,
              child: OverflowBox(maxWidth: slot, child: hidden),
            )
          else
            ConstrainedBox(
              // A list view keeps its dense rows under a mouse.
              constraints: classic && !_touch
                  ? BoxConstraints.tight(leads ? _titleLine : Size(width, 16))
                  : BoxConstraints(minWidth: math.max(48, slot), minHeight: 48),
              child: hidden,
            ),
          if (reach)
            SizedBox.fromSize(
              size: _titleLine,
              child: Center(child: mark),
            )
          else
            mark,
        ],
      );
    }
    // Align described controls with the first line of the label. Neon
    // and the illustrated checkboxes keep this alignment on wrapped text.
    final top = switch (kind) {
      ChoiceKind.checkbox
          when _touch &&
              enabled &&
              !hasDescription &&
              padding == EdgeInsets.zero =>
        null,
      _ when plain && hasDescription && !toggle => (24 - width) / 2,
      _ when minimal && hasDescription && !toggle => (21 - width) / 2,
      _ when (arcane || studio || book) && hasDescription && !toggle =>
        (_firstLine - width) / 2,
      ChoiceKind.checkbox when neon => (21 - width) / 2,
      ChoiceKind.checkbox when inkCheckbox => 0.0,
      _ when !hasDescription || toggle => null,
      _ when ascii || classic => 0.0,
      ChoiceKind.checkbox => 0.0,
      ChoiceKind.radio when shadcn || comic => 0.0,
      ChoiceKind.radio when neon => (21 - width) / 2,
      ChoiceKind.radio when brutal =>
        (label(true).fontSize! * _lineHeight(false) - width) / 2,
      _ => null,
    };
    final Widget start = Align(
      alignment: toggle ? Alignment.center : AlignmentDirectional.centerStart,
      child: top != null && !classic && !shadcn ? _level(mark) : mark,
    );
    return Stack(
      // A large mark is taller than its line, and a focus ring wider.
      clipBehavior: neon ? Clip.none : Clip.hardEdge,
      children: [
        // ListTile can shrink below minTileHeight when it stacks a subtitle.
        // Constrain the tile itself so the entire row accepts taps.
        if (!toggle && _touch && enabled)
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: radio ? 44 : _checkTarget),
            child: control,
          )
        else
          control,
        PositionedDirectional(
          start: trailing ? null : padding.left,
          // The tile keeps 32 px for a trailing control. The small check box
          // stays beside its label.
          end: trailing ? padding.right + (classic ? 32 - width - 6 : 0) : null,
          top: padding.top + (top ?? 0),
          bottom: top == null ? padding.bottom : null,
          width: toggle ? width : slot,
          child: (classic || shadcn) && top != null
              ? Builder(
                  // The first line of the label grows with the text size.
                  builder: (BuildContext context) => SizedBox(
                    height:
                        MediaQuery.textScalerOf(context).scale(14) *
                        _lineHeight(false),
                    child: start,
                  ),
                )
              : start,
        ),
      ],
    );
  }
}

/// The dotted rectangle around the words of a choice shows the keyboard focus
/// of its row.
class _ClassicCaption extends StatelessWidget {
  const _ClassicCaption({required this.ink, required this.child});
  final Color ink;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: 1,
    heightFactor: 1,
    child: CustomPaint(
      foregroundPainter: Focus.of(context).hasFocus && keyboardInUse
          ? DottedFocus(ink, inset: -2)
          : null,
      child: child,
    ),
  );
}

/// Takes the room of [size], though all of its larger child answers.
class _Reach extends SingleChildRenderObjectWidget {
  const _Reach({required this.size, required super.child});
  final Size size;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReach(size, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderReach renderObject) =>
      renderObject
        ..room = size
        ..direction = Directionality.of(context);
}

class _RenderReach extends RenderShiftedBox {
  _RenderReach(this._room, this._direction) : super(null);

  Size _room;
  set room(Size value) {
    if (value == _room) return;
    _room = value;
    markNeedsLayout();
  }

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _room.width;

  @override
  double computeMaxIntrinsicWidth(double height) => _room.width;

  @override
  double computeMinIntrinsicHeight(double width) => _room.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _room.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_room);

  @override
  void performLayout() {
    child!.layout(const BoxConstraints(), parentUsesSize: true);
    size = constraints.constrain(_room);
    (child!.parentData! as BoxParentData).offset = Offset(
      _direction == TextDirection.rtl ? size.width - child!.size.width : 0,
      0,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}

/// Only the square lifts and takes the ring of its row. The transparent hover
/// region leaves the tile underneath in charge of clicks and focus.
class _LiveMark extends StatefulWidget {
  const _LiveMark({
    required this.builder,
    required this.ring,
    required this.reducedMotion,
  });
  final Widget Function(double) builder;
  final FocusRing ring;
  final bool reducedMotion;

  @override
  State<_LiveMark> createState() => _LiveMarkState();
}

class _LiveMarkState extends State<_LiveMark> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    opaque: false,
    hitTestBehavior: HitTestBehavior.translucent,
    onEnter: (_) => setState(() => hovered = true),
    onExit: (_) => setState(() => hovered = false),
    child: TweenAnimationBuilder<double>(
      duration: widget.reducedMotion || MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 120),
      curve: const Cubic(.2, .8, .2, 1),
      tween: Tween(end: hovered ? 1 : 0),
      builder: (_, lift, _) => Transform.translate(
        offset: Offset(-lift, -lift),
        transformHitTests: false,
        child: CustomPaint(
          foregroundPainter:
              (Focus.maybeOf(context)?.hasFocus ?? false) && keyboardInUse
              ? widget.ring
              : null,
          child: widget.builder(lift),
        ),
      ),
    ),
  );
}
