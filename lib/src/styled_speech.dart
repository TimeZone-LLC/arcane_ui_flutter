import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// What a box tells a screen reader, beyond its text.
@immutable
class BoxSpeech {
  const BoxSpeech({
    this.words = const a.BoxSemantics(),
    this.link,
    this.isButton = false,
    this.isField = false,
    this.isRequired = false,
    this.isDisabled = false,
    this.expanded,
    this.alt,
    this.canFocus = false,
    this.onFocus,
    this.onTap,
    this.hint,
    this.value,
  });
  final a.BoxSemantics words;
  final String? link, alt, hint;

  /// What a control holds, apart from its name.
  final String? value;
  final bool isButton, isField, isRequired, isDisabled, canFocus;
  final bool? expanded;

  /// Both stay the same functions for as long as the box lives.
  final VoidCallback? onTap, onFocus;

  List<Object?> get _parts => <Object?>[
    link,
    alt,
    hint,
    value,
    isButton,
    isField,
    isRequired,
    isDisabled,
    canFocus,
    onFocus,
    expanded,
    onTap,
    words.role,
    words.label,
    words.labelledBy,
    words.describedBy,
    words.roleDescription,
    words.expanded,
    words.selected,
    words.pressed,
    words.checked,
    words.mixed,
    words.current,
    words.live,
    words.popup,
    words.range,
    words.invalid,
    words.modal,
    words.busy,
    words.disabled,
    words.hidden,
  ];

  @override
  bool operator ==(Object other) =>
      other is BoxSpeech && listEquals(_parts, other._parts);
  @override
  int get hashCode => Object.hashAll(_parts);
}

const Set<a.BoxRole> _plainRoles = <a.BoxRole>{
  a.BoxRole.none,
  a.BoxRole.group,
  a.BoxRole.note,
  a.BoxRole.list,
  a.BoxRole.listItem,
  a.BoxRole.region,
  a.BoxRole.search,
  a.BoxRole.tabList,
  a.BoxRole.tabPanel,
  a.BoxRole.listbox,
  a.BoxRole.radioGroup,
  a.BoxRole.menu,
  a.BoxRole.tree,
  a.BoxRole.dialog,
  a.BoxRole.table,
  a.BoxRole.grid,
  a.BoxRole.rowGroup,
  a.BoxRole.row,
  a.BoxRole.cell,
  a.BoxRole.gridCell,
  a.BoxRole.columnHeader,
  a.BoxRole.rowHeader,
  ..._liveRoles,
};

const Set<a.BoxRole> _liveRoles = <a.BoxRole>{
  a.BoxRole.alert,
  a.BoxRole.status,
  a.BoxRole.log,
};

/// Whether a box keeps the reader inside until it goes away.
bool _isDialog(RenderStyledBox box) =>
    box.setup.speech.words.role == a.BoxRole.dialog ||
    box.tag == a.BoxTag.dialog;

bool _isLive(a.BoxSemantics words) =>
    words.live != null || _liveRoles.contains(words.role);

/// Whether a box is one thing for a screen reader, with its text as the name.
bool isOneThing(RenderStyledBox box) {
  final BoxSpeech speech = box.setup.speech;
  final a.BoxRole? role = speech.words.role;
  if (role != null) return !_plainRoles.contains(role);
  return speech.link != null || speech.isButton || speech.alt != null;
}

bool isHidden(RenderStyledBox box) =>
    box.setup.inert ||
    box.setup.piece != null ||
    box.setup.speech.words.hidden ||
    (box.setup.speech.alt?.isEmpty ?? false);

/// Whether the name of a box stands for everything in it.
bool namesItself(RenderStyledBox box) =>
    !box.setup.isField &&
    isOneThing(box) &&
    (box.setup.speech.words.label != null ||
        box.setup.speech.words.labelledBy != null);

