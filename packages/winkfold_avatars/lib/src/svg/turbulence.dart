import 'dart:math' as math;
import 'dart:typed_data';

const _bSize = 0x100;
const _bm = 0xff;
const _perlinN = 0x1000;
const _randM = 2147483647;
const _randA = 16807;
const _randQ = 127773;
const _randR = 2836;

/// `feTurbulence`, ported from the reference implementation in the
/// SVG 1.1 / Filter Effects specification.
class Turbulence {
  Turbulence(int seed) {
    var s = _setupSeed(seed);
    for (var k = 0; k < 4; k++) {
      for (var i = 0; i < _bSize; i++) {
        _lattice[i] = i;
        for (var j = 0; j < 2; j++) {
          s = _random(s);
          _gradient[k][i * 2 + j] = ((s % (_bSize + _bSize)) - _bSize) / _bSize;
        }
        final gx = _gradient[k][i * 2], gy = _gradient[k][i * 2 + 1];
        final len = math.sqrt(gx * gx + gy * gy);
        _gradient[k][i * 2] = gx / len;
        _gradient[k][i * 2 + 1] = gy / len;
      }
    }
    for (var i = _bSize - 1; i > 0; i--) {
      final k = _lattice[i];
      s = _random(s);
      final j = s % _bSize;
      _lattice[i] = _lattice[j];
      _lattice[j] = k;
    }
    for (var i = 0; i < _bSize + 2; i++) {
      _lattice[_bSize + i] = _lattice[i];
      for (var k = 0; k < 4; k++) {
        _gradient[k][(_bSize + i) * 2] = _gradient[k][i * 2];
        _gradient[k][(_bSize + i) * 2 + 1] = _gradient[k][i * 2 + 1];
      }
    }
  }

  final _lattice = Int32List(_bSize + _bSize + 2);
  final _gradient = List.generate(4, (_) => Float64List((_bSize + _bSize + 2) * 2));

  static int _setupSeed(int seed) {
    var s = seed;
    if (s <= 0) s = -(s % (_randM - 1)) + 1;
    if (s > _randM - 1) s = _randM - 1;
    return s;
  }

  static int _random(int seed) {
    var result = _randA * (seed % _randQ) - _randR * (seed ~/ _randQ);
    if (result <= 0) result += _randM;
    return result;
  }

  static double _sCurve(double t) => t * t * (3.0 - 2.0 * t);

  static double _lerp(double t, double a, double b) => a + t * (b - a);

  double _noise2(int channel, double vx, double vy, _Stitch? stitch) {
    var t = vx + _perlinN;
    // Lattice indices stay unmasked until stitching has wrapped them, as in
    // Skia/Chrome (the spec's sample code masks first, disabling stitching).
    var bx0 = t.toInt();
    var bx1 = bx0 + 1;
    final rx0 = t - t.toInt();
    final rx1 = rx0 - 1.0;
    t = vy + _perlinN;
    var by0 = t.toInt();
    var by1 = by0 + 1;
    final ry0 = t - t.toInt();
    final ry1 = ry0 - 1.0;
    if (stitch != null) {
      if (bx0 >= stitch.wrapX) bx0 -= stitch.width;
      if (bx1 >= stitch.wrapX) bx1 -= stitch.width;
      if (by0 >= stitch.wrapY) by0 -= stitch.height;
      if (by1 >= stitch.wrapY) by1 -= stitch.height;
    }
    bx0 &= _bm;
    bx1 &= _bm;
    by0 &= _bm;
    by1 &= _bm;
    final i = _lattice[bx0];
    final j = _lattice[bx1];
    final b00 = _lattice[i + by0];
    final b10 = _lattice[j + by0];
    final b01 = _lattice[i + by1];
    final b11 = _lattice[j + by1];
    final sx = _sCurve(rx0);
    final sy = _sCurve(ry0);
    final g = _gradient[channel];
    var u = rx0 * g[b00 * 2] + ry0 * g[b00 * 2 + 1];
    var v = rx1 * g[b10 * 2] + ry0 * g[b10 * 2 + 1];
    final a = _lerp(sx, u, v);
    u = rx0 * g[b01 * 2] + ry1 * g[b01 * 2 + 1];
    v = rx1 * g[b11 * 2] + ry1 * g[b11 * 2 + 1];
    final b = _lerp(sx, u, v);
    return _lerp(sy, a, b);
  }

  /// Raw turbulence sum at [x], [y] (user space) for one color channel.
  double turbulence(
    int channel,
    double x,
    double y, {
    required double baseFrequencyX,
    required double baseFrequencyY,
    required int octaves,
    required bool fractalSum,
    Rect4? stitchTile,
  }) {
    var fx = baseFrequencyX, fy = baseFrequencyY;
    _Stitch? stitch;
    if (stitchTile != null) {
      if (fx != 0) {
        final lo = (stitchTile.width * fx).floorToDouble() / stitchTile.width;
        final hi = (stitchTile.width * fx).ceilToDouble() / stitchTile.width;
        fx = fx / lo < hi / fx ? lo : hi;
      }
      if (fy != 0) {
        final lo = (stitchTile.height * fy).floorToDouble() / stitchTile.height;
        final hi = (stitchTile.height * fy).ceilToDouble() / stitchTile.height;
        fy = fy / lo < hi / fy ? lo : hi;
      }
      final w = (stitchTile.width * fx + 0.5).toInt();
      final h = (stitchTile.height * fy + 0.5).toInt();
      stitch = _Stitch(
        width: w,
        height: h,
        wrapX: (stitchTile.x * fx + _perlinN + w).toInt(),
        wrapY: (stitchTile.y * fy + _perlinN + h).toInt(),
      );
    }
    var sum = 0.0;
    var vx = x * fx, vy = y * fy;
    var ratio = 1.0;
    for (var o = 0; o < octaves; o++) {
      final n = _noise2(channel, vx, vy, stitch);
      sum += fractalSum ? n / ratio : n.abs() / ratio;
      vx *= 2;
      vy *= 2;
      ratio *= 2;
      if (stitch != null) {
        stitch = _Stitch(
          width: stitch.width * 2,
          height: stitch.height * 2,
          wrapX: 2 * stitch.wrapX - _perlinN,
          wrapY: 2 * stitch.wrapY - _perlinN,
        );
      }
    }
    return sum;
  }

  /// Channel value in 0..1 as the filter outputs it (before premultiply).
  double channelValue(
    int channel,
    double x,
    double y, {
    required double baseFrequencyX,
    required double baseFrequencyY,
    required int octaves,
    required bool fractalNoise,
    Rect4? stitchTile,
  }) {
    final t = turbulence(
      channel,
      x,
      y,
      baseFrequencyX: baseFrequencyX,
      baseFrequencyY: baseFrequencyY,
      octaves: octaves,
      fractalSum: fractalNoise,
      stitchTile: stitchTile,
    );
    final v = fractalNoise ? (t * 255 + 255) / 2 / 255 : t;
    return v < 0 ? 0 : (v > 1 ? 1 : v);
  }
}

class _Stitch {
  const _Stitch({required this.width, required this.height, required this.wrapX, required this.wrapY});

  final int width, height, wrapX, wrapY;
}

/// A plain rectangle, kept free of dart:ui so the math is testable anywhere.
class Rect4 {
  const Rect4(this.x, this.y, this.width, this.height);

  final double x, y, width, height;
}
