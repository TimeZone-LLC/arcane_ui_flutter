import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, SemanticsRole, SemanticsValidationResult;

import 'package:arcane_ui_flutter/src/command.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/control_touch.dart';
import 'package:arcane_ui_flutter/src/button_face.dart';
import 'package:arcane_ui_flutter/src/choice_face.dart';
import 'package:arcane_ui_flutter/src/choice_marks.dart';
import 'package:arcane_ui_flutter/src/link_rule.dart';
import 'package:arcane_ui_flutter/src/paper.dart';
import 'package:arcane_ui_flutter/src/shaped_box.dart';
import 'package:arcane_ui_flutter/src/calendar.dart';
import 'package:arcane_ui_flutter/src/pixels.dart';
import 'package:arcane_ui_flutter/src/sidebar.dart';
import 'package:arcane_ui_flutter/src/pagination.dart';
import 'package:arcane_ui_flutter/src/dialog_face.dart';
import 'package:arcane_ui_flutter/src/even_grid.dart';
import 'package:arcane_ui_flutter/src/disclosure.dart';
import 'package:arcane_ui_flutter/src/look.dart';
import 'package:arcane_ui_flutter/src/looks/comic_states.dart';
import 'package:arcane_ui_flutter/src/looks/studio.dart';
import 'package:arcane_ui_flutter/src/looks/studio_art.dart';
import 'package:arcane_ui_flutter/src/looks/comic_art.dart'
    show InkBox, inkStars;
import 'package:arcane_ui_flutter/src/toggle.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:arcane_ui_flutter/src/panel.dart';
import 'package:arcane_ui_flutter/src/picker.dart';
import 'package:arcane_ui_flutter/src/picker_trigger.dart';
import 'package:arcane_ui_flutter/src/prompt_line.dart';
import 'package:arcane_ui_flutter/src/gallery.dart';
import 'package:arcane_ui_flutter/src/gap_before.dart';
import 'package:arcane_ui_flutter/src/house.dart';
import 'package:arcane_ui_flutter/src/hug.dart';
import 'package:arcane_ui_flutter/src/flexi_cards.dart';
import 'package:arcane_ui_flutter/src/card_image.dart';
import 'package:arcane_ui_flutter/src/carousel.dart';
import 'package:arcane_ui_flutter/src/slot_counter.dart';
import 'package:arcane_ui_flutter/src/studio.dart';
import 'package:arcane_ui_flutter/src/spin_field.dart';
import 'package:arcane_ui_flutter/src/minimalism.dart';
import 'package:arcane_ui_flutter/src/month_focus.dart';
import 'package:arcane_ui_flutter/src/floating.dart';
import 'package:arcane_ui_flutter/src/cell_frame.dart';
import 'package:arcane_ui_flutter/src/fonts.dart';
import 'package:arcane_ui_flutter/src/group_box.dart';
import 'package:arcane_ui_flutter/src/native_theme.dart';
import 'package:arcane_ui_flutter/src/neon.dart';
import 'package:arcane_ui_flutter/src/neon_code.dart';
import 'package:arcane_ui_flutter/src/scrollbar.dart';
import 'package:arcane_ui_flutter/src/menu.dart';
import 'package:arcane_ui_flutter/src/menu_bar.dart';
import 'package:arcane_ui_flutter/src/otp.dart';
import 'package:arcane_ui_flutter/src/avatar.dart';
import 'package:arcane_ui_flutter/src/structure.dart';
import 'package:arcane_ui_flutter/src/tables.dart';
import 'package:arcane_ui_flutter/src/resizable.dart';
import 'package:arcane_ui_flutter/src/ring_wrap.dart';
import 'package:arcane_ui_flutter/src/bars.dart';
import 'package:arcane_ui_flutter/src/busy_bar.dart';
import 'package:arcane_ui_flutter/src/range_slider.dart';
import 'package:arcane_ui_flutter/src/slider_face.dart';
import 'package:arcane_ui_flutter/src/slider_frame.dart';
import 'package:arcane_ui_flutter/src/selectable_text.dart';
import 'package:arcane_ui_flutter/src/styled_focus.dart' show OneLine;
import 'package:arcane_ui_flutter/src/styled_widgets.dart';
import 'package:arcane_ui_flutter/src/screens.dart';
import 'package:arcane_ui_flutter/src/toast.dart';
import 'package:arcane_ui_flutter/src/trailing_link.dart';
import 'package:arcane_ui_flutter/src/whole_words.dart';
import 'package:arcane_ui_flutter/src/browsing.dart';
import 'package:arcane_ui_flutter/src/breadcrumbs.dart';
import 'package:arcane_ui_flutter/src/feedback.dart';
import 'package:arcane_ui_flutter/src/labels.dart';
import 'package:arcane_ui_flutter/src/meters.dart';
import 'package:arcane_ui_flutter/src/alert.dart';
import 'package:arcane_ui_flutter/src/field_feedback.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:flutter/cupertino.dart' show CupertinoTheme;
import 'package:flutter/material.dart' as h;
import 'package:flutter/services.dart'
    show
        SystemNavigator,
        SystemUiOverlayStyle,
        LogicalKeyboardKey,
        FilteringTextInputFormatter,
        LengthLimitingTextInputFormatter;
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/label_face.dart';
import 'package:arcane_ui/menu_face.dart' show WorkKeyNames;
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/display_face.dart' show codeChip;
import 'package:arcane_ui/picker_face.dart';
import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui_flutter/src/classic.dart';
import 'package:arcane_ui_flutter/src/code_cells.dart';
import 'package:arcane_ui_flutter/src/whole_pixels.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui_flutter/src/card_face.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui/toggle_face.dart';
import 'package:arcane_ui_flutter/src/scene.dart';
import 'package:arcane_ui_flutter/src/services.dart';
export 'package:arcane_ui_flutter/src/services.dart';

/// Return a local path for an accepted platform link, or null to decline it.
typedef LinkDecoder = Uri? Function(Uri uri);

Uri? localRoute(Uri value) =>
    !value.hasScheme && !value.hasAuthority && value.hasAbsolutePath
    ? value
    : null;

class ArcaneApp extends h.StatelessWidget {
  final a.Widget child;
  final a.PlatformServices? services;
  final a.SlotRegistry<h.Widget>? slots;
  final String? restorationScopeId;
  final LinkDecoder decodeLink;
  const ArcaneApp({
    required this.child,
    this.services,
    this.slots,
    this.restorationScopeId,
    this.decodeLink = localRoute,
    super.key,
  });

  @override
  h.Widget build(h.BuildContext context) => h.RootRestorationScope(
    restorationId: restorationScopeId,
    child: _Root(this),
  );
}

class _Root extends h.StatefulWidget {
  final ArcaneApp app;
  const _Root(this.app);
  @override
  h.State<_Root> createState() => _AppState();
}

class _AppState extends h.State<_Root>
    with h.WidgetsBindingObserver, h.RestorationMixin {
  final navigator = h.GlobalKey<h.NavigatorState>();
  final history = a.MemoryHistory();
  final _stack = h.RestorableStringN(null);
  final _data = h.RestorableString('{}');
  final _values = <String, String>{};
  late final a.PlatformServices services;
  // The feedback builders capture the theme. Recreating these closures when
  // only the app child changes starts a spurious AnimatedTheme transition.
  static final h.ThemeData _light = nativeTheme(a.ArcaneTheme.shadcn);
  static final h.ThemeData _dark = nativeTheme(
    a.ArcaneTheme.shadcn.preferences(dark: true),
  );
  Uri? _initial;
  @override
  String? get restorationId =>
      widget.app.restorationScopeId == null ? null : 'arcane';

  Uri? _decode(Uri? uri) {
    if (uri == null) return null;
    final route = widget.app.decodeLink(uri);
    return route == null ? null : localRoute(route);
  }

  @override
  void initState() {
    super.initState();
    final binding = h.WidgetsBinding.instance;
    _initial = _decode(
      Uri.tryParse(binding.platformDispatcher.defaultRouteName),
    );
    final source = widget.app.services ?? nativeServices();
    services = widget.app.restorationScopeId == null ? source : source.scoped();
    if (widget.app.restorationScopeId != null) {
      services.register(
        a.Operation.restoreSnapshot,
        (key) => a.Result.success(_values[key]),
      );
      services.register(a.Operation.writeSnapshot, (entry) {
        final updated = jsonEncode({..._values, entry.key: entry.value});
        if (utf8.encode(updated).length > 65536) {
          return const a.Result<void>.problem(
            a.ServiceStatus.failure,
            'Snapshot exceeds 64 KiB',
          );
        }
        _values[entry.key] = entry.value;
        _data.value = updated;
        return const a.Result<void>.success(null);
      });
    }
    binding.addObserver(this);
    InputWatch.start();
  }

  @override
  void restoreState(h.RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_stack, 'routes');
    registerForRestoration(_data, 'state');
    _values.clear();
    try {
      final values = jsonDecode(_data.value);
      if (values is Map<String, dynamic>) {
        for (final item in values.entries) {
          if (item.value is String) _values[item.key] = item.value as String;
        }
      }
    } on FormatException {
      _data.value = '{}';
    }
    history.onStackChanged = null;
    try {
      if (_stack.value != null) {
        final entries = jsonDecode(_stack.value!);
        if (entries is! List || entries.any((item) => item is! String)) {
          throw const FormatException('Invalid history');
        }
        history.restore(entries.cast<String>());
      } else if (!initialRestore) {
        history.restore(['/']);
      }
    } on FormatException {
      history.restore(['/']);
    }
    // The OS may launch an existing task from a fresh link.
    final start = _initial;
    _initial = null;
    if (start != null && start.toString() != '/' && start != history.location) {
      history.open(start);
    }
    history.onStackChanged = _save;
    _save();
  }

  // Predictive Back needs a decision before a gesture starts. The host
  // navigator sees overlays, while shared pages live in MemoryHistory.
  bool _hostCanPop = false;

  void _updateBack() {
    final lifecycle = h.WidgetsBinding.instance.lifecycleState;
    if (lifecycle == null || lifecycle == h.AppLifecycleState.detached) return;
    SystemNavigator.setFrameworkHandlesBack(_hostCanPop || history.canPop);
  }

  @override
  void didChangeAppLifecycleState(h.AppLifecycleState state) {
    if (state == h.AppLifecycleState.resumed) _updateBack();
  }

  void _save() {
    _updateBack();
    if (widget.app.restorationScopeId == null) return;
    final stack = history.snapshot();
    final encoded = jsonEncode(stack);
    _stack.value = utf8.encode(encoded).length <= 65536 ? encoded : null;
  }

  @override
  Future<bool> didPushRouteInformation(
    h.RouteInformation routeInformation,
  ) async {
    final target = _decode(routeInformation.uri);
    if (target == null) return false;
    if (target != history.location) history.open(target);
    return true;
  }

  @override
  Future<bool> didPopRoute() async {
    // Dismiss the active dialog, picker or panel before changing shared history.
    if (await navigator.currentState?.maybePop() ?? false) return true;
    if (!mounted || !history.canPop) return false;
    history.back();
    return true;
  }

  @override
  void dispose() {
    h.WidgetsBinding.instance.removeObserver(this);
    InputWatch.stop();
    history.dispose();
    _stack.dispose();
    _data.dispose();
    super.dispose();
  }

  @override
  h.Widget build(h.BuildContext context) => h.MaterialApp(
    navigatorKey: navigator,
    theme: _light,
    darkTheme: _dark,
    themeAnimationDuration: Duration.zero,
    scrollBehavior: const NativeScrollBehavior(),
    builder: WindowInsets.capture,
    onNavigationNotification: (notification) {
      _hostCanPop = notification.canHandlePop;
      _updateBack();
      return true;
    },
    debugShowCheckedModeBanner: false,
    // WidgetsApp prioritizes a platform link over initialRoute. Arcane
    // already applied the link to history, so the host needs only its root.
    onGenerateInitialRoutes: (_) => h.Navigator.defaultGenerateInitialRoutes(
      navigator.currentState!,
      h.Navigator.defaultRouteName,
    ),
    routes: {
      h.Navigator.defaultRouteName: (_) => h.Overlay.wrap(
        child: h.Scaffold(
          body: _Host(
            services,
            widget.app.slots,
          ).render(a.Routes(history: history, child: widget.app.child)),
        ),
      ),
    },
  );
}

class _Scope extends h.InheritedModel<Type> {
  final a.InheritedWidget value;
  const _Scope(this.value, {required super.child});
  @override
  bool isSupportedAspect(Object aspect) => aspect == value.runtimeType;
  @override
  bool updateShouldNotify(_Scope oldWidget) =>
      value.runtimeType != oldWidget.value.runtimeType ||
      value.updateShouldNotify(oldWidget.value);
  @override
  bool updateShouldNotifyDependent(_Scope oldWidget, Set<Type> dependencies) =>
      dependencies.contains(value.runtimeType) && updateShouldNotify(oldWidget);
}

a.BuildContext _context(h.BuildContext c, _Host host) => a.BuildContext(
  (type) {
    final scope = h.InheritedModel.inheritFrom<_Scope>(c, aspect: type);
    return scope?.value.runtimeType == type ? scope?.value : null;
  },
  reveal: () {
    if (c.mounted) h.Scrollable.ensureVisible(c);
  },
  services: host.services,
  readAppearance: () => (
    brightness: h.MediaQuery.platformBrightnessOf(c) == h.Brightness.dark
        ? a.Brightness.dark
        : a.Brightness.light,
    highContrast: h.MediaQuery.highContrastOf(c),
    reduceMotion: h.MediaQuery.disableAnimationsOf(c),
  ),
  confirm: (title, message) {
    final theme = _themeOf(c);
    void close(bool answer) =>
        h.Navigator.of(c, rootNavigator: true).pop(answer);
    return confirmDialog(
      c,
      theme: theme,
      title: title,
      content: _carryScopes(
        c,
        NativePanelContent(
          a.ArcaneDialog(
            alert: true,
            title: title,
            child: a.Text(message),
            showCloseButton: false,
            actions: [
              a.Button.outline(label: 'Cancel', onPressed: () => close(false)),
              a.Button(label: 'Confirm', onPressed: () => close(true)),
            ],
          ),
          host.render,
        ),
      ),
    );
  },
  notify: (message) =>
      h.ScaffoldMessenger.of(c)
          .showSnackBar(noticeBar(c, _themeOf(c), message)),
);

a.ArcaneTheme _themeOf(h.BuildContext context) =>
    NativeLook.from(context).theme;

/// Modal entries are siblings of the page. Carry the nearest instance of each
/// shared dependency into the entry. [follow] rebuilds on later changes.
h.Widget _carryScopes(
  h.BuildContext context,
  h.Widget content, {
  bool follow = false,
}) {
  final seen = <Type>{};
  context.visitAncestorElements((element) {
    final scope = element.widget;
    if (scope is _Scope && seen.add(scope.value.runtimeType)) {
      if (follow) {
        context.dependOnInheritedElement(element as h.InheritedElement);
      }
      content = _Scope(scope.value, child: content);
    }
    return element.widget is! h.Overlay;
  });
  return content;
}

