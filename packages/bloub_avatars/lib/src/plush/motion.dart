import 'dart:math' as math;

import '../core/decor.dart';
import '../core/engine.dart';
import '../core/expressions.dart';
import '../core/face.dart';
import '../core/gaze.dart';
import '../core/math.dart';
import '../core/states.dart';
import 'catalogue.dart';

/// Crossfade between two pad pairs.
class PadFade {
  const PadFade({required this.from, required this.at, required this.start});

  final List<PlushPad>? from;
  final double at;
  final double start;
}

class LidBand {
  const LidBand(
      {required this.w, required this.h, required this.r, required this.alpha});

  final double w;
  final double h;
  final double r;
  final double alpha;
}

class LidMask {
  const LidMask(
      {required this.x, required this.y, required this.s, required this.bands});

  final double x;
  final double y;
  final double s;
  final List<LidBand> bands;
}

/// Fade track for thinking dots or sleep symbols.
class DotsTrack {
  const DotsTrack({
    required this.phase,
    required this.at,
    required this.from,
    required this.on,
    required this.exit,
  });

  final double phase;
  final double at;
  final double from;
  final bool on;
  final double exit;
}

typedef PlushDot = ({double x, double y, double r, double opacity});
typedef PlushZ = ({double x, double y, double size, double opacity});

BloubState engineState(PlushState state) => switch (state) {
      PlushState.thinking ||
      PlushState.asleep ||
      PlushState.failed =>
        BloubState.idle,
      PlushState.idle => BloubState.idle,
      PlushState.wink => BloubState.wink,
      PlushState.wide => BloubState.wide,
      PlushState.notify => BloubState.notify,
    };

double morphOf(PlushState state) => switch (state) {
      PlushState.asleep => BloubState.sleep.def.morph,
      PlushState.failed => BloubState.idle.def.morph,
      PlushState.thinking => BloubState.thinking.def.morph,
      _ => engineState(state).def.morph,
    };

const Look restLook = Look(yaw: 0, pitch: 0, mix: 0, spin: 0, wander: 0.4);
const Look thinkLook = Look(yaw: 18, pitch: 22, mix: 1, spin: 0, wander: 0.4);
const Look asleepLook =
    Look(yaw: 0, pitch: 0, mix: 0, spin: 0, wander: 0.15, blink: 0);

Look lookOf(PlushState state) => state == PlushState.thinking
    ? thinkLook
    : state == PlushState.asleep
        ? asleepLook
        : restLook;

GazeScript glide(Look from, Look to, double duration) =>
    (t) => lerpLook(from, to, easeOutQuint(clamp(t / duration)));

const double shakeYaw = 12;
const double shakeTime = 0.8;

double shake(double t) => t <= 0 || t >= shakeTime
    ? 0
    : shakeYaw *
        math.sin((2 * tau * t) / shakeTime) *
        math.sin((math.pi * t) / shakeTime);

GazeScript enter(Look from, PlushState state) {
  final g = glide(from, lookOf(state), morphOf(state));
  if (state != PlushState.failed) return g;
  return (t) {
    final l = g(t);
    return l.copyWith(spin: l.spin + shake(t));
  };
}

final EyeCfg _closedLid = EyeCfg(
  w: 0.3,
  h: BloubState.wink.def.pose(0).eyes[1].h,
  open: 1,
  tilt: 0,
);

final BloubExpression asleepFace = BloubExpression(
  id: 'plush-asleep',
  gaze: BloubExpression.sleepy.gaze,
  split: BloubExpression.sleepy.split,
  eyes: [_closedLid, _closedLid],
);

const double failedAspect = 1.8;
const double _roundLo = 0.6;
const double _roundHi = 1.7;

int openEye(BloubExpression face) =>
    face.eyes[1].w * face.eyes[1].h > face.eyes[0].w * face.eyes[0].h ? 1 : 0;

final Expando<BloubExpression> _failureFaces = Expando();

