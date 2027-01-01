import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_focus.dart';
import 'package:arcane_ui_flutter/src/styled_fill.dart';
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_marker.dart';
import 'package:arcane_ui_flutter/src/styled_motion.dart';
import 'package:arcane_ui_flutter/src/styled_piece.dart';
import 'package:arcane_ui_flutter/src/styled_place.dart';
import 'package:arcane_ui_flutter/src/styled_scroll.dart';
import 'package:arcane_ui_flutter/src/styled_speech.dart';
import 'package:arcane_ui_flutter/src/styled_stack.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart';
import 'package:arcane_ui_flutter/src/styled_touch.dart';
import 'package:flutter/animation.dart' show Curve, Curves;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' show FocusNode, ScrollPosition;
import 'package:flutter/services.dart'
    show
        MouseCursor,
        MouseTrackerAnnotation,
        PointerEnterEventListener,
        PointerExitEventListener;

/// Where a render object came to lie.
class Place {
  Place(this.stamp, this.holder, this.origin, this.size);

  /// Equal as long as nothing inside has changed.
  final Object stamp;

  /// The styled box whose content it is, which can be further out than its
  /// parent.
  final RenderStyledBox? holder;

  /// The top left corner against that of the outermost styled box.
  final Offset origin;
  final Size size;
}

class StyledParentData extends ContainerBoxParentData<RenderBox> {
  /// Null while the child takes no part in the layout.
  Place? place;
}

/// A size that the outermost styled box has worked out.
class Settled extends BoxConstraints {
  const Settled(this.size, this.stamp);
  final Size size;
  final Object stamp;
  @override
  bool operator ==(Object other) =>
      other is Settled && size == other.size && identical(stamp, other.stamp);
  @override
  int get hashCode => Object.hash(size, identityHashCode(stamp));
}

/// A picture, a drawing or a control that paints itself inside its box.
abstract class Replaced {
  double get width;
  double get height;

  /// Width by height, or null where they do not depend on each other.
  double? get ratio;

  /// Whether a flex row or a grid may not squeeze it below its own size.
  bool get keepsSize;
  void paint(PaintingContext context, Rect rect, RenderStyledBox box);
}

/// A widget of another kind that draws in the look of the box around it.
abstract interface class LookFollower {
  void followLook();
}

/// The fields of a box that do not come from its styles.
@immutable
class BoxSetup {
  const BoxSetup({
    this.tag = a.BoxTag.div,
    this.name,
    this.styles = const <a.BoxStyle>[],
    this.piece,
    this.groups = const <String>[],
    this.id,
    this.states = const <a.BoxState>{},
    this.columnSpan = 1,
    this.rowSpan = 1,
    this.number,
    this.content,
    this.isField = false,
    this.lines,
    this.inert = false,
    this.tabPasses = false,
    this.speech = const BoxSpeech(),
    this.surroundings,
    this.isPage = false,
    this.focusLook,
    this.bars,
    this.selection,
    this.floats = false,
    this.isModal = false,
    this.keepsFocus = false,
  });
  final a.BoxTag tag;

  /// What a browser calls the box where it has no [tag] of its own.
  final String? name;
  final List<a.BoxStyle> styles;

  /// Set for a piece of the box around it, whose [styles] it has.
  final PieceSide? piece;
  final List<String> groups;
  final String? id;
  final Set<a.BoxState> states;
  final int columnSpan, rowSpan;

  /// The number in front of an item of a list.
  final int? number;
  final Replaced? content;

  /// Whether its only child is a line of text to fill in.
  final bool isField;

  /// How many lines a field shows whose text can have more than one.
  final int? lines;
  final bool inert, tabPasses;
  final BoxSpeech speech;

  /// Set on the outermost box only.
  final Surroundings? surroundings;
  final bool isPage;

  /// The look of a page for the boxes that say nothing about the focus.
  final a.BoxStyle? focusLook;

  /// The colors of the scroll bars on a page.
  final a.PageScrollbar? bars;

  /// The colors of the selected text on a page.
  final a.BoxStyle? selection;

  /// Whether the box lies over the whole page, whatever it sits in.
  final bool floats;

  /// Whether nothing else of the page can be used while the box is there.
  final bool isModal;

  /// Whether a press in the box leaves the focus where it is.
  final bool keepsFocus;
}

/// Whether [when] is about a box that has the focus, not about one without it.
bool _asksFocus(a.BoxWhen when, {bool holds = true}) => switch (when) {
  a.BoxIs(state: a.BoxState.focused) => holds,
  a.WhenAll(:final List<a.BoxWhen> of) ||
  a.WhenAny(
    :final List<a.BoxWhen> of,
  ) => of.any((a.BoxWhen part) => _asksFocus(part, holds: holds)),
  a.WhenNot(:final a.BoxWhen of) => _asksFocus(of, holds: !holds),
  _ => false,
};

a.BoxLayer _whileFocused(a.BoxLayer layer) {
  final a.BoxWhen? when = layer.when;
  return (
    when: when == null
        ? a.BoxWhen.focused
        : a.BoxWhen.all(<a.BoxWhen>[a.BoxWhen.focused, when]),
    style: layer.style,
  );
}

bool _asksBox(a.BoxWhen when) => switch (when) {
  a.BoxAtLeast() || a.BoxAtMost() => true,
  a.WhenAll(:final List<a.BoxWhen> of) ||
  a.WhenAny(:final List<a.BoxWhen> of) => of.any(_asksBox),
  a.WhenNot(:final a.BoxWhen of) => _asksBox(of),
  _ => false,
};

void _addGroups(a.BoxWhen when, Set<String> around, Set<String> inside) {
  switch (when) {
    case a.GroupIs(:final String group):
      around.add(group);
    case a.PartIs(:final String group):
      inside.add(group);
    case a.WhenAll(:final List<a.BoxWhen> of) ||
        a.WhenAny(:final List<a.BoxWhen> of):
      for (final a.BoxWhen part in of) {
        _addGroups(part, around, inside);
      }
    case a.WhenNot(:final a.BoxWhen of):
      _addGroups(of, around, inside);
    case _:
  }
}

