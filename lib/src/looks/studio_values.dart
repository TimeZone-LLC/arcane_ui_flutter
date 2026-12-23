import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart' show Skin;
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

/// Plain text takes the type of the grid. Any other value brings its own.
a.Widget _value(a.Widget value, Skin skin) => switch (value) {
  a.Text(
    size: null,
    family: null,
    style: null,
    heading: false,
    role: a.TextRole.inline,
  )
      when value is! a.TextSpan =>
    value.inType(
      a.FontFamily.mono,
      a.TextStyle(
        fontSize: skin.denseNote,
        height: skin.denseLine / skin.denseNote,
      ),
    ),
  _ => value,
};

/// Keys and values in the frame of a table, both in mono. A list without room
/// for two columns sets each value under its key.
Widget studioValues(
  a.KeyValueTable table,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme,
) {
  final NativeLook look = NativeLook.of(theme);
  final TableLook grid = look.table;
  final Skin skin = Skin(theme);
  final double inset = theme.controls.paddingX;
  final EdgeInsets lead = EdgeInsets.symmetric(
    vertical: (theme.controls.heightMd - skin.denseLine) / 2,
  );
  final TextStyle key = look.type(
    look.fonts.mono,
    skin.denseNote,
    line: skin.denseLine,
    weight: 600,
    color: Color(theme.colors.ink),
  );
  return TableRegion(
    look: grid,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double width = box.hasBoundedWidth
            ? box.maxWidth
            : MediaQuery.sizeOf(context).width;
        final bool stacked =
            width < MediaQuery.textScalerOf(context).scale(16) * skin.pairRoom;
        final double room = width - 2 * inset;
        final double names = math
            .min(room * .5, table.keyWidth ?? room * .35)
            .roundToDouble();
        Widget row(int index, a.KeyValueRow entry) {
          final Widget name = Padding(
            padding: lead,
            child: Text(entry.key, style: key),
          );
          final Widget value = Padding(
            padding: lead,
            child: render(_value(entry.value, skin)),
          );
          return Container(
            width: width,
            decoration: index.isOdd ? grid.band(grid.stripe) : null,
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: Semantics(
              container: true,
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[name, value],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(width: names, child: name),
                        SizedBox(width: inset + 1),
                        Expanded(child: value),
                      ],
                    ),
            ),
          );
        }

        return Stack(
          children: <Widget>[
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final (int index, a.KeyValueRow entry)
                    in table.rows.indexed)
                  row(index, entry),
              ],
            ),
            if (!stacked)
              PositionedDirectional(
                start: inset + names,
                top: 0,
                bottom: 0,
                width: 1,
                child: DecoratedBox(
                  decoration: FineBox(fill: grid.headLine.color),
                ),
              ),
          ],
        );
      },
    ),
  );
}
