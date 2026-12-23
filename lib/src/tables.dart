import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/display_face.dart' show compactCopy;
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/choice_face.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/field_feedback.dart';
import 'package:arcane_ui_flutter/src/house.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart';
import 'package:arcane_ui_flutter/src/looks/studio_values.dart';
import 'package:arcane_ui_flutter/src/menu.dart' show ActionContent;
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/rules.dart';
import 'package:arcane_ui_flutter/src/scrollbar.dart';
import 'package:arcane_ui_flutter/src/selectable_text.dart';
import 'package:arcane_ui_flutter/src/shares.dart';
import 'package:arcane_ui_flutter/src/studio.dart' show isStudio;
import 'package:arcane_ui_flutter/src/table_look.dart';
import 'package:flutter/material.dart';

/// A drawn edge of a header stands inside its cell, so its title takes that
/// much less space to line up with the column.
EdgeInsets cellInsets(
  a.TableFace face,
  TableLook look,
  bool heading, {
  double vertical = 0,
}) => EdgeInsets.symmetric(
  vertical: vertical,
  horizontal: math.max(
    0,
    face.inset - (heading ? look.headArt?.insets.left ?? 0 : 0),
  ),
);

/// Room a cell has at the least when it holds something other than text.
const double _cellWidth = 128;

/// Room each column needs for its longest word and its longest line.
List<Room> _rooms(
  a.StaticTable table,
  a.ArcaneTheme theme,
  TableLook look,
  TextScaler scaler,
) {
  final a.TableFace? face = a.TableFace.resolve(theme);
  final double inset = face?.inset ?? 10;
  TextSpan words(a.Text cell) {
    final a.TextStyle style = cell.resolve(theme);
    return TextSpan(
      text: cell.displayed,
      style: TextStyle(
        fontFamily: style.fontFamily,
        fontFamilyFallback: faceFallback(style.fontFamily),
        fontSize: style.fontSize ?? look.size ?? theme.bodySize,
        fontWeight: FontWeight(style.fontWeight?.value ?? 400),
      ),
    );
  }

  Iterable<a.Text> texts(a.Widget cell) => switch (cell) {
    a.Text() => <a.Text>[cell],
    a.RichText() => cell.children.whereType<a.Text>(),
    _ => const <a.Text>[],
  };

  Room longest(int col) {
    final Iterable<a.Widget> cells = <a.Widget>[
      for (final List<a.Widget> row in table.rows)
        if (col < row.length) compactCopy(row[col], theme),
    ];
    final TextPainter pen = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      text: TextSpan(
        children: <TextSpan>[
          if (table.showHeader && col < table.headers.length)
            TextSpan(
              text:
                  '${look.caption == null ? table.headers[col] : table.headers[col].toUpperCase()}\n',
              style: look.title(face, theme),
            ),
          for (final a.Widget cell in cells) ...<TextSpan>[
            ...texts(cell).map(words),
            const TextSpan(text: '\n'),
          ],
        ],
      ),
    )..layout();
    final double other =
        cells.any((a.Widget cell) => cell is! a.Text && cell is! a.RichText)
        ? scaler.scale(_cellWidth) - 2 * inset
        : 0;
    final double word = math.max(pen.minIntrinsicWidth.ceilToDouble(), other);
    final double line = math.max(pen.maxIntrinsicWidth.ceilToDouble(), word);
    pen.dispose();
    return (
      least: 2 * inset + math.min(scaler.scale(240), word),
      most: 2 * inset + line,
    );
  }

  return <Room>[for (int col = 0; col < table.columnCount; col++) longest(col)];
}

