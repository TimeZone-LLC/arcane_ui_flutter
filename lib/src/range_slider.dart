import 'dart:ui' show SemanticsValidationResult;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/feedback.dart' show FieldTarget;
import 'package:arcane_ui_flutter/src/slider_face.dart';
import 'package:arcane_ui_flutter/src/slider_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The native control handles dragging. Give each thumb its own named focus
/// target, including when both values occupy the same position.
class NativeRangeSlider extends StatefulWidget {
  final a.ArcaneTheme theme;
  final a.ArcaneSlider slider;
  final SliderFace face;
  final a.ArcaneFieldScope? scope;
  final bool disabled;
  const NativeRangeSlider(
    this.slider,
    this.scope,
    this.disabled, {
    required this.theme,
    required this.face,
    super.key,
  });

  @override
  State<NativeRangeSlider> createState() => _NativeRangeSliderState();
}

class _NativeRangeSliderState extends State<NativeRangeSlider> {
  final _start = FocusNode();
  final _end = FocusNode();
  bool _low = false, _high = false;

  double _at(double value) =>
      (value - widget.slider.min) / (widget.slider.max - widget.slider.min);

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slider = widget.slider;
    final scope = widget.scope;
    final start = scope == null ? _start : FieldTarget.of(context) ?? _start;
    final enabled =
        !widget.disabled && !slider.disabled && slider.onRangeChanged != null;
    final low = slider.effectiveMin, high = slider.effectiveMax;
    final id = slider.id ?? scope?.identifier;
    final name = slider.ariaLabel ?? scope?.label?.text ?? slider.name;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final unit = slider.step ?? (slider.max - slider.min) / 100;

    Widget thumb(bool upper, double center) {
      final node = upper ? _end : start;
      final value = upper ? high : low;
      final floor = upper ? low : slider.min;
      final ceiling = upper ? slider.max : high;
      double target(double requested) =>
          slider.snap(requested).clamp(floor, ceiling);
      final previous = target(value - unit);
      final next = target(value + unit);
      void change(double requested) {
        if (!enabled) return;
        final n = target(requested);
        if (n == value) return;
        slider.changeRange(upper ? low : n, upper ? n : high);
      }

      return Positioned(
        left: center - kMinInteractiveDimension / 2,
        width: kMinInteractiveDimension,
        height: kMinInteractiveDimension,
        // FieldTarget may later belong to a single slider. Keep the
        // range-specific keyboard handler off the reusable field node.
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          onKeyEvent: (_, event) {
            if (!enabled || event is KeyUpEvent) {
              return KeyEventResult.ignored;
            }
            final requested = switch (event.logicalKey) {
              LogicalKeyboardKey.arrowUp => next,
              LogicalKeyboardKey.arrowDown => previous,
              LogicalKeyboardKey.arrowRight => rtl ? previous : next,
              LogicalKeyboardKey.arrowLeft => rtl ? next : previous,
              LogicalKeyboardKey.home => floor,
              LogicalKeyboardKey.end => ceiling,
              LogicalKeyboardKey.pageUp => value + 10 * unit,
              LogicalKeyboardKey.pageDown => value - 10 * unit,
              _ => null,
            };
            if (requested == null) return KeyEventResult.ignored;
            change(requested);
            return KeyEventResult.handled;
          },
          child: Focus(
            focusNode: node,
            canRequestFocus: enabled,
            includeSemantics: false,
            onFocusChange: (value) =>
                setState(() => upper ? _high = value : _low = value),
            child: Builder(
              builder: (context) {
                final focused = Focus.of(context).hasFocus;
                return Semantics(
                  container: true,
                  identifier: id == null
                      ? null
                      : '$id-${upper ? "max" : "min"}',
                  label: '$name ${upper ? "maximum" : "minimum"}',
                  hint: scope?.hint,
                  validationResult: scope?.invalid == true
                      ? SemanticsValidationResult.invalid
                      : SemanticsValidationResult.none,
                  slider: true,
                  enabled: enabled,
                  focusable: enabled,
                  focused: enabled ? focused : null,
                  value: slider.format(value),
                  increasedValue: enabled && next > value
                      ? slider.format(next)
                      : null,
                  decreasedValue: enabled && previous < value
                      ? slider.format(previous)
                      : null,
                  onIncrease: enabled && next > value
                      ? () => change(next)
                      : null,
                  onDecrease: enabled && previous < value
                      ? () => change(previous)
                      : null,
                  onFocus: enabled ? node.requestFocus : null,
                  child: const SizedBox.expand(),
                );
              },
            ),
          ),
        ),
      );
    }

    return Semantics(
      identifier: id,
      container: true,
      explicitChildNodes: true,
      child: FocusTraversalGroup(
        policy: WidgetOrderTraversalPolicy(),
        child: SliderFrame(
          theme: widget.theme,
          face: widget.face,
          range: true,
          enabled: enabled,
          invalid: scope?.invalid == true,
          run: (from: _at(low), to: _at(high)),
          focused: [enabled && _low, enabled && _high],
          overlay: (first, last) => [thumb(false, first), thumb(true, last)],
          control: ExcludeFocus(
            child: ExcludeSemantics(
              child: RangeSlider(
                overlayColor: noOverlay,
                values: RangeValues(low, high),
                min: slider.min,
                max: slider.max,
                divisions: slider.divisions,
                semanticFormatterCallback: slider.format,
                onChanged: !enabled
                    ? null
                    : (values) {
                        if (values.start != low) {
                          start.requestFocus();
                        } else if (values.end != high) {
                          _end.requestFocus();
                        }
                        slider.changeRange(values.start, values.end);
                      },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
