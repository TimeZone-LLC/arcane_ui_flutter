import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/feedback.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/look.dart' show NativeLook, coarsePointer;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shadcn and Studio rule one editor into a slot for each digit. Every digit is
/// as wide as the next in the mono face, so the tracking alone sets the pitch.
class SlotRuler extends StatelessWidget {
  const SlotRuler({
    required this.length,
    required this.width,
    required this.height,
    required this.ink,
    required this.child,
    super.key,
  });

  final int length;
  final double width, height;
  final Color ink;
  final Widget child;

  /// Room a digit takes before tracking.
  static Size measure(BuildContext context, TextStyle style) {
    final TextPainter digit = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final Size size = digit.size;
    digit.dispose();
    return size;
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: CustomPaint(
      painter: _SlotRules(length, ink),
      // The caret after the last digit would scroll the editor by its width.
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: width + 32,
          maxWidth: width + 32,
          child: child,
        ),
      ),
    ),
  );
}

class _SlotRules extends CustomPainter {
  const _SlotRules(this.length, this.ink);
  final int length;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = ink;
    for (int i = 1; i < length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          (size.width * i / length - .5).roundToDouble(),
          0,
          1,
          size.height,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SlotRules old) => old.length != length || old.ink != ink;
}

class NativeOtpSlots extends StatefulWidget {
  final a.OtpSlots slots;
  final a.ArcaneTheme theme;
  final a.ArcaneFieldScope? scope;
  final bool disabled;
  const NativeOtpSlots(
    this.slots,
    this.theme,
    this.scope,
    this.disabled, {
    super.key,
  });

  @override
  State<NativeOtpSlots> createState() => _NativeOtpSlotsState();
}

class _NativeOtpSlotsState extends State<NativeOtpSlots> {
  final controllers = <TextEditingController>[];
  final nodes = <FocusNode>[];
  FocusNode? first;
  bool get disabled =>
      widget.disabled ||
      widget.scope?.disabled == true ||
      widget.slots.config.disabled;

  @override
  void initState() {
    super.initState();
    sync();
  }

  @override
  void didUpdateWidget(NativeOtpSlots oldWidget) {
    super.didUpdateWidget(oldWidget);
    sync();
  }

  void sync() {
    final digits = widget.slots.values;
    while (nodes.length > digits.length) {
      nodes.removeLast().dispose();
      controllers.removeLast().dispose();
    }
    for (final (i, value) in digits.indexed) {
      if (i == nodes.length) {
        nodes.add(FocusNode());
        controllers.add(TextEditingController());
      }
      write(i, value);
    }
  }

