import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../core/contour.dart';
import '../core/geometry.dart';
import '../core/math.dart';

const Rect plushView =
    Rect.fromLTWH(-halfViewBox, -halfViewBox, viewBoxSize, viewBoxSize);

final Paint _imagePaint = Paint()..filterQuality = FilterQuality.medium;

/// Draw a body texture over the whole view.
void paintBodyImage(Canvas canvas, ui.Image image, [Paint? paint]) {
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    plushView,
    paint ?? _imagePaint,
  );
}

// ---------------------------------------------------------------------------
// Warp: sample both textures at the same fractional distance from their radial
// outline, like upstream's WebGL shader, using textured triangle meshes.

const int _segments = 128;
const List<double> _rings = [
  0, 0.15, 0.3, 0.45, 0.6, 0.72, 0.84, 0.92, 1.0, 1.08, 1.18, 1.32, 1.5, //
  1.8, 2.2, 2.7, 3.4,
];

Uint16List? _indices;

Uint16List _meshIndices() => _indices ??= () {
      final out = <int>[];
      final cols = _segments + 1;
      for (var i = 0; i < _rings.length - 1; i++) {
        for (var j = 0; j < _segments; j++) {
          final a = i * cols + j;
          final b = a + 1;
          final c = a + cols;
          final d = c + 1;
          out.addAll([a, b, c, b, d, c]);
        }
      }
      return Uint16List.fromList(out);
    }();

void paintWarp(Canvas canvas, ui.Image before, ui.Image after, List<double> ra,
    List<double> rb, double blend) {
  final cols = _segments + 1;
  final n = _rings.length * cols;
  final pos = Float32List(n * 2);
  final ta = Float32List(n * 2);
  final tb = Float32List(n * 2);
  final sa = before.width / viewBoxSize;
  final sah = before.height / viewBoxSize;
  final sb = after.width / viewBoxSize;
  final sbh = after.height / viewBoxSize;
  for (var j = 0; j < cols; j++) {
    final angle = (j / _segments) * tau;
    final c = math.cos(angle);
    final s = math.sin(angle);
    final a = radiusAtAngle(ra, angle);
    final b = radiusAtAngle(rb, angle);
    final r = lerp(a, b, blend);
    for (var i = 0; i < _rings.length; i++) {
      final k = (i * cols + j) * 2;
      final d = _rings[i] * r * bodyRadius;
      final da = _rings[i] * a * bodyRadius;
      final db = _rings[i] * b * bodyRadius;
      pos[k] = c * d;
      pos[k + 1] = s * d;
      ta[k] = (c * da + halfViewBox) * sa;
      ta[k + 1] = (s * da + halfViewBox) * sah;
      tb[k] = (c * db + halfViewBox) * sb;
      tb[k + 1] = (s * db + halfViewBox) * sbh;
    }
  }
  final indices = _meshIndices();

  void mesh(ui.Image image, Float32List uv, double alpha, BlendMode mode) {
    final vertices = ui.Vertices.raw(ui.VertexMode.triangles, pos,
        textureCoordinates: uv, indices: indices);
    final shader = ImageShader(
        image, TileMode.decal, TileMode.decal, Matrix4.identity().storage,
        filterQuality: FilterQuality.medium);
    canvas.saveLayer(
        plushView,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, alpha)
          ..blendMode = mode);
    canvas.drawVertices(vertices, BlendMode.srcOver, Paint()..shader = shader);
    canvas.restore();
    vertices.dispose();
  }

  canvas.saveLayer(plushView, Paint());
  mesh(before, ta, 1 - blend, BlendMode.srcOver);
  mesh(after, tb, blend, BlendMode.plus);
  canvas.restore();
}

// ---------------------------------------------------------------------------
// Dissolve: a fixed noise field whose threshold reveals the new body.

const double _band = 0.12;
const int _noiseSize = 256;
ui.Image? _noise;
Future<ui.Image>? _noiseFuture;

