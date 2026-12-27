import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui_flutter/src/command.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart'
    show FocusRing, hostSurface;
import 'package:arcane_ui_flutter/src/filled_run.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/month.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/press_target.dart';
import 'package:arcane_ui_flutter/src/selectable_text.dart';
import 'package:arcane_ui_flutter/src/whole_words.dart';
import 'package:flutter/material.dart';

/// The parts of a dialog, sheet or drawer, still apart from each other so the
/// theme can place its title, close mark and actions.
class PanelContent extends a.Widget {
  const PanelContent(this.dialog);
  final a.ArcaneDialog dialog;

  bool get month =>
      <a.Widget>[?dialog.child, ...?dialog.children].any(CalendarPopup.within);

  /// The list of a command palette that fills its dialog in this look.
  a.Collection? palette(NativeLook look) => switch (dialog.child) {
    a.CommandRegion(:final a.Widget child) when look.palette != null =>
      CommandList.partsOf(child),
    _ => null,
  };
}

/// The shared panel keeps lifetime, focus and dismissal. Only its content and
/// the width of alerts, command palettes, drawers and docked panels change.
a.Widget nativeDialog(a.ArcaneDialog dialog, a.BuildContext context) {
  final a.Widget built = dialog.build(context);
  if (built is! a.Panel) return built;
  final NativeLook look = NativeLook.of(context.theme);
  final PanelContent content = PanelContent(dialog);
  return a.Panel(
    key: built.key,
    animate: built.animate,
    id: built.id,
    escapeCloses: built.escapeCloses,
    focusTrap: built.focusTrap,
    restoreFocus: built.restoreFocus,
    alert: built.alert,
    isOpen: built.isOpen,
    placement: built.placement,
    nearTop: built.nearTop,
    fillsPhone: built.fillsPhone,
    closeLabel: built.closeLabel,
    showBackdrop: built.showBackdrop,
    showDragHandle: built.showDragHandle,
    width: switch ((dialog, look.panel.drawerWidth)) {
      (a.ArcaneDrawer(width: null, size: a.DrawerSize.md), final double width)
          when built.placement.side =>
        a.PanelExtent.pixels(width),
      _ => built.width,
    },
    height: built.height,
    label: built.label,
    onClose: built.onClose,
    barrierDismissible: built.barrierDismissible,
    maxWidth: dialog.alert && dialog.maxWidth == 500
        ? look.panel.promptWidth
        : content.palette(look) != null
        ? look.palette!.width
        : switch (built.placement) {
            a.PanelPlacement.top || a.PanelPlacement.bottom
                when built.width == null && built.maxWidth.isInfinite =>
              look.panel.dockWidth,
            _ => built.maxWidth,
          },
    content: content,
  );
}

class NativePanelContent extends StatefulWidget {
  const NativePanelContent(this.dialog, this.render, {super.key});
  final a.ArcaneDialog dialog;
  final Widget Function(a.Widget) render;

  @override
  State<NativePanelContent> createState() => _NativePanelContentState();
}

class _NativePanelContentState extends State<NativePanelContent> {
  /// Themes set the content in different layers. It keeps its state as it
  /// moves between them.
  final GlobalKey _content = GlobalKey();

  Widget render(a.Widget part) => widget.render(part);

