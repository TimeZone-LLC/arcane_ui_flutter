import 'dart:io';

import 'package:flutter/services.dart';

/// Register every bundled face. The test engine answers an unknown family
/// with solid squares instead of trying the next one, so each face is also
/// registered under the plain name that the themes ask for first.
Future<void> loadThemeFonts() async {
  final RegExp entry = RegExp(r'family: (.+)|asset: (\S+)');
  final List<FontLoader> loaders = <FontLoader>[];
  List<FontLoader> family = const <FontLoader>[];
  for (final RegExpMatch match in entry.allMatches(
    File('pubspec.yaml').readAsStringSync(),
  )) {
    if (match[1] case final String name) {
      family = <FontLoader>[
        FontLoader(name),
        FontLoader('packages/arcane_ui_flutter/$name'),
      ];
      loaders.addAll(family);
    } else {
      final Future<ByteData> face = File(match[2]!)
          .readAsBytes()
          .then(ByteData.sublistView);
      for (final FontLoader loader in family) {
        loader.addFont(face);
      }
    }
  }
  await Future.wait(<Future<void>>[
    for (final FontLoader loader in loaders) loader.load(),
  ]);
}