Widget nativeTable(
  a.StaticTable table,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme,
) {
  final text = a.TableLayout.resolve(table, theme);
  if (text != null) return _textTable(text);
  final face = a.TableFace.resolve(theme);
  final TableLook look = NativeLook.of(theme).table;
  final columns = table.columnCount;
  if (columns == 0) return const SizedBox.shrink();
  final hasHeader = table.showHeader && table.headers.isNotEmpty;
  Widget row(int index, List<double> shares, List<double> ends) {
    final heading = index < 0;
    return TableRowFace(
      look: look,
      header: heading,
      state: a.TableLayout.stripes(theme, asked: table.striped) && index.isOdd
          ? TableRowState.striped
          : TableRowState.plain,
      ruled: table.showDividers && index < table.rows.length - 1,
      columns: ends,
      child: Row(
        crossAxisAlignment: look.printed
            ? CrossAxisAlignment.baseline
            : CrossAxisAlignment.start,
        textBaseline: TextBaseline.alphabetic,
        children: [
          for (int col = 0; col < columns; col++)
            SizedBox(
              width: shares[col],
              child: Container(
                constraints: face == null
                    ? null
                    : BoxConstraints(
                        minHeight: heading ? face.headerHeight : face.rowHeight,
                      ),
                alignment: face == null
                    ? null
                    : look.printed
                    ? Alignment.topCenter
                    : Alignment.center,
                decoration: heading && look.headArt != null
                    ? ShapeDecoration(shape: PaperShape(art: look.headArt))
                    : null,
                padding: face == null
                    ? const EdgeInsets.all(10)
                    : cellInsets(face, look, heading, vertical: look.wrapInset),
                child: Semantics(
                  container: true,
                  header: heading,
                  label: !heading && hasHeader ? table.header(col) : null,
                  child: Align(
                    alignment: switch (table.alignment(col)) {
                      a.TextAlign.right => Alignment.topRight,
                      a.TextAlign.left => Alignment.topLeft,
                      a.TextAlign.end => AlignmentDirectional.topEnd,
                      a.TextAlign.center => Alignment.topCenter,
                      _ => AlignmentDirectional.topStart,
                    },
                    child: heading
                        ? TableTitle(
                            a.Text(table.header(col)),
                            look: look,
                            style: look.title(face, theme),
                          )
                        : render(compactCopy(table.cell(index, col), theme)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  return TableRegion(
    look: look,
    child: LayoutBuilder(
      builder: (context, box) {
        final TextScaler scaler = MediaQuery.textScalerOf(context);
        final double least =
            scaler.scale(look.columnWidth ?? face?.columnWidth ?? _cellWidth) *
            columns;
        final double available = math.max(
          least,
          box.hasBoundedWidth ? box.maxWidth : 0,
        );
        final List<Room> rooms = _rooms(table, theme, look, scaler);
        // Phones cannot spare the width of even columns.
        final List<double> shares =
            isHouse(theme) ||
                isStudio(theme) ||
                MediaQuery.sizeOf(context).width <= 608
            ? contentShares(rooms, available)
            : evenShares(<double>[
                for (final Room room in rooms) room.least,
              ], available);
        final List<double> edges = <double>[0];
        for (final double share in shares) {
          edges.add(edges.last + share);
        }
        final double width = edges.last;
        final List<double> ends = <double>[
          for (int i = 1; i < columns; i++) edges[i] / width,
        ];
        final Widget body = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < table.rows.length; i++) row(i, shares, ends),
          ],
        );
        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: table.label,
          child: SideScroll(
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasHeader) row(-1, shares, ends),
                  if (table.stickyHeader)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: table.maxHeight),
                      child: SingleChildScrollView(primary: false, child: body),
                    )
                  else
                    body,
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Puts the value on a line of its own once the two no longer fit side by side.
Widget leaderRow(
  a.LeaderRow row,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme,
  TextStyle Function(a.Text) styleOf,
) => LayoutBuilder(
  builder: (BuildContext context, BoxConstraints box) {
    const double gap = 12, leader = 16;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextPainter pen = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: scaler,
    );
    double widthOf(a.Text text) {
      pen.text = TextSpan(text: text.displayed, style: styleOf(text));
      pen.layout();
      return pen.width;
    }

    final bool stacked =
        widthOf(row.label) + widthOf(row.value) + leader + 2 * gap >
        box.maxWidth;
    pen.dispose();
    final Widget value = render(row.value);
    final Widget line = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: gap,
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: math.max(0, box.maxWidth - leader - gap),
          ),
          child: render(row.label),
        ),
        Expanded(
          child: Padding(
            // Lifts the dots from the foot of the line to its baseline.
            padding: EdgeInsets.only(
              bottom: scaler.scale(styleOf(row.label).fontSize ?? 12) * .45,
            ),
            child: CustomPaint(
              size: const Size(leader, 1),
              painter: Leader(Color(theme.colors.muted)),
            ),
          ),
        ),
        if (!stacked) value,
      ],
    );
    return stacked
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: <Widget>[line, value],
          )
        : line;
  },
);

/// The name beside a value.
Widget _key(String name, TableLook look, Widget Function(a.Widget) render) {
  if (look.caption case final TextStyle caption) {
    // Both stand level with the first line of the value.
    return look.ruled
        ? Text(
            name,
            style: TextStyle(
              fontFamily: caption.fontFamily,
              fontFamilyFallback: caption.fontFamilyFallback,
              fontSize: 12,
              height: 2,
              color: look.headInk,
            ),
          )
        : Text(
            name.toUpperCase(),
            semanticsLabel: name,
            style: caption.copyWith(
              color: look.headInk,
              height: 26 / caption.fontSize!,
            ),
          );
  }
  if (look.keys case final TextStyle keys) return Text(name, style: keys);
  return render(
    look.size == null
        ? a.Text(name, weight: a.FontWeight.w600)
        : a.Text(
            name,
            size: a.FontSize.sm,
            weight: a.FontWeight.w500,
            muted: true,
          ),
  );
}

Widget nativeKeyValues(
  a.KeyValueTable table,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme,
) {
  if (isStudio(theme)) return studioValues(table, render, theme);
  final TableLook look = NativeLook.of(theme).table;
  final Widget rows = LayoutBuilder(
    builder: (context, box) {
      final width = box.hasBoundedWidth
          ? box.maxWidth
          : MediaQuery.sizeOf(context).width;
      final stack = width < MediaQuery.textScalerOf(context).scale(16) * 28;
      final keyWidth = math.min(width * .5, table.keyWidth ?? width * .35);
      return SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, entry) in table.rows.indexed) ...[
              if (index > 0 && table.showDividers)
                DecoratedBox(
                  decoration: look.foot(null),
                  child: SizedBox(width: width, height: look.line.width),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Semantics(
                  container: true,
                  child: Flex(
                    direction: stack ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: stack ? width : keyWidth,
                        child: _key(entry.key, look, render),
                      ),
                      if (stack)
                        render(compactCopy(entry.value, theme))
                      else
                        Expanded(
                          child: render(compactCopy(entry.value, theme)),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
  return look.ruled
      ? DecoratedBox(
          decoration: ShapeDecoration(shape: look.paper.shape),
          child: rows,
        )
      : look.size == null
      ? rows
      : DefaultTextStyle.merge(
          style: TextStyle(fontSize: look.size),
          child: rows,
        );
}

Widget nativeDataTable(
  a.DataTableView view,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme, {
  required bool disabled,
}) {
  final text = a.TableLayout.resolve(view, theme);
  if (text != null) return _textTable(text);
  final TableLook look = NativeLook.of(theme).table;
  return TableRegion(
    look: look,
    child: LayoutBuilder(
      builder: (context, box) {
        final available = box.hasBoundedWidth
            ? box.maxWidth
            : MediaQuery.sizeOf(context).width;
        final face = a.TableFace.resolve(theme, data: true);
        final empty = view.rows.isEmpty;
        final compact = view.canStack && !empty && available < 600;
        final scale = MediaQuery.textScalerOf(context);
        final flexible = view.headings.where((col) => col.width == null).length;
        final ChoiceFace mark = ChoiceFace(
          theme,
          ChoiceKind.checkbox,
          a.ComponentSize.md,
          a.ColorVariant.primary,
          zoom: ChoiceFace.zoomOf(context),
        );
        final bool studio = isStudio(theme);
        final bool dense = face != null && (look.headArt != null || studio);
        final bool touch = coarsePointer(context);
        final double selectWidth = dense
            ? (touch ? 48 + face.inset * 2 : 32)
            : mark.shadcn && !touch
            ? 44
            : math.max(48.0, theme.targetSize) + 16;
        final actionWidth = math.max(104.0, scale.scale(16) * 5);
        final fixed =
            view.headings.fold<double>(0, (n, col) => n + (col.width ?? 0)) +
            (view.selectable ? selectWidth : 0) +
            (view.hasAction ? actionWidth : 0);
        final cellWidth = flexible == 0
            ? 0.0
            : math.max(
                empty ? 0.0 : scale.scale(16) * 8,
                (available - fixed) / flexible,
              );
        final width = compact
            ? available
            : math.max(available, fixed + flexible * cellWidth);
        final List<double> ends = <double>[];
        if (!compact) {
          double at = 0;
          for (final double size in <double>[
            if (view.selectable) selectWidth,
            for (final a.TableHeading heading in view.headings)
              heading.width ?? cellWidth,
            if (view.hasAction) actionWidth,
          ]) {
            if (at > 0) ends.add(at / width);
            at += size;
          }
        }

        Widget checkbox(
          String label,
          bool? value,
          a.VoidCallback? toggle,
          Color ground,
        ) {
          return Semantics(
            label: label,
            child: FieldFeedback(
              theme: theme,
              enabled: !disabled && toggle != null,
              onMark: mark.onMark,
              fill: ground,
              child: mark.decorate(
                Checkbox(
                  overlayColor: noOverlay,
                  value: value,
                  tristate: value == null,
                  onChanged: disabled || toggle == null
                      ? null
                      : (_) => toggle(),
                ),
                selected: value,
                enabled: !disabled && toggle != null,
                compact: true,
                ground: ground,
              ),
            ),
          );
        }

        Widget row(int index) {
          final header = index < 0;
          final record = header ? null : view.rows[index];
          final open = disabled ? null : record?.open;
          Widget cell(
            Widget child,
            double size, {
            a.DataTableTextAlign align = a.DataTableTextAlign.center,
            String? title,
            bool control = false,
          }) {
            final alignment = switch (align) {
              a.DataTableTextAlign.left => Alignment.centerLeft,
              a.DataTableTextAlign.center => Alignment.center,
              a.DataTableTextAlign.right => Alignment.centerRight,
            };
            final content = Container(
              width: compact ? width : size,
              constraints: face == null || compact
                  ? null
                  : BoxConstraints(
                      minHeight: header ? face.headerHeight : face.rowHeight,
                    ),
              alignment: face == null || compact ? null : Alignment.center,
              decoration: header && look.headArt != null
                  ? ShapeDecoration(shape: PaperShape(art: look.headArt))
                  : null,
              child: Padding(
                // A control brings room of its own.
                padding: dense && !compact
                    ? studio && control
                          ? const EdgeInsets.symmetric(horizontal: 8)
                          : cellInsets(face, look, header)
                    : mark.shadcn && !compact
                    ? EdgeInsets.symmetric(
                        horizontal: control ? 0 : face!.inset,
                        vertical: 4,
                      )
                    : EdgeInsets.symmetric(
                        horizontal: mark.neon && !control ? face!.inset : 8,
                        vertical: control && look.printed ? 0 : 8,
                      ),
                child: Semantics(
                  container: true,
                  header: header,
                  label: !compact && !header && view.showHeader ? title : null,
                  child: Align(
                    alignment: alignment,
                    child: DefaultTextStyle.merge(
                      textAlign: TextAlign.values.byName(align.name),
                      child: child,
                    ),
                  ),
                ),
              ),
            );
            if (control || open == null) return content;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: open,
              child: ActionContent(child: content),
            );
          }

          final children = <Widget>[
            if (view.selectable)
              cell(
                record == null
                    ? checkbox(
                        'Select all',
                        view.allSelected,
                        view.toggleAll,
                        look.ground ?? look.head,
                      )
                    : checkbox(
                        'Select ${record.label}',
                        record.selected,
                        record.toggle,
                        record.selected
                            ? look.picked
                            : look.ground ?? look.paper.fill,
                      ),
                selectWidth,
                control: true,
              ),
            for (final (i, heading) in view.headings.indexed) ...[
              if (compact && view.showHeader && !header)
                cell(
                  render(
                    compactCopy(a.Text(heading.title, muted: true), theme),
                  ),
                  width,
                  align: heading.align,
                ),
              if (!compact || !header)
                cell(
                  record == null
                      ? TableTitle(
                          view.heading(i, theme),
                          look: look,
                          style: look.title(face, theme),
                        )
                      : render(compactCopy(record.cells[i], theme)),
                  heading.width ?? cellWidth,
                  align: heading.align,
                  title: heading.title,
                ),
            ],
            if (view.hasAction && (!compact || !header))
              cell(
                record == null
                    ? TableTitle(
                        const a.Text('Action'),
                        look: look,
                        style: look.title(face, theme),
                      )
                    : render(view.openButton(record, theme)),
                actionWidth,
                control: true,
              ),
          ];
          final contents = compact
              ? Column(mainAxisSize: MainAxisSize.min, children: children)
              : header && look.headArt != null
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                )
              : Row(children: children);
          return TableRowFace(
            key: record == null ? null : ValueKey(record.key),
            look: look,
            header: header,
            state: record?.selected == true
                ? TableRowState.picked
                : index.isOdd && a.TableLayout.stripes(theme)
                ? TableRowState.striped
                : TableRowState.plain,
            ruled: view.showDividers && index < view.rows.length - 1,
            columns: ends,
            child: contents,
          );
        }

        final body = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (empty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 24,
                ),
                child: Text(view.emptyMessage, textAlign: TextAlign.center),
              ),
            for (var i = 0; i < view.rows.length; i++) row(i),
          ],
        );
        final content = SizedBox(
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (view.showHeader && (!compact || view.selectable)) row(-1),
              if (view.stickyHeader)
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: view.maxHeight),
                    child: SingleChildScrollView(primary: false, child: body),
                  ),
                )
              else
                body,
            ],
          ),
        );
        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: view.label,
          child: SideScroll(child: content),
        );
      },
    ),
  );
}