  @override
  Widget build(BuildContext context) {
    final NativeLook look = NativeLook.from(context);
    final PanelLook face = look.panel;
    final a.ArcaneDialog d = widget.dialog;
    if (PanelContent(d).palette(look) case final a.Collection parts) {
      return _palette(context, look, d, parts);
    }
    final (
      a.Widget? header,
      a.Widget? footer,
      a.Widget? trailing,
      String? description,
    ) = switch (d) {
      a.ArcaneSheet() => (d.header, d.footer, d.titleTrailing, d.description),
      a.ArcaneDrawer() => (d.header, d.footer, null, null),
      _ => (null, null, null, null),
    };
    final Widget? close = d.closesFromTitle(look.theme)
        ? PanelClose(onClose: d.onClose!, label: d.closeLabel)
        : null;
    final Widget? band =
        header == null ||
            d.title != null ||
            d.placement == a.PanelPlacement.center
        ? null
        : look.headerBand(render(header), close);
    // Plain text in the header slot is a title. It has to take the ink of a
    // title bar and the type of the theme.
    final a.Text? plain = header is a.Text && header is! a.TextSpan
        ? header
        : null;
    final bool ordinary =
        plain?.style?.color == null &&
        (plain?.color == null || plain?.color == a.TextColor.primary);
    final String? words =
        d.title ?? (ordinary && band == null ? plain?.data : null);
    Widget? title = words == null
        ? null
        : face.ownHeading && d.title == null && plain!.heading
        ? render(plain)
        : _title(context, face, words);
    if (trailing != null) {
      title = Row(
        spacing: 8,
        children: <Widget>[
          Expanded(child: title ?? const SizedBox.shrink()),
          render(trailing),
        ],
      );
    }
    final bool headed = title != null;
    final List<a.Widget> content = <a.Widget>[?d.child, ...?d.children];
    String? sign;
    if (headed && d.alert && look.titleSigns) {
      sign = 'i';
      if (content.firstOrNull case final a.ArcaneGlyph glyph) {
        content.removeAt(0);
        sign = glyph.cell(look.theme) ?? '!';
      }
    }
    // A custom header carries the close mark when there is no title.
    // On a title bar it would lose its ink, so there it goes below.
    final a.Widget? slot = band != null || d.title == null && words != null
        ? null
        : header;
    final bool inBar = !headed && slot != null && !face.titleBar;
    final Widget? lead = band == null && (headed || inBar || close != null)
        ? look.panelHeader(
            headed
                ? look.markedTitle(title, sign)
                : inBar
                ? render(slot)
                : null,
            close,
          )
        : null;
    final bool sheet = d.placement != a.PanelPlacement.center;
    final EdgeInsets room = MediaQuery.sizeOf(context).width < 480
        ? face.narrowPadding
        : face.padding;
    final EdgeInsets inset = sheet
        ? face.sheetPadding ??
              room.copyWith(left: face.sheetSide, right: face.sheetSide)
        : room;
    Widget beside(Widget part) => Padding(
      padding: EdgeInsets.only(left: inset.left, right: inset.right),
      child: part,
    );
    final List<Widget> body = <Widget>[
      if (slot != null && !inBar) beside(render(slot)),
      if (description != null) beside(render(a.Text(description))),
      if (d.alert && content.isNotEmpty)
        beside(
          look.prompt(
            switch (content.first) {
              final a.ArcaneGlyph sign => look.promptSign(
                LucideMark(sign, size: face.symbolSize ?? sign.size.pixels),
                danger: d.destructive,
              ),
              _ => null,
            },
            KeyedSubtree(
              key: _content,
              child: render(
                _stack(
                  face.stack,
                  content
                      .skip(content.first is a.ArcaneGlyph ? 1 : 0)
                      .map((a.Widget part) => _message(part, face.message)),
                ),
              ),
            ),
          ),
        )
      else if (content.isNotEmpty)
        KeyedSubtree(
          key: _content,
          child: render(insetMonth(_stack(face.stack, content), inset.left)),
        ),
    ];
    final List<a.Widget> actions = d.actions ?? const <a.Widget>[];
    final Widget? bar = band ?? (face.titleBar ? lead : null);
    // The line of the title is the only one if nothing is between.
    final bool bare = bar != null && body.isEmpty && actions.isNotEmpty;
    Widget ruled(Widget part) => bare ? part : look.panelActions(part);
    final Widget main = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (lead != null && !face.titleBar) beside(lead),
        if (lead != null && body.isNotEmpty) SizedBox(height: face.titleGap),
        for (final (int index, Widget part) in body.indexed) ...<Widget>[
          if (index > 0) const SizedBox(height: 12),
          part,
        ],
        if (actions.isNotEmpty) ...<Widget>[
          if (!bare) SizedBox(height: face.actionGap),
          beside(
            ruled(
              look.fillsActions(context)
                  ? FilledRun(
                      gap: face.spacing,
                      children: actions.map(render).toList(),
                    )
                  : render(
                      a.Wrap(
                        crossAxisAlignment: a.WrapCrossAlignment.center,
                        alignment: d.alert
                            ? face.promptActions
                            : a.WrapAlignment.end,
                        spacing: face.spacing,
                        runSpacing: face.spacing,
                        children: actions,
                      ),
                    ),
            ),
          ),
        ],
        if (footer != null) ...<Widget>[
          SizedBox(height: face.footGap),
          beside(look.panelFooter(render(footer))),
        ],
      ],
    );
    final bool ended = actions.isNotEmpty || footer != null;
    final Widget padded = Padding(
      padding: EdgeInsets.only(
        top: bare ? face.actionFoot ?? inset.top : inset.top,
        bottom: ended ? face.actionFoot ?? inset.bottom : inset.bottom,
      ),
      child: main,
    );
    return bar == null
        ? padded
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[bar, padded],
          );
  }

  Widget _title(BuildContext context, PanelLook face, String words) =>
      Semantics(
        header: true,
        child: NativeSelectableText(
          WholeWords(
            heading: (size: face.title.fontSize!, fixed: true),
            font: face.title.fontFamily,
            align: wordAnchor(null, Directionality.of(context)),
            child: Text(words),
          ),
        ),
      );

  /// The way out shares the line of the key hints.
  Widget _palette(
    BuildContext context,
    NativeLook look,
    a.ArcaneDialog d,
    a.Collection parts,
  ) {
    final PaletteLook palette = look.palette!;
    final VoidCallback? onClose = d.showCloseButton ? d.onClose : null;
    final String? words = d.title;
    final a.Button button = a.Button(
      label: d.closeLabel,
      variant: palette.quietClose
          ? a.ButtonVariant.ghost
          : a.ButtonVariant.outline,
      size: a.ButtonSize.sm,
      onPressed: onClose,
    );
    final Widget? head = look.paletteHead(
      words == null ? null : _title(context, look.panel, words),
      onClose == null || !palette.closesAbove
          ? null
          : PanelClose(
              onClose: onClose,
              label: d.closeLabel,
              child: look.panel.titleBar ? null : render(button),
            ),
    );
    final Widget list = head == null
        ? render(d.child!)
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[head, render(d.child!)],
          );
    if (onClose == null || palette.closesAbove) return list;
    if (look.theme.surfaceStyle != a.SurfaceStyle.terminal) {
      return Stack(
        children: <Widget>[
          list,
          PositionedDirectional(
            end: palette.quietClose ? 4 : 8,
            bottom: 0,
            height: palette.footer(context),
            child: Center(child: render(button)),
          ),
        ],
      );
    }
    final a.Widget last = parts.children.last;
    final bool touch = coarsePointer(context);
    final Color ink = Color(look.theme.colors.roles!.primary);
    final Widget close = PressTarget(
      label: d.closeLabel,
      onTap: onClose,
      size: touch ? const Size.square(44) : const Size(0, 34),
      ring: FocusRing.inside(look.theme, ink),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          '[ Close ]',
          style: look.menu().text.copyWith(fontSize: 12, color: ink),
        ),
      ),
    );
    return last is a.Text && last.muted
        ? Stack(
            children: <Widget>[
              // The larger target of a finger stays inside the panel.
              Padding(
                padding: EdgeInsets.only(bottom: touch ? 3 : 0),
                child: list,
              ),
              PositionedDirectional(
                end: 0,
                bottom: touch ? 0 : -4,
                child: close,
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[list, close],
          );
  }

  /// Plain words take the [type] of an alert. Any others bring their own.
  a.Widget _message(a.Widget part, a.TextStyle? type) => switch (part) {
    a.Text(
      size: null,
      weight: null,
      color: null,
      family: null,
      style: null,
      heading: false,
      role: a.TextRole.inline,
    )
        when type != null && part is! a.TextSpan =>
      part.inType(a.FontFamily.sans, type),
    _ => part,
  };

  a.Widget _stack(double gap, Iterable<a.Widget> items) => items.length == 1
      ? items.first
      : a.Collection(gap: gap, children: items.toList());
}

