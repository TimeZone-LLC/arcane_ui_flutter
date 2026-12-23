import 'dart:math' as math;
import 'dart:typed_data' show Uint8List;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/card_image.dart' show nativeImageProvider;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/pulse.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:flutter/material.dart';

/// Old-style figures are too small to count with in a badge.
List<FontFeature>? _figures(a.ArcaneTheme theme) =>
    theme.controls.buttonStyle == a.ButtonStyleId.knowledgeBase
    ? const [FontFeature.liningFigures()]
    : null;

Widget nativeAvatarBadge(
  BuildContext context,
  a.ArcaneAvatarBadge badge,
  a.ArcaneTheme theme,
) {
  final content = badge.content;
  final bool classic = theme.surfaceStyle == a.SurfaceStyle.classic;
  final double size = !classic
      ? badge.size.toDouble()
      : content == null
      ? 8
      : 16;
  final look = badge.look(theme);
  final body = Container(
    height: size,
    width: content == null ? size : null,
    constraints: BoxConstraints(minWidth: size),
    padding: content == null ? null : const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      color: Color(look.fill),
      border: Border.all(
        color: Color(look.edge),
        width: classic ? 1 : look.stroke,
        strokeAlign: classic
            ? BorderSide.strokeAlignOutside
            : BorderSide.strokeAlignInside,
      ),
      borderRadius: classic ? null : BorderRadius.circular(size / 2),
    ),
    child: content == null
        ? null
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              content,
              style: TextStyle(
                fontSize: classic ? 14 : math.max(1, size - 6),
                color: Color(look.ink),
                height: 1,
                fontWeight: FontWeight.bold,
                fontFeatures: _figures(theme),
              ),
            ),
          ),
  );
  return Semantics(
    label: badge.semantics,
    excludeSemantics: true,
    child: Align(
      widthFactor: 1,
      heightFactor: 1,
      child: motionPulse(context, theme, badge.pulse, body, scale: true),
    ),
  );
}

/// The picture of an avatar, with its initials until one is decoded.
class _Portrait extends StatefulWidget {
  const _Portrait(this.avatar, this.diameter, this.fallback);

  final a.ArcaneAvatar avatar;
  final double diameter;
  final Widget fallback;

  @override
  State<_Portrait> createState() => _PortraitState();
}

class _PortraitState extends State<_Portrait> {
  late ImageProvider? provider = resolve();

  ImageProvider? resolve() {
    final a.ArcaneAvatar avatar = widget.avatar;
    final Uint8List? bytes = avatar.imageBytes;
    return bytes != null && bytes.isNotEmpty
        ? MemoryImage(bytes)
        : nativeImageProvider(avatar.imageUrl?.trim());
  }

  @override
  void didUpdateWidget(_Portrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.avatar.imageUrl != oldWidget.avatar.imageUrl ||
        widget.avatar.imageBytes != oldWidget.avatar.imageBytes) {
      provider = resolve();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider? source = provider;
    if (source == null) return widget.fallback;
    return Image(
      image: ResizeImage.resizeIfNeeded(
        (widget.diameter * MediaQuery.devicePixelRatioOf(context)).ceil(),
        null,
        source,
      ),
      fit: BoxFit.cover,
      frameBuilder: (_, Widget child, int? frame, _) =>
          frame == null ? widget.fallback : child,
      errorBuilder: (_, _, _) => widget.fallback,
    );
  }
}

Widget nativeAvatar(
  BuildContext context,
  a.ArcaneAvatar avatar,
  a.ArcaneTheme theme,
  bool disabled,
) {
  final colors = theme.colors;
  final radius = BorderRadius.circular(avatar.radius(theme));
  final badge = avatar.status;
  final style = a.AvatarFace(avatar, theme);
  final String? family = style.ascii
      ? 'ArcaneMono'
      : style.brutal || style.comic || style.minimal
      ? theme.typefaces.controlOrSans
      : style.classic
      ? theme.font
      : null;
  final textStyle = TextStyle(
    color: Color(style.ink),
    fontSize: style.fontSize,
    fontWeight: FontWeight.values[style.weight ~/ 100 - 1],
    fontFamily: family,
    fontFamilyFallback: faceFallback(family),
    letterSpacing: style.brutal ? style.fontSize * .04 : null,
    height: style.lineHeight,
    fontFeatures: _figures(theme),
  );
  final fallback = Padding(
    padding: EdgeInsets.all(
      style.ascii
          ? 0
          : style.classic
          ? 2
          : style.diameter * .10,
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: style.ascii
          ? Text.rich(
              TextSpan(
                style: textStyle.copyWith(
                  color: Color(style.palette?.primary ?? colors.accent),
                ),
                children: [
                  const TextSpan(text: '('),
                  TextSpan(text: avatar.fallback, style: textStyle),
                  const TextSpan(text: ')'),
                ],
              ),
            )
          : WholePixels.when(
              style.classic,
              child: Text(
                avatar.fallback,
                // The initials of a stack would run into each other.
                textScaler: style.studio ? TextScaler.noScaling : null,
                style: textStyle,
              ),
            ),
    ),
  );
  final double inset = badge == null ? 0 : style.badgeInset(badge);
  // The row of Ascii initials is as wide as the portrait, only lower.
  final double side = style.ascii ? -2 : inset;
  final face = SizedBox.square(
    dimension: style.diameter,
    child: Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: style.ascii ? BorderRadius.zero : radius,
          child: DecoratedBox(
            decoration: BoxDecoration(color: Color(style.fill)),
            child: _Portrait(avatar, style.diameter, fallback),
          ),
        ),
        if (style.palette case final a.ThemePalette palette
            when style.classic && avatar.borderColor == null)
          CustomPaint(painter: ClassicBevel(palette, ClassicEdge.pane))
        else if (style.borderWidth > 0)
          DecoratedBox(
            decoration: BoxDecoration(
              border: crisp(
                theme,
                Border.all(
                  width: style.borderWidth,
                  color: Color(style.border),
                ),
              ),
              borderRadius: radius,
            ),
          ),
        if (badge != null)
          Positioned(
            top: badge.position.top ? inset : null,
            bottom: badge.position.top ? null : inset,
            left: badge.position.left ? side : null,
            right: badge.position.left ? null : side,
            child: nativeAvatarBadge(context, badge, theme),
          ),
      ],
    ),
  );
  final interactive = avatar.onTap != null;
  final target = math.max(48.0, theme.targetSize);
  final labeled = Semantics(
    label: avatar.semantics,
    image: !interactive,
    excludeSemantics: true,
    child: style.shadow == 0
        ? face
        : DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: Color(style.shadowInk),
                  offset: Offset(style.shadow, style.shadow),
                ),
              ],
            ),
            child: face,
          ),
  );
  return Align(
    widthFactor: 1,
    heightFactor: 1,
    child: interactive
        ? TextButton(
            // The portrait already clips itself. A backgroundBuilder changes
            // TextButton's default clip and would crop the presence badge.
            clipBehavior: Clip.none,
            style: TextButton.styleFrom(
              minimumSize: Size.square(target),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: radius),
            ),
            onPressed: disabled ? null : avatar.onTap,
            child: labeled,
          )
        : labeled,
  );
}
