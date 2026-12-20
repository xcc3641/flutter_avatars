import 'dart:math' as math;

/// A full turn in radians.
const double tau = math.pi * 2;

/// Clamp [v] to the closed range [lo, hi].
double clamp(double v, [double lo = 0, double hi = 1]) =>
    v < lo ? lo : (v > hi ? hi : v);

/// Linear interpolation from [a] at 0 to [b] at 1.
double lerp(double a, double b, double t) => a + (b - a) * t;

/// Cubic ease-out.
double easeOutCubic(double t) => 1 - math.pow(1 - t, 3).toDouble();

/// Cubic ease-in-out.
double easeInOutCubic(double t) => t < 0.5
    ? 4 * math.pow(t, 3).toDouble()
    : 1 - math.pow(-2 * t + 2, 3).toDouble() / 2;

/// Quintic ease-out.
double easeOutQuint(double t) => 1 - math.pow(1 - t, 5).toDouble();

/// Smooth periodic noise built from three harmonics.
double loopNoise(double t, double period, [double seed = 0]) {
  final p = (t / period) * tau;
  return 0.55 * math.sin(p + seed) +
      0.3 * math.sin(2 * p + seed * 1.7 + 1.1) +
      0.15 * math.sin(3 * p + seed * 2.3 + 2.4);
}

// 32-bit multiply that stays exact when ints are JavaScript doubles.
int _imul(int a, int b) {
  final ah = (a >> 16) & 0xffff;
  final al = a & 0xffff;
  final bh = (b >> 16) & 0xffff;
  final bl = b & 0xffff;
  return (al * bl + (((ah * bl + al * bh) & 0xffff) << 16)) & 0xffffffff;
}

/// Mulberry32, bit-for-bit identical to the upstream `createRng`.
double Function() createRng(int seed) {
  var a = seed & 0xffffffff;
  return () {
    a = (a + 0x6d2b79f5) & 0xffffffff;
    var t = _imul(a ^ (a >> 15), 1 | a);
    t = ((t + _imul(t ^ (t >> 7), 61 | t)) & 0xffffffff) ^ t;
    return ((t ^ (t >> 14)) & 0xffffffff) / 4294967296;
  };
}

/// `Math.round` from JavaScript: halves round towards positive infinity.
double jsRound(double v) => (v + 0.5).floorToDouble();

/// Round to two decimals, like upstream `r2`.
double r2(double v) => jsRound(v * 100) / 100;

/// Round to four decimals, like upstream `r4`.
double r4(double v) => jsRound(v * 10000) / 10000;

/// Format a number the way JavaScript's `String(number)` does for the ranges
/// used in SVG path data.
String jsNum(double v) {
  if (v == 0) return '0';
  if (v == v.truncateToDouble() && v.abs() < 1e21) {
    return v.toInt().toString();
  }
  return v.toString();
}
