import 'dart:math' as math;
import 'dart:ui' show SemanticsValidationResult;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/choice_face.dart';
import 'package:arcane_ui_flutter/src/field_row.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/group_box.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

typedef Renderer = Widget Function(a.Widget);

Widget statusBadge(
  a.ArcaneStatusBadge badge,
  a.ArcaneTheme theme,
  Renderer render,
) {
  final colors = badge.resolve(theme.colors);
  final size = badge.fontSize;
  return Align(
    widthFactor: 1,
    heightFactor: 1,
    alignment: AlignmentDirectional.centerStart,
    // Keep the full border outside the label padding, as on the web.
    child: Container(
      decoration: BoxDecoration(
        color: Color(colors.background),
        borderRadius: BorderRadius.circular(theme.radius.clamp(0, 6)),
        border: Border.all(color: Color(colors.border)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: size * .6,
        vertical: size * .25,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontSize: size,
          color: Color(colors.label),
          fontWeight: FontWeight.w600,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: size * .45,
          children: [
            if (badge.icon != null)
              render(badge.icon!)
            else if (badge.hasDot)
              SizedBox.square(
                dimension: size / 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(colors.mark),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            Flexible(child: Text(badge.label)),
          ],
        ),
      ),
    ),
  );
}

Widget inlineAlert(a.AlertBody body, a.ArcaneTheme theme, Renderer render) {
  final alert = body.alert, colors = alert.resolve(theme.colors);
  final mark = alert.mark, actions = body.actions;
  return Container(
    decoration: BoxDecoration(
      color: Color(colors.background),
      border: Border.all(color: Color(colors.border)),
      borderRadius: BorderRadius.circular(theme.radius),
    ),
    padding: const EdgeInsets.all(12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Semantics(
          liveRegion: true,
          container: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              if (mark != null)
                DefaultTextStyle.merge(
                  style: TextStyle(color: Color(colors.mark)),
                  child: render(mark),
                ),
              Expanded(
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: Color(colors.label)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (alert.title != null)
                        Text(
                          alert.title!,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      if (alert.message != null) Text(alert.message!),
                      if (alert.child != null) render(alert.child!),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (actions.isNotEmpty)
          render(a.Wrap(spacing: 8, runSpacing: 8, children: actions)),
      ],
    ),
  );
}

class FieldSetState extends InheritedWidget {
  final bool disabled;
  const FieldSetState({
    required this.disabled,
    required super.child,
    super.key,
  });
  static bool disabledOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FieldSetState>()?.disabled ??
      false;
  @override
  bool updateShouldNotify(FieldSetState oldWidget) =>
      disabled != oldWidget.disabled;
}

Widget fieldSet(
  BuildContext context,
  a.ArcaneFieldSet fields,
  Renderer render,
  a.ArcaneTheme theme,
) {
  final disabled = fields.disabled || FieldSetState.disabledOf(context);
  final legend = fields.legend;
  final Widget? title = legend == null
      ? null
      : ExcludeSemantics(child: render(legend));
  return FieldSetState(
    disabled: disabled,
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: legend?.text,
      enabled: disabled ? false : null,
      child: ExcludeFocus(
        excluding: disabled,
        child: IgnorePointer(
          ignoring: disabled,
          child: title != null && classicGroups(theme)
              ? GroupBox(
                  palette: theme.colors.roles!,
                  title: title,
                  child: render(fields.content),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [?title, render(fields.content)],
                ),
        ),
      ),
    ),
  );
}

class NativeField extends StatefulWidget {
  final a.ArcaneFormField field;
  final Renderer render;
  const NativeField(this.field, this.render, {super.key});
  @override
  State<NativeField> createState() => _FieldState();
}

class _FieldState extends State<NativeField> {
  final control = FocusNode();
  @override
  void dispose() {
    control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FieldTarget(
    node: control,
    child: FieldSetState(
      disabled: widget.field.disabled || FieldSetState.disabledOf(context),
      child: widget.render(widget.field.scope('native-field')),
    ),
  );
}

class FieldTarget extends InheritedWidget {
  final FocusNode node;
  const FieldTarget({required this.node, required super.child, super.key});
  static FocusNode? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FieldTarget>()?.node;

  /// Runs [clear] and gives the focus to the field that it emptied.
  static VoidCallback? clearing(BuildContext context, VoidCallback? clear) {
    final FocusNode? field = of(context);
    return clear == null || field == null
        ? clear
        : () {
            clear();
            field.requestFocus();
          };
  }

  @override
  bool updateShouldNotify(FieldTarget oldWidget) => node != oldWidget.node;
}

/// Gives a control outside a form field a target of its own.
class OwnTarget extends StatefulWidget {
  final Widget child;
  const OwnTarget({required this.child, super.key});

  @override
  State<OwnTarget> createState() => _OwnTargetState();
}

class _OwnTargetState extends State<OwnTarget> {
  final FocusNode _node = FocusNode();

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FieldTarget(node: _node, child: widget.child);
}

/// Centers the first line beside a Studio switch on the switch.
a.Widget _besideSwitch(
  BuildContext context,
  a.Widget content,
  a.ArcaneTheme theme,
) {
  if (content case a.Row(
    children: [
      final a.ArcaneToggleSwitch mark,
      a.Expanded(child: final a.Widget rest),
    ],
    :final double spacing,
  )) {
    final double height = coarsePointer(context)
        ? theme.targetSize
        : theme.controls.heightMd - 2;
    final double line = MediaQuery.textScalerOf(context)
        .scale(Skin(theme).denseLine);
    return a.Row(
      crossAxisAlignment: a.CrossAxisAlignment.start,
      spacing: spacing,
      children: <a.Widget>[
        mark,
        a.Expanded(
          child: a.Padding(
            padding: a.EdgeInsets.only(top: math.max(0, (height - line) / 2)),
            child: rest,
          ),
        ),
      ],
    );
  }
  return content;
}

Widget fieldLayout(
  BuildContext context,
  a.FieldLayout layout,
  Renderer render,
  a.ArcaneTheme theme,
) {
  final a.FieldFace? face = theme.fieldFace(a.ButtonSize.md);
  final double ownGap = theme.controls.labelGap;
  final double sideGap = face == null ? ownGap : 12;
  final double labelGap = switch (face) {
    null || a.FieldFace(arcane: true) || a.FieldFace(ruled: true) => ownGap,
    a.FieldFace(classic: true) ||
    a.FieldFace(shadcn: true) ||
    a.FieldFace(studio: true) => face.labelGap,
    _ => 12,
  };
  if (layout.label == null) {
    return render(
      face != null && face.studio
          ? _besideSwitch(context, layout.content, theme)
          : layout.content,
    );
  }
  return LayoutBuilder(
    builder: (context, bounds) {
      final TextScaler scaler = MediaQuery.textScalerOf(context);
      final bool touch = coarsePointer(context);
      // Under a mouse a small mark is as high as its line.
      final double rowHeight = switch (face) {
        a.FieldFace(shadcn: true) => touch ? 44 : 20,
        a.FieldFace(studio: true) when !touch => face.height,
        _ when !touch => ChoiceFace(
          theme,
          ChoiceKind.toggle,
          a.ComponentSize.md,
          a.ColorVariant.primary,
        ).toggleHeight,
        _ => kMinInteractiveDimension,
      };
      final horizontal =
          bounds.hasBoundedWidth &&
          switch (layout.orientation) {
            a.FieldOrientation.vertical => false,
            a.FieldOrientation.horizontal => true,
            a.FieldOrientation.responsive =>
              bounds.maxWidth >= scaler.scale(448),
          };
      Widget centered(Widget part, {bool stretch = false}) =>
          horizontal && !layout.baseline
          ? ConstrainedBox(
              constraints: BoxConstraints(minHeight: rowHeight),
              child: stretch
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[part],
                    )
                  : Align(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: 1,
                      heightFactor: 1,
                      child: part,
                    ),
            )
          : part;
      return FieldRow(
        horizontal: horizontal,
        baseline: layout.baseline,
        gap: horizontal ? sideGap : labelGap,
        // An editor needs more of a narrow row than a mark.
        least: math.min(
          bounds.maxWidth * (layout.baseline ? .55 : .4),
          scaler.scale(192),
        ),
        labelWidth: face != null && layout.labelWidth == null
            ? null
            : (layout.labelWidth ?? bounds.maxWidth * .32).clamp(
                0,
                bounds.maxWidth * .48,
              ),
        label: centered(render(layout.label!)),
        content: centered(render(layout.content), stretch: true),
      );
    },
  );
}

Widget fieldLabel(
  BuildContext context,
  a.ArcaneFieldLabel label,
  a.ArcaneFieldScope? scope,
  Renderer render,
  a.FieldFace? face,
) {
  final node = FieldTarget.of(context);
  final TextStyle style = face == null
      ? const TextStyle(fontWeight: FontWeight.w600)
      : TextStyle(
          fontFamily: face.labelFont,
          fontFamilyFallback: faceFallback(face.labelFont),
          fontWeight: FontWeight.values[face.formLabelWeight ~/ 100 - 1],
          fontSize: face.formLabelSize,
          height: face.formLabelHeight,
          letterSpacing: face.labelTracking,
        );
  return Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      GestureDetector(
        excludeFromSemantics: true,
        onTap: node == null || scope?.disabled == true
            ? null
            : () => node.requestFocus(),
        child: Wrap(
          spacing: 4,
          children: [
            if (label.text != null)
              ExcludeSemantics(
                excluding: scope != null,
                child: WholePixels.words(Text(label.text!, style: style)),
              )
            else
              render(label.child!),
            if (label.required)
              ExcludeSemantics(
                child: WholePixels.words(
                  Text(
                    '*',
                    style: face?.classic == true || face?.studio == true
                        ? style
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ),
      ...label.trailing.map(render),
    ],
  );
}

Widget fieldSemantics(
  a.ArcaneFieldScope? scope,
  Widget child, {
  required bool required,
  required String? error,
  required bool hasLabel,
  bool invalid = false,
  String? name,
  required String? identifier,
}) {
  return Semantics(
    identifier: identifier ?? scope?.identifier,
    // Keep nearby text out of the field's label and touch target.
    container: true,
    label: hasLabel ? null : scope?.label?.text ?? name,
    hint: scope?.hint,
    isRequired: required || scope?.label?.required == true ? true : null,
    validationResult: invalid || scope?.invalid == true || error != null
        ? SemanticsValidationResult.invalid
        : SemanticsValidationResult.none,
    child: child,
  );
}
