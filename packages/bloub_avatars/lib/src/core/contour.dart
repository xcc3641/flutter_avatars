import 'dart:math' as math;

import 'math.dart';
import 'profiles.dart';

/// A mutable 2D point.
class Vec2 {
  Vec2(this.x, this.y);

  double x;
  double y;

  @override
  String toString() => 'Vec2($x, $y)';
}

/// Radial body outline with a transform. Equal angular spacing lets shapes
/// blend sample by sample.
class Silhouette {
  const Silhouette({
    required this.radii,
    this.rot = 0,
    this.cx = 0,
    this.cy = 0,
    this.sx = 1,
    this.sy = 1,
  });

  /// Distances from the center in body units, clockwise from the positive
  /// x-axis.
  final List<double> radii;

  /// Rotation in radians.
  final double rot;

  /// Horizontal center in body units.
  final double cx;

  /// Vertical center in body units.
  final double cy;

  /// Horizontal scale factor.
  final double sx;

  /// Vertical scale factor.
  final double sy;

  Silhouette copyWith({
    List<double>? radii,
    double? rot,
    double? cx,
    double? cy,
    double? sx,
    double? sy,
  }) =>
      Silhouette(
        radii: radii ?? this.radii,
        rot: rot ?? this.rot,
        cx: cx ?? this.cx,
        cy: cy ?? this.cy,
        sx: sx ?? this.sx,
        sy: sy ?? this.sy,
      );
}

final List<double> _angles =
    List.generate(profileSamples, (i) => (i / profileSamples) * tau);
final List<double> _cos = _angles.map(math.cos).toList();
final List<double> _sin = _angles.map(math.sin).toList();

/// Sample angles shared by every profile.
List<double> get profileAngles => _angles;

/// Silhouette from a measured profile.
Silhouette silhouetteOf(List<double> profile,
        {double rot = 0, double cx = 0, double cy = 0}) =>
    Silhouette(radii: List.of(profile), rot: rot, cx: cx, cy: cy);

/// Circular silhouette.
Silhouette circle(double radius,
        {double rot = 0, double cx = 0, double cy = 0}) =>
    Silhouette(
      radii: List.filled(profileSamples, radius),
      rot: rot,
      cx: cx,
      cy: cy,
    );

Silhouette blendSilhouette(
    Silhouette a, Silhouette b, double t, double turnOffset) {
  return Silhouette(
    radii: List.generate(
        profileSamples, (i) => lerp(_at(a.radii, i), _at(b.radii, i), t)),
    rot: lerp(a.rot, b.rot + turnOffset, t),
    cx: lerp(a.cx, b.cx, t),
    cy: lerp(a.cy, b.cy, t),
    sx: lerp(a.sx, b.sx, t),
    sy: lerp(a.sy, b.sy, t),
  );
}

double _at(List<double> r, int i) => i < r.length ? r[i] : 1;

/// Project a silhouette to points in output units, reusing [out].
List<Vec2> toPoints(Silhouette s, double scale, [List<Vec2>? out]) {
  out ??= <Vec2>[];
  final cr = math.cos(s.rot);
  final sr = math.sin(s.rot);
  for (var i = 0; i < profileSamples; i++) {
    final r = _at(s.radii, i);
    final x = r * _cos[i];
    final y = r * _sin[i];
    final rx = x * cr - y * sr;
    final ry = x * sr + y * cr;
    final px = (rx * s.sx + s.cx) * scale;
    final py = (ry * s.sy + s.cy) * scale;
    if (i < out.length) {
      out[i]
        ..x = px
        ..y = py;
    } else {
      out.add(Vec2(px, py));
    }
  }
  if (out.length > profileSamples) out.length = profileSamples;
  return out;
}

/// One cubic segment of a closed Catmull-Rom outline.
typedef Cubic = ({
  double c1x,
  double c1y,
  double c2x,
  double c2y,
  double x,
  double y
});

/// Cubic Bezier segments through [pts], matching upstream `closedPath`.
List<Cubic> closedCubics(List<Vec2> pts, [double tension = 1 / 6]) {
  final n = pts.length;
  if (n < 3) return const [];
  return List.generate(n, (i) {
    final p0 = pts[(i - 1 + n) % n];
    final p1 = pts[i];
    final p2 = pts[(i + 1) % n];
    final p3 = pts[(i + 2) % n];
    return (
      c1x: p1.x + (p2.x - p0.x) * tension,
      c1y: p1.y + (p2.y - p0.y) * tension,
      c2x: p2.x - (p3.x - p1.x) * tension,
      c2y: p2.y - (p3.y - p1.y) * tension,
      x: p2.x,
      y: p2.y,
    );
  });
}

/// SVG path data identical to upstream `closedPath`.
String closedPath(List<Vec2> pts, [double tension = 1 / 6]) {
  if (pts.length < 3) return '';
  final b = StringBuffer('M${jsNum(r2(pts[0].x))} ${jsNum(r2(pts[0].y))}');
  for (final c in closedCubics(pts, tension)) {
    b.write('C${jsNum(r2(c.c1x))} ${jsNum(r2(c.c1y))} '
        '${jsNum(r2(c.c2x))} ${jsNum(r2(c.c2y))} '
        '${jsNum(r2(c.x))} ${jsNum(r2(c.y))}');
  }
  b.write('Z');
  return b.toString();
}

