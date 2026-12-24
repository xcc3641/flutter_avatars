import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'tint.dart';

/// Loads and caches the bundled plush textures.
class PlushAssets {
  PlushAssets._();

  static const String _prefix = 'packages/bloub_avatars/assets/plush/';
  static final Map<String, Future<ui.Image>> _pending = {};
  static final Map<String, ui.Image> _ready = {};

  // Colour pickers can generate many unique tints during a single drag.
  static const int _maxTints = 32;
  static final LinkedHashMap<String, Future<ui.Image>> _tintPending =
      LinkedHashMap();
  static final Map<String, ui.Image> _tintReady = {};

  /// A loaded texture, or `null` while it is loading.
  static ui.Image? peek(String file) => _ready[file];

  /// Load a texture by file name, such as `nexo-body.webp`.
  static Future<ui.Image> load(String file) {
    final cached = _pending[file];
    if (cached != null) return cached;
    final future = () async {
      final data = await rootBundle.load('$_prefix$file');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      _ready[file] = frame.image;
      return frame.image;
    }();
    _pending[file] = future;
    unawaited(future.then<void>((_) {}, onError: (Object _) {
      if (identical(_pending[file], future)) _pending.remove(file);
    }));
    return future;
  }

  static String _tintKey(String file, int rgb) => '$rgb $file';

  /// A tinted texture, or `null` while it is being produced.
  static ui.Image? peekTinted(String file, int rgb) =>
      _tintReady[_tintKey(file, rgb)];

  /// Recolour a grayscale texture. Failed requests can retry.
  static Future<ui.Image> tinted(String file, int rgb) {
    final key = _tintKey(file, rgb);
    final cached = _tintPending[key];
    if (cached != null) return cached;
    final future = load(file).then((img) async {
      final out = await tintImage(img, rgb);
      if (_tintPending.containsKey(key)) _tintReady[key] = out;
      return out;
    });
    unawaited(future.then<void>((_) {}, onError: (Object _) {
      if (identical(_tintPending[key], future)) _tintPending.remove(key);
    }));
    if (_tintPending.length >= _maxTints) {
      final oldest = _tintPending.keys.first;
      _tintPending.remove(oldest);
      _tintReady.remove(oldest);
    }
    _tintPending[key] = future;
    return future;
  }
}
