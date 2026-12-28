import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_caret.dart';
import 'package:arcane_ui_flutter/src/styled_choice.dart';
import 'package:arcane_ui_flutter/src/styled_dialog.dart';
import 'package:arcane_ui_flutter/src/styled_field.dart';
import 'package:arcane_ui_flutter/src/styled_layer.dart';
import 'package:arcane_ui_flutter/src/styled_media.dart';
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:flutter/widgets.dart';

/// Renders a widget that owns its look, or returns null for any other.
Widget? styledWidget(
  a.Widget widget,
  a.BuildContext context,
  RenderWidget render,
) => switch (widget) {
  a.StyledBox(tag: a.BoxTag.dialog) => DialogHost(
    widget,
    render,
    context.services,
    a.Routes.of(context),
  ),
  a.StyledBox() => BoxHost(
    widget,
    render,
    context.services,
    a.Routes.of(context),
  ),
  a.TextRun(:final String text) => RunRender(text),
  a.StyledImage() => ImageHost(widget),
  a.StyledDrawing() => DrawingHost(widget),
  a.StyledField() => FieldHost(widget),
  a.StyledSelect() => ChoiceHost(widget),
  a.CaretField() => CaretFieldHost(widget),
  a.AreaLayer() => LayerHost(widget, render),
  a.StyledPage() => PageHost(
    widget,
    render,
    context.services,
    a.Routes.of(context),
  ),
  _ => null,
};
