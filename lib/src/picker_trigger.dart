import 'dart:math' as math;
import 'dart:ui' show SemanticsValidationResult;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/feedback.dart' show FieldTarget;
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/press_target.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart' show OneLine;
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

/// Tells a trigger without a face of its own that it opens a calendar.
class DateFieldScope extends InheritedWidget {
  const DateFieldScope({required super.child, super.key});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DateFieldScope>() != null;

  @override
  bool updateShouldNotify(DateFieldScope oldWidget) => false;
}

/// Field that opens a list or a calendar. It keeps dialog keyboard navigation
/// and exposes clearing as an action of its own instead of consuming the
/// trailing tap inside the button.
Widget pickerTrigger(
  BuildContext context,
  a.ChoiceTrigger trigger,
  a.ArcaneTheme theme,
  FocusNode? focus,
  VoidCallback? open,
) {
  final a.PickerFace? face = trigger.face;
  final bool touch = coarsePointer(context);
  final bool date = face?.date ?? DateFieldScope.of(context);
  final FieldSkin skin = FieldSkin(
    theme,
    trigger.size,
    select: true,
    touch: touch,
  );
  final bool enabled = open != null;
  double grown(double size) => MediaQuery.textScalerOf(context).scale(size);
  final double finger = touch ? 44 : 0;

  // Neon tints the fill while it is held, and the clear key under the pointer.
  Widget action(
    VoidCallback? tap,
    Widget child, {
    FocusNode? node,
    double hover = 0,
    double held = .14,
  }) {
    if (!skin.neon) {
      return InkWell(
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        overlayColor: noOverlay,
        onTap: tap,
        focusNode: node,
        child: child,
      );
    }
    return choiceSurface(
      InkWell(
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        borderRadius: BorderRadius.circular(skin.radius),
        overlayColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => Color(skin.face!.ring).withValues(
            alpha: states.contains(WidgetState.pressed)
                ? held
                : states.contains(WidgetState.hovered)
                ? hover
                : 0,
          ),
        ),
        onTap: tap,
        focusNode: node,
        child: child,
      ),
    );
  }

  // A field without a face of its own shares the frame of the select.
  final bool shared = face == null;
  final Widget body = shared
      ? _sharedBody(
          trigger,
          skin,
          date,
          clears: face?.clear != null,
          enabled: enabled,
        )
      : _faceBody(
          trigger,
          face,
          skin,
          touch ? math.max(44, face.field.height) : face.field.height,
          enabled: enabled,
          iconSide: grown(face.iconSize),
          clearing: face.clearsList ? math.max(finger, grown(28)) + 3 : 0,
        );
  final Widget button = Semantics(
    label: trigger.accessibleName,
    hint: trigger.note,
    validationResult: trigger.invalid
        ? SemanticsValidationResult.invalid
        : SemanticsValidationResult.none,
    button: true,
    enabled: enabled,
    expanded: trigger.expanded,
    onTap: open,
    excludeSemantics: true,
    child: action(open, body, node: focus),
  );
  Widget control = StyledField(
    skin: skin,
    enabled: enabled,
    invalid: trigger.invalid,
    expanded: trigger.expanded,
    hug: skin.ascii && date && !shared,
    marksFocus: shared || !skin.classic,
    fillColor: shared ? null : Color(face.fill),
    child: button,
  );
  if (face?.clear case final VoidCallback empty) {
    final VoidCallback? clear = enabled
        ? FieldTarget.clearing(context, empty)
        : null;
    control = Stack(
      children: <Widget>[
        control,
        if (skin.classic)
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: ClassicDrop.width(context) + 2,
            child: ClassicClear(
              skin.face!.palette,
              skin.height,
              label: face!.clearLabel,
              onPressed: clear,
            ),
          )
        else if (face!.clearsList)
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: grown(16) + 16,
            child: PressTarget(
              label: face.clearLabel,
              onTap: clear,
              size: Size(math.max(finger, grown(28)), 0),
              ring: FocusRing.inside(
                theme,
                Color(theme.colors.focusRing),
                radius: skin.studio ? skin.radius : 6,
              ),
              builder: (Set<WidgetState> states) => SizedBox.square(
                dimension: grown(28),
                child: Center(
                  child: LucideMark(
                    a.ArcaneIcon.x(),
                    size: 16,
                    color:
                        enabled &&
                            (states.contains(WidgetState.hovered) ||
                                states.contains(WidgetState.pressed))
                        ? Color(face.field.ink)
                        : skin.hint,
                  ),
                ),
              ),
            ),
          )
        else if (a.ComicPrint.of(theme) case final a.ComicPrint print)
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 0,
            child: PressTarget(
              label: face.clearLabel,
              onTap: clear,
              size: Size(math.max(finger, grown(36)), grown(36)),
              ring: null,
              builder: (Set<WidgetState> states) => comicFade(
                states,
                _comicClear(theme, print, face, states, grown(28)),
              ),
            ),
          )
        else
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 0,
            width: math.max(finger, grown(36)),
            child: Semantics(
              label: face.clearLabel,
              button: true,
              child: action(
                clear,
                _ClearFocus(skin, enabled: enabled),
                hover: .12,
                held: .28,
              ),
            ),
          ),
      ],
    );
  }
  final String? caption = face?.caption;
  final Widget content = Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: skin.ascii && date
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.stretch,
    spacing: face?.gap ?? skin.captionGap,
    children: <Widget>[
      if (caption != null)
        ExcludeSemantics(
          child: WholePixels.words(Text(caption, style: skin.caption)),
        ),
      control,
    ],
  );
  if (date && skin.classic) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: SizedBox(width: 240, child: content),
    );
  }
  return content;
}

