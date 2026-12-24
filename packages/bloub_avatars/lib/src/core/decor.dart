import 'dart:math' as math;

import 'contour.dart';
import 'math.dart';

/// A particle in body units for a pose or view units for a frame.
class DotRender {
  const DotRender({
    required this.x,
    required this.y,
    required this.r,
    required this.opacity,
    this.depth,
    this.shape,
    this.rot,
  });

  /// Horizontal center.
  final double x;

  /// Vertical center.
  final double y;

  /// Radius.
  final double r;

  /// Opacity from 0 to 1.
  final double opacity;

  /// Mix from paper at 0 to ink at 1. `null` uses ink.
  final double? depth;

  /// Optional closed polygon in body units drawn in place of a circle.
  final List<Vec2>? shape;

  /// Rotation of [shape] in degrees.
  final double? rot;

  DotRender copyWith({double? x, double? y, double? r, double? opacity}) =>
      DotRender(
        x: x ?? this.x,
        y: y ?? this.y,
        r: r ?? this.r,
        opacity: opacity ?? this.opacity,
        depth: depth,
        shape: shape,
        rot: rot,
      );
}

/// Geometry and colour parameters for an orbit before projection.
class ArcSeed {
  const ArcSeed({
    required this.a,
    required this.k,
    required this.tilt,
    required this.speed,
    required this.phase,
    required this.sweep,
    required this.hue,
    required this.hueSpan,
    required this.width,
    required this.cx,
    required this.cy,
  });

  /// Major radius in body units.
  final double a;

  /// Ratio of the projected minor radius to the major radius.
  final double k;

  /// Angle of the major axis in radians.
  final double tilt;

  /// Revolutions per second.
  final double speed;

  /// Starting angle in radians.
  final double phase;

  /// Fraction of a full turn covered by the stroke.
  final double sweep;

  /// Starting hue in degrees.
  final double hue;

  /// Hue change across the gradient in degrees.
  final double hueSpan;

  /// Stroke width in body units.
  final double width;

  /// Horizontal center in body units.
  final double cx;

  /// Vertical center in body units.
  final double cy;

  ArcSeed withCx(double cx) => ArcSeed(
        a: a,
        k: k,
        tilt: tilt,
        speed: speed,
        phase: phase,
        sweep: sweep,
        hue: hue,
        hueSpan: hueSpan,
        width: width,
        cx: cx,
        cy: cy,
      );
}

/// Parameters for a single orbit at a given animation time.
class ArcSpec {
  const ArcSpec(
      {required this.id,
      required this.seed,
      required this.t,
      required this.opacity});

  final String id;
  final ArcSeed seed;
  final double t;
  final double opacity;

  ArcSpec copyWith({String? id, double? opacity}) => ArcSpec(
      id: id ?? this.id, seed: seed, t: t, opacity: opacity ?? this.opacity);
}

/// One elliptical arc segment of an orbit, between two parameter angles.
typedef ArcSegment = ({double from, double to});

/// Projected orbit: the ellipse, its front and back segments and gradient.
class ArcRender {
  ArcRender._({
    required this.id,
    required this.front,
    required this.back,
    required this.frontPath,
    required this.backPath,
    required this.width,
    required this.opacity,
    required this.rx,
    required this.ry,
    required this.cx,
    required this.cy,
    required this.tilt,
    required this.gradient,
    required this.stops,
  });

  final String id;

  /// Segments drawn in front of the body.
  final List<ArcSegment> front;

  /// Segments drawn behind the body.
  final List<ArcSegment> back;

  /// SVG path data of [front], identical to upstream.
  final String frontPath;

  /// SVG path data of [back], identical to upstream.
  final String backPath;

  /// Stroke width in view units.
  final double width;

  /// Stroke opacity from 0 to 1.
  final double opacity;

  final double rx;
  final double ry;
  final double cx;
  final double cy;

  /// Rotation of the major axis in radians.
  final double tilt;