bool _isNode(RenderStyledBox box) {
  final BoxSpeech speech = box.setup.speech;
  final a.BoxSemantics words = speech.words;
  return speech.isField ||
      isOneThing(box) ||
      box.tag.headingLevel != null ||
      words.label != null ||
      words.labelledBy != null ||
      _isLive(words) ||
      _isDialog(box) ||
      words.role == a.BoxRole.region ||
      speech.canFocus ||
      speech.onTap != null;
}

/// The editor in a field knows its text and its caret. Everything else about
/// the field joins it in one node.
void _describeField(BoxSpeech speech, SemanticsConfiguration config) {
  config
    ..isMergingSemanticsOfDescendants = true
    ..isTextField = true
    ..isEnabled = !speech.isDisabled && !speech.words.disabled;
  if (speech.isRequired) config.isRequired = true;
  if (!speech.isDisabled) config.onTap = speech.onFocus;
}

void describeBox(RenderStyledBox box, SemanticsConfiguration config) {
  if (box.isPage) {
    config
      ..isSemanticBoundary = true
      ..explicitChildNodes = true;
    return;
  }
  if (isHidden(box) || !_isNode(box)) return;
  final bool shown = box.look.text.visible;
  if (!shown) return;
  final BoxSpeech speech = box.setup.speech;
  final a.BoxSemantics words = speech.words;
  final bool isOne = isOneThing(box);
  config
    ..isSemanticBoundary = true
    ..sortKey = OrdinalSortKey(box.order.toDouble())
    ..textDirection = TextDirection.ltr;
  if (speech.isField) {
    _describeField(speech, config);
  } else if (!isOne && box.tag.headingLevel == null && speech.onTap == null) {
    config.explicitChildNodes = true;
  }
  final String? name =
      words.label ?? _textOf(box, words.labelledBy) ?? speech.alt;
  if (name != null) config.label = name;
  final List<String> hints = <String>[
    ?_textOf(box, words.describedBy),
    ?speech.hint,
    ?words.roleDescription,
  ];
  if (hints.isNotEmpty) config.hint = hints.join('\n');
  if (box.tag.headingLevel case final int level) {
    config
      ..isHeader = true
      ..headingLevel = level;
  }
  if (speech.link case final String link) {
    config.isLink = true;
    if (Uri.tryParse(link) case final Uri uri) config.linkUrl = uri;
  }
  final a.BoxRole? role = words.role;
  if (!speech.isField && (role == null ? speech.isButton : _acts(role))) {
    config.isButton = true;
  }
  if (role == a.BoxRole.link) config.isLink = true;
  if (role == a.BoxRole.img || speech.alt != null) config.isImage = true;
  if (_isDialog(box)) {
    config
      ..scopesRoute = true
      ..namesRoute = name != null;
  }
  if (speech.isDisabled || words.disabled) {
    config.isEnabled = false;
  } else if (speech.isButton || speech.isField || speech.onTap != null) {
    config.isEnabled = true;
  }
  if (words.expanded ?? speech.expanded case final bool expanded) {
    config.isExpanded = expanded;
  }
  if (words.selected case final bool selected) config.isSelected = selected;
  if (words.current != null) config.isSelected = true;
  if (words.pressed case final bool pressed) config.isToggled = pressed;
  if (words.mixed) {
    config.isCheckStateMixed = true;
  } else if (words.checked case final bool checked) {
    role == a.BoxRole.toggle
        ? config.isToggled = checked
        : config.isChecked = checked;
  }
  if (role == a.BoxRole.radio) config.isInMutuallyExclusiveGroup = true;
  if (speech.value case final String value) config.value = value;
  if (words.range case final a.BoxRange range) {
    config.value = range.text ?? _figure(range.value);
    config.isSlider = role == a.BoxRole.slider;
  }
  if (_isLive(words) && name != null) config.liveRegion = true;
  if (words.invalid) {
    config.validationResult = SemanticsValidationResult.invalid;
  }
  if (speech.canFocus) {
    config
      ..isFocused = box.holdsFocus
      ..onFocus = speech.onFocus;
  }
  if (speech.onTap case final VoidCallback onTap when !speech.isDisabled) {
    config.onTap = onTap;
  }
}