  @override
  void dispose() {
    for (final node in nodes) {
      node.dispose();
    }
    for (final controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  FocusNode node(int i) => i == 0 && first != null ? first! : nodes[i];

  void write(int i, String value) {
    final controller = controllers[i];
    if (controller.text == value) return;
    controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void select(int i) {
    final controller = controllers[i];
    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );
  }

  void focus(int index) {
    final i = index.clamp(0, nodes.length - 1);
    node(i).requestFocus();
    select(i);
  }

  KeyEventResult key(int i, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (disabled ||
        event is KeyUpEvent ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        !controllers[i].value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    final code = event.logicalKey;
    if (code == LogicalKeyboardKey.arrowLeft ||
        (code == LogicalKeyboardKey.backspace &&
            controllers[i].text.isEmpty &&
            !widget.slots.config.readOnly)) {
      focus(i - 1);
    } else if (code == LogicalKeyboardKey.arrowRight) {
      focus(i + 1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void change(int i, String raw) {
    if (disabled || !controllers[i].value.composing.isCollapsed) return;
    final result = widget.slots.edit(i, raw);
    if (result == null || !mounted) return;
    write(i, result.value);
    if (result.focus case final next?) focus(next);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) =>
        _slots(context, box.maxWidth),
  );

  Widget _slots(BuildContext context, double room) {
    final config = widget.slots.config;
    first = widget.scope == null ? null : FieldTarget.of(context);
    final a.ButtonSize size = a.ComponentSize.values
        .byName(config.size.name)
        .buttonSize;
    final bool touch = coarsePointer(context);
    final FieldSkin skin = FieldSkin(widget.theme, size, touch: touch);
    final a.FieldFace? face = skin.face;
    final double step = size.pick(-4, 0, 8);
    final double side = widget.theme.controlHeight(size);
    final double font = face?.digitSize ?? skin.text.fontSize!;
    final double scaled = MediaQuery.textScalerOf(context).scale(font);
    final double target = touch ? 44 : 0;
    final double width = math.max(
      math.max(target, face == null ? side : face.digitWidth + step),
      scaled + (face == null ? 20 : 6),
    );
    final double height = math.max(
      math.max(target, face == null ? side : face.digitHeight + step),
      scaled * 1.5,
    );
    // Slots shrink to the width of a finger or a digit before the last one
    // drops off the line. NeuComic closes the gaps between them first.
    final double least = face?.comic ?? false ? width : math.min(width, 44);
    final bool divided =
        config.separator != null && widget.slots.separatorPosition != null;
    final double line = divided
        ? room - _textWidth(context, config.separator!, skin.text)
        : room;
    final int gaps = math.max(1, nodes.length - (divided ? 0 : 1));
    final double loose = face?.digitGap ?? 6;
    final double tight = ((line - nodes.length * least) / gaps).clamp(
      math.min(4, loose),
      loose,
    );
    final double share = ((line - gaps * tight) / nodes.length).floorToDouble();
    final bool fits = share >= math.min(width, math.max(40, scaled * .7 + 6));
    final bool invalid = config.error != null || widget.scope?.invalid == true;
    TextStyle digitStyle(bool filled) => face == null
        ? skin.text
        : TextStyle(
            fontFamily: face.digitFont,
            fontFamilyFallback: faceFallback(face.digitFont),
            fontSize: font,
            color: face.ascii && disabled
                ? Color(widget.theme.colors.muted)
                : Color(face.digitInk(filled)),
            fontWeight: FontWeight.values[face.digitWeight ~/ 100 - 1],
            letterSpacing: 0,
          );
    Widget decorate(int index, Widget editor) {
      final bool filled = widget.slots.values[index].isNotEmpty;
      final Widget content = SizedBox(
        height: height,
        child: Center(child: editor),
      );
      if (skin.ascii) {
        return Builder(
          builder: (BuildContext context) => CustomPaint(
            painter: _Cell(
              rule: index == 0 ? null : Color(widget.theme.colors.muted),
              fill: Focus.of(context).hasFocus && !disabled
                  ? Color(face!.palette.primaryContainer)
                  : null,
            ),
            child: content,
          ),
        );
      }
      return StyledField(
        skin: skin,
        enabled: !disabled,
        readOnly: config.readOnly,
        invalid: invalid,
        edgeColor: (face?.brutal ?? false) && filled
            ? Color(face!.shadowColor)
            : null,
        fillColor: face == null ? null : Color(face.digitFill(filled)),
        child: content,
      );
    }

    final List<Widget> digits = <Widget>[
      for (var i = 0; i < nodes.length; i++) ...[
        if (i == widget.slots.separatorPosition && config.separator != null)
          ExcludeSemantics(child: Text(config.separator!, style: skin.text)),
        SizedBox(
          key: ValueKey(i),
          width: fits && !skin.ascii ? math.min(width, share) : width,
          child: Semantics(
            label: widget.slots.name(i, widget.scope?.label?.text),
            child: Focus(
              skipTraversal: true,
              canRequestFocus: false,
              onKeyEvent: (_, event) => key(i, event),
              onFocusChange: (focused) {
                if (focused && i < controllers.length) select(i);
              },
              child: decorate(
                i,
                arcaneEditor(
                  context,
                  controller: controllers[i],
                  focusNode: node(i),
                  enabled: !disabled,
                  readOnly: config.readOnly,
                  onTap: () => select(i),
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  autofillHints: i == 0
                      ? const [AutofillHints.oneTimeCode]
                      : null,
                  obscureText: config.obscure,
                  enableSuggestions: false,
                  autocorrect: false,
                  style: digitStyle(widget.slots.values[i].isNotEmpty),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (text) => change(i, text),
                  // The editor keeps room for its caret behind the digit.
                  decoration: bareInput.copyWith(
                    isCollapsed: true,
                    contentPadding: EdgeInsets.only(
                      left: widget.slots.values[i].isEmpty
                          ? 0
                          : NativeLook.from(context).caret.width + 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: skin.captionGap,
      children: [
        if (config.label case final label?)
          WholePixels.words(Text(label, style: skin.caption)),
        // Digits run from left to right in every script.
        Directionality(
          textDirection: TextDirection.ltr,
          child: skin.ascii
              ? StyledField(
                  skin: skin,
                  enabled: !disabled,
                  invalid: invalid,
                  readOnly: config.readOnly,
                  ticked: false,
                  hug: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: cellWidth / 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (final Widget digit in digits)
                          digit.key == null ? digit : Flexible(child: digit),
                      ],
                    ),
                  ),
                )
              : Wrap(
                  spacing: fits ? tight : loose,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: digits,
                ),
        ),
        if (config.error case final message?)
          FieldNote(skin, message, error: true),
      ],
    );
  }
}

double _textWidth(BuildContext context, String text, TextStyle style) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final double width = painter.width;
  painter.dispose();
  return width;
}

/// Rule before one digit of a framed code, and the block behind the digit
/// that is being typed.
class _Cell extends CustomPainter {
  const _Cell({this.rule, this.fill});
  final Color? rule, fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (fill case final Color fill) {
      canvas.drawRect(
        Rect.fromLTRB(4, cellHeight, size.width - 4, size.height - cellHeight),
        Paint()..color = fill,
      );
    }
    if (rule case final Color rule) {
      canvas.drawRect(
        Rect.fromLTRB(-.75, 9, .75, size.height - 9),
        Paint()..color = rule,
      );
    }
  }

  @override
  bool shouldRepaint(_Cell old) => old.rule != rule || old.fill != fill;
}