/// The dissolve noise field, or `null` until it is generated.
ui.Image? dissolveNoise() {
  if (_noise != null) return _noise;
  _noiseFuture ??= _makeNoise().then((img) => _noise = img);
  return null;
}

// Gradient noise summed over four octaves, scaled like feTurbulence with
// baseFrequency 0.05 over the 316-unit view.
Future<ui.Image> _makeNoise() {
  final rng = createRng(7);
  final perm = List<int>.generate(256, (i) => i);
  for (var i = 255; i > 0; i--) {
    final j = (rng() * (i + 1)).floor();
    final t = perm[i];
    perm[i] = perm[j];
    perm[j] = t;
  }
  final grads = [
    for (var i = 0; i < 256; i++)
      (math.cos(perm[i] / 256 * tau), math.sin(perm[i] / 256 * tau)),
  ];
  double fade(double t) => t * t * t * (t * (t * 6 - 15) + 10);
  double noise(double x, double y, int period) {
    final xi = x.floor();
    final yi = y.floor();
    final xf = x - xi;
    final yf = y - yi;
    double dot(int ix, int iy, double dx, double dy) {
      final h = perm[(perm[ix % period % 256] + iy % period) % 256];
      final g = grads[h];
      return g.$1 * dx + g.$2 * dy;
    }

    final u = fade(xf);
    final v = fade(yf);
    final n00 = dot(xi, yi, xf, yf);
    final n10 = dot(xi + 1, yi, xf - 1, yf);
    final n01 = dot(xi, yi + 1, xf, yf - 1);
    final n11 = dot(xi + 1, yi + 1, xf - 1, yf - 1);
    return lerp(lerp(n00, n10, u), lerp(n01, n11, u), v);
  }

  const cells = 16; // ~0.05 cycles per view unit across 316 units.
  final px = Uint8List(_noiseSize * _noiseSize * 4);
  for (var y = 0; y < _noiseSize; y++) {
    for (var x = 0; x < _noiseSize; x++) {
      var sum = 0.0;
      var amp = 1.0;
      var freq = 1;
      for (var o = 0; o < 4; o++) {
        sum += amp *
            noise(x / _noiseSize * cells * freq, y / _noiseSize * cells * freq,
                cells * freq);
        amp /= 2;
        freq *= 2;
      }
      final v = (clamp(sum * 0.5 + 0.5) * 255).round();
      final k = (y * _noiseSize + x) * 4;
      px[k] = v;
      px[k + 1] = v;
      px[k + 2] = v;
      px[k + 3] = 255;
    }
  }
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
      px, _noiseSize, _noiseSize, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

void paintDissolve(
    Canvas canvas, ui.Image before, ui.Image after, double blend) {
  final noise = dissolveNoise();
  if (noise == null) {
    // Crossfade until the noise field is ready.
    paintBodyImage(
        canvas, before, Paint()..color = Color.fromRGBO(0, 0, 0, 1 - blend));
    paintBodyImage(
        canvas, after, Paint()..color = Color.fromRGBO(0, 0, 0, blend));
    return;
  }
  const slope = -1 / (0.4 * _band);
  final origin = (blend * (1 + _band) + 0.75) / _band;

  void layer(ui.Image image, bool inverse) {
    final k = inverse ? -slope : slope;
    final b = inverse ? 1 - origin : origin;
    canvas.saveLayer(plushView, Paint());
    paintBodyImage(canvas, image);
    paintBodyImage(
      canvas,
      noise,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..filterQuality = FilterQuality.low
        ..colorFilter = ColorFilter.matrix([
          0, 0, 0, 0, 0, //
          0, 0, 0, 0, 0, //
          0, 0, 0, 0, 0, //
          k, 0, 0, 0, b * 255,
        ]),
    );
    canvas.restore();
  }

  layer(before, true);
  layer(after, false);
}
