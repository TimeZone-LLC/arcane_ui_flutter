import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:flutter/material.dart';

/// A borderless input that fills the height of its prompt, so a finger lands
/// on it anywhere.
class PromptInput extends a.TextInput {
  PromptInput(a.TextInput input, {required this.room})
    : super(
        key: input.key,
        borderless: true,
        type: input.type,
        label: input.label,
        value: input.value,
        placeholder: input.placeholder,
        fullWidth: input.fullWidth,
        autofocus: input.autofocus,
        onChanged: input.onChanged,
        onSubmitted: input.onSubmitted,
      );

  final EdgeInsets room;
}

/// A search field in its frame. The icon stands for the label, which is only
/// announced.
class SearchInput extends a.TextInput {
  SearchInput(a.TextInput input, {super.prefix})
    : super(
        key: input.key,
        type: input.type,
        label: input.label,
        value: input.value,
        placeholder: input.placeholder,
        fullWidth: true,
        autofocus: input.autofocus,
        onChanged: input.onChanged,
        onSubmitted: input.onSubmitted,
      );
}

/// The keys below a palette. Each hint stays whole when the line has to break.
class PaletteHints extends StatelessWidget {
  const PaletteHints(this.hints, this.style, {super.key});
  final a.Text hints;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final List<String> parts = <String>[
      for (final String hint in hints.data.split('   '))
        hint.replaceAll(' ', '\u00a0'),
    ];
    if (Directionality.of(context) == TextDirection.ltr) {
      return Text(parts.join('   '), semanticsLabel: hints.data, style: style);
    }
    // On one line of a mirrored page the arrows would leave their word.
    return Semantics(
      label: hints.data,
      excludeSemantics: true,
      child: Wrap(
        spacing: 10,
        children: <Widget>[
          for (final String part in parts)
            Text(part, textDirection: TextDirection.ltr, style: style),
        ],
      ),
    );
  }
}

/// A search field without a frame, typed behind a `>` and ruled off from its
/// results.
class PromptLine extends StatefulWidget {
  const PromptLine({required this.child, super.key});
  final Widget child;

  @override
  State<PromptLine> createState() => _PromptLineState();
}

class _PromptLineState extends State<PromptLine> {
  bool focused = false;

  @override
  Widget build(BuildContext context) {
    final NativeLook look = NativeLook.from(context);
    final a.ThemePalette p = look.theme.colors.roles!;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (bool value) => setState(() => focused = value),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              const SizedBox(width: cellWidth),
              ExcludeSemantics(
                child: Text(
                  '>',
                  style: look.menu().text.copyWith(
                    fontSize: 16,
                    color: Color(focused ? p.secondaryForeground : p.primary),
                  ),
                ),
              ),
              const SizedBox(width: cellWidth),
              Expanded(child: widget.child),
            ],
          ),
          SizedBox(
            width: double.infinity,
            height: 1,
            child: CustomPaint(
              painter: focused
                  ? CellRulePainter(Color(p.secondaryForeground), weight: 1)
                  : CellRulePainter(
                      Color(p.border),
                      weight: 1,
                      dash: 3,
                      gap: 3,
                    ),
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
