import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// A 2D affine matrix `[a c e; b d f; 0 0 1]`, the same layout as SVG's
/// `matrix(a, b, c, d, e, f)`.
class Affine {
  const Affine(this.a, this.b, this.c, this.d, this.e, this.f);

  static const identity = Affine(1, 0, 0, 1, 0, 0);

  factory Affine.translate(double x, double y) => Affine(1, 0, 0, 1, x, y);

  factory Affine.scale(double x, [double? y]) => Affine(x, 0, 0, y ?? x, 0, 0);

  factory Affine.rotate(double degrees) {
    final r = degrees * math.pi / 180;
    final cs = math.cos(r);
    final sn = math.sin(r);
    return Affine(cs, sn, -sn, cs, 0, 0);
  }

  factory Affine.skew(double xDegrees, double yDegrees) => Affine(
        1,
        math.tan(yDegrees * math.pi / 180),
        math.tan(xDegrees * math.pi / 180),
        1,
        0,
        0,
      );

  final double a, b, c, d, e, f;

  bool get isIdentity => a == 1 && b == 0 && c == 0 && d == 1 && e == 0 && f == 0;

  double get determinant => a * d - b * c;

  /// `this` applied after [o]: maps a point through [o] first.
  Affine operator *(Affine o) => Affine(
        a * o.a + c * o.b,
        b * o.a + d * o.b,
        a * o.c + c * o.d,
        b * o.c + d * o.d,
        a * o.e + c * o.f + e,
        b * o.e + d * o.f + f,
      );

  Offset apply(Offset p) => Offset(a * p.dx + c * p.dy + e, b * p.dx + d * p.dy + f);

  /// Bounding box of [r]'s four transformed corners.
  Rect mapRect(Rect r) {
    if (isIdentity) return r;
    final p1 = apply(r.topLeft);
    final p2 = apply(r.topRight);
    final p3 = apply(r.bottomLeft);
    final p4 = apply(r.bottomRight);
    return Rect.fromLTRB(
      math.min(math.min(p1.dx, p2.dx), math.min(p3.dx, p4.dx)),
      math.min(math.min(p1.dy, p2.dy), math.min(p3.dy, p4.dy)),
      math.max(math.max(p1.dx, p2.dx), math.max(p3.dx, p4.dx)),
      math.max(math.max(p1.dy, p2.dy), math.max(p3.dy, p4.dy)),
    );
  }

  /// Column-major 4x4, as `Canvas.transform` expects.
  Float64List toMatrix4() =>
      Float64List.fromList([a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, e, f, 0, 1]);

  bool closeTo(Affine o, [double eps = 1e-6]) =>
      (a - o.a).abs() < eps &&
      (b - o.b).abs() < eps &&
      (c - o.c).abs() < eps &&
      (d - o.d).abs() < eps &&
      (e - o.e).abs() < eps &&
      (f - o.f).abs() < eps;

  @override
  bool operator ==(Object other) =>
      other is Affine &&
      a == other.a &&
      b == other.b &&
      c == other.c &&
      d == other.d &&
      e == other.e &&
      f == other.f;

  @override
  int get hashCode => Object.hash(a, b, c, d, e, f);

  @override
  String toString() => 'matrix($a, $b, $c, $d, $e, $f)';
}