class _Host {
  final a.PlatformServices services;
  final a.SlotRegistry<h.Widget>? slots;
  _Host(this.services, this.slots);

  // One node per widget object, so an unchanged child keeps what it built.
  final Expando<_Node> _nodes = Expando<_Node>();
  h.Widget render(a.Widget node) => _nodes[node] ??= _Node(
    this,
    node,
    key: node.key == null ? null : h.ValueKey(node.key),
  );
}

class _PickerField extends h.StatelessWidget {
  const _PickerField(this.field, this.host);
  final PickerControl field;
  final _Host host;

  @override
  h.Widget build(h.BuildContext context) {
    final a.BuildContext c = _context(context, host);
    final h.Widget parts = h.Builder(
      builder: (h.BuildContext context) =>
          field is DatePickerControl || field is ComboboxControl
          ? _primitive(field, host, _context(context, host), context)
          : host.render(field.build(c)),
    );
    // A row of settings has no target for its field, as a form has.
    return a.ArcaneFieldScope.forControl(c, field.trigger) == null ||
            FieldTarget.of(context) == null
        ? OwnTarget(child: parts)
        : parts;
  }
}

class _Node extends h.StatelessWidget {
  final _Host host;
  final a.Widget node;
  const _Node(this.host, this.node, {super.key});

  // Flutter matches siblings by type, and one adapter type would match them
  // all.
  @override
  Type get runtimeType => node.runtimeType;

  @override
  h.Widget build(h.BuildContext context) {
    final w = node;
    final c = _context(context, host);
    if (styledWidget(w, c, host.render) case final h.Widget part) return part;
    if (w is a.StatefulWidget) return _Mounted(host, w);
    if (w is DatePickerControl) {
      return DateFieldScope(child: _PickerField(w, host));
    }
    if (w is PickerControl) return _PickerField(w, host);
    if (w is a.ArcaneDropdownDivider) {
      final NativeLook look = NativeLook.of(c.theme);
      if (look is StudioLook) return look.edgeRule;
    }
    if (w is a.StatelessWidget) {
      final h.Widget part = host.render(
        c.guard(
          () => switch (w) {
            a.ArcaneToggleButton() ||
            a.ArcaneToggleGroup() => renderToggle(w, c),
            a.ArcaneDialog() => nativeDialog(w, c),
            _ => w.build(c),
          },
        ),
      );
      return w is a.ArcaneMenubar ? MenuBarKeys(child: part) : part;
    }
    if (w is a.InheritedWidget) {
      final scope = _Scope(w, child: host.render(w.child));
      if (w is a.Theme) {
        return themed(w.data, scope, _themeAround(context)?.colors.background);
      }
      return scope;
    }
    if (w is a.PlatformSlot) {
      final h.Widget? part = host.slots?.build(w, host.render);
      return part == null
          ? host.render(w.fallback)
          : hostSurface(context, part);
    }
    return _primitive(w, host, c, context);
  }
}

/// A child inside a wrapper of its parent. It still matches by its own type.
class _Slot extends h.StatelessWidget {
  final a.Widget node;
  final h.Widget child;
  _Slot(this.node, this.child)
    : super(key: node.key == null ? null : h.ValueKey(node.key));

  static h.Widget of(a.Widget node, h.Widget child) =>
      child is _Node ? child : _Slot(node, child);

  @override
  Type get runtimeType => node.runtimeType;

  @override
  h.Widget build(h.BuildContext context) => child;
}

class _Mounted extends h.StatefulWidget {
  final _Host host;
  final a.StatefulWidget node;
  const _Mounted(this.host, this.node);
  @override
  h.State<_Mounted> createState() => _MountedState();
}

class _MountedState extends h.State<_Mounted> {
  late final a.StateBinding binding;
  @override
  void initState() {
    super.initState();
    binding = a.StateBinding(
      widget.node,
      _context(context, widget.host),
      setState,
    );
  }

  @override
  void didUpdateWidget(_Mounted oldWidget) {
    super.didUpdateWidget(oldWidget);
    binding.update(widget.node);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    binding.state.didChangeDependencies();
  }

  @override
  h.Widget build(h.BuildContext context) {
    final child = widget.host.render(binding.build());
    // A loose text disclosure fits its longer line. Keep its existing
    // state binding when switching between text and custom panel bodies.
    if (widget.node case a.ArcaneDisclosure(
      summary: a.Text(),
      child: a.Text(),
    )) {
      return h.IntrinsicWidth(child: child);
    }
    return child;
  }

  @override
  void dispose() {
    binding.dispose();
    super.dispose();
  }
}

/// Draws [child] with [theme], on a ground of its own unless [around] has the
/// same one.
h.Widget themed(a.ArcaneTheme theme, h.Widget child, int? around) =>
    _ThemedSurface(theme, child, around);

/// The theme of the page, for one that is for a part of it.
a.ArcaneTheme? _themeAround(h.BuildContext context) =>
    switch (h.InheritedModel.inheritFrom<_Scope>(
      context,
      aspect: a.Theme,
    )?.value) {
      a.Theme(:final a.ArcaneTheme data) => data,
      _ => null,
    };

class _ThemedSurface extends h.StatefulWidget {
  const _ThemedSurface(this.theme, this.child, this.around);
  final a.ArcaneTheme theme;
  final h.Widget child;
  final int? around;

  @override
  h.State<_ThemedSurface> createState() => _ThemedSurfaceState();
}

class _ThemedSurfaceState extends h.State<_ThemedSurface> {
  late h.ThemeData data = nativeTheme(widget.theme);

  // A Theme keeps the Cupertino colors of the Theme above it, and iOS takes
  // its selection handles from them.
  late h.MaterialBasedCupertinoThemeData cupertino = _cupertino();

  h.MaterialBasedCupertinoThemeData _cupertino() =>
      h.MaterialBasedCupertinoThemeData(materialTheme: data);

  // Preferences resolve to a new ArcaneTheme on each build. Keep the Material
  // theme and its feedback callbacks stable across unrelated content edits:
  // Flutter replaces descendant scroll positions on theme notifications.
  static Record _inputs(a.ArcaneTheme theme) => (
    theme.colors,
    theme.controls,
    theme.typefaces,
    theme.font,
    theme.name,
    theme.surfaceStyle,
    theme.radius,
    theme.elevation,
    theme.targetSize,
    theme.transitions,
    theme.reducedMotion,
  );

