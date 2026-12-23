import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'skins.dart';
import 'theme_fonts.dart';

/// Holds the value that a clear button empties.
class _Filled extends a.StatefulWidget {
  final a.Widget Function(bool filled, a.VoidCallback clear) child;
  const _Filled(this.child);

  @override
  a.State<_Filled> createState() => _FilledState();
}

class _FilledState extends a.State<_Filled> {
  bool filled = true;

  @override
  a.Widget build(a.BuildContext context) =>
      widget.child(filled, () => setState(() => filled = false));
}

const List<a.ComboboxOption<int>> _books = <a.ComboboxOption<int>>[
  a.ComboboxOption<int>(value: 1, label: 'Emma'),
];

/// A field for every kind, with the label of its clear button.
final Map<String, a.Widget Function(bool, a.VoidCallback)> _fields =
    <String, a.Widget Function(bool, a.VoidCallback)>{
      'Clear search': (bool filled, a.VoidCallback clear) =>
          a.Search(value: filled ? 'emma' : '', onChanged: (_) => clear()),
      'Clear date': (bool filled, a.VoidCallback clear) => a.ArcaneDatePicker(
        label: 'Due',
        value: filled ? DateTime(2026, 9, 9) : null,
        onChanged: (_) => clear(),
      ),
      'Clear Book': (bool filled, a.VoidCallback clear) =>
          a.ArcaneCombobox<int>(
            label: 'Book',
            value: filled ? 1 : null,
            options: _books,
            clearable: true,
            onChanged: (_) => clear(),
          ),
      'Clear selection': (bool filled, a.VoidCallback clear) =>
          a.ArcaneSelectDialog<int>(
            value: filled ? 1 : null,
            options: _books,
            clearable: true,
            onToggle: () {},
            onClear: clear,
          ),
      'Clear time': (bool filled, a.VoidCallback clear) =>
          a.ArcaneTimePicker.controlled(
            value: filled ? const a.TimeOfDay(hour: 9, minute: 30) : null,
            displayText: filled ? '09:30' : 'Pick a time',
            isOpen: false,
            selectedHour: 9,
            selectedMinute: 30,
            onToggle: () {},
            onClear: clear,
          ),
    };

void main() {
  setUpAll(loadThemeFonts);

  for (final MapEntry<String, a.Widget Function(bool, a.VoidCallback)>(
        key: label,
        value: field,
      )
      in _fields.entries) {
    for (final bool keyboard in <bool>[true, false]) {
      testWidgets(
        '$label hands the focus back after a ${keyboard ? 'key' : 'click'}',
        (WidgetTester tester) async {
          final List<String> lost = <String>[];
          for (final a.ArcaneTheme theme in a.ArcaneTheme.presets) {
            await tester.pumpWidget(
              app(
                theme,
                a.Collection(
                  key: a.ValueKey<String>(theme.name),
                  children: <a.Widget>[
                    a.Button(label: 'Before', onPressed: () {}),
                    _Filled(field),
                  ],
                ),
              ),
            );
            await tester.pumpAndSettle();
            final Finder clear = find.byWidgetPredicate(
              (Widget part) =>
                  part is Semantics && part.properties.label == label ||
                  part is Text && part.data == label,
            );
            if (keyboard) {
              // The button before the field, the field and the clear button.
              for (int stop = 0; stop < 3; stop++) {
                await tester.sendKeyEvent(LogicalKeyboardKey.tab);
              }
              await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            } else {
              await tester.tap(clear.first, kind: PointerDeviceKind.mouse);
            }
            await tester.pumpAndSettle();
            expect(clear, findsNothing, reason: theme.name);
            final BuildContext? at = primaryFocus?.context;
            final RenderBox? box = at?.findRenderObject() as RenderBox?;
            final Rect? area = box == null || primaryFocus is FocusScopeNode
                ? null
                : box.localToGlobal(Offset.zero) & box.size;
            final Rect before = tester.getRect(find.text('Before'));
            if (area == null || area.top < before.bottom) {
              lost.add('${theme.name} ${primaryFocus?.debugLabel ?? ''} $area');
            }
          }
          expect(lost, isEmpty);
        },
      );
    }
  }
}
