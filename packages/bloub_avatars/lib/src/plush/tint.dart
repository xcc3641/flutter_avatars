import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../core/math.dart';

// Median brightness of the neutral body assets.
const double grayMidpoint = 0.55;
const double _gamma = 0.6;
const double _sheen = 0.08;

double _lin(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _srgb(double c) => c <= 0.0031308
    ? c * 12.92
    : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;

/// Colour lookup table for a grayscale plush texture: 256 RGB triples.
/// Midtones approximate [rgb] (0xRRGGBB).
Uint8List tintRamp(int rgb, {double gamma = _gamma, double sheen = _sheen}) {
  final ink = [(rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255]
      .map((c) => _lin(c / 255))
      .toList();
  final mid = _lin(grayMidpoint);
  final out = Uint8List(256 * 3);
  for (var g = 0; g < 256; g++) {
    final l = _lin(g / 255);
    final k = math.pow(l / mid, gamma);
    final highlight = sheen *
        math.pow(math.max(0, (g / 255 - grayMidpoint) / (1 - grayMidpoint)), 2);
    for (var c = 0; c < 3; c++) {
      final v = math.min(1.0, ink[c] * k);
      out[g * 3 + c] =
          jsRound(_srgb(v + (1 - v) * highlight) * 255).clamp(0, 255).toInt();
    }
  }
  return out;
}

/// Recolour a grayscale texture with [tintRamp], keeping its alpha.
Future<ui.Image> tintImage(ui.Image source, int rgb) async {
  final data =
      await source.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  if (data == null) throw StateError('plush: unable to read texture');
  final px = data.buffer.asUint8List();
  final ramp = tintRamp(rgb);
  // Raw pixel images are premultiplied, so scale the tinted colour by alpha.
  for (var i = 0; i < px.length; i += 4) {
    final g = px[i] * 3;
    final a = px[i + 3];
    px[i] = (ramp[g] * a + 127) ~/ 255;
    px[i + 1] = (ramp[g + 1] * a + 127) ~/ 255;
    px[i + 2] = (ramp[g + 2] * a + 127) ~/ 255;
  }
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(px, source.width, source.height,
      ui.PixelFormat.rgba8888, completer.complete);
  return completer.future;
}