Widget _comicClear(
  a.ArcaneTheme theme,
  a.ComicPrint print,
  a.PickerFace face,
  Set<WidgetState> states,
  double side,
) {
  final ComicTint? tint = comicTint(print, states, bold: true);
  return Center(
    child: CustomPaint(
      foregroundPainter: states.ringed
          ? focusMark(theme, fill: Colors.transparent, joined: true)
          : null,
      child: SizedBox.square(
        dimension: side,
        child: DecoratedBox(
          decoration: tint == null
              ? const BoxDecoration()
              : InkBox(fill: tint.fill, line: Color(print.line), weight: 2),
          child: Center(
            child: LucideMark(
              a.ArcaneIcon.x(),
              size: face.iconSize,
              color: tint?.ink ?? Color(face.iconInk),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Focus of the button that clears a date, over the icon of its field.
class _ClearFocus extends StatelessWidget {
  const _ClearFocus(this.skin, {required this.enabled});
  final FieldSkin skin;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final bool focused = enabled && Focus.of(context).hasFocus && keyboardInUse;
    return CustomPaint(
      foregroundPainter: !focused
          ? null
          : FocusRing.inside(
              skin.theme,
              legible(
                skin.face?.ring ?? skin.theme.colors.focusRing,
                skin.theme.colors.ink,
                <int>[
                  Color.alphaBlend(
                    skin.fill,
                    Color(skin.theme.colors.background),
                  ).toARGB32(),
                ],
                ratio: 3,
              ),
              radius: skin.ascii || skin.book || skin.ruled ? 0 : 3,
            ),
    );
  }
}

Widget _sharedBody(
  a.ChoiceTrigger trigger,
  FieldSkin skin,
  bool date, {
  required bool clears,
  required bool enabled,
}) => ConstrainedBox(
  constraints: BoxConstraints(minHeight: skin.height),
  child: Padding(
    padding: skin.selectPadding,
    child: Row(
      spacing: 8,
      children: <Widget>[
        Expanded(
          child: _Value(trigger, _valueStyle(trigger, skin, enabled: enabled)),
        ),
        if (date && !skin.ascii && !skin.classic)
          LucideMark(
            clears ? a.ArcaneIcon.x() : a.ArcaneIcon.calendar(),
            size: 16,
            color: skin.hint,
          )
        else
          skin.selectIcon(enabled: enabled),
      ],
    ),
  ),
);

/// A prompt takes the ink of a hint until something has been chosen.
TextStyle _valueStyle(
  a.ChoiceTrigger trigger,
  FieldSkin skin, {
  required bool enabled,
}) {
  final TextStyle value = skin.value(enabled: enabled);
  return !trigger.empty || !enabled && (skin.ascii || skin.classic)
      ? value
      : value.copyWith(color: skin.hint);
}

/// The words of a trigger. A time keeps its order on a right-to-left page. No
/// list has the words of a prompt, so only what is chosen is cut to one line.
class _Value extends StatelessWidget {
  const _Value(this.trigger, this.style);
  final a.ChoiceTrigger trigger;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final String words = trigger.label!;
    final TextAlign? align = trigger.ownDirection
        ? pageAlign(context, null)
        : null;
    final TextDirection? side = trigger.ownDirection
        ? wordDirection(words)
        : null;
    return trigger.empty
        ? Text(words, style: style, textAlign: align, textDirection: side)
        : OneLine(words, style: style, textAlign: align, textDirection: side);
  }
}

/// The value of a drop-down list, which turns into a selection with the focus.
Widget _classicValue(
  a.ChoiceTrigger trigger,
  FieldSkin skin, {
  required bool enabled,
}) => Builder(
  builder: (BuildContext context) {
    final bool picked = enabled && Focus.of(context).hasFocus;
    final a.ThemePalette p = skin.face!.palette;
    final Widget value = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      child: WholePixels(
        child: _Value(
          trigger,
          _valueStyle(
            trigger,
            skin,
            enabled: enabled,
          ).copyWith(color: picked ? Color(p.primaryForeground) : null),
        ),
      ),
    );
    return picked
        ? CustomPaint(
            foregroundPainter: DottedFocus(Color(p.primaryForeground)),
            child: ColoredBox(color: Color(p.primary), child: value),
          )
        : value;
  },
);

/// [clearing] is the room for a clear button in front of the mark.
Widget _faceBody(
  a.ChoiceTrigger trigger,
  a.PickerFace face,
  FieldSkin skin,
  double height, {
  required bool enabled,
  required double iconSide,
  required double clearing,
}) {
  final a.FieldFace f = face.field;
  if (f.classic) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 2, 2),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height - 4),
        child: Row(
          spacing: 4,
          children: <Widget>[
            Expanded(child: _classicValue(trigger, skin, enabled: enabled)),
            // The cross stands over the end of the field.
            if (face.clear != null)
              Builder(
                builder: (BuildContext context) =>
                    SizedBox(width: ClassicDrop.width(context) - 8),
              ),
            ClassicDrop(f.palette, height - 4, enabled: enabled),
          ],
        ),
      ),
    );
  }
  final bool shrink = f.ascii && face.date;
  final int weight = trigger.empty ? f.hintWeight : face.weight;
  Widget mark = Text(
    face.glyph,
    textScaler: TextScaler.noScaling,
    style: TextStyle(
      fontFamily: face.iconFont ? 'ArcaneLucide' : f.font,
      fontFamilyFallback: face.iconFont ? null : faceFallback(f.font),
      package: face.iconFont ? 'arcane_ui_flutter' : null,
      fontSize: iconSide,
      height: 1,
      fontWeight: FontWeight.normal,
      color: Color(face.iconInk),
    ),
  );
  // The clear button of NeuComic draws the mark itself.
  if (f.comic && face.clear != null) {
    mark = SizedBox.square(dimension: iconSide);
  } else if (f.neon) {
    mark = pickerCell(f, mark, height);
  }
  final double side = f.ascii ? f.paddingX : face.padding + f.borderWidth;
  return Padding(
    padding: EdgeInsetsDirectional.only(
      start: side,
      end: f.neon ? f.borderWidth : side,
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Padding(
        // Enlarged words stay between the marks of the frame.
        padding: EdgeInsets.symmetric(vertical: f.ascii ? 6 : 0),
        child: Row(
          mainAxisSize: shrink ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: f.ascii ? f.fontSize * .602 : 0,
          children: <Widget>[
            Flexible(
              fit: shrink ? FlexFit.loose : FlexFit.tight,
              child: _Value(
                trigger,
                TextStyle(
                  fontFamily: f.font,
                  fontFamilyFallback: faceFallback(f.font),
                  fontSize: skin.text.fontSize,
                  color: _valueStyle(trigger, skin, enabled: enabled).color,
                  fontWeight: FontWeight.values[weight ~/ 100 - 1],
                  letterSpacing: 0,
                  fontFeatures: f.book
                      ? const <FontFeature>[FontFeature.liningFigures()]
                      : null,
                ),
              ),
            ),
            if (clearing > 0) SizedBox(width: clearing),
            mark,
          ],
        ),
      ),
    ),
  );
}
