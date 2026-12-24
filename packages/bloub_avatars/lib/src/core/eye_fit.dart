import 'dart:math' as math;

import 'contour.dart';
import 'expressions.dart';
import 'face.dart';
import 'gaze.dart';
import 'math.dart';
import 'states.dart';

const double _yawDrift = 5.5 + 1.6;
const double _pitchDrift = 4.2 + 1.3;

// Fade the far eye out before its projected capsule becomes edge-on.
double eyeVisibility(double depth) => clamp((depth - 0.02) / 0.1);

double _hypot(double a, double b) => math.sqrt(a * a + b * b);

// Project the eye centers and local axes together for fitting and rendering.
List<EyePose> projectEyes(FaceGeometry face, Silhouette sil, double scale) {
  final poses = eyePoses(face.gaze, scale, face.split);
  final step = tau / sil.radii.length;
  var span = 0.0;

  for (var i = 0; i < poses.length; i++) {
    final e = poses[i];
    final cfg = face.eyes[i];
    final phi = ((cfg.tilt ?? 0) * math.pi) / 180;
    final cp = math.cos(phi);
    final sp = math.sin(phi);
    final a = e.a, b = e.b, c = e.c, d = e.d;
    e.a = a * cp + c * sp;
    e.b = b * cp + d * sp;
    e.c = -a * sp + c * cp;
    e.d = -b * sp + d * cp;

    // Smooth the eye trajectory over sharp corners without changing the body
    // outline.
    final angle = math.atan2(e.y, e.x) - sil.rot;
    final fit = (radiusAtAngle(sil.radii, angle - step) +
            2 * radiusAtAngle(sil.radii, angle) +
            radiusAtAngle(sil.radii, angle + step)) /
        4;
    e.x *= fit;
    e.y *= fit;

    // Horizontal support of the projected capsule, including its rounded ends.
    final r = math.min(cfg.w, cfg.h);
    span += e.a.abs() * (cfg.w - r) +
        e.c.abs() * (cfg.h - r) +
        r * _hypot(e.a, e.c);
  }

  final left = poses[0];
  final right = poses[1];

  // Ease the spacing correction in as the far eye rotates into view.
  final visibility = eyeVisibility(math.min(left.depth, right.depth));
  final halfGap =
      math.max(0.0, ((span / 2 + 0.02) * scale - (right.x - left.x)) / 2) *
          visibility;
  left.x -= halfGap;
  right.x += halfGap;
  return poses;
}

// Allow for breathing, rounding and the curvature between consecutive samples.
const double _padding = 0.035;
const double _widePadding = 0.12;
const int _arcSteps = 16;

void _sampleEyes(
    List<Vec2> out, FaceGeometry face, Silhouette sil, Vec2 shift) {
  final poses = projectEyes(face, sil, 1);
  for (var i = 0; i < poses.length; i++) {
    final e = poses[i];
    if (eyeVisibility(e.depth) == 0) continue;
    final w = face.eyes[i].w;
    final h = face.eyes[i].h;
    final r = math.min(w, h) / 2;
    final dx = w / 2 - r;
    final dy = h / 2 - r;
    final cx = e.x + shift.x;
    final cy = e.y + shift.y;
    for (var j = 0; j < _arcSteps; j++) {
      final t = (tau * (j + 0.5)) / _arcSteps;
      final u = math.cos(t);
      final v = math.sin(t);
      final x = r * u + u.sign * dx;
      final y = r * v + v.sign * dy;
      out.add(Vec2(cx + e.a * x + e.c * y, cy + e.b * x + e.d * y));
    }
  }
}

// Push the whole face in from each protruding point, across all sampled
// directions. Compute once per shape and face so the correction stays fixed
// during gaze drift.
Vec2 _solveOffsets(List<double> radii, List<Vec2> points, double padding) {
  var x = 0.0;
  var y = 0.0;
  for (var i = 0; i < 8; i++) {
    var moved = false;
    for (final point in points) {
      final px = point.x + x;
      final py = point.y + y;
      final d = _hypot(px, py);
      final limit =
          math.max(0.0, radiusAtAngle(radii, math.atan2(py, px)) - padding);
      if (d > limit + 1e-5) {
        final excess = (d - limit) / d;
        x -= px * excess;
        y -= py * excess;
        moved = true;
      }
    }
    if (!moved) break;
  }
  return Vec2(x, y);
}