  @override
  void didUpdateWidget(_ThemedSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_inputs(widget.theme) != _inputs(oldWidget.theme)) {
      data = nativeTheme(widget.theme);
      cupertino = _cupertino();
    }
  }

  @override
  h.Widget build(h.BuildContext context) {
    final theme = widget.theme;
    final p = theme.colors;
    // The outer MaterialApp uses a fallback theme. Choose system icons from
    // the surface actually painted behind the status and navigation bars.
    final background = h.Color(p.background);
    final brightness = h.ThemeData.estimateBrightnessForColor(background);
    final icons = brightness == h.Brightness.dark
        ? h.Brightness.light
        : h.Brightness.dark;
    return CupertinoTheme(
      data: cupertino,
      child: h.Theme(
        data: data,
        child: h.AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: background,
            statusBarBrightness: brightness,
            statusBarIconBrightness: icons,
            systemNavigationBarColor: background,
            systemNavigationBarIconBrightness: icons,
          ),
          child: h.ColoredBox(
            color: widget.around == p.background
                ? h.Colors.transparent
                : background,
            child: h.DefaultTextStyle(
              style: data.textTheme.bodyLarge!.copyWith(
                color: h.Color(p.ink),
                fontSize: theme.bodySize,
                height: a.isBitmapFace(theme.font) ? 20 / 14 : null,
                fontFeatures:
                    theme.controls.buttonStyle == a.ButtonStyleId.minimalism
                    ? const [FontFeature.tabularFigures()]
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A paragraph enlarges what stands between its words, text included.
h.Widget _inline(h.Widget child) =>
    h.MediaQuery.withNoTextScaling(child: child);

h.EdgeInsets? _insets(a.EdgeInsets? p) =>
    p == null ? null : h.EdgeInsets.fromLTRB(p.left, p.top, p.right, p.bottom);

/// Left is where the line starts, as on the web.
h.AlignmentDirectional _alignment(a.Alignment value) =>
    h.AlignmentDirectional((value.index % 3) - 1.0, (value.index ~/ 3) - 1.0);

h.Axis _axis(a.Axis axis) =>
    axis == a.Axis.horizontal ? h.Axis.horizontal : h.Axis.vertical;
h.TextStyle _textStyle(
  a.TextStyle s, {
  bool paintBackground = true,
  bool evenLeading = true,
}) => h.TextStyle(
  inherit: s.inherit,
  color: s.color == null ? null : h.Color(s.color!.value),
  backgroundColor: !paintBackground || s.backgroundColor == null
      ? null
      : h.Color(s.backgroundColor!.value),
  fontSize: s.fontSize,
  fontFamily: s.fontFamily == 'sans-serif' ? null : s.fontFamily,
  fontFamilyFallback: s.fontFamilyFallback ?? faceFallback(s.fontFamily),
  fontWeight: s.fontWeight == null
      ? null
      : h.FontWeight.values[s.fontWeight!.index],
  fontStyle: s.fontStyle == null
      ? null
      : s.fontStyle == a.FontStyle.normal
      ? h.FontStyle.normal
      : h.FontStyle.italic,
  letterSpacing: s.letterSpacing,
  wordSpacing: s.wordSpacing,
  fontFeatures:
      s.tabularFigures == null && s.smallCaps == null && s.fontFamily != 'Syne'
      ? null
      : [
          if (s.tabularFigures case final bool even)
            even
                ? const FontFeature.tabularFigures()
                : const FontFeature.disable('tnum')
          // Syne defaults to old style figures, so 0 reads as an o.
          else if (s.fontFamily == 'Syne')
            const FontFeature.liningFigures(),
          if (s.smallCaps ?? false) const FontFeature.enable('smcp'),
        ],
  // CSS splits extra line height equally above and below the font.
  // Proportional leading shifts tight titles up and loose prose down.
  leadingDistribution: evenLeading && s.height != null && s.height! > 0
      ? h.TextLeadingDistribution.even
      : null,
  height: s.height == 0 ? null : s.height,
  decoration: switch (s.decoration) {
    a.TextDecoration.none => h.TextDecoration.none,
    a.TextDecoration.underline => h.TextDecoration.underline,
    a.TextDecoration.overline => h.TextDecoration.overline,
    a.TextDecoration.lineThrough => h.TextDecoration.lineThrough,
    null => null,
  },
  decorationStyle: switch (s.decorationStyle) {
    a.TextDecorationStyle.solid => h.TextDecorationStyle.solid,
    a.TextDecorationStyle.dashed => h.TextDecorationStyle.dashed,
    null => null,
  },
  // A line without a color of its own takes the ink of its text, as in CSS.
  decorationColor: switch (s.decorationColor ??
      (s.decoration == null ? null : s.color)) {
    null => null,
    final a.Color line => h.Color(line.value),
  },
  // Flutter multiplies the line of the font, about .09 em in bold Inter.
  decorationThickness: s.decorationThickness == null
      ? null
      : s.decorationThickness! / (.09 * (s.fontSize ?? 16)),
  overflow: s.overflow == null
      ? null
      : h.TextOverflow.values.byName(s.overflow!.name),
);

h.Widget _primitive(
  a.Widget w,
  _Host host,
  a.BuildContext c,
  h.BuildContext context,
) {
  final render = host.render;
  final t = c.theme, p = t.colors;
  final radius = h.BorderRadius.circular(t.radius);
  late final groupDisabled = FieldSetState.disabledOf(context);
  if (w is a.LayoutBuilder) {
    return h.LayoutBuilder(
      builder: (ctx, b) {
        final media = h.MediaQuery.of(ctx);
        return render(
          c.guard(
            () => w.builder(
              c,
              a.BoxConstraints(
                touch: coarsePointer(ctx),
                minWidth: b.minWidth,
                minHeight: b.minHeight,
                maxWidth: b.hasBoundedWidth ? b.maxWidth : media.size.width,
                maxHeight: b.hasBoundedHeight ? b.maxHeight : media.size.height,
                keyboardInset: WindowInsets.of(ctx).keyboardHeight,
                textScale: media.textScaler.scale(16) / 16,
              ),
            ),
          ),
        );
      },
    );
  }
  if (w is CalendarWeekdays) {
    final double? lead = w.lead;
    final h.Widget row = h.Opacity(
      opacity: w.opacity,
      child: h.Row(
        spacing: w.effectiveSpacing,
        children: [
          if (lead != null)
            h.SizedBox(width: lead, child: render(w.children.first)),
          for (final heading in w.children.skip(lead == null ? 0 : 1))
            h.Expanded(child: render(heading)),
        ],
      ),
    );
    return a.isBitmapFace(t.font) ? WholePixels.layer(child: row) : row;
  }
  if (w is a.Flex) {
    final direction = w.effectiveDirection;
    final cross = w.effectiveCrossAxisAlignment;
    final horizontal = direction.axis == a.Axis.horizontal;
    bool automatic(a.Widget child) {
      final margin = switch (child) {
        a.ArcaneBox() => child.margin?.insets,
        a.Container() => child.margin,
        _ => null,
      };
      return margin is a.AutoMargin &&
          (horizontal ? margin.horizontal : margin.vertical);
    }

    // In a shrink-wrapped column the last action can use the preceding
    // gap as part of its hit target. Keep the gaps stable when actions
    // are inserted or removed so existing fields retain focus and drafts.
    final explicitGaps =
        direction == a.FlexDirection.column &&
        w.mainAxisSize == a.MainAxisSize.min &&
        w.effectiveSpacing > 0 &&
        w.effectiveMainAxisAlignment == a.MainAxisAlignment.start;
    final checkboxRows =
        explicitGaps && t.colors.roles != null && CheckboxInsets.matches(w)
        ? CheckboxInsets.rows(context, w, t)
        : null;
    final bool shadcn = t.controls.buttonStyle == a.ButtonStyleId.shadcn;
    // Every Shadcn action below another widget uses the gap that way, so
    // the space between faces stays the one the page asked for.
    double leading(int index) {
      final a.Widget child = w.children[index];
      if (index == 0 ||
          child.runtimeType != a.Button ||
          (!shadcn && index < w.children.length - 1)) {
        return 0;
      }
      final a.ButtonFace? face = ButtonRun.plainFace(child, t);
      return face == null
          ? 0
          : buttonTapPadding(context, t, face).clamp(0.0, w.effectiveSpacing);
    }

    // A stack of buttons alone has no gap above the first one. There each
    // button takes half of the gap on both sides.
    final bool stacked =
        explicitGaps &&
        w.children.length > 1 &&
        shadcn &&
        coarsePointer(context) &&
        w.children.every((child) => ButtonRun.plainFace(child, t) != null);
    h.Widget flexChild(int index, a.Widget child) {
      if (checkboxRows != null) {
        final row = render(child);
        if (index == checkboxRows.length - 1 &&
            checkboxRows.last.bottom > 0 &&
            cross == a.CrossAxisAlignment.stretch &&
            t.controls.buttonStyle == a.ButtonStyleId.shadcn &&
            child is a.ArcaneCheckbox &&
            (child.disabled || child.onChanged == null)) {
          return CheckboxInsets.lastRow(t, w, checkboxRows, row);
        }
        return CheckboxInsets(checkboxRows[index], child: row);
      }
      if (explicitGaps && child.runtimeType == a.Button) {
        final button = render(child);
        if (stacked) {
          return ButtonRun(w.effectiveSpacing, child: button);
        }
        final double gap = leading(index);
        return ButtonRun(gap, top: gap, child: button);
      }
      if (direction == a.FlexDirection.column &&
          index > 0 &&
          child is a.Gutter &&
          !child.horizontal) {
        final group = w.children[index - 1];
        if (group is! a.ButtonGroup || group.runtimeType != a.ButtonGroup) {
          return render(child);
        }
        // Unframed groups use the adjacent gutter for touch padding.
        // Framed ones already include it in the container below.
        final actions = group.build(c);
        if (actions is a.Wrap) {
          final padding = ButtonRun.surfacePadding(
            context,
            t,
            actions,
            h.EdgeInsets.only(bottom: child.size.pixels),
          );
          return h.SizedBox(height: padding!.bottom);
        }
      }
      return render(child);
    }

    final bool gaps = explicitGaps && checkboxRows == null;
    double gapBefore(int index) =>
        stacked ? 0 : w.effectiveSpacing - leading(index);
    h.Widget buildFlex(bool distribute) => h.Flex(
      direction: _axis(direction.axis),
      textDirection: direction == a.FlexDirection.rowReverse
          ? (h.Directionality.of(context) == h.TextDirection.ltr
                ? h.TextDirection.rtl
                : h.TextDirection.ltr)
          : null,
      verticalDirection: direction == a.FlexDirection.columnReverse
          ? h.VerticalDirection.up
          : h.VerticalDirection.down,
      mainAxisSize: h.MainAxisSize.values.byName(w.mainAxisSize.name),
      mainAxisAlignment: h.MainAxisAlignment.values.byName(
        w.effectiveMainAxisAlignment.name,
      ),
      crossAxisAlignment: h.CrossAxisAlignment.values.byName(cross.name),
      textBaseline: cross == a.CrossAxisAlignment.baseline
          ? h.TextBaseline.alphabetic
          : null,
      spacing: distribute || explicitGaps ? 0 : w.effectiveSpacing,
      children: [
        for (final (index, child) in w.children.indexed) ...[
          if (gaps && index > 0 && child is a.Flexible)
            h.SizedBox(height: gapBefore(index))
          else if (distribute && index > 0 && w.effectiveSpacing != 0)
            h.SizedBox(
              width: horizontal ? w.effectiveSpacing : null,
              height: horizontal ? null : w.effectiveSpacing,
            ),
          if (distribute && automatic(child)) const h.Spacer(),
          // A Flex can turn and a theme can close the gaps of a column. The
          // children keep their state then.
          if (child is! a.Flexible && (gaps || w is! a.Row))
            _Slot(
              child,
              GapBefore(
                gaps && index > 0 ? gapBefore(index) : 0,
                child: flexChild(index, child),
              ),
            )
          else
            _Slot.of(child, flexChild(index, child)),
          if (distribute && automatic(child)) const h.Spacer(),
        ],
      ],
    );
    // A flex child receives unbounded main-axis constraints. Share the
    // parent's free space between automatic edges after ordinary gaps.
    if (w.mainAxisSize == a.MainAxisSize.min ||
        !w.children.any(automatic) ||
        w.children.any((child) => child is a.Flexible && child.flex > 0)) {
      return buildFlex(false);
    }
    return h.LayoutBuilder(
      builder: (_, bounds) => buildFlex(
        horizontal ? bounds.hasBoundedWidth : bounds.hasBoundedHeight,
      ),
    );
  }
  if (w is a.Flexible) {
    return h.Flexible(
      flex: w.flex,
      fit: w.fit == a.FlexFit.tight ? h.FlexFit.tight : h.FlexFit.loose,
      child: render(w.child),
    );
  }
  if (w is a.Wrap) {
    if (TrailingLink.faceOf(context, w, t) case final double face) {
      return ButtonRun(
        0,
        child: TrailingLink(
          face: face,
          spacing: w.spacing,
          runSpacing: w.runSpacing,
          text: render(w.children.first),
          link: render(w.children.last),
        ),
      );
    }
    final horizontal = w.direction == a.Axis.horizontal;
    final text = h.Directionality.of(context);
    final double reach = ButtonRun.sharedReach(context, w, t);
    final double inset = reach > 0
        ? math.min(reach, w.runSpacing)
        : ButtonRun.sharedInset(context, w, t);
    h.Widget wrap = RingWrap(
      direction: _axis(w.direction),
      alignment: h.WrapAlignment.values.byName(w.alignment.name),
      runAlignment: h.WrapAlignment.values.byName(w.runAlignment.name),
      crossAxisAlignment: h.WrapCrossAlignment.values.byName(
        w.crossAxisAlignment.name,
      ),
      textDirection: horizontal && w.reverse
          ? (text == h.TextDirection.ltr
                ? h.TextDirection.rtl
                : h.TextDirection.ltr)
          : text,
      verticalDirection: !horizontal && w.reverse
          ? h.VerticalDirection.up
          : h.VerticalDirection.down,
      spacing: math.max(0, w.spacing - reach),
      runSpacing: w.runSpacing - inset,
      children: w.children.map(render).toList(),
    );
    final double side = switch (w.alignment) {
      a.WrapAlignment.start => -reach / 2,
      a.WrapAlignment.end => reach / 2,
      _ => 0,
    };
    if (side != 0) {
      // The outer face stays on the edge of the row.
      wrap = h.Transform.translate(
        offset: h.Offset(text == h.TextDirection.ltr ? side : -side, 0),
        child: wrap,
      );
    }
    final outer = context.dependOnInheritedWidgetOfExactType<ButtonRun>();
    return outer?.forRow == w
        ? ButtonRun(outer!.inset, top: outer.top, child: wrap)
        : ButtonRun(inset, reach: reach, child: wrap);
  }
  if (w is a.Stack) {
    return h.Stack(
      clipBehavior: w.clipOverflow == false ? h.Clip.none : h.Clip.hardEdge,
      children: w.children.map(render).toList(),
    );
  }
  if (w is a.Positioned) {
    return h.Positioned(
      left: w.left,
      right: w.right,
      top: w.top,
      bottom: w.bottom,
      width: w.width,
      height: w.height,
      child: render(w.child),
    );
  }
  if (w is a.Align) {
    return h.Align(alignment: _alignment(w.alignment), child: render(w.child));
  }
  if (w is a.AspectRatio) {
    final child = render(w.child);
    final radius = w is a.ArcaneAspectRatio ? w.clipRadius(t) : null;
    return h.AspectRatio(
      aspectRatio: w.aspectRatio,
      child: radius == null
          ? child
          : h.ClipRRect(
              borderRadius: h.BorderRadius.circular(radius),
              child: child,
            ),
    );
  }
  if (w is ToggleBed && w.face.skin.neon) {
    return styledToggleBed(context, w, render(w.child!));
  }
  if (w is a.Container) {
    final b = w.constraints;
    final decoration = w.decoration;
    final border = decoration?.border;
    final alignment = w.alignment == null ? null : _alignment(w.alignment!);
    // Under Wrap's loose constraints, an aligned action label would otherwise
    // claim the entire row. Explicit widths and stretched parents still win.
    final fitLabel =
        alignment != null &&
        w.width == null &&
        w.child is a.Text &&
        ActionContent.contains(context);
    final original = _insets(w.padding);
    final a.Widget? inside = a.HeldContent.inside(w.child);
    var padding = ButtonRun.surfacePadding(context, t, inside, original);
    h.Widget? child = w.child == null ? null : render(w.child!);
    if (w is a.Padding &&
        original != null &&
        original.vertical > 0 &&
        t.colors.roles != null) {
      final group = CheckboxInsets.paddedGroup(inside);
      if (group != null && group.effectiveSpacing > 0) {
        // Keep distant blank space outside the hit area on roomy surfaces.
        final edge = h.EdgeInsets.only(
          top: original.top.clamp(0.0, h.kMinInteractiveDimension / 2),
          bottom: original.bottom.clamp(0.0, h.kMinInteractiveDimension / 2),
        );
        child = CheckboxInsets(edge, group: group, child: child!);
        padding = original.copyWith(
          top: original.top - edge.top,
          bottom: original.bottom - edge.bottom,
        );
      }
    }
    // A solitary action may have all its padding below the label. Keep
    // that split inside its hit area so the button stays on its baseline.
    if (inside case final a.Wrap row) {
      child = ButtonRun(
        ((original?.vertical ?? 0) - (padding?.vertical ?? 0)).clamp(
          0.0,
          double.infinity,
        ),
        top: (original?.top ?? 0) - (padding?.top ?? 0),
        forRow: row.children.length == 1 ? row : null,
        child: child!,
      );
    }
    final bool grows =
        w is a.ChartColumn ||
        isStudio(t) && (w.child is a.ArcaneGlyph || w.child is a.Icon);
    double? side(double? size) => size == null || !grows
        ? size
        : h.MediaQuery.textScalerOf(context).scale(size);
    h.Widget box = h.Container(
      width: side(w.width),
      height: side(w.height),
      padding: padding,
      margin: _insets(w.margin),
      decoration: decoration == null
          ? w.color == null
                ? null
                : crispFill(t, h.Color(w.color!.value))
          : decoration is ComicDecoration
          ? InkBox.of(decoration)
          : isStudio(t) && border?.dashed != true && border?.ruled != true
          ? FineBox(
              fill: decoration.color == null
                  ? null
                  : h.Color(decoration.color!.value),
              side: border == null || border.width == 0
                  ? h.BorderSide.none
                  : h.BorderSide(
                      color: h.Color(border.color.value),
                      width: border.width,
                    ),
              radius: decoration.borderRadius?.resolve(t) ?? 0,
            )
          : h.BoxDecoration(
              color: decoration.color == null
                  ? null
                  : h.Color(decoration.color!.value),
              borderRadius:
                  decoration.borderRadius == null || border?.ruled == true
                  ? null
                  : h.BorderRadius.circular(
                      decoration.borderRadius!.resolve(t),
                    ),
              border: crisp(t, boxBorder(border)),
              // The first shadow lies on top, and Flutter paints the last one
              // there.
              boxShadow: decoration.boxShadow?.reversed
                  .map(
                    (s) => h.BoxShadow(
                      color: h.Color(s.color.value),
                      blurRadius: s.blurRadius,
                      spreadRadius: s.spreadRadius,
                      offset: h.Offset(s.offsetX, s.offsetY),
                    ),
                  )
                  .toList(),
            ),
      alignment: fitLabel ? null : alignment,
      constraints: b == null
          ? null
          : h.BoxConstraints(
              minWidth: b.minWidth,
              maxWidth: b.maxWidth,
              minHeight: b.minHeight,
              maxHeight: b.maxHeight,
            ),
      child: fitLabel
          ? h.Align(alignment: alignment, widthFactor: 1, child: child)
          : child,
    );
    if (decoration case ComicDecoration(:final double turn) when turn != 0) {
      box = h.Transform.rotate(
        angle: turn * math.pi / 180,
        alignment: h.Alignment.centerLeft,
        child: box,
      );
    }
    final h.Widget placed =
        a.isBitmapFace(t.font) && (decoration != null || w.color != null)
        ? WholePixels.surface(child: box)
        : box;
    final margin = w.margin;
    if (margin is! a.AutoMargin) return placed;
    return h.Align(
      alignment: margin.horizontal
          ? (margin.vertical ? h.Alignment.center : h.Alignment.topCenter)
          : h.AlignmentDirectional.centerStart,
      widthFactor: margin.horizontal ? null : 1,
      heightFactor: margin.vertical ? null : 1,
      child: placed,
    );
  }
  if (w is a.SafeArea) return h.SafeArea(child: render(w.child));
  if (w is a.GalleryBoard) return NativeGalleryBoard(w, render);
  if (w is a.GalleryRegion) {
    return h.Semantics(
      container: true,
      explicitChildNodes: true,
      label: w.label,
      child: render(w.child),
    );
  }
  if (w is a.GalleryGrip) {
    return NativeGalleryGrip(w, render(a.ArcaneIcon.grip()));
  }
  if (w is a.MinimalismWidget) {
    final content = NativeMinimalism(
      w,
      t,
      render,
      key: h.ValueKey(w.runtimeType),
    );
    if (w is a.MinimalismText && w.style != null) {
      return h.DefaultTextStyle.merge(
        style: _textStyle(w.style!),
        child: content,
      );
    }
    return content;
  }
  if (w is a.FlexiCardRun) {
    return nativeFlexiCards(context, w, t, render, groupDisabled);
  }
  if (w is a.ArcaneSlotCounterRow) {
    if (w.counters.isEmpty) return const h.SizedBox.shrink();
    final children = w.counters.map(render).toList();
    if (w.wrap) {
      return h.Wrap(
        alignment: h.WrapAlignment.values.byName(w.justifyContent.name),
        spacing: w.gap,
        runSpacing: w.gap,
        children: children,
      );
    }
    return h.LayoutBuilder(
      builder: (context, bounds) => h.SingleChildScrollView(
        scrollDirection: h.Axis.horizontal,
        child: h.ConstrainedBox(
          constraints: h.BoxConstraints(
            minWidth: bounds.hasBoundedWidth ? bounds.maxWidth : 0,
          ),
          child: h.Row(
            mainAxisSize: h.MainAxisSize.min,
            mainAxisAlignment: h.MainAxisAlignment.values.byName(
              w.justifyContent.name,
            ),
            crossAxisAlignment: h.CrossAxisAlignment.start,
            spacing: w.gap,
            children: children,
          ),
        ),
      ),
    );
  }
  if (w is a.ArcaneSlotCounter) {
    return NativeSlotCounter(w, t, render, key: h.ValueKey(w.simulation));
  }
  if (w is a.CarouselTrack) {
    return NativeCarouselTrack(w, w.config.children.map(render).toList());
  }
  if (w is a.CarouselRegion) {
    return h.Semantics(
      container: true,
      explicitChildNodes: true,
      label: w.label,
      child: h.MouseRegion(
        onEnter: (_) => w.onHover(true),
        onExit: (_) => w.onHover(false),
        child: h.Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: w.onFocus,
          child: render(w.child),
        ),
      ),
    );
  }
  if (w is a.FloatingSurface) {
    return NativeFloating(
      w,
      render,
      (button, node) =>
          _button(context, button, t, render, groupDisabled, focusNode: node),
      t,
      groupDisabled,
    );
  }
  if (w is a.OnHover) {
    return h.MouseRegion(
      onEnter: (_) => w.action(true),
      onExit: (_) => w.action(false),
      child: render(w.child),
    );
  }
  if (w is a.OnGesture) {
    final action = groupDisabled ? null : w.action;
    return h.Semantics(
      button: true,
      enabled: action != null,
      onTap: action,
      child: h.CallbackShortcuts(
        bindings: {
          if (action != null && w.type != a.GestureType.press) ...{
            const h.SingleActivator(
              LogicalKeyboardKey.enter,
              includeRepeats: false,
            ): action,
            const h.SingleActivator(
              LogicalKeyboardKey.space,
              includeRepeats: false,
            ): action,
            if (w.type == a.GestureType.secondaryPress) ...{
              const h.SingleActivator(
                LogicalKeyboardKey.contextMenu,
                includeRepeats: false,
              ): action,
              const h.SingleActivator(
                LogicalKeyboardKey.f10,
                shift: true,
                includeRepeats: false,
              ): action,
            },
          },
        },
        child: SurfaceAction(
          theme: t,
          words: w.child is a.Text,
          excludeFromSemantics: true,
          onTap: w.type == a.GestureType.press ? action : null,
          onSecondaryTap: w.type == a.GestureType.secondaryPress
              ? action
              : null,
          onDoubleTap: w.type == a.GestureType.doublePress ? action : null,
          onLongPress: w.type == a.GestureType.longPress ? action : null,
          child: ActionContent(
            child: coarsePointer(context)
                ? h.ConstrainedBox(
                    constraints: const h.BoxConstraints(minHeight: 44),
                    child: h.ConstraintsTransformBox(
                      alignment: h.AlignmentDirectional.centerStart,
                      constraintsTransform: (h.BoxConstraints box) =>
                          box.minHeight > 44 ? box : box.copyWith(minHeight: 0),
                      child: render(w.child),
                    ),
                  )
                : render(w.child),
          ),
        ),
      ),
    );
  }
  if (w is a.ScreenFrame) return NativeScreen(w.screen, render);
  if (w is a.ArcaneItem) {
    final Uri? uri = a.linkDestination(w.href);
    if (uri == null) return render(w.child);
    final a.VoidCallback? action = a.linkAction(
      c,
      uri,
      'link',
      navigate: w.onNavigate,
    );
    final a.Widget child = w.child;
    final h.Widget words = render(w.linkContent(t));
    final h.Widget link = action == null
        ? words
        : SurfaceAction(
            theme: t,
            words: child is a.Text || !isHouse(t) && !isNeon(t) && !isStudio(t),
            onTap: groupDisabled ? null : action,
            child: ActionContent(child: words),
          );
    return h.Semantics(
      // A paragraph with one link would take its role otherwise.
      container: true,
      link: true,
      label: w.semanticLabel,
      // The ring of a text link follows its words, not the column.
      child:
          (isHouse(t) || isNeon(t) || isStudio(t)) &&
              child is a.Text &&
              child.textAlign == null
          ? h.Align(
              alignment: h.AlignmentDirectional.centerStart,
              widthFactor: 1,
              heightFactor: 1,
              child: link,
            )
          : link,
    );
  }
  if (w is a.CommandRegion) {
    final parts = CommandList.partsOf(w.child);
    return NativeCommandRegion(
      child: parts == null ? render(w.child) : CommandList(parts, t, render),
    );
  }
  if (w is a.BreadcrumbTrail) {
    return breadcrumbs(
      w,
      c,
      render,
      disabled: groupDisabled,
      touch: coarsePointer(context),
    );
  }
  if (w is a.NavigationRegion) {
    return h.Align(
      alignment: w.rightSide
          ? h.Alignment.topRight
          : h.AlignmentDirectional.topStart,
      widthFactor: 1,
      heightFactor: 1,
      child: h.SizedBox(
        width: w.width,
        child: h.Semantics(
          container: true,
          explicitChildNodes: true,
          label: w.label,
          child: render(w.child),
        ),
      ),
    );
  }
  if (w is a.NavigationAction) {
    if (w.tooltip case final String tip?) {
      return render(
        a.ArcaneTooltip(
          text: tip,
          child: a.NavigationAction(
            button: w.button,
            location: w.location,
            tabStop: w.tabStop,
            external: w.external,
            selected: w.selected,
            expanded: w.expanded,
          ),
        ),
      );
    }
    final h.Widget control = h.Semantics(
      selected: w.expanded == null ? w.selected : null,
      expanded: w.expanded,
      link: w.location != null,
      child: _button(
        context,
        w.button,
        t,
        render,
        groupDisabled,
        action: groupDisabled ? null : w.button.action(c),
        row: w.button.fullWidth && w.button.label != null,
      ),
    );
    return h.ExcludeFocusTraversal(excluding: !w.tabStop, child: control);
  }
  if (w is a.ArcaneTabBar) {
    return NativeTabBar(w, render, t, disabled: groupDisabled);
  }
  if (w is a.ArcaneScrollArea) return NativeScrollArea(w, render(w.child), t);
  if (w is a.SingleChildScrollView) {
    return w.scrollDirection == a.Axis.horizontal
        ? SideScroll(child: render(w.child))
        : h.SingleChildScrollView(child: render(w.child));
  }
  if (w is a.ListView) {
    return h.LayoutBuilder(
      builder: (_, bounds) => NativeVirtualList(
        w,
        bounds.constrainHeight(w.height),
        (_, i) => render(w.itemBuilder(c, i)),
      ),
    );
  }
  if (w is a.ArcaneDirection) {
    return h.Directionality(
      textDirection: switch (w.value) {
        a.ArcaneDirectionValue.ltr => h.TextDirection.ltr,
        a.ArcaneDirectionValue.rtl => h.TextDirection.rtl,
        a.ArcaneDirectionValue.auto => h.Directionality.of(context),
      },
      child: render(a.Collection(gap: 0, children: w.children)),
    );
  }
  if (w is a.ArcanePage) {
    return h.LayoutBuilder(
      builder: (context, b) {
        final available = b.hasBoundedWidth
            ? b.maxWidth
            : h.MediaQuery.sizeOf(context).width;
        return h.Align(
          alignment: h.Alignment.topCenter,
          heightFactor: 1,
          child: h.SizedBox(
            width: available.clamp(0.0, w.width.maxWidth),
            child: h.Semantics(
              container: true,
              explicitChildNodes: true,
              label: w.semanticLabel ?? w.title,
              identifier: w.id,
              child: h.Padding(
                padding: h.EdgeInsets.symmetric(
                  horizontal: w.inset(available),
                  vertical: w.standalone
                      ? (available * .03).clamp(20, 48)
                      : (available * .02).clamp(12, 24),
                ),
                child: render(w.content),
              ),
            ),
          ),
        );
      },
    );
  }
  if (w is a.ResizableLayout) return nativeResizable(w, render, t);
  if (w is a.DataTableView) {
    return nativeDataTable(w, render, t, disabled: groupDisabled);
  }
  if (w is a.StaticTable) return nativeTable(w, render, t);
  if (w is a.KeyValueTable) return nativeKeyValues(w, render, t);
  if (w is a.LeaderRow) {
    return leaderRow(
      w,
      render,
      t,
      (a.Text text) => _textStyle(text.resolve(t)),
    );
  }
  if (w is a.Carpet) return _grid(w.children, w.gap, w.columns, render);
  if (w is a.ResponsiveGrid) {
    return _grid(
      w.children,
      w.spacing,
      (width) => (w.columns ?? t.columns).at(width),
      render,
    );
  }
  if (w is a.Text) {
    final style = w.resolve(t);
    final decorated = w is a.TextSpan && w.decorated;
    final listing = w.whiteSpace == a.WhiteSpace.pre && w.data.contains('\n');
    final bool linked = style.decoration == a.TextDecoration.underline;
    final linkInk = linked
        ? houseLinkInk(context, t) ?? studioLinkInk(context, t)
        : null;
    final bool ruled = linked && isStudio(t);
    final type = _textStyle(
      style,
      paintBackground: !decorated,
      evenLeading: !decorated && !listing,
    ).copyWith(color: linkInk, decorationColor: ruled ? ruledOff : linkInk);
    // Plain listings and line numbers use the same fractional advances
    // as highlighted code. Preserve unbroken selection across newlines.
    final lines = listing
        ? codeLines(context, w.style, [w], (_) => type)
        : null;
    final h.TextAlign? asked = w.textAlign == null
        ? null
        : h.TextAlign.values.byName(w.textAlign!.name);
    final h.TextAlign? alignment = w.ownDirection
        ? pageAlign(context, asked)
        : asked;
    final double size = type.fontSize ?? 0;
    final h.Widget words = h.Text(
      w.displayed,
      textAlign: alignment,
      textDirection: w.ownDirection ? wordDirection(w.displayed) : null,
      maxLines: w.maxLines,
      softWrap: w.wrap,
      style: type,
    );
    final text = lines == null
        ? _wholeWords(
            context,
            w,
            heading: w.heading && size > 20
                ? (size: size, fixed: w.style?.fontSize != null)
                : null,
            font: type.fontFamily,
            align: alignment,
            ruled ? LinkRule(child: words) : words,
          )
        : h.Text.rich(
            h.TextSpan(children: lines),
            textAlign: alignment,
            maxLines: w.maxLines,
            softWrap: w.wrap,
            style: type,
          );
    final content = WholePixels.when(
      a.isBitmapFace(t.font),
      child: h.Semantics(
        header: w.heading,
        excludeSemantics: w.excludeSemantics,
        child: w.selectable && !ActionContent.contains(context)
            ? NativeSelectableText(text)
            : text,
      ),
    );
    if (!decorated &&
        lines == null &&
        (w.role == a.TextRole.paragraph || w.heading)) {
      return fractionalBlock(context, w.style, content);
    }
    if (w is! a.TextSpan || !decorated) return content;
    final edge = w.border;
    return h.Container(
      padding: _insets(w.padding),
      decoration: h.BoxDecoration(
        color: style.backgroundColor == null
            ? null
            : h.Color(style.backgroundColor!.value),
        borderRadius: edge?.ruled == true
            ? null
            : h.BorderRadius.circular(w.borderRadius),
        border: crisp(t, boxBorder(edge)),
      ),
      child: content,
    );
  }
  if (w is a.RichText) {
    final List<a.Widget> runs = [
      for (final a.Widget run in w.children)
        run is a.Text ? codeChip(run, t) ?? run : run,
    ];
    // A mixed line needs one common baseline. Preserve the font metrics
    // used by inline boxes and the fractional code-line layout.
    final plain = runs.every(
      (run) =>
          run is a.Text &&
          run.role != a.TextRole.code &&
          !(run is a.TextSpan && run.decorated),
    );
    h.TextStyle runStyle(a.TextStyle style) =>
        _textStyle(style, evenLeading: plain);
    final text = h.Text.rich(
      h.TextSpan(
        style: switch (w.styled(t)) {
          null => null,
          final a.TextStyle style => runStyle(style),
        },
        children:
            codeLines(
              context,
              w.style,
              runs,
              (run) => runStyle(run.resolve(t)),
            ) ??
            [
              for (final item in runs)
                if (item is a.TextSpan && item.decorated ||
                    item is a.ArcaneItem)
                  h.WidgetSpan(
                    alignment: h.PlaceholderAlignment.baseline,
                    baseline: h.TextBaseline.alphabetic,
                    child: _inline(render(item)),
                  )
                else if (item is a.Text)
                  h.TextSpan(
                    text: item.displayed,
                    semanticsLabel: item.excludeSemantics ? '' : null,
                    style: runStyle(item.resolve(t)),
                  )
                else
                  h.WidgetSpan(child: _inline(render(item))),
            ],
      ),
    );
    final selectable = WholePixels.when(
      a.isBitmapFace(t.font),
      child: ActionContent.contains(context)
          ? text
          : NativeSelectableText(text),
    );
    final content =
        runs.every(
          (run) =>
              run is a.Text &&
              run.whiteSpace != a.WhiteSpace.pre &&
              (run.role != a.TextRole.code ||
                  run is a.TextSpan && run.decorated),
        )
        ? fractionalBlock(context, w.style, selectable)
        : selectable;
    return switch (w.role) {
      a.TextRole.title ||
      a.TextRole.section ||
      a.TextRole.subsection ||
      a.TextRole.minorHeading => h.Semantics(header: true, child: content),
      _ => content,
    };
  }
  if (w is a.ArcaneCheckList) {
    if (w.items.isEmpty) return const h.SizedBox.shrink();
    return h.Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.list,
      child: h.Column(
        mainAxisSize: h.MainAxisSize.min,
        crossAxisAlignment: h.CrossAxisAlignment.values.byName(
          (w.alignItems ?? a.CrossAxisAlignment.start)
              .forAxis(a.Axis.vertical)
              .name,
        ),
        spacing: w.listGap ?? 12,
        children: [
          for (final row in w.rows)
            h.Semantics(
              container: true,
              role: SemanticsRole.listItem,
              child: render(row),
            ),
        ],
      ),
    );
  }
  if (w is a.ListMarker) {
    final size = h.MediaQuery.textScalerOf(context).scale(w.size);
    final color = h.Color(w.color.value);
    final framed = w.circular || w.fill != null;
    final cell = w.glyph.cell(t);
    final bracketed = w.circular && cell != null;
    final drawn =
        cell != null || PixelIcon.forCharacter(t, w.glyph.character) != null;
    final marker = h.Container(
      width: bracketed ? null : size,
      height: size,
      alignment: bracketed ? null : h.Alignment.center,
      decoration: w.fill != null
          ? h.BoxDecoration(
              color: h.Color(w.fill!.value),
              border: h.Border.all(color: h.Color(w.line!.value), width: 2),
            )
          : w.circular && !drawn
          ? h.BoxDecoration(
              shape: h.BoxShape.circle,
              border: h.Border.all(color: color),
            )
          : null,
      child: cell == null
          ? h.MediaQuery.withNoTextScaling(
              child: LucideMark(
                w.glyph,
                size: size * (framed ? .65 : .85),
                color: color,
              ),
            )
          // A character takes the size of the words it marks.
          : h.Text(
              w.circular ? '[$cell]' : cell,
              textScaler: h.TextScaler.noScaling,
              style: markStyle(cell).copyWith(
                fontSize: size * (w.circular ? 7 / 9 : 2 / 3),
                color: color,
              ),
            ),
    );
    final h.Widget mark = cell != null && w.glyph.turns(t)
        ? alongLine(context, marker)
        : marker;
    return w.label == null
        ? h.ExcludeSemantics(child: mark)
        : h.Semantics(label: w.label, excludeSemantics: true, child: mark);
  }
  if (w is a.ArcaneGlyph) return LucideMark(w, size: w.size.pixels);
  if (w is InkStars) return inkStars(w, t);
  if (w is a.Icon) {
    final ink = w.tint?.value ?? w.color?.resolve(p);
    // No bundled face has the telephone recorder that stands for a search.
    if (w.glyph == '\u2315') {
      return LucideMark(
        a.ArcaneIcon.search(),
        size: w.size ?? 16,
        color: ink == null ? null : h.Color(ink),
      );
    }
    final catalogue = w.catalogueSize != null;
    final a.ArcaneGlyph? drawing = w.catalogue;
    final cell = drawing?.cell(t);
    h.Widget turned(h.Widget icon) =>
        drawing != null && drawing.turns(t) ? alongLine(context, icon) : icon;
    if (PixelIcon.forCharacter(t, w.glyph) case final pixels? when catalogue) {
      return h.Semantics(
        label: w.label.isEmpty ? null : w.label,
        child: turned(
          PixelIconMark(
            pixels,
            size: w.size ?? 16,
            color: ink == null ? null : h.Color(ink),
          ),
        ),
      );
    }
    // A sign keeps its size in controls that are set in mono.
    final String? face =
        !catalogue && t.controls.buttonStyle == a.ButtonStyleId.minimalism
        ? t.font
        : null;
    final bool bitmap = !catalogue && a.isBitmapFace(t.font);
    final double? size = w.size;
    final h.Widget icon = WholePixels.when(
      bitmap,
      child: h.Text(
        cell ?? w.glyph,
        semanticsLabel: w.label.isEmpty ? null : w.label,
        textScaler: catalogue && !isStudio(t) ? h.TextScaler.noScaling : null,
        style:
            (catalogue
                    ? markStyle(cell)
                    : h.TextStyle(
                        fontFamily: face,
                        fontFamilyFallback: faceFallback(face),
                      ))
                .copyWith(
                  fontSize: bitmap && size != null
                      ? a.crispSize(t.font, size)
                      : size,
                  // A sign never makes a compact control taller.
                  height: !catalogue && isStudio(t) ? 1 : null,
                  color: ink == null ? null : h.Color(ink),
                ),
      ),
    );
    final h.Widget mark = turned(icon);
    return w.label.isEmpty ? h.ExcludeSemantics(child: mark) : mark;
  }
  if (w is a.ArcaneSkeleton) return nativeSkeleton(context, w, t);
  if (w is a.ArcaneSeparator) return nativeSeparator(w, t, render);
  if (w is a.ArcaneAvatar) return nativeAvatar(context, w, t, groupDisabled);
  if (w is a.ArcaneAvatarBadge) return nativeAvatarBadge(context, w, t);
  if (w is a.Image) return NativeImage(w);
  if (w is a.CardImage) return NativeCardImage(w);
  if (w is a.Card) {
    final style = CardFace.resolve(t, w);
    final radius = h.BorderRadius.circular(
      style?.radius ?? w.borderRadius ?? t.radius,
    );
    final fill = h.Color(style?.background ?? w.background(p));
    final action = groupDisabled
        ? null
        : w.onTap ??
              a.linkAction(
                c,
                w.destination,
                w.ariaLabel ?? 'link',
                navigate: w.onNavigate,
              );
    final h.EdgeInsets? room = _insets(w.padding);
    final padding = room != null
        ? cardInsets(style, room)
        : h.EdgeInsets.all(
            style?.ascii == true && h.MediaQuery.sizeOf(context).width <= 500
                ? 18.4
                : style?.padding ?? t.gap * 1.5,
          );
    final borderWidth = style?.border ?? w.outlineWidth(t);
    // The outline lies over the child. Flat cards also need to reserve that
    // inset when they specify their own colors.
    final insetBorder = style != null || w.variant == a.CardVariant.flat;
    // A clip along the shape would cut into an ink frame, into the outline of
    // a slab and into a fine edge.
    final bool fine = style?.studio == true;
    final bool innerClip =
        w.clipContent && (inkedCard(style) || style?.brutal == true || fine);
    final h.Color? hoverFill =
        style != null && style.classic && action != null && fill.a == 1
        ? h.Color(style.hoverBackground)
        : null;
    h.Widget buildFace(a.Widget content, {h.Color? tint}) {
      final h.OutlinedBorder shape = cardShape(
        t,
        style,
        tint ?? fill,
        radius,
        borderWidth == 0
            ? h.BorderSide.none
            : h.BorderSide(
                color: h.Color(
                  style?.edge ?? w.borderColor?.value ?? t.borderColor,
                ),
                width: borderWidth,
              ),
      );
      final h.EdgeInsetsGeometry inset = insetBorder
          ? shape.dimensions
          : h.EdgeInsets.zero;
      final h.Widget body = render(content);
      // A row would center its words in a card that is stretched.
      final h.Widget child = w.child is a.Align
          ? body
          : h.ConstraintsTransformBox(
              constraintsTransform: (h.BoxConstraints room) =>
                  room.copyWith(minHeight: 0),
              alignment: h.AlignmentDirectional.topStart,
              child: body,
            );
      return ShapedBox(
        clip: w.clipContent && !innerClip ? h.Clip.antiAlias : h.Clip.none,
        color: hoverFill == null ? tint ?? fill : h.Colors.transparent,
        shape: shape,
        child: h.DefaultTextStyle(
          style: h.Theme.of(context).textTheme.bodyMedium!
              .copyWith(letterSpacing: 0),
          child: innerClip
              ? h.Padding(
                  padding: inset,
                  child: h.ClipRRect(
                    borderRadius: fine
                        ? h.BorderRadius.circular(
                            math.max(0, style!.radius - borderWidth),
                          )
                        : h.BorderRadius.zero,
                    clipBehavior: fine ? h.Clip.antiAlias : h.Clip.hardEdge,
                    child: h.Padding(padding: padding, child: child),
                  ),
                )
              : h.Padding(padding: padding.add(inset), child: child),
        ),
      );
    }

    final face = buildFace(style?.content(w) ?? w.content);
    final feedback = w.feedbackChild;
    final card = action == null && w.ariaLabel == null
        ? face
        : h.Semantics(
            link: w.destination != null,
            selected: w.currentPage ? true : null,
            button: action != null && w.destination == null,
            toggled: w.pressed,
            label: w.labelInContent ? null : w.ariaLabel,
            child: action == null
                ? face
                : SurfaceAction(
                    theme: t,
                    fill: fill,
                    hoverFill: hoverFill,
                    card: w.variant,
                    lip: style == null || style.shadows.isEmpty
                        ? 0
                        : style.shadows.first.offsetY,
                    parentPaintsFace: FlexiTile.owns(context, w),
                    ruled: style?.ruled ?? false,
                    feedbackChild: feedback == null
                        ? null
                        : () => ActionContent(child: buildFace(feedback())),
                    restingOffset: w.restingOffset,
                    feedbackOffset: w.feedbackOffset,
                    face: style != null && style.studio && feedback == null
                        ? (context, states) => studioCard(
                            t,
                            states,
                            hover: h.Color(style.hoverBackground),
                            radius: style.radius,
                            face: (tint) => ActionContent(
                              child: buildFace(style.content(w), tint: tint),
                            ),
                          )
                        : inkedCard(style)
                        ? (context, states) => comicCard(
                            context,
                            t,
                            states,
                            face: (tint) => ActionContent(
                              child: buildFace(
                                style?.content(w) ?? w.content,
                                tint: tint,
                              ),
                            ),
                          )
                        : null,
                    onTap: action,
                    borderRadius: radius,
                    child: ActionContent(child: face),
                  ),
          );
    final surface = w.fillWidth
        ? h.LayoutBuilder(
            builder: (_, bounds) => h.SizedBox(
              width: bounds.hasBoundedWidth ? bounds.maxWidth : null,
              child: card,
            ),
          )
        : card;
    if (style != null) return decorateCard(style, surface);
    if (!w.castsShadow || t.elevation <= 0) return surface;
    final shadow = h.BoxShadow(
      color: h.Color(t.shadowColor),
      blurRadius: t.shadowBlur,
      spreadRadius: t.shadowSpread,
    );
    if (w.background(p) >>> 24 != 0xff) {
      return h.CustomPaint(
        painter: OuterCardShadow(radius, shadow),
        child: surface,
      );
    }
    return h.DecoratedBox(
      decoration: h.BoxDecoration(borderRadius: radius, boxShadow: [shadow]),
      child: surface,
    );
  }
  if (w is a.ArcaneFieldSet) return fieldSet(context, w, render, t);
  if (w is a.ArcaneFieldLegend) {
    if (classicGroups(t)) {
      return WholePixels.words(
        h.Text(w.text, style: FieldSkin(t, a.ButtonSize.md).caption),
      );
    }
    final a.FieldFace? face = t.fieldFace(a.ButtonSize.md);
    final (:double size, :int weight) = w.lettering(t);
    return h.Text(
      w.text,
      style: h.TextStyle(
        fontFamily: face?.labelFont,
        fontFamilyFallback: face == null ? null : faceFallback(face.labelFont),
        fontWeight: h.FontWeight.values[weight ~/ 100 - 1],
        fontSize: size,
        height: isStudio(t) ? (size * 1.4).roundToDouble() / size : null,
      ),
    );
  }
  if (w is a.ArcaneFormField) return NativeField(w, render);
  if (w is a.FieldLayout) {
    return fieldLayout(context, w, render, t);
  }
  if (w is a.ArcaneFieldLabel) {
    return fieldLabel(
      context,
      w,
      a.ArcaneFieldScope.maybeOf(c),
      render,
      t.fieldFace(a.ButtonSize.md),
    );
  }
  if (w is a.ArcaneFieldDescription) {
    if (w.child != null) return render(w.child!);
    final face = t.fieldFace(a.ButtonSize.md);
    return WholePixels.when(
      a.isBitmapFace(t.font),
      child: h.Text(
        w.text!,
        style: face == null
            ? h.TextStyle(color: h.Color(p.muted))
            : h.TextStyle(
                color: h.Color(face.descriptionInk),
                fontWeight:
                    h.FontWeight.values[face.descriptionWeight ~/ 100 - 1],
                fontSize: face.descriptionSize,
                fontStyle: face.descriptionItalic ? h.FontStyle.italic : null,
                height: 1.5,
                letterSpacing: 0,
              ),
      ),
    );
  }
  if (w is a.ArcaneFieldError) {
    if (!w.hasContent) return const h.SizedBox.shrink();
    return h.Semantics(
      liveRegion: true,
      container: true,
      child: w.child != null
          ? render(w.child!)
          : FieldNote(
              FieldSkin(t, a.ButtonSize.md),
              w.messages.join('\n'),
              error: true,
            ),
    );
  }
  if (w is a.ArcaneStatusBadge) {
    final face = LabelFace.badge(t, w);
    if (face != null) return themedBadge(w, face, t, render);
    return statusBadge(w, t, render);
  }
  if (w is a.ToastStack) return NativeToastStack(w, render);
  if (w is a.ToastSurface) {
    final note = render(w.content);
    return NativeToast(
      w,
      isHouse(t) ? houseLift(t, note) : note,
      reducedMotion: t.reducedMotion,
    );
  }
  if (w is a.AlertBody) {
    final face = AlertFace.resolve(t, w);
    return QuietLine(
      child: face != null
          ? themedAlert(w, face, render)
          : inlineAlert(w, t, render),
    );
  }
  if (w is a.HeldContent) {
    return h.KeyedSubtree(
      key: h.GlobalObjectKey(w.slot),
      child: render(w.child),
    );
  }
  if (w is a.DisclosureContent) {
    if (t.controls.buttonStyle == a.ButtonStyleId.ascii && w.showTreeLines) {
      return disclosureBranch(
        context,
        disclosureText(context, w.child, render(w.child)),
        h.Color(p.roles?.border ?? p.muted),
      );
    }
    return h.Stack(
      fit: h.StackFit.passthrough,
      children: [
        h.Padding(
          padding: h.EdgeInsetsDirectional.only(
            start: w.showTreeLines ? 24 : 0,
          ),
          child: disclosureText(context, w.child, render(w.child)),
        ),
        if (w.showTreeLines)
          h.PositionedDirectional(
            start: 8,
            top: 0,
            bottom: 0,
            width: 12,
            child: h.IgnorePointer(
              child: h.Center(
                child: h.ColoredBox(
                  color: h.Color(p.roles?.border ?? p.muted),
                  child: const h.SizedBox(width: 12, height: 1),
                ),
              ),
            ),
          ),
      ],
    );
  }
  if (w is a.DisclosureTrigger) {
    if (w.face != null) {
      return styledDisclosureTrigger(context, w, t, render, groupDisabled);
    }
    final filled = w.variant == a.DisclosureVariant.filled;
    return h.MergeSemantics(
      child: h.Semantics(
        expanded: w.expanded,
        child: h.TextButton(
          onPressed: groupDisabled ? null : w.onPressed,
          style: h.TextButton.styleFrom(
            overlayColor: h.Colors.transparent,
            minimumSize: h.Size.square(t.targetSize),
            backgroundBuilder: buttonFeedback(
              t,
              a.ButtonVariant.ghost,
              borderWidth: w.variant == a.DisclosureVariant.bordered ? 1 : 0,
            ),
            backgroundColor: filled ? h.Color(p.background) : null,
            foregroundColor: h.Color(p.ink),
            padding: h.EdgeInsets.symmetric(
              horizontal: w.variant == a.DisclosureVariant.minimal ? 0 : 12,
              vertical: 8,
            ),
            shape: h.RoundedRectangleBorder(borderRadius: radius),
            side: w.variant == a.DisclosureVariant.bordered
                ? h.BorderSide(color: h.Color(p.muted))
                : null,
          ),
          child: h.Row(
            children: [
              h.Expanded(
                child: h.ExcludeFocus(
                  child: h.IgnorePointer(child: render(w.summary)),
                ),
              ),
              if (w.showChevron)
                h.ExcludeSemantics(
                  child: h.Text(
                    w.expanded ? t.icons.collapse : t.icons.expand,
                    style: h.TextStyle(
                      fontSize: t.icons.size,
                      color: h.Color(w.chevronInk(p)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  if (w is a.ControlGroup) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final h.Widget group = render(
      w is ToggleRow && coarsePointer(context) ? w.touch ?? w.child : w.child,
    );
    return h.Semantics(
      identifier: w.id ?? scope?.identifier,
      container: true,
      explicitChildNodes: true,
      label: scope?.label?.text ?? w.label,
      hint: scope?.hint,
      enabled: groupDisabled ? false : null,
      validationResult: scope?.invalid == true
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: w is ToggleRow
          ? h.Align(
              alignment: h.AlignmentDirectional.centerStart,
              widthFactor: 1,
              heightFactor: 1,
              child: group,
            )
          : w is CalendarGroup
          ? MonthFocus(child: GrownMarks(child: group))
          : group,
    );
  }
  if (w is a.ArcaneRadioGroup) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final selected = w.selectedIndex;
    final focusIndex = selected != null && w.enabledAt(selected)
        ? selected
        : w.options.indexed
              .where((entry) => w.enabledAt(entry.$1))
              .firstOrNull
              ?.$1;
    final framed = w.variant != a.RadioGroupVariant.standard;
    final face = ChoiceFace(
      t,
      ChoiceKind.radio,
      w.size,
      w.color,
      zoom: ChoiceFace.zoomOf(context),
    );
    final bool invalid = w.error != null || scope?.invalid == true;
    final FieldSkin skin = FieldSkin(t, w.size.buttonSize);
    h.Widget radioTile(int index) {
      final option = w.options[index];
      final enabled = !groupDisabled && w.enabledAt(index);
      Paper frame({
        bool hover = false,
        bool held = false,
        bool focused = false,
      }) => choiceCard(
        face,
        selected: index == selected,
        invalid: invalid,
        enabled: enabled,
        hover: hover,
        held: held,
        focused: focused,
      );
      final Paper? card = framed ? frame() : null;
      // The edge grows inwards when the option is chosen or rejected.
      final h.EdgeInsets edge = framed
          ? choiceCard(
              face,
              selected: false,
              invalid: false,
              enabled: enabled,
            ).insets
          : h.EdgeInsets.zero;
      final h.EdgeInsets padding = framed
          ? face.cardInsets(edge, roomy: w.variant == a.RadioGroupVariant.cards)
          : h.EdgeInsets.zero;
      final (:h.Widget? title, :h.Widget? note) = face.captions(
        context,
        option.label,
        option.description,
        enabled,
        gap: face.descriptionGap,
        chosen: framed && index == selected,
        on: card,
      );
      final radio = h.RadioListTile<int>(
        overlayColor: noOverlay,
        value: index,
        focusNode: scope != null && index == focusIndex
            ? FieldTarget.of(context)
            : null,
        enabled: enabled,
        activeColor: h.Colors.transparent,
        fillColor: noOverlay,
        radioSide: h.BorderSide.none,
        radioBackgroundColor: noOverlay,
        minLeadingWidth: face.slot,
        horizontalTitleGap: face.gap,
        // Desktop density would take 4px from the gap before the label.
        visualDensity: h.VisualDensity.standard,
        minTileHeight: card == null
            ? face.radioHeight
            : face.cardHeight(edge, padding),
        minVerticalPadding: card == null ? face.radioPadding : 0,
        titleAlignment: h.ListTileTitleAlignment.center,
        radioScaleFactor: switch (w.size) {
          a.ComponentSize.sm => .875,
          a.ComponentSize.md => 1,
          a.ComponentSize.lg => 1.25,
        },
        title: title,
        subtitle: note,
        secondary: option.icon == null ? null : render(option.icon!),
        contentPadding: padding,
      );
      final h.Widget tile = face.decorate(
        choiceSurface(radio),
        selected: selected == index,
        enabled: enabled,
        // The note in a Win95 group box names what is missing.
        invalid: invalid && (framed ? face.ascii : !face.classic),
        hasDescription: option.description != null,
        padding: padding,
        ground: card?.fill,
      );
      return FieldFeedback(
        key: h.ValueKey(option.value),
        theme: t,
        enabled: enabled,
        onMark: face.comic || face.onMark && card == null,
        // Neubrutalism marks the square and Win95 the label.
        focused: face.brutal || face.classic ? false : null,
        ringOutset: card == null ? 5 : 0,
        fill: card?.fill,
        child: card == null
            ? tile
            : h.Builder(
                builder: (context) {
                  final ControlTouch? touch = ControlTouch.of(context);
                  final Paper paper = frame(
                    hover: touch?.hover ?? false,
                    held: touch?.held ?? false,
                    focused: touch?.focused ?? false,
                  );
                  return h.DecoratedBox(
                    decoration: h.ShapeDecoration(
                      color: paper.fill,
                      shape: paper.shape,
                    ),
                    child: tile,
                  );
                },
              ),
      );
    }

    final tiles = List<h.Widget>.generate(w.options.length, radioTile);
    final h.Widget? title = w.label == null
        ? null
        : WholePixels.words(
            h.Text(
              w.required ? '${w.label} *' : w.label!,
              semanticsLabel: w.label,
              style: skin.caption,
            ),
          );
    final bool boxed = title != null && classicGroups(t);
    final bool inLine =
        tiles.length == 1 && !framed ||
        w.layout == a.RadioGroupLayout.horizontal;
    final h.Widget group = h.Column(
      crossAxisAlignment: inLine || face.classic && tiles.length == 1
          ? h.CrossAxisAlignment.start
          : h.CrossAxisAlignment.stretch,
      mainAxisSize: h.MainAxisSize.min,
      spacing: w.gap,
      children: [
        if (!boxed) ?title,
        if (inLine)
          h.Wrap(
            spacing: framed ? w.gap : math.max(w.gap, 16),
            runSpacing: w.gap,
            crossAxisAlignment: face.brutal || face.classic || face.neon
                ? h.WrapCrossAlignment.center
                : h.WrapCrossAlignment.start,
            children: <h.Widget>[
              for (final h.Widget tile in tiles)
                HugLabel(trailingGap: 0, slot: face.slot, child: tile),
            ],
          )
        else if (w.layout == a.RadioGroupLayout.vertical)
          ...tiles
        else
          h.LayoutBuilder(
            builder: (context, bounds) {
              final width = bounds.hasBoundedWidth
                  ? bounds.maxWidth
                  : h.MediaQuery.sizeOf(context).width;
              final limit = w.gridColumns;
              final wanted = h.MediaQuery.textScalerOf(context).scale(150);
              final count = ((width + w.gap) / (wanted + w.gap)).floor().clamp(
                1,
                limit < 1 ? 1 : limit,
              );
              final tileWidth = (width - w.gap * (count - 1)) / count;
              return h.Wrap(
                spacing: w.gap,
                runSpacing: w.gap,
                children: [
                  for (final tile in tiles)
                    h.SizedBox(width: tileWidth, child: tile),
                ],
              );
            },
          ),
        if (w.helperText case final help?) FieldNote(skin, help),
        if (w.error case final error?) FieldNote(skin, error, error: true),
      ],
    );
    final radio = h.RadioGroup<int>(
      groupValue: selected,
      onChanged: w.select,
      child: boxed
          ? GroupBox(
              palette: face.palette,
              title: title,
              alert: invalid ? skin.alert : null,
              child: group,
            )
          : invalid && classicGroups(t)
          // An error stands around the choices when they have no box.
          ? h.DecoratedBox(
              decoration: h.BoxDecoration(
                border: h.Border.all(color: skin.alert, width: 2),
              ),
              child: h.Padding(
                padding: const h.EdgeInsets.all(12),
                child: group,
              ),
            )
          : group,
    );
    if (w.id == null && scope == null) return radio;
    return h.Semantics(
      identifier: w.id ?? scope?.identifier,
      container: true,
      explicitChildNodes: true,
      label: scope?.label?.text ?? w.label,
      hint: scope?.hint,
      enabled: groupDisabled || w.disabled ? false : null,
      isRequired: w.required || scope?.label?.required == true ? true : null,
      validationResult: scope?.invalid == true || w.error != null
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: radio,
    );
  }
  if (w is a.ArcaneNavDropdown) {
    return NativeNavDropdown(
      menu: w,
      theme: t,
      render: render,
      disabled: groupDisabled,
      trigger: (button, node) =>
          _button(context, button, t, render, groupDisabled, focusNode: node),
    );
  }
  h.Widget renderButton(
    a.Button w, {
    h.FocusNode? focusNode,
    bool inactive = false,
    a.VoidCallback? overrideAction,
  }) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final a.VoidCallback? press = groupDisabled || inactive
        ? null
        : overrideAction ?? w.action(c);
    final a.VoidCallback? action = w is a.ClearButton
        ? FieldTarget.clearing(context, press)
        : press;
    final button = _button(
      context,
      w,
      t,
      render,
      groupDisabled || inactive,
      focusNode:
          focusNode ??
          (scope == null && w is! a.ChoiceTrigger
              ? null
              : FieldTarget.of(context)),
      action: action,
    );
    if (w.destination == null && w.id == null && scope == null) return button;
    return h.MergeSemantics(
      child: h.Semantics(
        identifier: w.id ?? scope?.identifier,
        // A picker already says the label of its field ahead of its value.
        label: w is a.ChoiceTrigger ? null : scope?.label?.text,
        hint: scope?.hint,
        validationResult: scope?.invalid == true
            ? SemanticsValidationResult.invalid
            : SemanticsValidationResult.none,
        link: w.destination != null,
        child: button,
      ),
    );
  }

  if (w
      case DatePickerControl(:final trigger, :final panel, :final children) ||
          ComboboxControl(:final trigger, :final panel, :final children)) {
    final scope = a.ArcaneFieldScope.forControl(c, trigger);
    final disabled = groupDisabled || scope?.disabled == true;
    final FieldSkin skin = FieldSkin(t, trigger.size, select: true);
    final a.PickerFace? face = trigger.face;
    // Text before the trigger names it, text after it reports an error.
    h.Widget part(a.Widget item, {required bool leading}) => h.Padding(
      padding: leading
          ? h.EdgeInsets.only(bottom: skin.captionGap)
          : h.EdgeInsets.only(
              top: item is a.Button
                  ? 6
                  : a.PickerFace.spacing(face, note: true),
            ),
      child: item is a.Button
          ? LabelWidth(child: render(item))
          : item is! a.Text
          ? render(item)
          : leading
          ? WholePixels.words(h.Text(item.data, style: skin.caption))
          : FieldNote(skin, item.data, error: true),
    );
    final int start = children.indexOf(trigger);
    if (face == null) {
      return h.Column(
        mainAxisSize: h.MainAxisSize.min,
        crossAxisAlignment: h.CrossAxisAlignment.stretch,
        children: [
          for (final item in children.take(start)) part(item, leading: true),
          for (final item in children.skip(start))
            item == trigger || item == panel
                ? render(item)
                : part(item, leading: false),
        ],
      );
    }
    return h.Column(
      mainAxisSize: h.MainAxisSize.min,
      crossAxisAlignment: h.CrossAxisAlignment.stretch,
      children: [
        NativePicker(
          face: face,
          panel: panel,
          footer: w is ComboboxControl ? w.footer : null,
          render: render,
          disabled: disabled,
          focus: FieldTarget.of(context)!,
          focusCalendar: _focusCalendarDay,
          button: (node) => renderButton(
            trigger,
            focusNode: node,
            inactive: disabled,
            overrideAction: panel.isOpen ? panel.onClose : null,
          ),
        ),
        for (final extra in children)
          if (extra != trigger && extra != panel) part(extra, leading: false),
      ],
    );
  }
  NativeMenu renderMenu(
    a.ArcaneDropdownMenu menu, {
    bool disabled = false,
    h.Widget? fieldTrigger,
    h.FocusNode? fieldFocus,
  }) => NativeMenu(
    menu: menu,
    theme: t,
    render: render,
    disabled: groupDisabled || disabled,
    fieldTrigger: fieldTrigger,
    fieldFocus: fieldFocus,
    resolve: (item) => item.action(c),
    keyNames: WorkKeyNames.of(c),
    trigger: (button, node, inactive) =>
        renderButton(button, focusNode: node, inactive: inactive),
  );
  if (w is a.ArcaneDropdownMenu) return renderMenu(w);
  if (w is a.Button) {
    if (w.tooltip case final String tip?) {
      return render(
        a.ArcaneTooltip(text: tip, child: a.Button.from(w, tipped: false)),
      );
    }
    return renderButton(w);
  }
  if (w is a.SliderTrack) {
    final slider = w.slider;
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final face = SliderFace.of(t, slider);
    if (slider.isRange) {
      return NativeRangeSlider(
        slider,
        scope,
        groupDisabled,
        theme: t,
        face: face,
      );
    }
    final enabled =
        !groupDisabled && !slider.disabled && slider.onChanged != null;
    final control = h.Slider(
      overlayColor: noOverlay,
      focusNode: scope == null ? null : FieldTarget.of(context),
      value: slider.effectiveValue,
      min: slider.min,
      max: slider.max,
      divisions: slider.divisions,
      semanticFormatterCallback: (n) =>
          slider.ariaValueText ?? slider.format(n),
      onChanged: enabled ? slider.change : null,
    );
    return h.Semantics(
      identifier: slider.id ?? scope?.identifier,
      label: slider.ariaLabel ?? scope?.label?.text ?? slider.name,
      hint: scope?.hint,
      validationResult: scope?.invalid == true
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: SliderFrame(
        theme: t,
        face: face,
        enabled: enabled,
        invalid: scope?.invalid == true,
        run: (
          from: 0,
          to: (slider.effectiveValue - slider.min) / (slider.max - slider.min),
        ),
        control: control,
      ),
    );
  }
  if (w is a.ArcaneLoadingSpinner) {
    final paused = t.reducedMotion || h.MediaQuery.disableAnimationsOf(context);
    return MeterSpinner(
      face: MeterFace.spinner(t, w),
      spinner: w,
      theme: t,
      paused: paused,
    );
  }
  if (w is a.ArcaneKbd) {
    final face = LabelFace.keycap(t, w);
    if (face != null) return themedShortcut(w, face, t);
    final outlined = w.variant != a.KbdStyle.flat;
    final style = h.TextStyle(
      fontFamily: 'Hack',
      fontFamilyFallback: faceFallback('Hack'),
      color: h.Color(p.ink),
      fontSize: w.fontSize,
    );
    return h.Semantics(
      label: w.label,
      excludeSemantics: true,
      child: h.Wrap(
        spacing: 5,
        runSpacing: 6,
        crossAxisAlignment: h.WrapCrossAlignment.center,
        children: [
          for (final (i, key) in w.parts.indexed) ...[
            if (i > 0 && w.separator.isNotEmpty)
              h.Text(w.separator, style: style),
            h.Container(
              padding: const h.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: h.BoxDecoration(
                color: w.variant == a.KbdStyle.outline
                    ? null
                    : h.Color(p.background),
                border: outlined
                    ? crisp(t, h.Border.all(color: h.Color(p.muted)))
                    : null,
                borderRadius: h.BorderRadius.circular(t.radius.clamp(0.0, 5.0)),
                boxShadow: w.variant == a.KbdStyle.raised
                    ? [
                        h.BoxShadow(
                          color: h.Color(p.muted),
                          offset: const h.Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: h.Text(key, style: style),
            ),
          ],
        ],
      ),
    );
  }
  if (w is a.ProgressBar) {
    if (MeterBar.of(t, w) case final bar?) return render(bar);
  }
  if (w is a.ProgressBar && w.indeterminate) {
    return BusyBar(
      bar: w,
      theme: t,
      paused: t.reducedMotion || h.MediaQuery.disableAnimationsOf(context),
    );
  }
  if (w is MeterBar) return meterBar(w);
  if (w is a.ArcaneCircularProgress) {
    final face = MeterFace.circle(t, w);
    if (face != null) return meterCircle(w, face);
    final diameter = w.size;
    return h.Semantics(
      label: w.label ?? 'Progress',
      value: w.percentage,
      excludeSemantics: true,
      child: h.Align(
        widthFactor: 1,
        heightFactor: 1,
        child: WordRing(
          side: diameter,
          words: w.showPercentage ? 16 : null,
          child: RingGauge(
            value: w.amount,
            stroke: w.strokeWidth,
            color: h.Color(w.fillColor?.value ?? p.progressInk(p.accent)),
            track: h.Color(w.trackColor?.value ?? p.progressTrack),
            child: w.showPercentage
                ? h.Padding(
                    padding: h.EdgeInsets.all(w.strokeWidth + 2),
                    child: h.FittedBox(
                      fit: h.BoxFit.scaleDown,
                      child: h.Text(w.percentage),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
  if (w is a.ProgressBar) {
    return LevelBar(
      value: w.value,
      label: w.label,
      height: w.height ?? 8,
      radius:
          w is a.ChartBar &&
              t.controls.buttonStyle != a.ButtonStyleId.shadcn &&
              !isStudio(t)
          ? 0
          : t.radius,
      rounded: t.controls.buttonStyle == a.ButtonStyleId.shadcn,
      hairline: isStudio(t),
      color: h.Color(w.indicatorColor ?? p.progressInk(p.accent)),
      track: h.Color(w.trackColor ?? p.progressTrack),
    );
  }
  if (w is a.OtpSlots) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    return fieldSemantics(
      scope,
      NativeOtpSlots(w, t, scope, groupDisabled),
      required: false,
      error: w.config.error,
      hasLabel: true,
      identifier: null,
    );
  }
  if (w is a.TextInput) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    return _Input(
      w,
      render,
      t,
      groupDisabled,
      scope == null ? null : FieldTarget.of(context),
      invalid: scope?.invalid == true,
      action: a.FieldAction.of(c),
      name: w.label ?? scope?.label?.text ?? w.name,
      semantics: (h.Widget field) => fieldSemantics(
        scope,
        field,
        identifier: w.id,
        required: w.required,
        error: w.error,
        hasLabel: w.label != null,
        name: w.name,
      ),
    );
  }
  if (w is a.Checkbox) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final change = groupDisabled || w.disabled || scope?.disabled == true
        ? null
        : w.onChanged;
    final SegmentFace? segments = w is a.ToggleSwitch
        ? SegmentFace.resolve(t, w, invalid: scope?.invalid == true)
        : null;
    final face = ChoiceFace(
      t,
      w is a.ToggleSwitch ? ChoiceKind.toggle : ChoiceKind.checkbox,
      w.size,
      w.color,
      zoom: ChoiceFace.zoomOf(context),
    );
    final padding = w is! a.ToggleSwitch
        ? context
                  .dependOnInheritedWidgetOfExactType<CheckboxInsets>()
                  ?.padding ??
              h.EdgeInsets.zero
        : h.EdgeInsets.zero;
    final (:h.Widget? title, note: h.Widget? subtitle) = face.captions(
      context,
      w.label,
      w.description,
      change != null,
      gap: face.checkboxDescriptionGap,
      semanticsLabel: w.ariaLabel,
    );
    if (segments != null) {
      return fieldSemantics(
        scope,
        h.Align(
          alignment: h.AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: StudioSwitch(
            face: segments,
            onChanged: change,
            focusNode: scope == null ? null : FieldTarget.of(context),
            name: title == null ? w.ariaLabel : null,
            label: title,
          ),
        ),
        identifier: w.id,
        required: false,
        error: null,
        invalid: segments.toggle.invalid,
        hasLabel: title != null || w.ariaLabel != null,
        name: w.group,
      );
    }
    final compact = title == null && subtitle == null;
    final bool leads = face.classic && compact && (scope?.leads ?? false);
    final dense = w.size == a.ComponentSize.sm;
    final h.Widget control;
    if (w is a.ToggleSwitch) {
      control = compact
          ? h.Switch(overlayColor: noOverlay, value: w.value, onChanged: change)
          : h.Theme(
              data: _withoutSurface(h.Theme.of(context)),
              child: h.SwitchListTile(
                overlayColor: noOverlay,
                contentPadding: h.EdgeInsets.zero,
                thumbColor: noOverlay,
                trackColor: noOverlay,
                trackOutlineColor: noOverlay,
                minLeadingWidth: face.slot,
                horizontalTitleGap: w.labelLeft ? face.trailingGap : face.gap,
                minTileHeight: face.toggleHeight,
                minVerticalPadding: 0,
                value: w.value,
                title: title,
                dense: dense,
                visualDensity: face.ascii
                    ? h.VisualDensity.standard
                    : w.size == a.ComponentSize.lg
                    ? const h.VisualDensity(vertical: 2)
                    : h.VisualDensity.standard,
                controlAffinity: w.labelLeft
                    ? h.ListTileControlAffinity.trailing
                    : h.ListTileControlAffinity.leading,
                onChanged: change,
              ),
            );
    } else {
      final h.ValueChanged<bool?>? toggle = change == null
          ? null
          : (v) => change(v ?? false);
      control = compact
          ? h.Transform.scale(
              scale: w.indicatorSize / 20,
              child: h.Checkbox(
                overlayColor: noOverlay,
                value: w.value,
                onChanged: toggle,
              ),
            )
          : h.CheckboxListTile(
              overlayColor: noOverlay,
              contentPadding: padding,
              fillColor: noOverlay,
              side: h.BorderSide.none,
              minLeadingWidth: face.slot,
              horizontalTitleGap: face.gap,
              // Desktop density otherwise subtracts another 4px from the
              // stylesheet's gap between the indicator and its caption.
              visualDensity: h.VisualDensity.standard,
              minTileHeight: face.checkboxHeight(change != null, padding),
              minVerticalPadding: 0,
              titleAlignment: h.ListTileTitleAlignment.center,
              value: w.value,
              title: title,
              subtitle: subtitle,
              dense: dense,
              activeColor: h.Colors.transparent,
              checkColor: h.Colors.transparent,
              checkboxScaleFactor: w.indicatorSize / 20,
              controlAffinity: h.ListTileControlAffinity.leading,
              onChanged: toggle,
            );
    }
    final child = compact ? control : choiceSurface(control);
    final bool trailing = w is a.ToggleSwitch && w.labelLeft;
    final h.Widget choice = FieldFeedback(
      theme: t,
      enabled: change != null,
      onMark: face.onMark,
      focused: face.classic && !compact ? false : null,
      ringOutset: compact ? 0 : 5,
      child: face.decorate(
        child,
        selected: w.value,
        enabled: change != null,
        invalid: scope?.invalid == true || w is a.ToggleSwitch && w.invalid,
        compact: compact,
        leads: leads,
        hasDescription: w.description != null,
        padding: padding,
        trailing: trailing,
      ),
    );
    final h.Widget field = fieldSemantics(
      scope,
      h.Semantics(
        label: title == null ? w.ariaLabel : null,
        child: h.Align(
          alignment: h.AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: compact
              ? choice
              : HugLabel(
                  trailingGap: trailing ? face.trailingSpace : 0,
                  slot: face.slot,
                  child: choice,
                ),
        ),
      ),
      identifier: w.id,
      required: false,
      error: null,
      invalid: w is a.ToggleSwitch && w.invalid,
      hasLabel: title != null || w.ariaLabel != null,
      name: w.group,
    );
    return leads ? face.leading(field) : field;
  }

  if (w is a.Slider) {
    return h.Semantics(
      label: w.label,
      child: SliderFrame(
        theme: t,
        face: SliderFace.basic(t),
        enabled: !groupDisabled && w.onChanged != null,
        run: (from: 0, to: (w.value - w.min) / (w.max - w.min)),
        control: h.Slider(
          overlayColor: noOverlay,
          min: w.min,
          max: w.max,
          value: w.value,
          onChanged: groupDisabled ? null : w.onChanged,
        ),
      ),
    );
  }
  if (w is a.ArcaneSelect) {
    // An accessibility label names the menu without adding another line
    // above fields that already have a surrounding caption.
    final scenePicker = w is a.AsciiSceneSelect;
    // At large type, keep the scene name between the step buttons. The
    // open menu and the accessible value retain the full numbered label.
    final largeScene =
        scenePicker &&
        w.size == a.ComponentSize.sm &&
        h.MediaQuery.textScalerOf(context).scale(16) >= 24;
    final label = w.label;
    final title = w.required && label != null ? '$label *' : label;
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final enabled = !groupDisabled && w.enabled && scope?.disabled != true;
    final FieldSkin skin = FieldSkin(
      t,
      w.size.buttonSize,
      select: true,
      touch: coarsePointer(context),
      scenePicker: scenePicker,
      labelMetrics: w.labelMetrics,
    );
    final selected = w.options
        .where((item) => item.value == w.value)
        .firstOrNull;
    final value = selected?.label ?? w.placeholder ?? '';
    final menuLabel =
        w.ariaLabel ??
        label ??
        scope?.label?.text ??
        w.placeholder ??
        'Options';
    final control = renderMenu(
      a.ArcaneDropdownMenu(
        trigger: w,
        triggerLabel: label == null ? w.ariaLabel : null,
        triggerDescription: value,
        menuLabel: menuLabel,
        items: [
          for (final item in w.options)
            a.MenuItemRadio(
              group: w.id ?? menuLabel,
              label: item.label,
              value: item.value,
              selected: item == selected,
              disabled: item.disabled,
              onChanged: w.select,
            ),
        ],
      ),
      disabled: !enabled,
      fieldFocus: scope == null ? null : FieldTarget.of(context),
      fieldTrigger: h.ConstrainedBox(
        constraints: h.BoxConstraints(minHeight: skin.height),
        child: h.Padding(
          padding: skin.selectPadding,
          child: h.Row(
            children: [
              h.Expanded(
                child: OneLine(
                  largeScene
                      ? value.replaceFirst(RegExp(r'^\d+  '), '')
                      : value,
                  title: value,
                  style: selected == null
                      ? skin.placeholder
                      : skin.value(enabled: enabled),
                ),
              ),
              skin.selectIcon(enabled: enabled),
            ],
          ),
        ),
      ),
    );
    return fieldSemantics(
      scope,
      StyledField(
        skin: skin,
        enabled: enabled,
        label: title,
        invalid: w.invalid || scope?.invalid == true,
        error: w.error,
        child: control,
      ),
      identifier: w.id,
      required: w.required,
      error: w.error,
      invalid: w.invalid,
      hasLabel: label != null || w.ariaLabel != null,
    );
  }
  if (w is a.DatePicker) {
    return render(
      a.ArcaneFieldScope.bind(
        c,
        w,
        a.ArcaneDatePicker(
          value: w.value,
          label: w.label,
          clearable: false,
          onChanged: (date) {
            if (date != null) w.onChanged(date);
          },
        ),
      ),
    );
  }
  if (w is a.Tooltip) {
    return render(a.ArcaneTooltip(text: w.message, child: w.child));
  }
  if (w is PanelContent) return NativePanelContent(w.dialog, render);
  if (w is a.Panel) {
    h.Widget content = render(w.content);
    if (w.isOpen) {
      content = _carryScopes(context, content, follow: true);
      content = FieldSetState(disabled: groupDisabled, child: content);
    }
    return NativePanel(w, content, w.entrance(t));
  }
  if (w is a.AsciiText) {
    final motion = a.AsciiMotionScope.of(c);
    final animate =
        w.animated &&
        motion.enabled &&
        !h.MediaQuery.disableAnimationsOf(context);
    return NativeDecode(
      w.text,
      h.Color(p.ink),
      animate ? motion.intensity : 0,
      style: w.style == null ? null : _textStyle(w.style!),
      key: h.ValueKey((w.text, animate)),
    );
  }
  if (w is a.AsciiArt) return NativeArt(w, t);
  if (w is a.AsciiFrame) {
    return NativeFrame(w, t, a.AsciiMotionScope.of(c), render(w.child));
  }
  if (w is a.AsciiSignal) {
    return NativeSignal(w, a.AsciiMotionScope.of(c), render);
  }
  if (w is a.AsciiField) {
    return NativeScene(
      w.under(t),
      a.AsciiMotionScope.of(c),
      child: w.child == null ? null : render(w.child!),
    );
  }
  throw UnsupportedError('Missing Flutter renderer for ${w.runtimeType}');
}

class _Input extends h.StatefulWidget {
  final a.TextInput config;
  final h.Widget Function(a.Widget) render;
  final bool disabled, invalid;
  final a.ArcaneTheme theme;
  final h.FocusNode? focusNode;

  /// Button beside the editor. It is not part of the field for a reader.
  final a.FieldAction? action;

  /// What a reader calls the field.
  final String? name;
  final h.Widget Function(h.Widget field) semantics;
  const _Input(
    this.config,
    this.render,
    this.theme,
    this.disabled,
    this.focusNode, {
    required this.invalid,
    required this.action,
    required this.name,
    required this.semantics,
  });
  @override
  h.State<_Input> createState() => _InputState();
}

class _InputState extends h.State<_Input> {
  final localFocus = h.FocusNode();

  /// Themes frame an editor in different layers. It keeps its focus and
  /// selection as it moves between them.
  final h.GlobalKey editorKey = h.GlobalKey();
  late final controller = MarkedText(
    () => widget.focusNode ?? localFocus,
    text: widget.config.value,
  );
  late final a.TypedText _typing = a.TypedText(widget.config.value ?? '');

  void change(String text) {
    _typing.typed(text);
    widget.config.onChanged?.call(text);
  }

  void step(int by) {
    final num value = num.tryParse(controller.text.trim()) ?? 0;
    final String text = '${value + by}';
    controller.value = h.TextEditingValue(
      text: text,
      selection: h.TextSelection.collapsed(offset: text.length),
    );
    change(text);
  }

  @override
  void didUpdateWidget(_Input oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String text = widget.config.value ?? '';
    if (text == (oldWidget.config.value ?? '') ||
        !_typing.takes(text) ||
        text == controller.text) {
      return;
    }
    controller.value = h.TextEditingValue(
      text: text,
      selection: h.TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void dispose() {
    localFocus.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  h.Widget build(h.BuildContext context) {
    final w = widget.config;
    final bool code = w is a.OtpField;
    final FieldSkin skin = FieldSkin(
      widget.theme,
      w.size.buttonSize,
      multiline: w is a.TextArea,
      touch: coarsePointer(context),
      labelMetrics: w.labelMetrics,
    );
    final enabled = !w.disabled && !widget.disabled;
    final node = widget.focusNode ?? localFocus;
    h.InputDecoration decoration = skin.decoration(
      w,
      widget.render,
      name: code ? null : widget.name,
    );
    h.TextStyle type = skin.value(enabled: enabled);
    final h.TextScaler scaler = h.MediaQuery.textScalerOf(context);
    final double glyph = scaler.scale(16);
    if (code) {
      final double tracking = skin.ascii
          ? cellAdvance(glyph)
          : scaler.scale(type.fontSize!) / 4;
      final h.EdgeInsets room = skin.padding;
      type = type.copyWith(letterSpacing: tracking);
      // Letter spacing falls on both sides of a digit.
      decoration = decoration.copyWith(
        contentPadding: room.copyWith(left: room.left - tracking / 2),
      );
    }
    // A Win95 code stands in cells, which hold the digits in place.
    final bool celled = code && skin.classic && !w.borderless;
    final int? slots = w is a.OtpField && (skin.quiet || skin.studio)
        ? w.length
        : null;
    double pitch = skin.height, slotHeight = skin.height;
    if (slots != null) {
      type = skin.text.copyWith(
        fontFamily: widget.theme.typefaces.mono,
        fontFamilyFallback: faceFallback(widget.theme.typefaces.mono),
        fontSize: 16,
      );
      final h.Size cell = SlotRuler.measure(context, type);
      final double digit = cell.width;
      slotHeight = math.max(slotHeight, cell.height);
      pitch = math.max(
        digit * 1.25,
        math.min(
          math.max(pitch, digit * 1.5),
          (h.MediaQuery.sizeOf(context).width - 48) / slots,
        ),
      );
      type = type.copyWith(letterSpacing: pitch - digit);
      decoration = bareInput.copyWith(
        contentPadding: h.EdgeInsets.symmetric(
          vertical: (slotHeight - cell.height) / 2,
        ),
      );
    }
    final NeonCode? windows = code && skin.neon
        ? NeonCode(skin.face!, w.length, controller)
        : null;
    h.Widget edit(h.TextStyle style, h.InputDecoration decoration) =>
        arcaneEditor(
          context,
          key: editorKey,
          textAlignVertical: skin.multiline ? null : h.TextAlignVertical.center,
          controller: controller,
          focusNode: node,
          autofocus: w.autofocus,
          autofillHints: code ? const [h.AutofillHints.oneTimeCode] : null,
          inputFormatters: code
              ? [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(w.length),
                ]
              : null,
          style: style,
          keyboardType: w is a.OtpField
              ? h.TextInputType.number
              : w is a.TextArea
              ? h.TextInputType.multiline
              : switch (w.type) {
                  a.TextInputType.email => h.TextInputType.emailAddress,
                  a.TextInputType.password => h.TextInputType.visiblePassword,
                  a.TextInputType.tel => h.TextInputType.phone,
                  a.TextInputType.url => h.TextInputType.url,
                  a.TextInputType.number =>
                    const h.TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                  _ => h.TextInputType.text,
                },
          textInputAction: w.type == a.TextInputType.search
              ? h.TextInputAction.search
              : null,
          obscureText: w.type == a.TextInputType.password,
          autocorrect: w.type == a.TextInputType.text,
          enableSuggestions: !code && w.type != a.TextInputType.password,
          minLines: w is a.TextArea ? w.rows : null,
          maxLines: w is a.TextArea ? w.rows : 1,
          enabled: enabled,
          readOnly: w.readOnly,
          onChanged: w.onChanged == null ? null : change,
          onSubmitted: w.onSubmitted,
          decoration: decoration,
        );
    final h.Widget typed = celled
        ? CodeCells(
            skin: skin,
            length: w.length,
            controller: controller,
            enabled: enabled,
            readOnly: w.readOnly,
            invalid: widget.invalid || w.error != null,
            editor: (h.TextStyle digits, h.EdgeInsets padding) => edit(
              digits,
              decoration.copyWith(
                contentPadding: padding,
                constraints: const h.BoxConstraints(),
                hintText: '',
              ),
            ),
          )
        : windows != null
        ? windows.editor(edit)
        : edit(
            type,
            w.borderless
                ? decoration.copyWith(
                    // The editor alone answers a finger, so it is as tall as
                    // one.
                    contentPadding: w is PromptInput
                        ? w.room
                        : h.EdgeInsets.symmetric(
                            vertical: coarsePointer(context)
                                ? math.max(
                                    0,
                                    (44 -
                                            h.MediaQuery.textScalerOf(
                                                  context,
                                                ).scale(type.fontSize ?? 16) *
                                                (type.height ?? 1)) /
                                        2,
                                  )
                                : 0,
                          ),
                    constraints: const h.BoxConstraints(),
                    isCollapsed: true,
                  )
                : decoration,
          );
    // Digits run from left to right in every script.
    final h.Widget editor = code
        ? h.Directionality(textDirection: h.TextDirection.ltr, child: typed)
        : typed;
    final a.FieldAction? action = widget.action;
    final bool classic = skin.classic && !w.borderless;
    final bool steps = classic && !code && w.type == a.TextInputType.number;
    h.Widget watched(h.Widget child) => widget.semantics(
      h.Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focus) {
          if (focus) return w.onFocus?.call();
          _typing.settle();
          w.onBlur?.call();
        },
        child: child,
      ),
    );
    h.Widget framed({h.Widget Function(h.Widget box)? beside}) {
      if (w.borderless) {
        final h.Widget box = h.Semantics(label: w.label, child: editor);
        return beside?.call(box) ?? box;
      }
      final bool named = w is! SearchInput;
      final h.Widget field = StyledField(
        skin: skin,
        enabled: enabled,
        label: named ? w.label : null,
        focusLabel: node.requestFocus,
        helper: w.helperText,
        error: w.error,
        invalid: widget.invalid,
        readOnly: w.readOnly,
        code: windows,
        ticked: !code,
        framed: !celled,
        hug: slots != null,
        beside: beside,
        child: steps
            ? SpinField(
                palette: skin.face!.palette,
                onStep: enabled && !w.readOnly ? step : null,
                child: editor,
              )
            : slots != null
            ? SlotRuler(
                length: slots,
                width: pitch * slots,
                height: slotHeight,
                ink: skin.edge,
                child: editor,
              )
            : code && skin.ascii
            ? h.CustomPaint(
                painter: DigitRules(
                  w.length,
                  skin.padding.left,
                  glyph,
                  h.Color(widget.theme.colors.muted),
                ),
                child: editor,
              )
            : editor,
      );
      return named ? field : h.Semantics(label: w.label, child: field);
    }

    final h.Widget field = action == null
        ? watched(framed())
        : framed(
            beside: (h.Widget box) => h.LayoutBuilder(
              builder: (h.BuildContext context, h.BoxConstraints bounds) =>
                  h.Row(
                    mainAxisSize: h.MainAxisSize.min,
                    spacing: action.gap,
                    children: <h.Widget>[
                      h.Flexible(
                        child: h.ConstrainedBox(
                          constraints: h.BoxConstraints(maxWidth: action.width),
                          child: watched(box),
                        ),
                      ),
                      // A long label wraps before the editor is too small.
                      if (action.action case final a.Widget beside)
                        h.ConstrainedBox(
                          constraints: h.BoxConstraints(
                            maxWidth: math.max(
                              0,
                              bounds.maxWidth -
                                  h.MediaQuery.textScalerOf(context).scale(112),
                            ),
                          ),
                          child: widget.render(beside),
                        ),
                    ],
                  ),
            ),
          );
    if (w is! a.TextArea) return FieldTarget(node: node, child: field);
    // Let a finite width cap take effect even inside a stretched column.
    // Keep the editable subtree mounted when the constraints change.
    return h.Align(
      alignment: h.AlignmentDirectional.topStart,
      widthFactor: 1,
      heightFactor: 1,
      child: h.ConstrainedBox(
        constraints: h.BoxConstraints(
          minWidth: w.minWidth ?? 0,
          maxWidth: w.maxWidth ?? double.infinity,
          minHeight: w.minHeight ?? 0,
          maxHeight: w.maxHeight ?? double.infinity,
        ),
        child: field,
      ),
    );
  }
}

a.SlotRegistry<h.Widget> nativeSlots() => a.SlotRegistry<h.Widget>();

/// Match the browser's initial target, skipping navigation controls and
/// disabled days. Ranges focus the first selected day in the displayed month.
void _focusCalendarDay(h.FocusScopeNode scope) {
  h.FocusNode? first;
  for (final target in scope.traversalDescendants) {
    a.Widget? item;
    target.context?.visitAncestorElements((h.Element element) {
      if (element.widget case final _Node found) item = found.node;
      return item == null;
    });
    if (item case final MonthButton day when day.day) {
      if (day.pressed == true) return target.requestFocus();
      first ??= target;
    }
  }
  first?.requestFocus();
}

/// Values, names and headings are not broken inside a word.
h.Widget _wholeWords(
  h.BuildContext context,
  a.Text text,
  h.Widget child, {
  required HeadingSize? heading,
  required String? font,
  required h.TextAlign? align,
}) =>
    text.wrap &&
        text.maxLines == null &&
        (heading != null ||
            text.displayed.length <= 24 && !text.displayed.contains(' '))
    ? WholeWords(
        heading: heading,
        font: font,
        align: wordAnchor(align, h.Directionality.of(context)),
        child: child,
      )
    : child;

h.Widget _button(
  h.BuildContext context,
  a.Button w,
  a.ArcaneTheme t,
  h.Widget Function(a.Widget) render,
  bool groupDisabled, {
  h.FocusNode? focusNode,
  a.VoidCallback? action,
  bool row = false,
}) {
  final face = t.buttonFace(
    w.variant,
    w.size,
    asciiAction: w is a.AsciiButton ? w.appearance : null,
    compactMotion: w is a.MinimalismButton && w.fullWidth,
    familyTab: w is a.MinimalismButton && w.familyTab,
    drawn: w.child is InkStars,
  );
  final press = !groupDisabled && w.enabled ? action ?? w.onPressed : null;
  if (w is a.ChoiceTrigger) {
    return GrownMarks(child: pickerTrigger(context, w, t, focusNode, press));
  }
  if (w is SidebarButton) {
    return styledSidebarButton(
      w,
      t,
      render,
      focusNode,
      press,
      math.max(
        w.heightFor(h.MediaQuery.sizeOf(context).width),
        coarsePointer(context) ? 44 : 0,
      ),
    );
  }
  h.Widget plain(h.FocusNode? node) => face == null
      ? _defaultButton(context, w, t, render, node, press, row)
      : styledButton(context, w, t, face, render, node, press, row: row);
  final faceButton = w is a.PageButton && w.face != null
      ? styledPageButton(context, w, t, render, focusNode, press)
      : w is MonthButton
      ? MonthCell(
          w,
          press,
          (h.FocusNode node) => w is CalendarButton
              ? styledCalendarButton(context, w, t, render, node, press)
              : plain(node),
        )
      : w is ToggleFace
      ? styledToggle(context, w, t, render, focusNode, press)
      : plain(focusNode);
  final button = w.child == null
      ? faceButton
      : ActionContent(child: faceButton);
  final control = w is a.ChoiceTrigger
      ? h.MergeSemantics(
          child: h.Semantics(expanded: w.expanded, child: button),
        )
      : w is a.PageButton && w.current
      ? h.Semantics(selected: true, child: button)
      : w.pressed == null
      ? button
      : h.MergeSemantics(
          child: h.Semantics(toggled: w.pressed, child: button),
        );
  return w.fullWidth
      ? h.SizedBox(width: double.infinity, child: control)
      : control;
}

/// A Material switch lays an opaque surface under a transparent thumb.
h.ThemeData _withoutSurface(h.ThemeData theme) => theme.copyWith(
  colorScheme: theme.colorScheme.copyWith(surface: h.Colors.transparent),
);

h.Widget _defaultButton(
  h.BuildContext context,
  a.Button w,
  a.ArcaneTheme t,
  h.Widget Function(a.Widget) render,
  h.FocusNode? focusNode,
  a.VoidCallback? action,
  bool row,
) {
  final radius = h.BorderRadius.circular(t.radius);
  final p = t.colors;

  final v = w.variant;
  final side =
      t.surfaceStyle == a.SurfaceStyle.bold ||
          t.surfaceStyle == a.SurfaceStyle.classic
      ? h.BorderSide(color: h.Color(p.ink), width: t.borderWidth)
      : v == a.ButtonVariant.outline
      ? h.BorderSide(color: h.Color(p.muted))
      : null;
  final reduced = t.reducedMotion || h.MediaQuery.disableAnimationsOf(context);
  final timings = t.transitions;
  final icon = w.loading ? null : w.icon;
  final h.Widget text = h.Text(
    w.loading
        ? w.loadingLabel
        : w is a.PageButton
        ? labelAlongLine(context, w.label!)
        : w.label ?? '',
    semanticsLabel: w.accessibleName,
    style: v == a.ButtonVariant.link
        ? const h.TextStyle(decoration: h.TextDecoration.underline)
        : null,
    textAlign: row ? h.TextAlign.start : h.TextAlign.center,
    maxLines: w.truncate ? 1 : null,
    overflow: w.truncate ? h.TextOverflow.ellipsis : null,
  );
  final h.Widget label = w.truncate || row
      ? text
      : WholeWords(align: .5, child: text);
  final fill = h.Color(
    v == a.ButtonVariant.ghost || v == a.ButtonVariant.link ? 0 : p.fill(v),
  );
  final ink = h.Color(p.foreground(v));
  final button = ControlPress(
    theme: t,
    builder: (states) => h.FilledButton(
      statesController: states,
      focusNode: focusNode,
      autofocus: w.autofocus,
      onPressed: action,
      style: h.FilledButton.styleFrom(
        splashFactory: h.NoSplash.splashFactory,
        overlayColor: h.Colors.transparent,
        elevation: 0,
        alignment: row ? h.AlignmentDirectional.centerStart : null,
        minimumSize: h.Size(
          math.max(t.targetSize, w.minWidth ?? 0),
          t.controlHeight(w.size),
        ),
        textStyle: h.Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontSize: t.controls.fontSize),
        foregroundBuilder:
            t.motion == null ||
                reduced ||
                t.surfaceStyle != a.SurfaceStyle.outlined ||
                t.name.toLowerCase().contains('shadcn')
            ? null
            : (context, states, child) {
                final pressed = states.contains(h.WidgetState.pressed);
                final timing = pressed ? timings.fast : timings.base;
                return h.AnimatedScale(
                  scale: pressed ? .98 : 1,
                  duration: timing.duration,
                  curve: motionCurve(timing.easing),
                  child: child,
                );
              },
        padding: h.EdgeInsets.symmetric(horizontal: t.controls.paddingX),
        shape: h.RoundedRectangleBorder(borderRadius: radius),
        side: side,
        backgroundBuilder: buttonFeedback(
          t,
          v,
          borderWidth: side?.width ?? 0,
          outerEffect: true,
        ),
        backgroundColor: fill,
        disabledBackgroundColor: fill,
        foregroundColor: ink,
        disabledForegroundColor: ink,
        animationDuration: h.MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : t.motionDuration,
      ),
      child: icon == null
          ? w.child != null && !w.loading && w.label == null
                ? h.Semantics(
                    label: w.semanticLabel,
                    excludeSemantics: w.semanticLabel != null,
                    child: render(w.child!),
                  )
                : label
          : w.label == null
          ? h.Semantics(label: w.accessibleName, child: render(icon))
          : h.Row(
              mainAxisSize: h.MainAxisSize.min,
              spacing: 8,
              children: [
                if (w.iconPosition == a.ButtonIconPosition.leading)
                  render(icon),
                h.Flexible(child: label),
                if (w.iconPosition == a.ButtonIconPosition.trailing)
                  render(icon),
              ],
            ),
    ),
  );
  return action == null ? h.Opacity(opacity: .6, child: button) : button;
}

h.Widget _grid(
  List<a.Widget> children,
  double gap,
  int Function(double) columns,
  h.Widget Function(a.Widget) render,
) => EvenGrid(
  gap: gap,
  columns: columns,
  children: children.map(render).toList(),
);