  /// Linear gradient endpoints in view units: x1, y1, x2, y2.
  final List<double> gradient;

  /// Three evenly spaced gradient colours as 0xRRGGBB.
  final List<int> stops;

  /// Point on the ellipse at parameter [angle], in view units.
  (double, double) point(double angle) {
    final cu = math.cos(tilt);
    final su = math.sin(tilt);
    final x = rx * math.cos(angle);
    final y = ry * math.sin(angle);
    return (cx + x * cu - y * su, cy + x * su + y * cu);
  }
}

/// HSL wheel colour as 0xRRGGBB, matching upstream `wheel`.
int wheel(double hue, [double s = 0.55, double l = 0.62]) {
  final h = ((hue % 360) + 360) % 360;
  final c = (1 - (2 * l - 1).abs()) * s;
  final x = c * (1 - (((h / 60) % 2) - 1).abs());
  final m = l - c / 2;
  final (r, g, b) = h < 60
      ? (c, x, 0.0)
      : h < 120
          ? (x, c, 0.0)
          : h < 180
              ? (0.0, c, x)
              : h < 240
                  ? (0.0, x, c)
                  : h < 300
                      ? (x, 0.0, c)
                      : (c, 0.0, x);
  int hex(double v) => jsRound((v + m) * 255).toInt();
  return (hex(r) << 16) | (hex(g) << 8) | hex(b);
}

/// Hex string of a [wheel] colour, such as `#a1b2c3`.
String wheelHex(int rgb) => '#${rgb.toRadixString(16).padLeft(6, '0')}';

// Split each orbit by depth so the renderer can draw sections behind and in
// front of the body.
ArcRender arcRender(ArcSeed seed, double t, double scale, String id,
    [double opacity = 1]) {
  final rx = seed.a * scale;
  final ry = rx * seed.k;
  final cx = seed.cx * scale;
  final cy = seed.cy * scale;
  final cu = math.cos(seed.tilt);
  final su = math.sin(seed.tilt);
  final arc = 'A${jsNum(r2(rx))} ${jsNum(r2(ry))} '
      '${jsNum(r2((seed.tilt * 180) / math.pi))} 0 1 ';

  String point(double angle) {
    final x = rx * math.cos(angle);
    final y = ry * math.sin(angle);
    return '${jsNum(r2(cx + x * cu - y * su))} ${jsNum(r2(cy + x * su + y * cu))}';
  }

  var from = (seed.phase + t * seed.speed * tau).remainder(tau);
  final end = from + seed.sweep * tau;
  var start = point(from);
  final front = StringBuffer();
  final back = StringBuffer();
  final frontSeg = <ArcSegment>[];
  final backSeg = <ArcSegment>[];

  // Depth changes sign every half turn. Split long arcs to avoid centre drift
  // when rounding leaves their endpoints almost diametrically opposite.
  for (var half = (from / math.pi).floor(); from < end; half++) {
    final to = math.min(end, (half + 1) * math.pi);
    final finish = point(to);
    if (start != finish) {
      final mid = to - from > math.pi / 2 ? arc + point((from + to) / 2) : '';
      final path = 'M$start$mid$arc$finish';
      if (seed.k < 1 && half % 2 != 0) {
        back.write(path);
        backSeg.add((from: from, to: to));
      } else {
        front.write(path);
        frontSeg.add((from: from, to: to));
      }
    }
    from = to;
    start = finish;
  }

  final gx = cu * rx;
  final gy = su * rx;
  return ArcRender._(
    id: id,
    front: frontSeg,
    back: backSeg,
    frontPath: front.toString(),
    backPath: back.toString(),
    width: seed.width * scale,
    opacity: opacity,
    rx: rx,
    ry: ry,
    cx: cx,
    cy: cy,
    tilt: seed.tilt,
    gradient: [r2(cx - gx), r2(cy - gy), r2(cx + gx), r2(cy + gy)],
    stops: [
      wheel(seed.hue),
      wheel(seed.hue + seed.hueSpan * 0.5),
      wheel(seed.hue + seed.hueSpan),
    ],
  );
}