// Reuse the larger eye on both sides to avoid stretching an asymmetric face.
BloubExpression failedFace(BloubExpression base) {
  var face = _failureFaces[base];
  if (face == null) {
    final open = base.eyes[openEye(base)];
    final w = open.w;
    final h0 = open.h;
    final h = w / h0 > _roundLo && w / h0 < _roundHi ? w / failedAspect : h0;
    final sad = BloubExpression.sad;
    EyeCfg activeEye(int i) =>
        EyeCfg(w: w, h: h, tilt: sad.eyes[i].tilt, open: 1);
    face = BloubExpression(
      id: '${base.id}-failed',
      gaze: sad.gaze,
      split: base.split,
      eyes: [activeEye(0), activeEye(1)],
    );
    _failureFaces[base] = face;
  }
  return face;
}

final Expando<List<PlushPad>> _eyePads = Expando();

List<PlushPad> failedPads(List<PlushPad> pads, BloubExpression base) {
  var out = _eyePads[pads];
  if (out == null) {
    final p = pads[openEye(base)];
    out = List.unmodifiable([
      p.withOffset(pads[0].dx, pads[0].dy),
      p.withOffset(pads[1].dx, pads[1].dy),
    ]);
    _eyePads[pads] = out;
  }
  return out;
}

const PadFade noPadFade =
    PadFade(from: null, at: double.negativeInfinity, start: 1);

double padFadeLevel(PadFade fade, double t) => fade.from != null
    ? fade.start +
        (1 - fade.start) *
            easeOutQuint(clamp((t - fade.at) / BotEngine.shapeMorph))
    : 1;

PadFade padFadeToggle(PadFade fade, List<PlushPad> from, double t) =>
    PadFade(from: from, at: t, start: 1 - padFadeLevel(fade, t));

typedef GrowthEye = ({List<double> m, double w, double h});

/// Per-eye offsets that keep the face anchored when eyes are scaled.
List<({double x, double y})> faceGrowth(List<GrowthEye> eyes, double scale) {
  final zero = [for (final _ in eyes) (x: 0.0, y: 0.0)];
  if (scale == 1 || eyes.isEmpty) return zero;
  var fx = 0.0;
  var fy = 0.0;
  for (final e in eyes) {
    fx += e.m[4] / eyes.length;
    fy += e.m[5] / eyes.length;
  }
  final d = math.sqrt(fx * fx + fy * fy);
  if (d < 1e-6) return zero;
  final ux = fx / d;
  final uy = fy / d;
  var edge = double.negativeInfinity;
  for (final e in eyes) {
    final m = e.m;
    final p = (e.w / 2) * (m[0] * ux + m[1] * uy);
    final q = (e.h / 2) * (m[2] * ux + m[3] * uy);
    final extent = math.sqrt(p * p + q * q);
    edge = math.max(edge, m[4] * ux + m[5] * uy + extent);
  }
  final ax = fx + (edge - d) * ux;
  final ay = fy + (edge - d) * uy;
  return [
    for (final e in eyes)
      (x: (scale - 1) * (e.m[4] - ax), y: (scale - 1) * (e.m[5] - ay)),
  ];
}

const double lidFringe = 30 / 205;
const double lidSoft = 0.1;
const int lidBands = 4;
const double lidMargin = 8;
final double _closedScale = blinkScale(0);

double _hypot(double a, double b) => math.sqrt(a * a + b * b);

// Undo the engine blink scale before drawing textured eyelids.
List<double>? unsquash(List<double> m, double open) {
  if (open >= 1) return null;
  final a = m[0], b = m[1], c = m[2], d = m[3];
  final b0 = b / open;
  final d0 = d / open;
  final det = a * d - b * c;
  return [
    (d * a - c * b0) / det,
    (a * b0 - b * a) / det,
    (d * c - c * d0) / det,
    (a * d0 - b * c) / det,
  ];
}