List<double> profileFromPolygon(List<Vec2> poly, double cx, double cy) {
  final radii = List<double>.filled(profileSamples, 0);
  final n = poly.length;
  for (var k = 0; k < profileSamples; k++) {
    final dx = _cos[k];
    final dy = _sin[k];
    var best = 0.0;
    for (var i = 0; i < n; i++) {
      final a = poly[i];
      final b = poly[(i + 1) % n];
      final ex = b.x - a.x;
      final ey = b.y - a.y;
      final den = dx * ey - dy * ex;
      if (den.abs() < 1e-9) continue;
      final px = a.x - cx;
      final py = a.y - cy;
      final t = (px * ey - py * ex) / den;
      final u = (px * dy - py * dx) / den;
      if (t > best && u >= 0 && u <= 1) best = t;
    }
    radii[k] = best;
  }
  return radii;
}

List<Vec2> hullOfCircles(
    double x1, double y1, double r1, double x2, double y2, double r2v,
    [int steps = 96]) {
  final dx = x2 - x1;
  final dy = y2 - y1;
  var dist = math.sqrt(dx * dx + dy * dy);
  if (dist == 0) dist = 1e-6;
  final base = math.atan2(dy, dx);
  final spread = math.acos(math.max(-1, math.min(1, (r1 - r2v) / dist)));
  final pts = <Vec2>[];
  final half = steps / 2;
  for (var i = 0; i <= half; i++) {
    final a = base + spread + ((tau - 2 * spread) * i) / half;
    pts.add(Vec2(x1 + math.cos(a) * r1, y1 + math.sin(a) * r1));
  }
  for (var i = 0; i <= half; i++) {
    final a = base - spread + (2 * spread * i) / half;
    pts.add(Vec2(x2 + math.cos(a) * r2v, y2 + math.sin(a) * r2v));
  }
  return pts;
}

/// Radius of a sampled profile at [angle] radians, interpolating linearly.
double radiusAtAngle(List<double> radii, double angle) {
  final n = radii.length;
  final t = ((((angle / tau) % 1) + 1) % 1) * n;
  final i = t.floor();
  return lerp(radii[i % n], radii[(i + 1) % n], t - i);
}

List<double> superellipseProfile(double n, [double sx = 1, double sy = 1]) {
  return List.generate(profileSamples, (i) {
    final c = math.pow((_cos[i] / sx).abs(), n);
    final s = math.pow((_sin[i] / sy).abs(), n);
    return math.pow(c + s, -1 / n).toDouble();
  });
}

typedef CircleSpec = ({double x, double y, double r});

List<double> unionOfCirclesProfile(List<CircleSpec> circles) {
  final out = List<double>.filled(profileSamples, 0);
  for (var i = 0; i < profileSamples; i++) {
    final dx = _cos[i];
    final dy = _sin[i];
    var best = 0.0;
    for (final c in circles) {
      final b = dx * c.x + dy * c.y;
      final disc = b * b - (c.x * c.x + c.y * c.y - c.r * c.r);
      if (disc < 0) continue;
      final t = b + math.sqrt(disc);
      if (t > best) best = t;
    }
    out[i] = best;
  }
  return out;
}

List<Vec2> _roundedPolygon(List<Vec2> verts, double rc, [int arcSteps = 10]) {
  final n = verts.length;
  final out = <Vec2>[];
  double normal(Vec2 a, Vec2 b) {
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    var len = math.sqrt(dx * dx + dy * dy);
    if (len == 0) len = 1;
    return math.atan2(-dx / len, dy / len);
  }

  for (var i = 0; i < n; i++) {
    final prev = verts[(i - 1 + n) % n];
    final cur = verts[i];
    final next = verts[(i + 1) % n];
    final a0 = normal(prev, cur);
    final a1 = normal(cur, next);
    var d = a1 - a0;
    while (d > math.pi) {
      d -= tau;
    }
    while (d < -math.pi) {
      d += tau;
    }
    for (var k = 0; k <= arcSteps; k++) {
      final a = a0 + (d * k) / arcSteps;
      out.add(Vec2(cur.x + math.cos(a) * rc, cur.y + math.sin(a) * rc));
    }
  }
  return out;
}

List<double> regularPolygonProfile(int sides, double radius, double rc,
    [double rotationDeg = 0]) {
  final rot = (rotationDeg * math.pi) / 180;
  final verts = List.generate(sides, (i) {
    final a = rot + (i / sides) * tau;
    return Vec2(math.cos(a) * (radius - rc), math.sin(a) * (radius - rc));
  });
  return profileFromPolygon(_roundedPolygon(verts, rc), 0, 0);
}

/// SVG path data identical to upstream `polyPath`.
String polyPath(List<Vec2> pts, [double scale = 1]) {
  if (pts.length < 3) return '';
  final b = StringBuffer();
  for (var i = 0; i < pts.length; i++) {
    b.write('${i == 0 ? 'M' : 'L'}${jsNum(r2(pts[i].x * scale))} '
        '${jsNum(r2(pts[i].y * scale))}');
  }
  b.write('Z');
  return b.toString();
}
