import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/menu_rows.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/prompt_line.dart';
import 'package:flutter/material.dart';

/// Command palette of Neubrutalism: a search bar and a bar of key hints ruled
/// off from edge to edge, with the rows between them.
class SlabCommands extends StatelessWidget {
  const SlabCommands(this.content, this.theme, this.render, {super.key});

  final a.Collection content;
  final a.ArcaneTheme theme;
  final Widget Function(a.Widget) render;

  @override
  Widget build(BuildContext context) {
    final NativeLook look = NativeLook.from(context);
    final MenuLook rows = look.menu();
    final Paper paper = look.paper(PaperKind.dialog);
    final BorderSide rule = BorderSide(color: Color(look.p.border), width: 3);
    final Color muted = legible(theme.colors.muted, paper.ink.toARGB32(), <int>[
      paper.fill.toARGB32(),
    ]);
    final Iterable<a.Widget> items = content.children.skip(1);
    final a.Widget? last = items.lastOrNull;
    final a.Text? hints = last is a.Text && last.muted ? last : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(border: Border(bottom: rule)),
          child: Row(
            spacing: 12,
            children: <Widget>[
              LucideMark(a.ArcaneIcon.search(), size: 20, color: muted),
              Expanded(
                child: render(
                  PromptInput(
                    content.children.first as a.TextInput,
                    room: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final a.Widget item in items)
                if (item is a.Button && item.label != null)
                  _row(context, item, rows, paper)
                else if (item is a.Text && item.weight == a.FontWeight.bold)
                  Semantics(
                    header: true,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 4),
                      child: Text(
                        item.data,
                        style: rows.text.copyWith(
                          color: muted,
                          fontSize: 12,
                          height: 1.7,
                        ),
                      ),
                    ),
                  )
                else if (item is a.Text && item != hints)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Text(
                      item.data,
                      style: rows.text.copyWith(color: paper.ink),
                    ),
                  )
                else if (item != hints)
                  render(item),
            ],
          ),
        ),
        // The close button of the dialog stands at the end of this bar.
        Container(
          constraints: BoxConstraints(minHeight: look.palette!.footer(context)),
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 96, 8),
          decoration: BoxDecoration(border: Border(top: rule)),
          child: hints == null
              ? null
              : PaletteHints(
                  hints,
                  look
                      .type(theme.font, 12, line: 19.2, weight: 500)
                      .copyWith(color: muted),
                ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    a.Button action,
    MenuLook rows,
    Paper paper,
  ) {
    // The palette joins a caption and its shortcut with two spaces.
    final String words = action.label!;
    final int split = words.lastIndexOf('  ');
    final RowInk inks = RowInk(rows, paper.ink);
    return Padding(
      padding: rows.margin,
      child: TextButton(
        onPressed: action.enabled ? action.onPressed : null,
        clipBehavior: Clip.none,
        style: inks.style(context, theme.targetSize, (Set<WidgetState> states) {
          final Color color = inks.of(states);
          return Row(
            spacing: 10,
            children: <Widget>[
              if (action.icon case final a.ArcaneGlyph icon)
                LucideMark(icon, size: 20, color: color),
              Expanded(
                child: Text(split < 0 ? words : words.substring(0, split)),
              ),
              if (split >= 0)
                ConstrainedBox(
                  constraints: shortcutRoom(context),
                  child: _key(words.substring(split + 2), rows.text, color),
                ),
            ],
          );
        }),
        child: const SizedBox.shrink(),
      ),
    );
  }

  Widget _key(String keys, TextStyle text, Color ink) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(border: Border.all(color: ink, width: 2)),
    child: Text(
      keys,
      style: text.copyWith(color: ink, fontSize: 12, height: 1.4),
    ),
  );
}
