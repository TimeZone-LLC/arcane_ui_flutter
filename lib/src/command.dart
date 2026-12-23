import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/command_slab.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/menu_rows.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/prompt_line.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show isStudio;
import 'package:flutter/material.dart';

/// Search field, headings, actions and key hints of a command palette, drawn
/// with the menu rows of the theme.
class CommandList extends StatelessWidget {
  const CommandList(this.content, this.theme, this.render, {super.key});

  final a.Collection content;
  final a.ArcaneTheme theme;
  final Widget Function(a.Widget) render;

  /// The shared palette leads with its search field. Anything else in the
  /// region is content of its own.
  static a.Collection? partsOf(a.Widget child) =>
      child is a.Collection && child.children.firstOrNull is a.TextInput
      ? child
      : null;

  @override
  Widget build(BuildContext context) {
    if (theme.colors.roles != null && standsOnSlabs(theme)) {
      return SlabCommands(content, theme, render);
    }
    final NativeLook look = NativeLook.from(context);
    final MenuLook rows = look.commands;
    final Paper paper = look.paper(PaperKind.dialog);
    final Color muted = legible(theme.colors.muted, paper.ink.toARGB32(), <int>[
      paper.fill.toARGB32(),
    ]);
    final Iterable<a.Widget> items = content.children.skip(1);
    final a.Widget? last = items.lastOrNull;
    final a.Text? hints = last is a.Text && last.muted ? last : null;
    // In a character theme the list is a numbered prompt.
    final a.ThemePalette? cells =
        theme.controls.buttonStyle == a.ButtonStyleId.ascii
        ? theme.colors.roles
        : null;
    if (look.palette case final PaletteLook palette when cells == null) {
      return _flush(
        context,
        look,
        palette,
        rows,
        paper.ink,
        muted,
        items,
        hints,
      );
    }
    int count = 0;
    final Widget list = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final a.Widget item in items)
          if (item is a.Button && item.label != null && item.child == null)
            _row(
              context,
              item,
              look,
              rows,
              paper.ink,
              muted,
              number: cells == null ? null : ++count,
            )
          else if (item is a.Text && item.weight == a.FontWeight.bold)
            Semantics(
              header: true,
              child: cells == null
                  ? look.menuHeading(item.data, rows, paper.ink)
                  : Padding(
                      padding: rows.margin.add(rows.padding),
                      child: Text(
                        item.data,
                        style: rows.text.copyWith(
                          fontSize: 16,
                          color: Color(cells.secondaryForeground),
                        ),
                      ),
                    ),
            )
          else if (item is a.Text && item != hints)
            Padding(
              padding: rows.margin.add(rows.padding),
              child: Text(item.data, style: rows.text.copyWith(color: muted)),
            )
          else if (item != hints)
            render(item),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (cells == null) ...<Widget>[
          render(content.children.first),
          SizedBox(height: content.gap),
        ] else
          PromptLine(
            child: render(
              PromptInput(
                content.children.first as a.TextInput,
                room: const EdgeInsets.only(top: 11, bottom: 13),
              ),
            ),
          ),
        list,
        if (hints != null) ...<Widget>[
          look.menuRule,
          Padding(
            padding: rows.margin
                .add(
                  rows.padding
                      .resolve(Directionality.of(context))
                      .copyWith(bottom: 0),
                )
                .add(EdgeInsetsDirectional.only(end: cells == null ? 0 : 86)),
            child: PaletteHints(
              hints,
              rows.text.copyWith(
                color: muted,
                fontSize: cells == null
                    ? a.crispSize(rows.text.fontFamily ?? '', 12)
                    : null,
                height: 1.6,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// The search field and the hints reach the edges of the dialog.
  Widget _flush(
    BuildContext context,
    NativeLook look,
    PaletteLook palette,
    MenuLook rows,
    Color ink,
    Color muted,
    Iterable<a.Widget> items,
    a.Text? hints,
  ) {
    // A low footer has less room above and below its line.
    final double rise = math.min(
      8,
      (palette.footer(context) - 1 - palette.noteLine) / 2,
    );
    final a.TextInput field = content.children.first as a.TextInput;
    final BorderSide line =
        palette.footRule ?? BorderSide(color: Color(look.p.border));
    final TextStyle small = rows.text.copyWith(
      color: rows.noteInk ?? muted,
      fontSize: palette.noteSize,
      height: palette.noteLine / palette.noteSize,
      fontWeight: palette.noteWeight,
    );
    final Widget glass = LucideMark(
      a.ArcaneIcon.search(),
      size: palette.icon,
      color: palette.field == PaletteField.bare ? muted : ink,
    );
    final Widget list = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final a.Widget item in items)
          if (item is a.Button && item.label != null && item.child == null)
            _row(
              context,
              item,
              look,
              rows,
              ink,
              muted,
              indent:
                  isStudio(theme) &&
                  items.any(
                    (a.Widget other) => other is a.Button && other.icon != null,
                  ),
            )
          else if (item is a.Text && item.weight == a.FontWeight.bold)
            Semantics(
              header: true,
              child: switch (palette.heading) {
                final TextStyle heading => Padding(
                  padding: palette.headInset ?? rows.padding,
                  child: Text(item.data, style: small.merge(heading)),
                ),
                _ => look.menuHeading(item.data, rows, ink),
              },
            )
          else if (item is a.Text && item != hints)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                item.data,
                textAlign: TextAlign.center,
                style: rows.text.copyWith(color: ink),
              ),
            )
          else if (item != hints)
            render(item),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (palette.field == PaletteField.bare)
          SearchRow(
            rest: line.color,
            focused: palette.focus ?? muted,
            weight: palette.focusWeight,
            minHeight: palette.search,
            gutter: palette.gutter,
            child: Row(
              spacing: palette.gap,
              children: <Widget>[
                glass,
                Expanded(
                  child: render(
                    a.TextInput(
                      type: field.type,
                      label: field.label,
                      value: field.value,
                      placeholder: field.placeholder,
                      autofocus: field.autofocus,
                      borderless: true,
                      onChanged: field.onChanged,
                      onSubmitted: field.onSubmitted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: palette.fieldRoom,
            child: Row(
              spacing: palette.gap,
              children: <Widget>[
                if (palette.field == PaletteField.beside) glass,
                Expanded(
                  child: render(
                    SearchInput(
                      field,
                      prefix: palette.field == PaletteField.framed
                          ? a.ArcaneIcon.search()
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: palette.results,
          child: look.commandList(list) ?? list,
        ),
        if (hints != null || !palette.closesAbove)
          Container(
            constraints: BoxConstraints(minHeight: palette.footer(context)),
            alignment: AlignmentDirectional.centerStart,
            padding: EdgeInsetsDirectional.fromSTEB(
              palette.noteInset,
              rise,
              palette.noteInset + (palette.closesAbove ? 0 : 68),
              rise,
            ),
            decoration: BoxDecoration(border: Border(top: line)),
            child: hints == null ? null : PaletteHints(hints, small),
          ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    a.Button action,
    NativeLook look,
    MenuLook rows,
    Color ink,
    Color muted, {
    int? number,
    bool indent = false,
  }) {
    // The palette joins a caption and its shortcut with two spaces.
    final String words = action.label!;
    final int split = words.lastIndexOf('  ');
    final RowInk inks = RowInk(rows, ink);
    final PaletteLook? palette = number == null ? look.palette : null;
    final Widget row = TextButton(
      onPressed: action.enabled ? action.onPressed : null,
      clipBehavior: Clip.none,
      style: inks.style(context, theme.targetSize, (Set<WidgetState> states) {
        final TextStyle note = inks.note(states, muted);
        return Row(
          spacing: palette == null ? 10 : 8,
          children: <Widget>[
            if (number != null)
              ExcludeSemantics(
                child: Text(
                  '$number'.padLeft(2, '0'),
                  style: TextStyle(
                    color: action.enabled && !inks.lit(states)
                        ? Color(theme.colors.roles!.warning)
                        : inks.of(states),
                  ),
                ),
              ),
            if (action.icon case final a.ArcaneGlyph icon)
              LucideMark(
                icon,
                size: palette?.icon ?? (number == null ? 16 : 20),
                color: palette?.heading == null || !rows.quietIcons
                    ? inks.of(states)
                    : note.color,
              )
            // The words of the other rows start behind an icon.
            else if (indent)
              SizedBox(
                width: MediaQuery.textScalerOf(context).scale(palette!.icon),
              ),
            Expanded(
              child: Text(split < 0 ? words : words.substring(0, split)),
            ),
            if (split >= 0)
              ConstrainedBox(
                constraints: shortcutRoom(context),
                child: look.shortcut(
                  words.substring(split + 2),
                  note.copyWith(fontSize: look.palette?.shortcut),
                  cap: true,
                ),
              ),
          ],
        );
      }),
      child: const SizedBox.shrink(),
    );
    return rows.margin == EdgeInsets.zero
        ? row
        : Padding(padding: rows.margin, child: row);
  }
}

/// The search field has no box of its own, so the rule below it shows focus.
class SearchRow extends StatefulWidget {
  const SearchRow({
    required this.rest,
    required this.focused,
    required this.child,
    this.weight = 1,
    this.minHeight = 48,
    this.gutter = 12,
    super.key,
  });

  final Color rest, focused;

  /// Thickness of the [focused] rule.
  final double weight;
  final double minHeight, gutter;
  final Widget child;

  @override
  State<SearchRow> createState() => _SearchRowState();
}

class _SearchRowState extends State<SearchRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (bool focused) => setState(() => _focused = focused),
    child: Container(
      constraints: BoxConstraints(minHeight: widget.minHeight),
      padding: EdgeInsets.symmetric(horizontal: widget.gutter),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: _focused ? widget.focused : widget.rest),
        ),
      ),
      // Laid over the row, which keeps its height. It is there without focus
      // as well, because a new layer would replace the editor.
      foregroundDecoration: widget.weight > 1
          ? BoxDecoration(
              border: Border(
                bottom: _focused
                    ? BorderSide(color: widget.focused, width: widget.weight)
                    : BorderSide.none,
              ),
            )
          : null,
      child: widget.child,
    ),
  );
}