/// Paints and measures one styled box the way a browser would. The outermost
/// one works out the layout of all others below it.
class RenderStyledBox extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, StyledParentData>
    implements Slab, MouseTrackerAnnotation, ContainerSizes {
  RenderStyledBox(BoxSetup setup, {required this.vsync}) : _setup = setup {
    _readStyles();
  }

  /// Runs the motion of the box.
  TickerProvider vsync;

  BoxSetup _setup;
  BoxSetup get setup => _setup;
  set setup(BoxSetup value) {
    final BoxSetup before = _setup;
    _setup = value;
    if (!identical(before.styles, value.styles) ||
        before.focusLook != value.focusLook) {
      _readStyles();
    }
    if (before.columnSpan != value.columnSpan ||
        before.rowSpan != value.rowSpan ||
        before.number != value.number ||
        before.tag != value.tag) {
      markNeedsLayout();
    }
    if (!identical(before.content, value.content)) {
      if (before.content?.width != value.content?.width ||
          before.content?.height != value.content?.height ||
          before.content?.ratio != value.content?.ratio) {
        markNeedsLayout();
      } else {
        markNeedsPaint();
      }
    }
    if (before.speech != value.speech || before.inert != value.inert) {
      markNeedsSemanticsUpdate();
    }
    if (!setEquals(before.states, value.states) ||
        !listEquals(before.groups, value.groups)) {
      _states = <a.BoxState>{
        ..._states.difference(before.states),
        ...value.states,
      };
      if (attached) _listParts();
      _tellGroup();
    }
    restyle(everything: before.surroundings != value.surroundings);
  }

  a.BoxTag get tag => _setup.tag;
  Replaced? get content => _setup.content;
  int get columnSpan => math.max(1, _setup.columnSpan);
  int get rowSpan => math.max(1, _setup.rowSpan);

  List<a.BoxLayer> _layers = const <a.BoxLayer>[];
  bool _asksContainer = false;
  Set<String> _asksGroups = const <String>{};

  /// The names of boxes further in that a style of this one asks about.
  Set<String> _asksParts = const <String>{};

  static final Expando<List<a.BoxLayer>> _read = Expando<List<a.BoxLayer>>(
    'layers',
  );

  /// What the box around this one says about it, if it is a piece.
  PieceLook? _piece;

  void _readStyles() {
    List<a.BoxLayer> layers = _read[_setup.styles] ??= a.layersOf(
      _setup.styles,
    );
    if (_setup.piece case final PieceSide side) {
      layers = (_piece = PieceLook.of(layers, side)).layers;
    }
    if (_setup.focusLook case final a.BoxStyle look) {
      final int own = layers.indexWhere(
        (a.BoxLayer layer) => layer.when != null && _asksFocus(layer.when!),
      );
      layers = List<a.BoxLayer>.of(layers)
        ..insertAll(own < 0 ? layers.length : own, <a.BoxLayer>[
          for (final a.BoxLayer layer in a.layersOf(<a.BoxStyle>[look]))
            _whileFocused(layer),
        ]);
    }
    _layers = layers;
    final Set<String> groups = <String>{}, parts = <String>{};
    _asksContainer = false;
    for (final a.BoxLayer layer in layers) {
      final a.BoxWhen? asked = layer.when;
      if (asked == null) continue;
      _asksContainer = _asksContainer || _asksBox(asked);
      _addGroups(asked, groups, parts);
    }
    _asksGroups = groups;
    _asksParts = parts;
    if (attached) _listParts();
  }

  // States

  late Set<a.BoxState> _states = <a.BoxState>{..._setup.states};
  bool isIn(a.BoxState state) => _states.contains(state);

  void setState(a.BoxState state, {required bool on}) {
    if (_states.contains(state) == on) return;
    _states = on
        ? <a.BoxState>{..._states, state}
        : (<a.BoxState>{..._states}..remove(state));
    restyle();
    _tellGroup();
  }

  /// The boxes on screen that have a name, and those that ask about one.
  static final Map<String, Set<RenderStyledBox>> _named =
      <String, Set<RenderStyledBox>>{};
  static final Set<RenderStyledBox> _askers = <RenderStyledBox>{};
  List<String> _listed = const <String>[];

  /// The boxes on screen that lie over their page, the last one on top.
  static final Set<RenderStyledBox> floating = <RenderStyledBox>{};

  /// The box over the page of this one that keeps the reader inside.
  RenderStyledBox? get modal {
    RenderStyledBox? found;
    for (final RenderStyledBox box in floating) {
      if (box._setup.isModal) found = box;
    }
    return found != null && found._isOn(this) ? found : null;
  }

  bool _isOn(RenderStyledBox other) {
    RenderObject one = this, two = other;
    while (one.parent != null && !(one is RenderStyledBox && one.isPage)) {
      one = one.parent!;
    }
    while (two.parent != null && !(two is RenderStyledBox && two.isPage)) {
      two = two.parent!;
    }
    return one == two;
  }

  /// Whether another box keeps the reader away from this one.
  bool get isBlocked {
    if (floating.isEmpty) return false;
    final RenderStyledBox? modal = this.modal;
    return modal != null && modal != this && !_standsIn(modal);
  }

  /// Where a box that keeps the reader inside has been put in.
  RenderObject? _door;

  /// Screen readers find only the way to the box that keeps the reader inside.
  void _tellModal() {
    if (attached) _door = parent;
    for (final RenderObject? door in <RenderObject?>[
      _door,
      for (final RenderStyledBox box in floating)
        if (box != this && box._setup.isModal) box.parent,
    ]) {
      RenderObject? node = door;
      while (node != null) {
        if (node is RenderStyledBox) node.markNeedsSemanticsUpdate();
        node = node.parent;
      }
    }
  }

  void _listParts() {
    attached && _setup.floats ? floating.add(this) : floating.remove(this);
    if (!identical(_listed, _setup.groups) || !attached) {
      for (final String name in _listed) {
        _named[name]?.remove(this);
      }
      _listed = attached ? _setup.groups : const <String>[];
      for (final String name in _listed) {
        (_named[name] ??= <RenderStyledBox>{}).add(this);
      }
    }
    attached && _asksParts.isNotEmpty
        ? _askers.add(this)
        : _askers.remove(this);
  }

  void _tellAskers() {
    for (final RenderStyledBox box in _askers.toList()) {
      if (box != this && box._asksParts.any(_setup.groups.contains)) {
        box.restyle();
      }
    }
  }

  bool _hasPart(String group, a.BoxState state, String? of) {
    for (final RenderStyledBox part
        in _named[group] ?? const <RenderStyledBox>{}) {
      if (!part.isIn(state)) continue;
      RenderStyledBox? box = part.enclosing;
      while (box != null) {
        if (of == null
            ? box == this
            : box._setup.groups.contains(of) && _standsIn(box)) {
          return true;
        }
        box = box.enclosing;
      }
    }
    return false;
  }

  bool _standsIn(RenderStyledBox around) {
    RenderStyledBox? box = enclosing;
    while (box != null && box != around) {
      box = box.enclosing;
    }
    return box != null;
  }

  void _tellGroup() {
    if (_setup.groups.isEmpty || !attached) return;
    _tellAskers();
    _visitStyled(this, (RenderStyledBox box) {
      if (box._asksGroups.any(_setup.groups.contains)) box.restyle();
    });
  }

  static void _visitStyled(
    RenderObject from,
    void Function(RenderStyledBox box) visit,
  ) {
    from.visitChildren((RenderObject child) {
      if (child is RenderStyledBox) visit(child);
      _visitStyled(child, visit);
    });
  }

  /// The styled box around this one, also through widgets of other kinds.
  RenderStyledBox? get enclosing => enclosingOf(this);

  /// The page that the box is on.
  RenderStyledBox? get page {
    RenderStyledBox? node = this;
    while (node != null && !node.isPage) {
      node = node.enclosing;
    }
    return node;
  }

  /// The box in whose layout this one takes part, past those that only hand on
  /// their children.
  RenderStyledBox? get host {
    RenderObject? node = parent;
    while (node is RenderStyledBox && node.look.flow == Flow.contents) {
      node = node.parent;
    }
    return node is RenderStyledBox ? node : null;
  }

  static RenderStyledBox? enclosingOf(RenderObject child) {
    RenderObject? node = child.parent;
    while (node != null && node is! RenderStyledBox) {
      node = node.parent;
    }
    return node as RenderStyledBox?;
  }

  /// The box whose states count for this one.
  RenderStyledBox get _owner => _setup.piece == null ? this : enclosing ?? this;

  bool _holds(a.BoxWhen when, Surroundings around) => switch (when) {
    a.WindowAtLeast(:final double width) => around.window.width >= width,
    a.WindowAtMost(:final double width) => around.window.width <= width,
    a.BoxAtLeast(:final a.Length width, :final String container) => _compareBox(
      width,
      container,
      (double have, double need) => have >= need,
    ),
    a.BoxAtMost(:final a.Length width, :final String container) => _compareBox(
      width,
      container,
      (double have, double need) => have <= need,
    ),
    a.BoxIs(:final a.BoxState state) => _owner._states.contains(state),
    a.GroupIs(:final String group, :final a.BoxState state) => _owner._groupIs(
      group,
      state,
    ),
    a.PartIs(:final String group, :final a.BoxState state, :final String? of) =>
      _owner._hasPart(group, state, of),
    a.DeviceIs(:final a.BoxDevice device) => around.has(device),
    a.WhenAll(:final List<a.BoxWhen> of) => of.every(
      (a.BoxWhen part) => _holds(part, around),
    ),
    a.WhenAny(:final List<a.BoxWhen> of) => of.any(
      (a.BoxWhen part) => _holds(part, around),
    ),
    a.WhenNot(:final a.BoxWhen of) => !_holds(of, around),
  };

  bool _groupIs(String group, a.BoxState state) {
    RenderStyledBox? box = enclosing;
    while (box != null) {
      if (box._setup.groups.contains(group) && box.isIn(state)) return true;
      box = box.enclosing;
    }
    return false;
  }

  bool _compareBox(
    a.Length width,
    String name,
    bool Function(double have, double need) compare,
  ) {
    final RenderStyledBox? box = _container(
      (Look look) => name.isEmpty || look.style.container == name,
    );
    final double? have = box?._innerWidth;
    if (have == null) return false;
    return compare(have, box!.look.lengthOr(width, null));
  }

  RenderStyledBox? _container(bool Function(Look look) isIt) {
    RenderStyledBox? box = enclosing;
    while (box != null && !(box.look.isContainer && isIt(box.look))) {
      box = box.enclosing;
    }
    return box;
  }

  /// The inner size that the boxes inside can ask about.
  double? _innerWidth, _innerHeight;

  /// Whether a length of this box follows the size of a container.
  bool _asksSizes = false;

  @override
  double? get containerWidth {
    _asksSizes = true;
    return _container((Look _) => true)?._innerWidth;
  }

  @override
  double? get containerHeight {
    _asksSizes = true;
    return _container((Look look) => look.containsHeight)?._innerHeight;
  }

  /// Tells the boxes inside how large this one is, before they are laid out.
  /// Null stands for a height that follows them.
  void offerSize(double width, double? height) {
    if (!look.isContainer || _innerWidth == width && _innerHeight == height) {
      return;
    }
    _innerWidth = width;
    _innerHeight = height;
    _visitStyled(this, (RenderStyledBox box) {
      if (box._look == null || !box._asksContainer && !box._asksSizes) return;
      box.restyle();
      if (box._asksSizes) box._forgetUpwards();
    });
  }

  // Look

  Look? _look;
  a.BoxStyle? _plain;
  bool _isStale = true;
  Motion? _motion;

  Look get look => _look == null || _isStale ? _update() : _look!;

  /// Works out the look again after a change of styles, states or place.
  void restyle({bool everything = false}) {
    _plain = null;
    if (_look == null || !attached) {
      _isStale = true;
      return;
    }
    _update(everything: everything);
    for (final RenderBox? child in <RenderBox?>[firstChild, lastChild]) {
      if (child is RenderStyledBox && child._piece != null) child.restyle();
    }
  }

  /// Breaks and measures all text again with the faces that are there now.
  void remeasure() {
    void visit(RenderObject node) {
      if (node is RenderStyledBox || node is RenderTextRun) {
        node.markNeedsLayout();
      }
      node.visitChildren(visit);
    }

    visit(this);
    restyle(everything: true);
  }

  /// Applies the next moment of a transition or an animation.
  void restyleMoving() {
    if (_look != null && attached) _update();
  }

  static const Surroundings _nowhere = Surroundings(window: Size(1024, 768));

  Surroundings get surroundings =>
      _setup.surroundings ?? enclosing?.look.around ?? _nowhere;

  Look _update({bool everything = false}) {
    _isStale = false;
    final Look? before = _look;
    final RenderStyledBox? around = enclosing;
    final Look? outer = around?.look;
    final Surroundings surroundings = this.surroundings;
    a.BoxStyle plain = _plain ??= _cascade(surroundings);
    final TextLook text = outer?.text ?? const TextLook();
    if (_motion != null ||
        (plain.transitions?.isNotEmpty ?? false) ||
        (plain.animation?.frames.isNotEmpty ?? false)) {
      plain = (_motion ??= Motion(this)).show(
        plain,
        text.under(plain, surroundings, sizes: this),
        isNew: before == null || place == null,
      );
    }
    final Flow flow = _flowOf(plain, around);
    final Look after = Look(
      flow == Flow.contents ? _handingOn : plain,
      text.under(
        plain,
        surroundings,
        sizes: this,
        resets:
            flow == Flow.inlineBlock ||
            flow == Flow.inlineFlex ||
            plain.position == a.BoxPosition.absolute ||
            plain.position == a.BoxPosition.fixed,
      ),
      surroundings,
      flow,
      sizes: this,
    );
    _look = after;
    if ((before?.blursBackdrop ?? false) != after.blursBackdrop) {
      markNeedsCompositingBitsUpdate();
    }
    StackPainter.noteInk(after.style);
    if (place != null) loadFills(after.style, markNeedsPaint);
    if (before != null) _react(before, after, everything: everything);
    return after;
  }

  /// All that is left of the own look of a box that hands on its children.
  static const a.BoxStyle _handingOn = a.BoxStyle(
    display: a.BoxDisplay.contents,
  );

  a.BoxStyle _cascade(Surroundings around) {
    if (_piece case final PieceLook piece) {
      final String? text = piece.textWhere(
        (a.BoxWhen when) => _holds(when, around),
      );
      if (text == null) return const a.BoxStyle(display: a.BoxDisplay.none);
      _write(text);
    }
    a.BoxStyle style = _stack(_layers, around);
    if (style.cursor == null && _setup.speech.link != null) {
      style = style.under(const a.BoxStyle(cursor: a.BoxCursor.pointer));
    }
    return style;
  }

  /// Gives a piece its text, which can change within a layout.
  void _write(String text) {
    final RenderBox? run = firstChild;
    if (run is! RenderTextRun || run.text == text) return;
    if (_isArranging) {
      run._text = text;
      _forgetUpwards();
    } else {
      run.text = text;
    }
  }

  /// [style] with the layers that apply to this box now.
  a.BoxStyle resolve(a.BoxStyle style) =>
      _stack(a.layersOf(<a.BoxStyle>[style]), look.around);

  a.BoxStyle _stack(List<a.BoxLayer> layers, Surroundings around) {
    a.BoxStyle? result;
    for (final a.BoxLayer layer in layers) {
      if (layer.when == null || _holds(layer.when!, around)) {
        final a.WhiteSpace? before = result?.whiteSpace;
        // Boxes run from left to right here on every page.
        a.BoxStyle style = layer.style.facing(rightToLeft: false);
        if (around.night) style = style.lit(dark: true);
        result = result == null ? style : result.under(style);
        if (before != null &&
            style.whiteSpace == null &&
            style.lineFilling != null) {
          result = result.under(a.BoxStyle(whiteSpace: wrapping(before)));
        }
      }
    }
    return result ?? const a.BoxStyle();
  }

  Flow _flowOf(a.BoxStyle style, RenderStyledBox? around) {
    final bool isControl = content != null || _setup.isField;
    final Flow own = switch (style.display) {
      a.BoxDisplay.block => Flow.block,
      a.BoxDisplay.inline when isControl => Flow.inlineBlock,
      a.BoxDisplay.inline => Flow.inline,
      a.BoxDisplay.inlineBlock => Flow.inlineBlock,
      a.BoxDisplay.inlineFlex when isControl => Flow.inlineBlock,
      a.BoxDisplay.flex || a.BoxDisplay.grid when isControl => Flow.block,
      a.BoxDisplay.flex => Flow.flex,
      a.BoxDisplay.inlineFlex => Flow.inlineFlex,
      a.BoxDisplay.grid => Flow.grid,
      a.BoxDisplay.contents when isControl => Flow.none,
      a.BoxDisplay.contents =>
        parent is RenderStyledBox ? Flow.contents : Flow.block,
      a.BoxDisplay.none => Flow.none,
      null when _setup.lines != null => Flow.block,
      null when isControl => Flow.inlineBlock,
      null => switch (tag.layout) {
        a.BoxLayoutKind.block => Flow.block,
        a.BoxLayoutKind.inline => Flow.inline,
        a.BoxLayoutKind.table => Flow.table,
        a.BoxLayoutKind.tableCaption => Flow.tableCaption,
        a.BoxLayoutKind.tableRows => Flow.tableRows,
        a.BoxLayoutKind.tableRow => Flow.tableRow,
        a.BoxLayoutKind.tableCell => Flow.tableCell,
      },
    };
    if (!own.sitsInLine) return own;
    final bool alone =
        style.position == a.BoxPosition.absolute ||
        style.position == a.BoxPosition.fixed ||
        isItem;
    if (!alone) return own;
    return own == Flow.inlineFlex ? Flow.flex : Flow.block;
  }

  /// Whether the box is an item of a flex box or a grid.
  bool get isItem => switch (host?.look.flow) {
    Flow.flex || Flow.inlineFlex || Flow.grid => true,
    _ => false,
  };

  /// Whether everything inside paints as one layer.
  bool get stacks =>
      _isRoot || look.stacks || (look.style.layer != null && isItem);

  /// Whether the box that stacks it paints it after the flow.
  bool get isLayered => look.position != a.BoxPosition.flow || stacks;

  void _react(Look before, Look after, {required bool everything}) {
    final bool sameText = before.text == after.text;
    if (!before.measuresLike(after)) {
      if (_isArranging) {
        _forgetUpwards();
      } else {
        markNeedsLayout();
      }
    } else if (!_isArranging &&
        (!sameText || !identical(before.style, after.style))) {
      if (before.stacks != after.stacks ||
          before.style.layer != after.style.layer) {
        paintEpoch++;
      }
      markNeedsPaint();
      if (before.text.visible != after.text.visible) {
        markNeedsSemanticsUpdate();
      }
    }
    if (everything ||
        !sameText ||
        before.around != after.around ||
        before.flow != after.flow) {
      _visitInheriting(this, everything: everything);
    }
    if (before.flow != after.flow) _measureTables(this);
  }

  static void _visitInheriting(RenderObject from, {required bool everything}) {
    from.visitChildren((RenderObject child) {
      switch (child) {
        case RenderStyledBox():
          if (everything) {
            child.restyle(everything: true);
          } else if (child._look != null) {
            child._update();
            if (child.look.flow == Flow.contents) {
              _visitInheriting(child, everything: false);
            }
          }
        case RenderTextRun():
          child.markNeedsPaint();
        case final LookFollower follower:
          follower.followLook();
        case _:
          _visitInheriting(child, everything: everything);
      }
    });
  }

  // Layout

  static int _arranging = 0;
  static bool get _isArranging => _arranging > 0;

  /// Rises whenever boxes may paint in another order.
  static int paintEpoch = 0;

  /// Rises with every layout.
  static int layoutEpoch = 0;

  final Map<Space, Fragment> _fragments = <Space, Fragment>{};
  Range? _widths, _claim;
  List<Unit>? _units, _parts;
  bool _isTold = false;

  /// Whether the last layout had room for this box.
  bool _isLaid = false;

  void _forget() {
    _fragments.clear();
    _widths = _claim = null;
    _units = null;
    _parts = null;
  }

  void _forgetUpwards() {
    RenderObject? node = this;
    while (node != null) {
      if (node is RenderStyledBox) {
        node._forget();
        if (node._isRoot) return;
      }
      node = node.parent;
    }
  }

  @override
  void markNeedsLayout() {
    if (_isTold) return;
    _isTold = true;
    _forget();
    final RenderObject? around = parent;
    if (around is! RenderStyledBox) return super.markNeedsLayout();
    // Flutter still counts a box as dirty that the last layout left out, and
    // wants the boxes around it to be dirty as well then.
    if (_isLaid) super.markNeedsLayout();
    around.markNeedsLayout();
  }

  /// Leaves [child] and what is in it out of a layout.
  static void _leaveOut(RenderObject child) {
    switch (child) {
      case RenderStyledBox():
        if (!child._isTold && !child._isLaid) return;
        child
          .._isTold = false
          .._isLaid = false
          ..visitChildren(_leaveOut);
      case RenderTextRun():
        child
          .._isTold = false
          .._isLaid = false;
      case RenderBox(hasSize: true, :final BoxConstraints constraints):
        child.layout(constraints, parentUsesSize: true);
    }
  }

  @override
  RenderBox get source => this;
  @override
  bool get isReplaced => content != null;

  /// A line between two cells belongs to both of them.
  Sides? sharedBorder;

  /// Whether the box would sit in a line if it did not leave the flow.
  bool get startsInline =>
      look.flow.sitsInLine ||
      tag.layout == a.BoxLayoutKind.inline && look.style.display == null;

  /// Only its content gives the box a width.
  bool get hugsContent => tag == a.BoxTag.button || _setup.isField;

  /// Content that is lower than the box sits in the middle of it.
  bool get centersContent => hugsContent && _setup.lines == null && !isSelect;

  bool get isSelect => _setup.name == 'select';

  /// The height inside where the content does not decide it.
  double? get ownHeight => switch (_setup.lines) {
    _ when look.containsHeight => 0,
    null => null,
    final int lines => lines * look.text.lineHeight,
  };

  /// The height that the text of a field with several lines fills at least.
  double leastHeight = 0;

  /// Margins inside stay inside.
  bool get opensContext {
    final Look look = this.look;
    if (_isRoot ||
        look.flow != Flow.block ||
        look.leavesFlow ||
        look.scrolls ||
        look.isContainer ||
        hugsContent) {
      return true;
    }
    return parent is! RenderStyledBox || isItem;
  }

  @override
  Range get widths => _widths ??= widthsOf(this);

  /// The widths that count for the boxes around. In a flex box, a grid or a cell
  /// the shares of the columns of a table do not make it ask for more room.
  Range get claim => look.flow == Flow.table && _isInTracks
      ? _claim ??= widthsOf(this, sharesCount: false)
      : widths;

  bool get _isInTracks {
    for (
      RenderObject? node = parent;
      node is RenderStyledBox;
      node = node.parent
    ) {
      switch (node.look.flow) {
        case Flow.flex || Flow.inlineFlex || Flow.grid || Flow.tableCell:
          return true;
        case _:
      }
    }
    return false;
  }

  /// Tables measure themselves by the kinds of the boxes around them.
  static void _measureTables(RenderObject from) {
    from.visitChildren((RenderObject child) {
      if (child is RenderStyledBox && child._look?.flow == Flow.table) {
        child._forgetUpwards();
      }
      _measureTables(child);
    });
  }

  @override
  Fragment arrange(Space space) =>
      _fragments[space] ??= arrangeBox(this, space);

  /// Children that paint themselves sit in the frame of a control.
  void arrangeContent(Fragment into) {}

  List<RenderBox> get childBoxes {
    final List<RenderBox> boxes = <RenderBox>[];
    RenderBox? child = firstChild;
    while (child != null) {
      boxes.add(child);
      child = (child.parentData! as StyledParentData).nextSibling;
    }
    return boxes;
  }

  /// The children, with those of a box that only hands them on in its place.
  List<RenderBox> get flowBoxes => <RenderBox>[
    for (final RenderBox child in childBoxes)
      if (child is RenderStyledBox && child.look.flow == Flow.contents)
        ...child.flowBoxes
      else
        child,
  ];

  /// How far a details box is open, from 0 to 1.
  double get foldShare => _foldShare;
  double _foldShare = 1;
  set foldShare(double value) {
    if (_foldShare == value) return;
    _foldShare = value;
    markNeedsLayout();
  }

  List<Unit> get units => _units ??= _readUnits();

  List<Unit> _readUnits() {
    final List<RenderBox> children = flowBoxes;
    if (_setup.isField) {
      return <Unit>[
        SlabUnit(
          _setup.lines == null
              ? ForeignSlab(children.single, look)
              : AreaSlab(children.single, this),
        ),
      ];
    }
    if (tag == a.BoxTag.details && _foldShare < 1) {
      final int summary = children.indexWhere(
        (RenderBox child) =>
            child is RenderStyledBox && child.tag == a.BoxTag.summary,
      );
      final List<RenderBox> rest = <RenderBox>[
        for (final (int index, RenderBox child) in children.indexed)
          if (index != summary) child,
      ];
      return <Unit>[
        if (summary >= 0) ..._unitsOf(<RenderBox>[children[summary]]),
        SlabUnit(FoldSlab(look, _unitsOf(rest), () => _foldShare)),
      ];
    }
    return _unitsOf(children);
  }

  List<Unit> _unitsOf(List<RenderBox> children) {
    final List<Unit> units = <Unit>[];
    final List<RenderBox> run = <RenderBox>[];
    void flush() {
      if (run.isEmpty) return;
      final InlineContent content = InlineContent.of(run, look);
      if (content.bits.every(
        (Bit bit) => bit is LooseBit || content.hasOnlySpaces,
      )) {
        for (final Bit bit in content.bits) {
          if (bit is LooseBit) units.add(LooseUnit(bit.box));
        }
      } else {
        units.add(TextUnit(content));
      }
      run.clear();
    }

    final bool hasText = children.any(
      (RenderBox child) => switch (child) {
        RenderTextRun() => child.text.trim().isNotEmpty,
        RenderStyledBox() =>
          child.look.flow.sitsInLine && !child.look.leavesFlow,
        _ => false,
      },
    );
    for (final RenderBox child in children) {
      switch (child) {
        case RenderTextRun():
          run.add(child);
        case RenderStyledBox():
          final Look own = child.look;
          if (own.flow == Flow.none) continue;
          if (own.leavesFlow) {
            if (run.isEmpty) {
              units.add(LooseUnit(child));
            } else {
              run.add(child);
            }
          } else if (own.flow.sitsInLine) {
            run.add(child);
          } else {
            flush();
            units.add(SlabUnit(child));
          }
        case _ when hasText:
          run.add(child);
        case _:
          flush();
          units.add(SlabUnit(ForeignSlab(child, look)));
      }
    }
    flush();
    return units;
  }

  /// The items of a flex box or a grid.
  List<Unit> get parts => _parts ??= _readParts();

  List<Unit> _readParts() {
    final List<Unit> parts = <Unit>[];
    final List<RenderBox> run = <RenderBox>[];
    void flush() {
      if (run.isEmpty) return;
      final InlineContent content = InlineContent.of(run, look);
      if (!content.hasOnlySpaces) {
        parts.add(SlabUnit(TextSlab(content, look)));
      }
      run.clear();
    }

    for (final RenderBox child in flowBoxes) {
      switch (child) {
        case RenderTextRun():
          run.add(child);
        case RenderStyledBox():
          final Look own = child.look;
          if (own.flow == Flow.none) continue;
          flush();
          parts.add(own.leavesFlow ? LooseUnit(child) : SlabUnit(child));
        case _:
          flush();
          parts.add(SlabUnit(ForeignSlab(child, look)));
      }
    }
    flush();
    return parts;
  }

  /// Whether some other widget holds this box and tells it its size.
  bool get isRoot => _isRoot;
  bool _isRoot = false;

  bool get isPage => _setup.isPage;

  /// The height of a page with the part that is out of sight.
  double get pageHeight =>
      fragment == null ? 0 : math.max(fragment!.height, fragment!.reachY);

  /// The part of the window that fixed boxes refer to.
  Size? get fixedFrame => _isRoot ? _frame : null;
  Size? _frame;

  Place? place;
  Fragment? fragment;

  /// The lines that an inline box is part of, and where they start.
  TextLines? inlineLines;
  Offset inlineOrigin = Offset.zero;

  /// The place of a box in the order of the widgets.
  int order = 0;

  /// The place of an item in its list.
  int itemNumber = 0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! StyledParentData) {
      child.parentData = StyledParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _isStale = true;
    _plain = null;
    _listParts();
    if (_setup.isModal) _tellModal();
    if (_setup.groups.isNotEmpty && _states.isNotEmpty) _tellAskers();
  }

  @override
  void detach() {
    _motion?.stop();
    _tap?.dispose();
    _tap = null;
    _click?.dispose();
    _click = null;
    super.detach();
    _isTold = false;
    _listParts();
    if (_setup.isModal) _tellModal();
    if (_setup.groups.isNotEmpty && _states.isNotEmpty) _tellAskers();
  }

  @override
  void dispose() {
    _motion?.dispose();
    scrollX = null;
    scrollY = null;
    super.dispose();
  }

  Space _spaceFor(BoxConstraints constraints) {
    final Look look = this.look;
    final Sides margin = marginOf(
      look,
      constraints.hasBoundedWidth ? constraints.maxWidth : 0,
    );
    final double? wide = constraints.hasTightWidth
        ? math.max(0, constraints.maxWidth - margin.across)
        : null;
    final double? tall = constraints.hasTightHeight
        ? math.max(0, constraints.maxHeight - margin.along)
        : null;
    if (!constraints.hasBoundedWidth) {
      final double widest = math.max(claimOf(this).max, constraints.minWidth);
      return Space(widest, fixedHeight: tall, shrinks: true);
    }
    return Space(
      constraints.maxWidth,
      height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
      fixedWidth: wide,
      fixedHeight: tall,
    );
  }

  Fragment _arrangeRoot(BoxConstraints constraints) {
    _arranging++;
    try {
      return arrange(_spaceFor(constraints));
    } finally {
      _arranging--;
    }
  }

  static Size _outerSize(Fragment fragment, BoxConstraints constraints) {
    final Sides margin = marginOf(
      fragment.look,
      constraints.hasBoundedWidth ? constraints.maxWidth : 0,
    );
    return constraints.constrain(
      Size(
        math.max(0, fragment.width + margin.across),
        math.max(0, fragment.height + margin.along),
      ),
    );
  }

  @override
  void performLayout() {
    _isTold = false;
    _isLaid = true;
    final BoxConstraints constraints = this.constraints;
    if (constraints is Settled) {
      _isRoot = false;
      size = constraints.size;
      _layChildren();
      _updateScroll();
      return;
    }
    if (!_isRoot) {
      _isRoot = true;
      _forget();
    }
    _frame = constraints.biggest.isFinite ? constraints.biggest : null;
    late Fragment result;
    invokeLayoutCallback<BoxConstraints>((BoxConstraints constraints) {
      result = _arrangeRoot(constraints);
      final Sides margin = marginOf(
        result.look,
        constraints.hasBoundedWidth ? constraints.maxWidth : 0,
      );
      _settle(result, Offset(margin.left, margin.top), null);
    });
    size = _outerSize(result, constraints);
    paintEpoch++;
    layoutEpoch++;
    _count = 0;
    _number(this);
    _layChildren();
    _updateScroll();
  }

  static int _count = 0;

  static void _number(RenderObject from) {
    if (from is RenderStyledBox) {
      from.order = _count++;
      if (from.look.flow != Flow.contents) numberItems(from.flowBoxes);
    }
    from.visitChildren(_number);
  }

  static Place? placeOf(RenderObject child) => switch (child) {
    RenderStyledBox() => child.place,
    _ => switch (child.parentData) {
      StyledParentData(:final Place? place) => place,
      _ => null,
    },
  };

  /// Takes away the places of the children. Those that only hand on their own
  /// children lie at [at] without a size.
  void _clearChildren(
    Object stamp,
    Offset at,
    RenderStyledBox holder, {
    Set<RenderStyledBox> except = const <RenderStyledBox>{},
  }) {
    RenderBox? child = firstChild;
    while (child != null) {
      final StyledParentData data = child.parentData! as StyledParentData;
      data.place = null;
      if (child is RenderStyledBox) {
        if (except.contains(child)) {
          child = data.nextSibling;
          continue;
        }
        child.place = null;
        if (child._look?.flow == Flow.contents) {
          child
            ..place = Place(stamp, holder, at, Size.zero)
            ..fragment = null
            ..inlineLines = null
            .._clearChildren(stamp, at, holder, except: except);
        }
      }
      child = data.nextSibling;
    }
  }

  /// Whether an inline box has a place of its own in the line, because of its
  /// look or because something in it has other measures.
  static bool _hasFrame(RenderStyledBox box) {
    final Look look = box.look;
    final a.BoxStyle style = look.style;
    final Sides room = look.padding(100) + look.border + marginOf(look, 100);
    if (look.position != a.BoxPosition.flow ||
        room.across != 0 ||
        room.along != 0 ||
        (style.background ?? const a.Color(0)) != const a.Color(0) ||
        (style.fills?.isNotEmpty ?? false) ||
        (style.shadows?.isNotEmpty ?? false) ||
        look.lineWidth(style.outline) > 0 ||
        _hangs(look)) {
      return true;
    }
    final FaceMeasures face = look.text.face.measures;
    for (final RenderBox child in box.flowBoxes) {
      if (child is RenderTextRun) continue;
      if (child is! RenderStyledBox) return true;
      final Look own = child.look;
      if (own.flow == Flow.none || own.leavesFlow) continue;
      if (own.flow != Flow.inline || _hangs(own)) return true;
      final FaceMeasures other = own.text.face.measures;
      final Sides margin = marginOf(own, 100);
      if (margin.across != 0 ||
          margin.along != 0 ||
          other.ascent != face.ascent ||
          other.descent != face.descent) {
        return true;
      }
    }
    return false;
  }

  static bool _hangs(Look look) =>
      (look.style.lineSeat ?? a.LineSeat.baseline) != a.LineSeat.baseline;

  void _settle(Fragment item, Offset at, RenderStyledBox? holder) {
    this
      ..place = Place(item, holder, at, Size(item.width, item.height))
      ..fragment = item
      ..inlineLines = null;
    loadFills(look.style, markNeedsPaint);
    if (look.isContainer) {
      _arranging++;
      offerSize(
        item.innerWidth,
        look.containsHeight
            ? math.max(0, item.height - item.frame.along)
            : null,
      );
      _arranging--;
    }
    _clearChildren(item, at, this);
    _settleInside(item, at, this);
  }

  static void _settleInside(Fragment item, Offset at, RenderStyledBox holder) {
    for (final Placed child in item.children) {
      _settleOne(child.fragment, at + Offset(child.x, child.y), holder);
    }
    if (item.lines case final TextLines lines) {
      _settleLines(lines, at + Offset(item.linesX, item.linesY), holder);
    }
  }

  static void _settleOne(Fragment item, Offset at, RenderStyledBox holder) {
    switch (item.source) {
      case final RenderStyledBox box:
        box._settle(item, at, holder);
      case final RenderBox foreign:
        (foreign.parentData! as StyledParentData).place = Place(
          item,
          holder,
          at,
          Size(item.width, item.height),
        );
      case null:
        _settleInside(item, at, holder);
    }
  }

  static void _settleLines(TextLines lines, Offset at, RenderStyledBox holder) {
    final Map<RenderBox, Rect> reach = <RenderBox, Rect>{};
    void grow(RenderBox box, Rect rect) {
      final Rect? before = reach[box];
      reach[box] = before == null || before.isEmpty
          ? (before != null && rect.isEmpty ? before : rect)
          : before.expandToInclude(rect.isEmpty ? before : rect);
    }

    // Browsers keep no frame for an inline element that looks like the text
    // around it. Such a box covers what is in it instead.
    final Map<RenderStyledBox, Rect> inline = <RenderStyledBox, Rect>{
      for (final InlinePiece piece in lines.pieces.reversed)
        piece.box: piece.rect,
    };
    final Map<RenderStyledBox, bool> framed = <RenderStyledBox, bool>{
      for (final RenderStyledBox box in inline.keys) box: _hasFrame(box),
    };
    void tell(RenderStyledBox? owner, Rect rect) {
      RenderStyledBox? box = owner;
      while (box != null && framed[box] == false) {
        grow(box, rect);
        box = box.host;
      }
    }

    for (final InlinePiece piece in lines.pieces) {
      if (!framed[piece.box]!) continue;
      grow(piece.box, piece.rect);
      tell(piece.owner, piece.rect);
    }
    for (final TextPiece text in lines.texts) {
      if (text.from < text.to) grow(text.bit.run, text.rect);
      tell(text.owner, text.rect);
    }
    for (final RenderStyledBox box in inline.keys) {
      final Rect rect = reach.remove(box) ?? inline[box]!;
      box
        ..place = Place(lines, holder, at + rect.topLeft, rect.size)
        ..fragment = null
        ..inlineLines = lines
        ..inlineOrigin = at;
    }
    for (final RenderStyledBox box in inline.keys) {
      box._clearChildren(
        lines,
        box.place!.origin,
        holder,
        except: inline.keys.toSet(),
      );
    }
    for (final MapEntry<RenderBox, Rect> entry in reach.entries) {
      (entry.key.parentData! as StyledParentData).place = Place(
        lines,
        holder,
        at + entry.value.topLeft,
        entry.value.size,
      );
    }
    for (final Placed child in lines.boxes) {
      _settleOne(child.fragment, at + Offset(child.x, child.y), holder);
    }
    tellWords(lines);
  }

  /// Where the coordinates of this render object start.
  Offset get _base => _isRoot ? Offset.zero : place!.origin;

  void _layChildren() {
    RenderBox? child = firstChild;
    while (child != null) {
      final StyledParentData data = child.parentData! as StyledParentData;
      final Place? place = placeOf(child);
      if (place != null) {
        data.offset = place.origin - _base;
        final BoxConstraints constraints = switch (place.stamp) {
          Fragment(:final BoxConstraints? foreignConstraints)
              when foreignConstraints != null =>
            foreignConstraints,
          final Object stamp => Settled(place.size, stamp),
        };
        child.layout(constraints, parentUsesSize: true);
      } else {
        _leaveOut(child);
      }
      child = data.nextSibling;
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) => claimOf(this).min;
  @override
  double computeMaxIntrinsicWidth(double height) => claimOf(this).max;
  @override
  double computeMinIntrinsicHeight(double width) =>
      computeDryLayout(BoxConstraints(maxWidth: width)).height;
  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _outerSize(_arrangeRoot(constraints), constraints);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      switch (fragment?.firstBaseline) {
        final double base => place!.origin.dy - _base.dy + base,
        null => null,
      };

  // Geometry

  /// The box without its margins, in the coordinates of this render object.
  Rect get borderBox => place == null
      ? Offset.zero & size
      : (place!.origin - _base) & place!.size;

  /// The movement of [child] while this box scrolls.
  Offset scrollFor(RenderObject child) {
    if (!isScroller) return Offset.zero;
    if (isPage &&
        child is RenderStyledBox &&
        child.look.position == a.BoxPosition.fixed) {
      return Offset.zero;
    }
    return scrollOffset;
  }

  /// The way from [child], or from one of its holders, up to this box as they
  /// are painted.
  Offset paintedOffset(RenderObject child) {
    Offset at = Offset.zero;
    RenderObject node = child;
    while (node != this) {
      final Place? place = placeOf(node);
      final RenderStyledBox? holder = place?.holder;
      if (place == null) return at;
      if (holder == null) return at + place.origin;
      at += place.origin - holder.place!.origin - holder.scrollFor(node);
      if (node is RenderStyledBox) at += stickyShift(node);
      node = holder;
    }
    return at;
  }

  bool _isInside(RenderObject child, RenderStyledBox holder) {
    RenderObject? node = child;
    while (node != null) {
      if (node == holder) return true;
      node = placeOf(node)?.holder;
    }
    return false;
  }

  /// Where [child] is painted, against the corner of this box.
  Offset offsetTo(RenderObject child) {
    final Place? place = placeOf(child);
    if (place == null) return Offset.zero;
    if (_isInside(child, this)) return paintedOffset(child);
    // The child refers to a box further out, and so does this one.
    final RenderStyledBox shared = place.holder!;
    return shared.paintedOffset(child) - shared.paintedOffset(this);
  }

  @override
  Rect get semanticBounds {
    if (look.flow != Flow.contents) return super.semanticBounds;
    Rect? bounds;
    for (final RenderBox child in childBoxes) {
      if (placeOf(child) == null) continue;
      final Rect part = MatrixUtils.transformRect(
        child.getTransformTo(this),
        child.semanticBounds,
      );
      bounds = bounds?.expandToInclude(part) ?? part;
    }
    return bounds ?? Rect.zero;
  }

  /// Turns, zooms and shifts, against the corner of the border box.
  Matrix4? get matrix => matrixOf(this);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (child is RenderStyledBox && child._setup.floats && !_isRoot) {
      _leaveFor(child, transform);
      return;
    }
    if (_isRoot) {
      if (matrix case final Matrix4 own) {
        final Offset corner = borderBox.topLeft;
        transform
          ..translateByDouble(corner.dx, corner.dy, 0, 1)
          ..multiply(own)
          ..translateByDouble(-corner.dx, -corner.dy, 0, 1);
      }
    }
    final Offset at = borderBox.topLeft + offsetTo(child);
    transform.translateByDouble(at.dx, at.dy, 0, 1);
    if (child is RenderStyledBox) {
      if (child.matrix case final Matrix4 own) transform.multiply(own);
    }
  }

  /// What lies over the page does not turn or shift with the boxes around it.
  void _leaveFor(RenderStyledBox child, Matrix4 transform) {
    RenderStyledBox root = this;
    while (!root._isRoot && root.enclosing != null) {
      root = root.enclosing!;
    }
    final Matrix4 back = getTransformTo(root);
    if (back.invert() == 0) {
      transform.setZero();
      return;
    }
    transform.multiply(back);
    root.applyPaintTransform(child, transform);
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) {
    if (placeOf(child) == null || !look.clips || !_isInside(child, this)) {
      return null;
    }
    return clipOf(this).outerRect.shift(borderBox.topLeft);
  }

  // Scrolling

  /// Makes the position of a box that turns out to scroll.
  ViewportOffset Function(Axis axis)? makeScroll;

  ViewportOffset? _scrollX, _scrollY;
  ViewportOffset? get scrollX => _scrollX;
  ViewportOffset? get scrollY => _scrollY;
  set scrollX(ViewportOffset? value) {
    if (_scrollX == value) return;
    _scrollX?.removeListener(_scrolled);
    _scrollX = value?..addListener(_scrolled);
  }

  set scrollY(ViewportOffset? value) {
    if (_scrollY == value) return;
    _scrollY?.removeListener(_scrolled);
    _scrollY = value?..addListener(_scrolled);
    if (hasSize && value != null && !_readsScroll) markNeedsLayout();
  }

  /// Whether the positions are being made as a part of the layout.
  bool _readsScroll = false;

  bool get isScroller => _scrollX != null || _scrollY != null;

  /// In whole pixels of the screen, so that boxes keep their distances.
  Offset get scrollOffset {
    final double ratio = look.around.pixelRatio;
    double read(ViewportOffset? offset) => offset != null && offset.hasPixels
        ? (offset.pixels * ratio).roundToDouble() / ratio
        : 0;
    return Offset(read(_scrollX), read(_scrollY));
  }

  void _scrolled() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
    tellEntries();
  }

  /// The boxes whose animation follows this scroll position.
  final Set<Motion> entries = <Motion>{};

  void tellEntries() {
    for (final Motion motion in entries.toList()) {
      motion.enter();
    }
  }

  void _updateScroll() {
    final Fragment? fragment = this.fragment;
    if (fragment == null) return;
    final Look look = this.look;
    if (!isPage && !look.scrolls) {
      scrollX = null;
      scrollY = null;
      return;
    }
    final double width = fragment.width - fragment.border.across;
    final double height = fragment.height - fragment.border.along;
    if (!isPage) {
      _readsScroll = true;
      if (look.overflowX != a.BoxOverflow.visible &&
          (_scrollX != null || fragment.reachX > width + .5)) {
        scrollX ??= makeScroll?.call(Axis.horizontal);
      }
      if (look.overflowY != a.BoxOverflow.visible &&
          (_scrollY != null || fragment.reachY > height + .5)) {
        scrollY ??= makeScroll?.call(Axis.vertical);
      }
      _readsScroll = false;
    }
    _tellReach(_scrollX, width, math.max(0, fragment.reachX - width));
    _tellReach(_scrollY, height, math.max(0, fragment.reachY - height));
    if (entries.isNotEmpty) {
      SchedulerBinding.instance.addPostFrameCallback((Duration _) {
        if (attached) tellEntries();
      }, debugLabel: 'RenderStyledBox.tellEntries');
    }
  }

  static void _tellReach(ViewportOffset? offset, double seen, double most) {
    if (offset == null) return;
    // Content that gets shorter takes the position along at once.
    if (offset is ScrollPosition &&
        offset.hasPixels &&
        offset.hasContentDimensions &&
        most < offset.maxScrollExtent &&
        offset.pixels > most) {
      offset.correctBy(most - offset.pixels);
    }
    offset
      ..applyViewportDimension(seen)
      ..applyContentDimensions(0, most);
  }

  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {
    if (isScroller && !isPage && descendant != null) {
      revealIn(this, descendant, rect, duration, curve);
    }
    super.showOnScreen(
      descendant: descendant ?? this,
      rect: rect,
      duration: duration,
      curve: curve,
    );
  }

  // Paint

  @override
  bool get alwaysNeedsCompositing =>
      _look != null && (_look!.blursBackdrop || isRepaintBoundary);

  /// A box that keeps moving has a layer of its own, so that nothing else has
  /// to be painted again.
  @override
  bool get isRepaintBoundary => _movesAlone;
  bool _movesAlone = false;
  set movesAlone(bool value) {
    if (_movesAlone == value || value && (!stacks || look.blends)) return;
    _movesAlone = value;
    markNeedsCompositingBitsUpdate();
    if (parent != null) parent!.markNeedsPaint();
  }

  @override
  void markNeedsPaint() {
    if (_isRoot || isRepaintBoundary || parent is! RenderStyledBox) {
      super.markNeedsPaint();
    } else {
      // Boxes are painted by the one that stacks them, which can be further
      // out, so the flag of this one says nothing.
      parent!.markNeedsPaint();
    }
  }

  StackPlan? plan;

  /// What the box may paint, as measured in the frame [inkPass].
  Rect? ink;
  int inkPass = -1;

  /// The part of the canvas that shows, handed on by the box around. A box
  /// with a layer of its own paints all, as the layer moves without it.
  Rect? sight;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (place == null) return;
    final Offset at = offset + borderBox.topLeft;
    if (_isRoot || isRepaintBoundary) {
      final Rect? seen = isRepaintBoundary ? null : sight;
      StackPainter.measured(
        () => StackPainter(context, seen).paintStack(this, at),
      );
    } else {
      StackPainter(context, sight).paintStack(this, at);
    }
  }

  // Pointer

  VoidCallback? onPress;

  /// The focus of the control that this box is, if it is one.
  FocusNode? focusNode;

  /// Whether the box itself has the focus, for screen readers.
  bool get holdsFocus => _holdsFocus;
  bool _holdsFocus = false;
  set holdsFocus(bool value) {
    if (_holdsFocus == value) return;
    _holdsFocus = value;
    markNeedsSemanticsUpdate();
  }

  /// Sees every pointer that goes down on the box or something in it.
  ValueChanged<PointerEvent>? onPointer;

  /// Hears the wheel over the box or something in it.
  a.WheelHandler? onWheel;

  /// Sees each press that may ask for a menu, whatever its button.
  ValueChanged<PointerDownEvent>? onAsk;

  /// Takes a tap without an effect, as a disabled button does.
  bool swallowsTaps = false;

  /// Whether a pointer can drag the box.
  bool followsDrags = false;
  ValueChanged<bool>? onHovered;
  VoidCallback? onTouched;
  ValueChanged<bool>? onPressed;

  TapGestureRecognizer? _tap;
  BoxPress? _click;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestStack(this, result, position);

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    switch (event) {
      case PointerDownEvent():
        if (event.buttons != kPrimaryButton) {
          onAsk?.call(event);
          return;
        }
        BoxPointer.last = BoxPointer.rawOf(event);
        onTouched?.call();
        if (!isIn(a.BoxState.disabled) || !swallowsTaps) {
          setState(a.BoxState.pressed, on: true);
        }
        if (onPress != null || swallowsTaps) {
          // A widget of another kind under a mouse decides with this box who
          // gets the click. Between styled boxes the innermost one has it.
          if (event.kind == PointerDeviceKind.mouse && !hitsForeign) {
            (_click ??= BoxPress(this, _press)).addPointer(event);
          } else {
            (_tap ??= TapGestureRecognizer(
              debugOwner: this,
            )..onTap = _press).addPointer(event);
          }
        }
      case PointerUpEvent() || PointerCancelEvent():
        setState(a.BoxState.pressed, on: false);
      case _:
    }
    if (event is PointerDownEvent) onAsk?.call(event);
    onPointer?.call(event);
  }

  void _press() {
    if (!swallowsTaps) onPress?.call();
  }

  /// Whether the last pointer met a widget of another kind in the boxes.
  static bool hitsForeign = false;

  /// Whether it met a text that the reader can edit.
  static bool hitsText = false;

  /// Whether the pointer was last over text of the box.
  bool isOverText = false;

  bool get _followsPointer =>
      onHovered != null ||
      _setup.groups.isNotEmpty ||
      _layers.any((a.BoxLayer layer) => layer.when != null);

  @override
  PointerEnterEventListener? get onEnter =>
      _followsPointer ? (PointerEnterEvent _) => _hover(on: true) : null;
  @override
  PointerExitEventListener? get onExit =>
      _followsPointer ? (PointerExitEvent _) => _hover(on: false) : null;

  void _hover({required bool on}) {
    if (!attached) return;
    setState(a.BoxState.hovered, on: on);
    onHovered?.call(on);
  }

  @override
  MouseCursor get cursor => cursorOf(this);

  @override
  bool get validForMouseTracker => attached;

  // Semantics

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    describeBox(this, config);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_setup.inert || _setup.speech.words.hidden || _piece != null) return;
    if (namesItself(this)) return;
    final RenderStyledBox? modal = this.modal;
    final bool isWay = modal != null && modal != this && _holdsBox(this, modal);
    for (final RenderBox child in childBoxes) {
      if (placeOf(child) == null || isFoldedAway(child)) continue;
      if (!isWay || _holdsBox(child, modal)) visitor(child);
    }
  }

  static bool _holdsBox(RenderObject around, RenderStyledBox box) {
    RenderObject? node = box;
    while (node != null && node != around) {
      node = node.parent;
    }
    return node != null;
  }

  /// Whether [child] is in the part of a details box that is closed.
  bool isFoldedAway(RenderBox child) =>
      tag == a.BoxTag.details &&
      _foldShare == 0 &&
      !(child is RenderStyledBox && child.tag == a.BoxTag.summary);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<a.BoxTag>('tag', tag))
      ..add(StringProperty('id', _setup.id, defaultValue: null));
  }
}

