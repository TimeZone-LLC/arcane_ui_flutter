import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/printed_arrows.dart';
import 'package:arcane_ui_flutter/src/look.dart' show NativeLook;
import 'package:arcane_ui_flutter/src/studio.dart' show isStudio;
import 'package:flutter/widgets.dart';

const String _package = 'packages/arcane_ui_flutter/';
const String _symbols = '${_package}ArcaneSymbols';

/// Families that ship with the adapter.
const Set<String> bundledFaces = <String>{
  'ArcaneCells',
  'ArcaneComic',
  'ArcaneMono',
  'ArcanePixel',
  'ArcanePixelMono',
  'ArcanePixelTitle',
  'Bangers',
  'Hack',
  'Hanken Grotesk',
  'Inter',
  'Source Serif 4',
  'Source Serif 4 Display',
  'Space Grotesk',
  'Space Mono',
  'Syne',
};

final Map<String, List<String>> _fallbacks = <String, List<String>>{
  for (final String family in bundledFaces)
    family: List<String>.unmodifiable(<String>[
      '$_package$family',
      _symbols,
      // A display or bitmap face covers little beyond its alphabet.
      ...switch (family) {
        'Inter' || 'Hack' => const <String>[],
        'ArcaneCells' ||
        'ArcaneMono' ||
        'ArcanePixelMono' ||
        'Space Mono' => const <String>['${_package}Hack'],
        'Source Serif 4 Display' => const <String>['${_package}Source Serif 4'],
        _ => const <String>['${_package}Inter'],
      },
    ]),
  for (final String family in <String>['monospace', 'Courier', 'Courier New'])
    family: const <String>['${_package}Hack', _symbols, 'monospace'],
};

/// Character art needs one advance for letters, blocks and Braille.
const List<String> artFallback = <String>[
  '${_package}ArcaneMono',
  'Hack',
  '${_package}Hack',
  'SFMono-Regular',
  'Consolas',
  'monospace',
];

/// Families to try when the host registered none called [family]: the bundled
/// copy, then signs such as arrows and stars that text faces leave out.
List<String>? faceFallback(String? family) =>
    family == null ? null : _fallbacks[family];

/// Hack hangs low in a tall line unless the space around it is shared evenly.
TextLeadingDistribution? faceLeading(String? family) =>
    family == 'Hack' ? TextLeadingDistribution.even : null;

/// A mark left at its default size takes the [size] its control asks for.
Widget fitGlyph(
  a.Widget icon,
  double? size,
  Widget Function(a.Widget) render,
) => size != null && icon is a.ArcaneGlyph && icon.size == a.IconSize.md
    ? LucideMark(icon, size: size)
    : render(icon);

bool _reversed(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl;

/// Mirrors a [mark] that points along the line on a right-to-left page.
Widget alongLine(BuildContext context, Widget mark) =>
    _reversed(context) ? Transform.flip(flipX: true, child: mark) : mark;

/// [label] with its printed arrows along the line of this page.
String labelAlongLine(BuildContext context, String label) =>
    _reversed(context) ? turnArrows(label) : label;

final RegExp _letter = RegExp(r'\p{L}', unicode: true);
final RegExp _rtlLetter = RegExp(
  r'[\p{Script=Arabic}\p{Script=Hebrew}\p{Script=Nko}\p{Script=Syriac}'
  r'\p{Script=Thaana}]',
  unicode: true,
);

/// The direction of the first letter in [words].
TextDirection wordDirection(String words) =>
    _rtlLetter.hasMatch(_letter.stringMatch(words) ?? '')
    ? TextDirection.rtl
    : TextDirection.ltr;

/// The side that [align] means on this page, for a line that runs in a
/// direction of its own.
TextAlign pageAlign(BuildContext context, TextAlign? align) => switch (align) {
  null ||
  TextAlign.start => _reversed(context) ? TextAlign.right : TextAlign.left,
  TextAlign.end => _reversed(context) ? TextAlign.left : TextAlign.right,
  _ => align,
};

/// Marks of the fields and months below grow with enlarged text.
class GrownMarks extends InheritedWidget {
  const GrownMarks({required super.child, super.key});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GrownMarks>() != null;

  @override
  bool updateShouldNotify(GrownMarks oldWidget) => false;
}

/// A catalogue icon set as text, or the drawing a theme has in its place.
/// Icons keep their size when text is enlarged, except below [GrownMarks] and
/// in Studio, where they stand for the line beside them.
class LucideMark extends StatelessWidget {
  const LucideMark(this.icon, {this.size = 16, this.color, super.key});
  final a.ArcaneGlyph icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final NativeLook look = NativeLook.from(context);
    final double side = isStudio(look.theme) || GrownMarks.of(context)
        ? MediaQuery.textScalerOf(context).scale(size)
        : size;
    final Widget mark = ExcludeSemantics(
      child:
          look.drawn(icon, side, color) ??
          Text(
            icon.character,
            textScaler: TextScaler.noScaling,
            style: markStyle(null).copyWith(fontSize: side, color: color),
          ),
    );
    return icon.turns(look.theme) ? alongLine(context, mark) : mark;
  }
}

/// Type of a catalogue icon, or of the character [cell] in its place.
TextStyle markStyle(String? cell) => TextStyle(
  fontFamily: cell == null
      ? 'packages/arcane_ui_flutter/ArcaneLucide'
      : 'ArcaneMono',
  fontFamilyFallback: cell == null ? null : faceFallback('ArcaneMono'),
  height: 1,
  letterSpacing: 0,
  fontWeight: FontWeight.normal,
  decoration: TextDecoration.none,
);
