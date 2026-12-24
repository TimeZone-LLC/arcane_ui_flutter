import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// The place that holds a picture: a file of the site, an address or the
/// picture itself.
ImageProvider<Object>? pictureAt(String source) {
  final Uri? uri = Uri.tryParse(source);
  if (uri == null) return null;
  if (uri.isScheme('data')) {
    final UriData? data = uri.data;
    if (data == null || !data.mimeType.startsWith('image/')) return null;
    return MemoryImage(data.contentAsBytes());
  }
  if (uri.isScheme('http') || uri.isScheme('https'))
    return NetworkImage(source);
  if (uri.hasScheme) return null;
  final String path = uri.path;
  final List<String> parts = path
      .split('/')
      .where((String part) => part.isNotEmpty)
      .toList();
  return parts.isEmpty ? null : AssetImage(Uri.decodeFull(parts.join('/')));
}

/// Loads the pictures that fills name, and tells the boxes once they arrive.
class PictureShelf {
  PictureShelf._();

  static final Map<String, _Shelved> _pictures = <String, _Shelved>{};

  /// The picture at [source] if it is here. If not, [onReady] runs later.
  static ui.Image? find(String source, VoidCallback onReady) {
    final _Shelved shelved = _pictures[source] ??= _Shelved(source);
    if (shelved.image case final ui.Image image) return image;
    if (!shelved.failed) shelved.waiting.add(onReady);
    return null;
  }

  @visibleForTesting
  static void clear() => _pictures.clear();
}

class _Shelved {
  _Shelved(String source) {
    final ImageProvider<Object>? provider = pictureAt(source);
    if (provider == null) {
      failed = true;
      return;
    }
    provider
        .resolve(ImageConfiguration.empty)
        .addListener(
          ImageStreamListener(
            (ImageInfo info, bool synchronous) {
              image = info.image;
              final List<VoidCallback> ready = waiting.toList();
              waiting.clear();
              // A picture that is at hand answers in the middle of a frame.
              if (synchronous) {
                scheduleMicrotask(() => _tell(ready));
              } else {
                _tell(ready);
              }
            },
            onError: (Object error, StackTrace? stack) {
              failed = true;
              waiting.clear();
            },
          ),
        );
  }

  static void _tell(List<VoidCallback> ready) {
    for (final VoidCallback listener in ready) {
      listener();
    }
  }

  final Set<VoidCallback> waiting = <VoidCallback>{};
  ui.Image? image;
  bool failed = false;
}
