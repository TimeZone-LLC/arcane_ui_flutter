import 'dart:async';
import 'dart:convert';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One file of a family.
typedef Face = ({int weight, bool slanted});

/// The faces that the app ships. The engine thickens or slants a face where
/// the wanted one is missing, so text asks for one that is there.
abstract final class Faces {
  static final Map<String, List<Face>> _shipped = <String, List<Face>>{};
  static Future<void>? _loading;

  static bool isLoaded = false;

  /// Reads the list of faces once.
  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final Object? list = json.decode(
        await rootBundle.loadString('FontManifest.json'),
      );
      for (final Object? family in list! as List<Object?>) {
        if (family case <String, Object?>{
          'family': final String name,
          'fonts': final List<Object?> fonts,
        }) {
          _shipped[name] = await Future.wait(fonts.map(_faceOf));
        }
      }
    } on Object catch (error) {
      debugPrint('Text keeps the weights it asks for: $error');
    }
    isLoaded = true;
  }

  static Future<Face> _faceOf(Object? font) async {
    final Map<String, Object?> entry = font! as Map<String, Object?>;
    final bool slanted = entry['style'] == 'italic';
    if (entry['weight'] case final int weight) {
      return (weight: weight, slanted: slanted);
    }
    return faceIn(await rootBundle.load(entry['asset']! as String));
  }

  /// What the file of a font says about itself.
  @visibleForTesting
  static Face faceIn(ByteData file) {
    final int tables = file.getUint16(4);
    for (int entry = 12; entry < 12 + tables * 16; entry += 16) {
      if (file.getUint32(entry) != 0x4f532f32) continue;
      final int table = file.getUint32(entry + 8);
      return (
        weight: file.getUint16(table + 4),
        slanted: file.getUint16(table + 62).isOdd,
      );
    }
    return (weight: 400, slanted: false);
  }

  /// The face of the first shipped family in [families] that a browser takes
  /// for [weight].
  static Face pick(List<String> families, int weight, a.FontStyle slant) {
    final Face wanted = (weight: weight, slanted: slant != a.FontStyle.normal);
    for (final String family in families) {
      if (_shipped[family] case final List<Face> faces when faces.isNotEmpty) {
        return nearest(faces, wanted);
      }
    }
    return wanted;
  }

  @visibleForTesting
  static Face nearest(List<Face> faces, Face wanted) {
    final Iterable<Face> alike = faces.where(
      (Face face) => face.slanted == wanted.slanted,
    );
    final int weight = wanted.weight;
    // The sides to look at in turn. Up to 500 is still a normal weight.
    int far(Face face) {
      final int over = face.weight - weight;
      if (over == 0) return 0;
      if (weight >= 400 && weight <= 500) {
        if (over > 0 && face.weight <= 500) return over;
        return over < 0 ? 1000 - over : 2000 + over;
      }
      final bool isFirst = weight < 400 ? over < 0 : over > 0;
      return isFirst ? over.abs() : 1000 + over.abs();
    }

    return (alike.isEmpty ? faces : alike).reduce(
      (Face one, Face other) => far(other) < far(one) ? other : one,
    );
  }
}
