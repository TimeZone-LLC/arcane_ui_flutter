import 'package:arcane_ui/arcane_ui.dart' as a;

/// Which of the two pieces of a box it is. The first one stands before its
/// children, the last one behind them.
enum PieceSide {
  before,
  after;

  a.BoxPiece? of(a.BoxStyle style) => switch (this) {
    before => style.before,
    after => style.after,
  };
}

/// What the styles of a box say about one of its pieces.
class PieceLook {
  const PieceLook._(this._texts, this.layers);

  factory PieceLook.of(List<a.BoxLayer> layers, PieceSide side) {
    final List<(a.BoxWhen?, String?)> texts = <(a.BoxWhen?, String?)>[];
    final List<a.BoxLayer> own = <a.BoxLayer>[];
    for (final a.BoxLayer layer in layers) {
      final a.BoxPiece? piece = side.of(layer.style);
      if (piece == null) continue;
      texts.add((layer.when, piece.text));
      for (final a.BoxLayer inner in a.layersOf(<a.BoxStyle>[piece.style])) {
        own.add((when: _both(layer.when, inner.when), style: inner.style));
      }
    }
    return PieceLook._(texts, own);
  }

  final List<(a.BoxWhen?, String?)> _texts;

  /// The changes of the piece and of its box in one list.
  final List<a.BoxLayer> layers;

  /// The text of the piece, or null while no style gives the box one.
  String? textWhere(bool Function(a.BoxWhen when) holds) {
    String? found;
    for (final (a.BoxWhen? asked, String? text) in _texts) {
      if (asked == null || holds(asked)) found = text ?? found ?? '';
    }
    return found;
  }

  static a.BoxWhen? _both(a.BoxWhen? one, a.BoxWhen? other) =>
      one != null && other != null
      ? a.BoxWhen.all(<a.BoxWhen>[one, other])
      : one ?? other;

  /// Whether any of [styles] says something about the piece on that [side].
  static bool isIn(List<a.BoxStyle> styles, PieceSide side) => styles.any(
    (a.BoxStyle style) =>
        side.of(style) != null ||
        style.on.any(
          (a.BoxOn change) => isIn(<a.BoxStyle>[change.style], side),
        ),
  );
}
