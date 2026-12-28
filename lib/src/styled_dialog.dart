import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:arcane_ui_flutter/src/styled_window.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Keeps the reader in a box with the tag [a.BoxTag.dialog] for as long as the
/// app has it, and takes the focus back to where it was after that.
///
/// It stays in the tree of its page. Outside of one it lies over the window of
/// the app.
class DialogHost extends StatefulWidget {
  const DialogHost(
    this.box,
    this.render,
    this.services,
    this.history, {
    super.key,
  });
  final a.StyledBox box;
  final RenderWidget render;
  final a.PlatformServices services;
  final a.RouteHistory? history;

  @override
  State<DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<DialogHost> with TickerProviderStateMixin {
  /// The dialogs of the app, the one on top last.
  static final List<_DialogHostState> _open = <_DialogHostState>[];

  final FocusScopeNode _scope = FocusScopeNode(
    debugLabel: 'StyledBox dialog',
    traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
  );
  final OverlayPortalController _portal = OverlayPortalController();
  late final FocusNode? _before = FocusManager.instance.primaryFocus;
  NativePage? _page;
  VoidCallback? _stop;

  @override
  void initState() {
    super.initState();
    _open.add(this);
    _before;
    _portal.show();
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted && !_scope.hasFocus) _enter();
    }, debugLabel: 'StyledBox.dialog');
  }

  void _enter() {
    for (final FocusNode node in PageOrder.sorted(_scope.descendants)) {
      if (node.canRequestFocus && node is BoxFocusNode) {
        node.requestFocus();
        return;
      }
    }
    _scope.requestFocus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final NativePage? page = PageScope.of(context)?.page;
    if (page == _page) return;
    _stop?.call();
    _page = page;
    _stop = page?.onEscape(_escape);
  }

  bool _escape() {
    if (_open.last != this) return false;
    widget.box.onDismiss?.call();
    return true;
  }

  /// Something else on the page keeps a focus that it has taken meanwhile.
  void _leave() {
    final FocusNode? before = _before;
    if (!_scope.hasFocus && (_page?.hasFocus ?? false)) return;
    if (before == null || before.context == null) {
      _scope.unfocus();
      return;
    }
    // The box around stops keeping the rest of the page out once it is gone.
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      if (before.context != null && before.canRequestFocus) {
        before.requestFocus();
      }
    }, debugLabel: 'StyledBox.leave');
  }

  @override
  void dispose() {
    _open.remove(this);
    _stop?.call();
    _leave();
    _scope.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // A page hears the key first and then asks its dialog.
    if (_page != null ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    return _escape() ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final Widget dialog = PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (bool popped, Object? result) {
        if (!popped) _escape();
      },
      child: FocusScope(
        node: _scope,
        onKeyEvent: _onKey,
        includeSemantics: false,
        child: BoxHost(
          widget.box,
          widget.render,
          widget.services,
          widget.history,
        ),
      ),
    );
    if (_page != null) return dialog;
    final Widget door = OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (BuildContext context) =>
          BlockSemantics(child: InsideStyled(isInside: false, child: dialog)),
    );
    // The boxes around do not leave room for what is somewhere else.
    return InsideStyled.of(context)
        ? BoxRender(
            vsync: this,
            setup: const BoxSetup(
              styles: <a.BoxStyle>[
                a.BoxStyle(position: a.BoxPosition.absolute),
              ],
            ),
            children: <Widget>[door],
          )
        : door;
  }
}