String _figure(double value) =>
    value == value.roundToDouble() ? '${value.toInt()}' : '$value';

/// Whether a change of the text in [node] is to be told at once. A reader
/// announces the piece that has changed, not the box around it.
bool isNews(RenderObject node) {
  RenderObject? around = node.parent;
  while (around is RenderStyledBox) {
    if (_isLive(around.setup.speech.words)) return true;
    around = around.parent;
  }
  return false;
}

bool _acts(a.BoxRole role) => switch (role) {
  a.BoxRole.button ||
  a.BoxRole.option ||
  a.BoxRole.menuItem ||
  a.BoxRole.tab ||
  a.BoxRole.treeItem ||
  a.BoxRole.combobox => true,
  _ => false,
};

/// The box with the name [id] on the page around [near].
RenderStyledBox? boxNamed(RenderObject near, String id) {
  RenderObject root = near;
  while (root.parent != null && !(root is RenderStyledBox && root.isPage)) {
    root = root.parent!;
  }
  RenderStyledBox? found;
  void look(RenderObject node) {
    if (found != null) return;
    if (node is RenderStyledBox && node.setup.id == id) {
      found = node;
      return;
    }
    node.visitChildren(look);
  }

  look(root);
  return found;
}

String? _textOf(RenderStyledBox near, String? ids) {
  if (ids == null) return null;
  final List<String> words = <String>[];
  for (final String id in ids.split(' ')) {
    final RenderStyledBox? box = boxNamed(near, id);
    if (box != null) _collectText(box, words);
  }
  return words.isEmpty ? null : words.join(' ');
}

void _collectText(RenderObject node, List<String> words) {
  switch (node) {
    case RenderTextRun(:final String text):
      final String shown = _collapsed(text).trim();
      if (shown.isNotEmpty) words.add(shown);
    case RenderStyledBox() when node.setup.piece != null:
      return;
    case RenderStyledBox() when node.setup.speech.words.label != null:
      words.add(node.setup.speech.words.label!);
    case _:
      node.visitChildren((RenderObject child) => _collectText(child, words));
  }
}

final RegExp _spaces = RegExp(r'\s+');
String _collapsed(String text) => text.replaceAll(_spaces, ' ');

/// Gives the text of a paragraph to the first run of it, so that a screen
/// reader does not stop at every change of the look.
void tellWords(TextLines lines) {
  RenderTextRun? first;
  final StringBuffer words = StringBuffer();
  final Set<RenderTextRun> seen = <RenderTextRun>{};
  void flush() {
    if (first case final RenderTextRun run) {
      final String text = words.toString().trim();
      if (run.spoken != text) {
        run.spoken = text;
        run.markNeedsSemanticsUpdate();
      }
    }
    first = null;
    words.clear();
  }

  for (final Bit bit in lines.content.bits) {
    switch (bit) {
      case TextBit(:final RenderTextRun run):
        if (run.isSign || !seen.add(run)) continue;
        if (first == null) {
          first = run;
        } else if (run.spoken.isNotEmpty) {
          run.spoken = '';
          run.markNeedsSemanticsUpdate();
        }
        words.write(_collapsed(run.text));
      case OpenBit(:final RenderStyledBox box) ||
          CloseBit(:final RenderStyledBox box):
        if (box.setup.piece == null && (_isNode(box) || isHidden(box))) {
          flush();
        }
      case AtomBit(slab: RenderStyledBox(setup: BoxSetup(piece: != null))):
        continue;
      case AtomBit() || SlabBit():
        flush();
      case BreakBit():
        words.write('\n');
      case LooseBit():
    }
  }
  flush();
}