final Vec2 _zero = Vec2(0, 0);

// radii -> face -> direction -> offset, keyed by identity like upstream's
// WeakMaps.
final Expando<Expando<Map<int, Vec2>>> _offsets = Expando();

final Map<BloubState, Pose> _presets = {
  for (final def in states)
    if (def.baseBody) def.id: def.pose(0),
};

// The tall eyes in the wide state cannot fit the full gaze range with one fixed
// translation. Reduce center travel by 1% of the radius per degree.
Vec2 _wideOffset(Vec2 base, int direction, double yaw, double pitch) => Vec2(
      base.x - clamp(yaw - direction * gazeTurn, -yawMax, yawMax) * 0.01,
      base.y + clamp(pitch - gazePitch, -pitchMax, pitchMax) * 0.01,
    );

class _Gazed implements FaceGeometry {
  _Gazed(this.gaze, this.split, this.eyes);

  @override
  final HeadGaze gaze;
  @override
  final double split;
  @override
  final List<EyeCfg> eyes;
}

Vec2 _computeOffset(FaceGeometry face, List<double> radii, Pose pose,
    int direction, bool wide) {
  final points = <Vec2>[];
  final sil = pose.sil.copyWith(radii: radii);
  final yaw0 = face.gaze.yaw;
  final pitch0 = face.gaze.pitch;
  final roll = face.gaze.roll;
  final center = direction != 0 ? direction * gazeTurn : yaw0;
  final height = direction != 0 ? gazePitch : pitch0;
  final dx = direction != 0 ? yawMax : _yawDrift;
  final dy = direction != 0 ? pitchMax : _pitchDrift;

  for (final yaw in [center - dx, center, center + dx]) {
    for (final pitch in [height - dy, height, height + dy]) {
      final shift = wide ? _wideOffset(_zero, direction, yaw, pitch) : _zero;
      _sampleEyes(
        points,
        _Gazed(HeadGaze(yaw: yaw, pitch: pitch, roll: roll), face.split,
            face.eyes),
        sil,
        shift,
      );
    }
  }
  return _solveOffsets(radii, points, wide ? _widePadding : _padding);
}

Vec2 _blendPoint(Vec2 a, Vec2 b, double t) =>
    Vec2(lerp(a.x, b.x, t), lerp(a.y, b.y, t));

// Cache source expressions by identity. Blended and custom faces can reuse a
// preset ID.
Vec2 eyeOffset(
    List<double> radii, BloubState state, BloubExpression expr, Look look) {
  final pose = _presets[state];
  if (pose == null) return _zero;

  final FaceGeometry face = state.def.baseFace ? expr : pose;
  var byFace = _offsets[radii];
  if (byFace == null) {
    byFace = Expando();
    _offsets[radii] = byFace;
  }
  var cache = byFace[face];
  if (cache == null) {
    cache = <int, Vec2>{};
    byFace[face] = cache;
  }

  Vec2 fit(int direction) {
    final wide = state == BloubState.wide && direction != 0;
    final offset = cache![direction] ??=
        _computeOffset(face, radii, pose, direction, wide);
    return wide ? _wideOffset(offset, direction, look.yaw, look.pitch) : offset;
  }

  if (look.mix == 0) return fit(0);

  // Pointer targets face left, while a plush thinking pose looks right.
  final t = clamp(0.5 + look.yaw / (2 * (gazeTurn - yawMax)));
  final target = t == 0
      ? fit(-1)
      : t == 1
          ? fit(1)
          : _blendPoint(fit(-1), fit(1), t);
  return look.mix == 1 ? target : _blendPoint(fit(0), target, look.mix);
}