({double w, double h}) restCapsule(
    List<double> m, double open, double rest, double w, double h) {
  if (rest >= 1) return (w: w, h: h);
  final a = m[0], b = m[1], c = m[2], d = m[3];
  final b0 = b / open;
  final d0 = d / open;
  return (
    w: (w * _hypot(a, b0 * rest)) / _hypot(a, b0),
    h: (h * _hypot(c, d0 * rest)) / _hypot(c, d0),
  );
}

LidMask? lidMask(List<double> m, double open, double rest,
    ({double x, double y}) capsule, ({double x, double y}) image) {
  if (open >= rest) return null;
  final e = m[4], f = m[5];
  final l = clamp((open - _closedScale) / (rest - _closedScale));
  final r = math.min(capsule.x, capsule.y);
  final fringe = lidFringe * 2 * r;
  final full = math.max(
      fringe, _hypot(image.x - capsule.x + r, image.y - capsule.y + r) - r);
  final margin = fringe + math.pow(l, lidMargin) * (full - fringe);
  final soft = lidSoft * 2 * r;
  final bands = <LidBand>[];
  for (var j = lidBands - 1; j >= 0; j--) {
    final o = margin + (soft * j) / lidBands;
    bands.add(LidBand(
        w: capsule.x + o, h: capsule.y + o, r: r + o, alpha: 1 / (j + 1)));
  }
  return LidMask(x: e, y: f, s: l, bands: bands);
}

BloubExpression? faceOf(PlushState state, BloubExpression base) =>
    state == PlushState.asleep
        ? asleepFace
        : state == PlushState.failed
            ? failedFace(base)
            : null;

const double thinkX = 0.62;
const double thinkY = -1.3;
const double thinkScale = 0.6;
const double emerge = 0.3;

const DotsTrack noDots = DotsTrack(
    phase: 0, at: double.negativeInfinity, from: 0, on: false, exit: 1);

double dotsVisibility(DotsTrack track, double t) {
  final k = t - track.at;
  if (track.on) {
    return track.from + (1 - track.from) * easeOutCubic(clamp(k / emerge));
  }
  return track.from * (1 - easeOutQuint(clamp(k / track.exit)));
}

// Keep pulse phase and visibility continuous when a fade reverses.
DotsTrack dotsToggle(DotsTrack track, bool on, double t, PlushState next) {
  if (on == track.on) return track;
  final from = dotsVisibility(track, t);
  return DotsTrack(
    phase: on && from < 1e-3 ? t : track.phase,
    at: t,
    from: from,
    on: on,
    exit: morphOf(next),
  );
}

List<PlushDot> thinkingDots(DotsTrack track, double t) {
  final v = dotsVisibility(track, t);
  if (v < 1e-3) return const [];
  return [
    for (var i = 0; i < dotX.length; i++)
      () {
        final k = dotPulse(t - track.phase, i);
        return (
          x: thinkX + dotX[i] * thinkScale,
          y: thinkY,
          r: dotR * thinkScale * (1 + (dotPeak - 1) * k) * (0.5 + 0.5 * v),
          opacity: v * (0.55 + 0.45 * k),
        );
      }(),
  ];
}

const double zLife = 3;
const int _zCount = 3;
const double _zFromX = 0.55, _zFromY = -0.74;
const double _zToX = 1.25, _zToY = -1.38;
const double _zSize0 = 0.1, _zSize1 = 0.2;

List<PlushZ> sleepZs(DotsTrack track, double t) {
  final v = dotsVisibility(track, t);
  if (v < 1e-3) return const [];
  final out = <PlushZ>[];
  for (var i = 0; i < _zCount; i++) {
    final u = ((((t - track.phase) / zLife - i / _zCount) % 1) + 1) % 1;
    final alpha = clamp(u / 0.15) * clamp((1 - u) / 0.45);
    if (alpha * v < 1e-3) continue;
    out.add((
      x: lerp(_zFromX, _zToX, u) + math.sin(u * tau) * 0.04,
      y: lerp(_zFromY, _zToY, u),
      size: lerp(_zSize0, _zSize1, u),
      opacity: alpha * v,
    ));
  }
  return out;
}