/// Use the text's intrinsic widths, including the host text scaler. The
/// scroll area owns any overflow instead of breaking words into letters.
Widget _textTable(a.TableLayout layout) {
  final face = layout.face;
  final rule = Color.lerp(
    Color(layout.colors.background),
    Color(layout.colors.primary),
    .56,
  )!;
  final edge = Color(layout.edge);
  final bool wide = layout.expanded || layout.studio;

  double divider(int index) {
    if (index < 0) return layout.headerRule;
    if (layout.classic ||
        layout.studio ||
        (!layout.comic && index == layout.rows.length - 1)) {
      return 0;
    }
    return layout.rowRule;
  }

  Widget cell(int row, int col) {
    final header = row < 0;
    final last = row == layout.rows.length - 1;
    final style = TextStyle(
      fontSize: header ? face.headerSize : layout.typeSize,
      fontWeight: header
          ? FontWeight.values[face.headerWeight ~/ 100 - 1]
          : FontWeight.w400,
      fontFamily: header ? layout.headerFont : layout.theme.font,
      fontFamilyFallback: faceFallback(
        header ? layout.headerFont : layout.theme.font,
      ),
      letterSpacing: header ? layout.tracking : 0,
      color: Color(header ? layout.headerInk : layout.colors.foreground),
      height: header && layout.comic ? 1.4 : layout.line,
    );
    final align = TextAlign.values.byName(layout.alignments[col].name);
    // Collapsed rules occupy half a line on each side of a row boundary.
    // The outermost rule belongs entirely to the last cell.
    final above = header ? 0.0 : divider(row - 1) / 2;
    final below = last ? divider(row) : divider(row) / 2;
    final text = Text(
      layout.value(row, col),
      style: style,
      textAlign: align,
      softWrap: false,
    );
    Widget result = Padding(
      padding: EdgeInsets.fromLTRB(
        layout.left(header, col),
        layout.top(header) + above,
        layout.right(header),
        layout.bottom(header) + below,
      ),
      child: Semantics(
        container: true,
        header: header,
        label: header ? null : layout.headers[col],
        child: layout.classic
            ? text
            : Builder(
                builder: (context) => fractionalBlock(
                  context,
                  a.TextStyle(fontSize: style.fontSize, height: style.height),
                  text,
                ),
              ),
      ),
    );
    if (layout.ascii) {
      final ticks = style.copyWith(color: rule, height: 1);
      result = Stack(
        children: [
          result,
          if (col > 0)
            Positioned(
              top: layout.top(header),
              left: 0,
              child: ExcludeSemantics(
                child: Text('│', style: style.copyWith(color: rule)),
              ),
            ),
          if (header)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: Text(
                  '${col == 0 ? '' : '┼'}${'─' * 120}',
                  style: ticks,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                ),
              ),
            ),
        ],
      );
    }
    if (layout.classic && !header) {
      result = DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(
            end: BorderSide(color: edge),
            bottom: BorderSide(color: edge),
          ),
        ),
        child: result,
      );
    }
    return Container(
      constraints:
          layout.classic || layout.studio || (header && layout.expanded)
          ? BoxConstraints(
              minHeight: header ? face.headerHeight : face.rowHeight,
            )
          : null,
      alignment: switch (align) {
        TextAlign.center => Alignment.center,
        TextAlign.right => Alignment.centerRight,
        TextAlign.end => AlignmentDirectional.centerEnd,
        TextAlign.start => AlignmentDirectional.centerStart,
        _ => Alignment.centerLeft,
      },
      foregroundDecoration: layout.classic && header
          ? ShapeDecoration(
              shape: PaperShape(
                art: ClassicArt(layout.colors, ClassicEdge.raised),
              ),
            )
          : null,
      child: result,
    );
  }

  BorderSide line(bool header, double width) =>
      BorderSide(color: header ? Color(layout.headerEdge) : edge, width: width);

  TableRow row(int index) {
    final header = index < 0;
    final width = divider(index);
    return TableRow(
      decoration: BoxDecoration(
        color: switch (header ? layout.headerFill : layout.fill(index)) {
          0 => null,
          final int fill => Color(fill),
        },
        border: width > 0
            ? layout.ruled
                  ? PixelBorder(bottom: line(header, width))
                  : Border(bottom: line(header, width))
            : null,
      ),
      children: [
        for (var col = 0; col < layout.headers.length; col++) cell(index, col),
      ],
    );
  }

  final grid = Table(
    defaultColumnWidth: IntrinsicColumnWidth(flex: wide ? 1 : null),
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    children: [row(-1), for (var i = 0; i < layout.rows.length; i++) row(i)],
  );
  final radius = BorderRadius.circular(layout.corner);
  Widget content = LayoutBuilder(
    builder: (context, bounds) {
      final fill = wide && bounds.hasBoundedWidth;
      return SingleChildScrollView(
        primary: false,
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: fill ? bounds.maxWidth : 0),
          child: layout.ruled
              ? PixelAnchor(child: NativeSelectableText(grid))
              : NativeSelectableText(grid),
        ),
      );
    },
  );
  if (layout.corner > 0) {
    content = ClipRRect(borderRadius: radius, child: content);
  }
  if (layout.classic) {
    content = ClassicBox(
      palette: layout.colors,
      edge: ClassicEdge.well,
      child: content,
    );
  }
  return Semantics(
    container: true,
    explicitChildNodes: true,
    label: layout.label,
    child: Container(
      decoration: layout.comic
          ? InkBox(
              fill: Color(layout.background),
              line: Color(layout.headerFill),
              weight: layout.frame,
              edge: ComicEdge.panel,
              radius: 0,
            )
          : BoxDecoration(
              borderRadius: layout.ruled ? null : radius,
              color: Color(layout.background),
              border: layout.ruled
                  ? PixelBorder(
                      top: BorderSide(color: Color(layout.colors.foreground)),
                      bottom: BorderSide(color: edge),
                    )
                  : layout.frame > 0
                  ? Border.all(color: edge, width: layout.frame)
                  : null,
              boxShadow: [
                if (layout.shadow > 0)
                  BoxShadow(
                    color: edge,
                    offset: Offset(layout.shadow, layout.shadow),
                  ),
              ],
            ),
      child: content,
    ),
  );
}
