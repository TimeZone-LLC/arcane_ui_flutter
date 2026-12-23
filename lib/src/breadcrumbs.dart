import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/house.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:flutter/material.dart';

Widget breadcrumbs(
  a.BreadcrumbTrail trail,
  a.BuildContext context,
  Widget Function(a.Widget) render, {
  required bool disabled,
  required bool touch,
}) {
  final source = trail.source;
  final theme = context.theme;
  final face = a.BreadcrumbFace(theme, trail);
  final bool book = face.style == a.ButtonStyleId.knowledgeBase;
  final bool shadcn = face.style == a.ButtonStyleId.shadcn;
  // A finger also gets the gaps around a crumb.
  final double reach = shadcn && touch ? face.gap : 0;
  final a.ComicPrint? print = a.ComicPrint.of(theme);
  final bool house = isHouse(theme);
  final bool studio = isStudio(theme);
  final bool neon = isNeon(theme);
  bool pointed(Set<WidgetState> states) =>
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.pressed);
  bool highlighted(Set<WidgetState> states) =>
      pointed(states) ||
      print == null && !face.ascii && states.contains(WidgetState.focused);
  // A focused link of Arcane has a ring instead of the line.
  bool underlined(Set<WidgetState> states) =>
      house || studio ? pointed(states) : highlighted(states);

  /// Feedback behind the words of a link, or null where their ink answers.
  final ButtonLayerBuilder? surface = shadcn
      ? bareSurface
      : book || face.ascii
      ? buttonFeedback(theme, a.ButtonVariant.ghost, words: true, ringOutset: 6)
      : print != null
      ? (_, states, child) => CustomPaint(
          foregroundPainter: states.ringed
              ? focusMark(theme, fill: Colors.white)
              : null,
          child: child,
        )
      : house
      // The row has no edge. Its ring stands off the words.
      ? (context, states, child) =>
            houseFeedback(context, theme, states, child!, radius: 4, bare: true)
      : studio
      ? (_, states, child) =>
            studioFeedback(theme, states, child!, radius: 2, words: true)
      : neon
      ? (_, states, child) => neonFocus(
          face.palette!,
          ColoredBox(
            color: Color(
              face.palette!.ring,
            ).withValues(alpha: states.contains(WidgetState.pressed) ? .12 : 0),
            child: child,
          ),
          on: states.ringed,
          radius: 2,
        )
      : null;

  Widget item(int index) {
    final entry = trail.entry(index);
    final label = source.items[index].label;
    final action = disabled
        ? null
        : entry.activate ?? a.linkAction(context, entry.destination, label);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (entry.icon case final icon?) render(icon),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: face.themed && action != null
                  ? null
                  : Color(entry.current ? face.current : face.link),
              fontSize: face.fontSize,
              fontFamily: face.themed ? face.font : null,
              fontFamilyFallback: faceFallback(face.themed ? face.font : null),
              height: face.themed ? face.height : null,
              letterSpacing: face.themed ? 0 : null,
              fontWeight: face.themed
                  ? FontWeight.values[face.weight(entry.current) ~/ 100 - 1]
                  : null,
              decoration: action == null || face.themed && !face.underlined
                  ? null
                  : TextDecoration.underline,
              decorationThickness: face.underlined ? 2 : null,
            ),
          ),
        ),
      ],
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: face.gap - reach,
      children: [
        if (index > 0)
          ExcludeSemantics(
            child: ExcludeFocus(
              child: IgnorePointer(
                child: source.customSeparator != null
                    ? render(source.customSeparator!)
                    : face.iconDivider
                    ? LucideMark(
                        a.ArcaneIcon.chevronRight(),
                        size: face.fontSize,
                        color: Color(face.separator),
                      )
                    : Builder(
                        builder: (BuildContext context) => Text(
                          labelAlongLine(context, face.divider),
                          style: TextStyle(
                            fontSize: face.fontSize,
                            fontFamily: face.font,
                            fontFamilyFallback: faceFallback(face.font),
                            color: Color(face.separator),
                            height: face.height,
                            fontWeight: FontWeight
                                .values[face.dividerWeight ~/ 100 - 1],
                            letterSpacing: 0,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        Flexible(
          child: MergeSemantics(
            child: Semantics(
              container: true,
              selected: entry.current ? true : null,
              link: action != null && entry.destination != null,
              button: action != null && entry.destination == null,
              child: action == null
                  ? Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: index > 0 ? reach : 0,
                        end: index < source.items.length - 1 ? reach : 0,
                      ),
                      child: content,
                    )
                  : face.themed
                  ? TextButton(
                      isSemanticButton: null,
                      clipBehavior: Clip.none,
                      onPressed: action,
                      style: ButtonStyle(
                        padding: WidgetStatePropertyAll(
                          EdgeInsetsDirectional.only(
                            start: index > 0 ? reach : 0,
                            end: reach,
                          ),
                        ),
                        minimumSize: WidgetStatePropertyAll(
                          !touch
                              ? Size.zero
                              : book
                              ? const Size.square(44)
                              : Size(0, shadcn || studio ? 44 : 0),
                        ),
                        tapTargetSize: !touch || book || shadcn || studio
                            ? MaterialTapTargetSize.shrinkWrap
                            : MaterialTapTargetSize.padded,
                        visualDensity: VisualDensity.standard,
                        alignment: book
                            ? AlignmentDirectional.centerStart
                            : null,
                        backgroundBuilder: surface,
                        foregroundBuilder: shadcn
                            ? (_, states, child) =>
                                  textFeedback(theme, states, child!)
                            : face.hoverUnderline
                            ? (_, states, child) => DefaultTextStyle.merge(
                                style: TextStyle(
                                  decoration: underlined(states)
                                      ? TextDecoration.underline
                                      : null,
                                ),
                                child: child!,
                              )
                            : null,
                        shape: const WidgetStatePropertyAll(LinearBorder()),
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => Color(
                            print != null && highlighted(states)
                                ? print.captionInk
                                : states.contains(WidgetState.pressed)
                                ? face.held
                                : highlighted(states)
                                ? face.hover
                                : face.link,
                          ),
                        ),
                        textStyle: face.ascii
                            ? WidgetStateProperty.resolveWith(
                                (states) => TextStyle(
                                  leadingDistribution:
                                      TextLeadingDistribution.even,
                                  decoration: highlighted(states)
                                      ? TextDecoration.underline
                                      : TextDecoration.none,
                                ),
                              )
                            : null,
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (states) =>
                              print != null &&
                                  states.contains(WidgetState.pressed)
                              ? comicHeld(print)
                              : face.printStyle && highlighted(states)
                              ? Color(print?.caption ?? face.palette!.primary)
                              : Colors.transparent,
                        ),
                      ),
                      child: content,
                    )
                  : SurfaceAction(
                      theme: theme,
                      words: true,
                      onTap: action,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: theme.targetSize,
                          minHeight: theme.targetSize,
                        ),
                        child: content,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  return Semantics(
    role: SemanticsRole.navigation,
    label: source.label,
    container: true,
    explicitChildNodes: true,
    child: Wrap(
      spacing: face.gap - reach,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [for (var i = 0; i < source.items.length; i++) item(i)],
    ),
  );
}