/// The cross in the corner. Fingers get a larger target around the same mark.
class PanelClose extends StatelessWidget {
  const PanelClose({
    required this.onClose,
    required this.label,
    this.child,
    super.key,
  });
  final VoidCallback onClose;
  final String label;

  /// A button of its own in place of the cross.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (child case final Widget button) return button;
    final NativeLook look = NativeLook.from(context);
    return PressTarget(
      label: label,
      onTap: onClose,
      size: coarsePointer(context)
          ? const Size.square(44)
          : Size.square(look.closeSize),
      alignment: look.closeAlignment,
      ring: look.closeRing,
      builder: (Set<WidgetState> states) => Padding(
        padding: EdgeInsets.all(look.closeInset),
        child: look.closeMark(states),
      ),
    );
  }
}

/// A question in a route of its own, for the shared `confirm` call.
Future<bool> confirmDialog(
  BuildContext context, {
  required a.ArcaneTheme theme,
  required String title,
  required Widget content,
}) async {
  final NativeLook look = NativeLook.of(theme);
  final CapturedThemes themes = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context, rootNavigator: true).context,
  );
  final TextDirection direction = Directionality.of(context);
  return await showGeneralDialog<bool>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Close',
        barrierColor: look.barrier,
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : theme.transitions.slow.duration,
        pageBuilder: (BuildContext dialog, _, _) => themes.wrap(
          Directionality(
            textDirection: direction,
            child: SafeArea(
              minimum: EdgeInsets.all(look.panel.margin),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: look.panel.promptWidth),
                  child: Semantics(
                    role: .alertDialog,
                    scopesRoute: true,
                    namesRoute: true,
                    explicitChildNodes: true,
                    label: title,
                    child: hostSurface(
                      context,
                      PaperSurface(
                        paper: look.paper(PaperKind.dialog),
                        child: SingleChildScrollView(child: content),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ) ??
      false;
}

/// A short message at the bottom of the window.
SnackBar noticeBar(BuildContext context, a.ArcaneTheme theme, String message) {
  final Paper paper = NativeLook.of(theme).paper(PaperKind.toast);
  final TextStyle? style = Theme.of(context).textTheme.bodyLarge
      ?.copyWith(color: paper.ink, fontSize: theme.bodySize);
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    clipBehavior: Clip.none,
    elevation: 0,
    backgroundColor: paper.fill,
    shape: paper.shape,
    padding: paper.insets,
    width: MediaQuery.sizeOf(context).width > 480 ? 400 : null,
    content: Text(message, style: style),
  );
}