// Fixed seeds keep the same geometry on every run.
final List<ArcSeed> rings = () {
  final rng = createRng(0xa11ce);
  return List.generate(6, (i) {
    // Evaluate in the upstream property order.
    final a = 1.3 + rng() * 0.1;
    final k = 0.05 + rng() * 0.4;
    final tilt = (i / 6) * math.pi + rng() * 0.5;
    final speed = 3 + rng() * 0.7;
    final phase = rng() * tau;
    final sweep = 0.6 + rng() * 0.25;
    final hue = (i * 360) / 6 + rng() * 30;
    final hueSpan = 60 + rng() * 60;
    final width = 0.05 + rng() * 0.012;
    return ArcSeed(
      a: a,
      k: k,
      tilt: tilt,
      speed: speed,
      phase: phase,
      sweep: sweep,
      hue: hue,
      hueSpan: hueSpan,
      width: width,
      cx: 0,
      cy: 0.1,
    );
  });
}();

final List<ArcSeed> swoosh = List.generate(
  4,
  (i) => ArcSeed(
    a: 0.78 + i * 0.2,
    k: 0.05 + i * 0.02,
    tilt: -0.62 + i * 0.05,
    speed: 0.3,
    phase: 0.06 * i,
    sweep: 0.4,
    hue: 95.0 + i * 62,
    hueSpan: 100,
    width: 0.05,
    cx: 0,
    cy: -0.12,
  ),
);

const List<double> dotX = [-0.557, -0.013, 0.532];
const double dotR = 0.165;
const double dotPeak = 1.25;

final List<({double birth, double angle, double rho})> _particles = () {
  final rng = createRng(0xbeef);
  return List.generate(5, (i) {
    final angle = rng() * tau;
    final rho = 0.58 + rng() * 0.18;
    return (birth: i * 0.2, angle: angle, rho: rho);
  });
}();

List<DotRender> particles(double t) {
  final out = <DotRender>[];
  for (final p in _particles) {
    final u = t - p.birth;
    if (u < 0 || u > 0.62) continue;
    final rho = p.rho * math.pow(0.75, u * 10);
    final a = p.angle + (u * 100 * math.pi) / 180;
    out.add(DotRender(
      x: math.cos(a) * rho,
      y: math.sin(a) * rho,
      r: 0.04 + 0.028 * clamp(u / 0.55),
      depth: clamp(1 - rho / 0.8),
      opacity: clamp(u / 0.06) * clamp((0.62 - u) / 0.08),
    ));
  }
  return out;
}

final List<ArcSeed> cometRibbons = () {
  final rng = createRng(0xc0e7);
  return List.generate(4, (i) {
    final d = i - 1.5;
    final phase = -i * 0.045 + rng() * 0.012;
    final hue = i * 85 + rng() * 20;
    return ArcSeed(
      a: 0.85 * (1 + d * 0.03),
      k: (0.15 / 0.85) * (1 + d * 0.16),
      tilt: (34 * math.pi) / 180 + d * 0.035,
      speed: 210 / 360,
      phase: phase,
      sweep: 0.34,
      hue: hue,
      hueSpan: 80,
      width: 0.095,
      cx: 0,
      cy: 0,
    );
  });
}();

const double cometDot = 0.129;

/// Colour of the notification badge.
const int notifBlue = 0x2496e8;

const double notifAngle = -42;
const double notifDist = 1.003;
const double notifR = 0.15;
const double notifPop = 1.14;
const double notifTime = 0.45;

// The badge and the plush pop share the same measured bounce.
double popCurve(double t) {
  final p = clamp(t / notifTime);
  return p < 1
      ? 1 + (notifPop - 1) * math.sin(p * math.pi) * (1 - p * 0.35)
      : 1;
}

const double notifMargin = 0.054;