/// Text that the block around it breaks into lines and paints.
class RenderTextRun extends RenderBox {
  RenderTextRun(this._text);

  String _text;
  String get text => _text;
  set text(String value) {
    if (_text == value) return;
    _text = value;
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  /// Whether it is the text of a piece, which nobody reads or selects.
  bool get isSign => switch (parent) {
    final RenderStyledBox around => around.setup.piece != null,
    _ => false,
  };

  /// What a screen reader says for this and the text that follows it.
  String spoken = '';

  /// The selected letters of each [TextBit.part].
  Map<int, TextRange> get selected => _selected;
  Map<int, TextRange> _selected = const <int, TextRange>{};
  set selected(Map<int, TextRange> value) {
    if (mapEquals(_selected, value)) return;
    _selected = value;
    markNeedsPaint();
  }

  Look? _alone;
  TextLines? _lines;
  bool _isTold = false, _isLaid = false;

  TextLook get look =>
      RenderStyledBox.enclosingOf(this)?.look.text ?? const TextLook();

  @override
  void markNeedsLayout() {
    if (_isTold) return;
    _isTold = true;
    final RenderObject? around = parent;
    if (around is! RenderStyledBox) return super.markNeedsLayout();
    if (_isLaid) super.markNeedsLayout();
    around.markNeedsLayout();
  }

  @override
  void markNeedsPaint() {
    if (parent case final RenderStyledBox around) {
      around.markNeedsPaint();
    } else {
      super.markNeedsPaint();
    }
  }

  TextLines _arrange(BoxConstraints constraints) {
    final RenderStyledBox? around = RenderStyledBox.enclosingOf(this);
    final Look look = _alone = Look(
      const a.BoxStyle(),
      this.look,
      around?.look.around ?? RenderStyledBox._nowhere,
      Flow.block,
    );
    final InlineContent content = InlineContent.of(<RenderBox>[this], look);
    return content.arrange(
      constraints.hasBoundedWidth
          ? math.min(constraints.maxWidth, content.widths.max)
          : content.widths.max,
      look: look,
    );
  }

  @override
  void performLayout() {
    _isTold = false;
    _isLaid = true;
    final BoxConstraints constraints = this.constraints;
    if (constraints is Settled) {
      _lines = null;
      size = constraints.size;
      return;
    }
    final TextLines lines = _lines = _arrange(constraints);
    tellWords(lines);
    size = constraints.constrain(Size(lines.reach, lines.height));
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _arrange(const BoxConstraints(maxWidth: 0)).reach;
  @override
  double computeMaxIntrinsicWidth(double height) =>
      _arrange(const BoxConstraints()).reach;
  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final TextLines lines = _arrange(constraints);
    return constraints.constrain(Size(lines.reach, lines.height));
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _lines?.firstBaseline;

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_lines case final TextLines lines) {
      assert(_alone != null);
      StackPainter(context).paintLines(lines, offset, null);
    }
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (spoken.isEmpty || !look.visible) return;
    config
      ..label = spoken
      ..textDirection = ui.TextDirection.ltr;
    if (isNews(this)) config.liveRegion = true;
  }
}
