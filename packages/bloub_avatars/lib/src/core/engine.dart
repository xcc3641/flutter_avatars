import 'dart:collection';
import 'dart:math' as math;

import 'contour.dart';
import 'decor.dart';
import 'expressions.dart';
import 'eye_fit.dart';
import 'face.dart';
import 'gaze.dart';
import 'math.dart';
import 'shapes.dart';
import 'states.dart';

/// An eye projected onto the visible side of the avatar.
class RenderedEye {
  const RenderedEye({
    required this.side,
    required this.coefficients,
    required this.alpha,
    required this.w,
    required this.h,
    required this.open,
    required this.rest,
  });

  /// Original eye index (0 or 1), including when the other eye is hidden.
  final int side;

  /// Affine matrix `[a, b, c, d, e, f]` that positions, rotates and scales
  /// the eye, as in SVG `matrix(a,b,c,d,e,f)`.
  final List<double> coefficients;

  /// Opacity after fading the eye near the silhouette edge.
  final double alpha;

  /// Untransformed width in view units.
  final double w;

  /// Untransformed height in view units.
  final double h;

  /// Vertical scale including the current blink.
  final double open;

  /// Vertical scale of the expression before blinking.
  final double rest;

  /// SVG transform string identical to upstream (for tests and export).
  String get matrix {
    final m = coefficients;
    return 'matrix(${jsNum(r4(m[0]))},${jsNum(r4(m[1]))},${jsNum(r4(m[2]))},'
        '${jsNum(r4(m[3]))},${jsNum(r2(m[4]))},${jsNum(r2(m[5]))})';
  }
}

/// A circle in view units.
typedef Disc = ({double x, double y, double r});

/// Drawing instructions for one sample of the animation, in view units
/// centered on the origin (see [halfViewBox]).
class BotFrame {
  BotFrame._({
    required Silhouette silhouette,
    required double scale,
    required List<Vec2> pts,
    required this.bodyAlpha,
    required this.eyes,
    required this.dots,
    required this.dotsBehind,
    required this.arcs,
    required this.notif,
    required this.notch,
  })  : _silhouette = silhouette,
        _scale = scale,
        _pts = pts;

  final Silhouette _silhouette;
  final double _scale;
  final List<Vec2> _pts;
  List<Vec2>? _points;

  /// The 64 outline points through which the body curve passes.
  List<Vec2> get bodyPoints => _points ??=
      toPoints(_silhouette, _scale, _pts).map((p) => Vec2(p.x, p.y)).toList();

  /// Cubic segments of the closed body outline, starting at `bodyPoints[0]`.
  List<Cubic> get bodyCubics => closedCubics(bodyPoints);

  /// SVG path data of the body outline, identical to upstream.
  String get bodyPath => closedPath(bodyPoints);

  /// Opacity of the body from 0 to 1.
  final double bodyAlpha;

  /// Visible eyes in drawing order.
  List<RenderedEye> eyes;

  /// Visible particles.
  final List<DotRender> dots;

  /// Draw particles before the body when true.
  final bool dotsBehind;

  /// Orbit paths split into back and front segments.
  final List<ArcRender> arcs;

  /// Notification badge, or `null`.
  final Disc? notif;

  /// Circular cutout around the badge, or `null`.
  final Disc? notch;

  /// Copy with other [eyes].
  BotFrame withEyes(List<RenderedEye> eyes) => BotFrame._(
        silhouette: _silhouette,
        scale: _scale,
        pts: List.of(bodyPoints),
        bodyAlpha: bodyAlpha,
        eyes: eyes,
        dots: dots,
        dotsBehind: dotsBehind,
        arcs: arcs,
        notif: notif,
        notch: notch,
      ).._points = _points;
}

class _Morph<T extends Object> {
  _Morph(T value)
      : from = value,
        to = value;

  T from;
  T to;
  double at = double.negativeInfinity;
  final LinkedHashMap<T, double> sources = LinkedHashMap.identity();
}

const double _forcedBlink = 0.2;
const double _visible = 0.01;

const Look _noLook = Look(yaw: 0, pitch: 0, mix: 0, spin: 0, wander: 1);

/// Interpolate each target's contribution to the pose, including its weight.
Look lerpLook(Look a, Look b, double t) {
  final mix = lerp(a.mix, b.mix, t);
  final weight = mix > 0 ? (b.mix * t) / mix : t;
  return Look(
    yaw: lerp(a.yaw, b.yaw, weight),
    pitch: lerp(a.pitch, b.pitch, weight),
    mix: mix,
    spin: lerp(a.spin, b.spin, t),
    wander: lerp(a.wander, b.wander, t),
    blink: a.blink == null && b.blink == null
        ? null
        : lerp(a.blink ?? 1, b.blink ?? 1, t),
  );
}

double _progress(double now, double at) =>
    easeOutQuint(clamp((now - at) / BotEngine.shapeMorph));

// Keep source profiles and weights so interrupted morphs can reuse cached eye
// corrections.
void _retarget<T extends Object>(_Morph<T> track, T to, double now, T visible) {
  if (identical(track.to, to)) return;
  final t = _progress(now, track.at);
  for (final source in track.sources.keys.toList()) {
    final remaining = track.sources[source]! * (1 - t);
    if (remaining > 1e-9) {
      track.sources[source] = remaining;
    } else {
      track.sources.remove(source);
    }
  }
  if (t > 0) {
    track.sources[track.to] = (track.sources[track.to] ?? 0) + t;
  }
  track.from = visible;
  track.to = to;
  track.at = now;
}

Vec2 _morphOffset<T extends Object>(
    _Morph<T> track, double now, Vec2 Function(T value) read) {
  final end = read(track.to);
  if (now - track.at >= BotEngine.shapeMorph) return end;
  var x = 0.0;
  var y = 0.0;
  track.sources.forEach((source, weight) {
    final point = read(source);
    x += point.x * weight;
    y += point.y * weight;
  });
  final t = _progress(now, track.at);
  return Vec2(lerp(x, end.x, t), lerp(y, end.y, t));
}

Pose _blendPose(Pose a, Pose b, double t, double turnOffset) {
  final out = 1 - t;
  final badge = a.notif ?? b.notif;
  final face = blendFace(a, b, t);
  var ai = 0;
  return Pose(
    sil: blendSilhouette(a.sil, b.sil, t, turnOffset),
    offX: lerp(a.offX, b.offX, t),
    offY: lerp(a.offY, b.offY, t),
    gaze: face.gaze,
    split: face.split,
    eyes: face.eyes,
    eyeAlpha: lerp(a.eyeAlpha, b.eyeAlpha, t),
    bodyAlpha: lerp(a.bodyAlpha, b.bodyAlpha, t),
    dots: [
      for (final d in a.dots) d.copyWith(opacity: d.opacity * out),
      for (final d in b.dots) d.copyWith(opacity: d.opacity * t),
    ],
    arcs: [
      for (final r in a.arcs)
        r.copyWith(id: 'a${ai++}', opacity: r.opacity * out),
      for (final r in b.arcs)
        r.copyWith(id: 'b${r.id}', opacity: r.opacity * t),
    ],
    notif: badge == null
        ? null
        : NotifSpec(
            x: badge.x,
            y: badge.y,
            r: lerp(a.notif?.r ?? 0, b.notif?.r ?? 0, t),
            notch: lerp(a.notif?.notch ?? 0, b.notif?.notch ?? 0, t),
          ),
    dotsBehind: t < 0.5 ? a.dotsBehind : b.dotsBehind,
  );
}

final List<double> _circleRadii = BloubShape.circle.radii;
final BloubExpression _neutral = BloubExpression.neutral;

/// Samples avatar geometry without widgets or an animation loop. Pass times
/// in seconds on the same clock when changing state and sampling frames.
///
/// ```dart
/// final engine = BotEngine();
/// engine.setState(BloubState.wink, 1);
/// final frame = engine.sample(1.5);
/// ```
class BotEngine {
  /// Initialize the engine at time zero.
  ///
  /// [scale] is the resting radius in output units. [shape] takes the radii
  /// of a [BloubShape], or `null` for the state silhouette. [expression] is
  /// the base face, or `null` for the state face.
  BotEngine({
    this.scale = 100,
    BloubState initial = BloubState.idle,
    List<double>? shape,
    BloubExpression? expression,
  })  : _cur = initial,
        _shape = _Morph<List<double>>(shape ?? _circleRadii),
        _expression = _Morph<BloubExpression>(expression ?? _neutral);

  /// Duration of shape and expression transitions in seconds.
  static const double shapeMorph = 0.45;

  /// Default duration of a gaze transition in seconds.
  static const double lookMorph = 0.24;

  /// Resting body radius in output units.
  final double scale;

  BloubState _cur;
  BloubState? _prev;
  Pose? _frozenStart;
  Vec2? _frozenOffset;

  double _tCur = 0;
  double _tPrev = 0;
  double _posePhase = 0;
  double _previousPosePhase = 0;
  double _blinkAt = double.negativeInfinity;
  double _turnOffset = 0;

  final List<Vec2> _pts = [];
  final _Morph<List<double>> _shape;
  final _Morph<BloubExpression> _expression;

  Look _look = _noLook;
  Look _lookPrev = _noLook;
  double _lookAt = -10;
  double _lookMorph = lookMorph;

  /// Change the base face at [now] seconds. Pass `null` to use the neutral
  /// face.
  void setExpression(BloubExpression? expression, [double now = 0]) {
    _retarget(_expression, expression ?? _neutral, now, _exprAtTime(now));
  }

  BloubExpression _exprAtTime(double now) {
    final m = _expression;
    return now - m.at >= shapeMorph
        ? m.to
        : BloubExpression.blend(m.from, m.to, _progress(now, m.at));
  }

  /// Change the base shape at [now] seconds. Pass `null` for the circle.
  /// Reuse radius lists to share eye placement corrections between avatars.
  void setShape(List<double>? radii, [double now = 0]) {
    _retarget(_shape, radii ?? _circleRadii, now, _shapeAtTime(now));
  }

  List<double> _shapeAtTime(double now) {
    final m = _shape;
    if (now - m.at >= shapeMorph) return m.to;
    final t = _progress(now, m.at);
    return List.generate(m.to.length, (i) {
      final r = m.to[i];
      return lerp(i < m.from.length ? m.from[i] : r, r, t);
    });
  }

  /// Blend toward a gaze target starting at [now] seconds. Pass `null` to
  /// restore natural gaze. [morph] defaults to [lookMorph]; zero snaps.
  void setLook(Look? look, double now, [double morph = lookMorph]) {
    if (look != null &&
        !(look.yaw +
                look.pitch +
                look.mix +
                look.spin +
                look.wander +
                (look.blink ?? 1))
            .isFinite) {
      return;
    }
    _lookPrev = _lookAtTime(now);
    _look = look ?? _noLook;
    _lookAt = now;
    _lookMorph = morph;
  }

  Look _lookAtTime(double now) {
    if (_lookMorph <= 0) return _look;
    final k = (now - _lookAt) / _lookMorph;
    if (k >= 1) return _look;
    return lerpLook(_lookPrev, _look, easeOutQuint(clamp(k)));
  }

  Pose _posed(
      StateDef def, double t, List<double> shape, BloubExpression expr) {
    var pose = def.pose(t);
    if (def.baseBody && !identical(shape, _circleRadii)) {
      pose = pose.copyWith(sil: pose.sil.copyWith(radii: shape));
    }
    if (def.baseFace && !identical(expr, _neutral)) {
      pose = pose.copyWith(gaze: expr.gaze, split: expr.split, eyes: expr.eyes);
    }
    return pose;
  }

  Vec2 _offsetAtTime(double now, BloubState state, Look look) => _morphOffset(
        _shape,
        now,
        (List<double> radii) => _morphOffset(_expression, now,
            (BloubExpression expr) => eyeOffset(radii, state, expr, look)),
      );

  /// Current target state, including during a transition.
  BloubState get state => _cur;

  /// Whether state, shape and expression transitions and blinks have settled
  /// at [now] seconds. Gaze animations can still be running.
  bool quiet(double now) {
    final morph = _cur.def.morph;
    if (now - _tCur < morph) return false;
    if (now - _shape.at < shapeMorph || now - _expression.at < shapeMorph) {
      return false;
    }
    if (now - _blinkAt < _forcedBlink) return false;
    return _lookAtTime(now).blink == 0 || liveliness(now).lid >= 1;
  }

  /// Restart [id] at [now] seconds without blending from the previous pose.
  void reset(BloubState id, double now) {
    _cur = id;
    _prev = null;
    _frozenStart = null;
    _frozenOffset = null;
    _tCur = now;
    _tPrev = now;
    _posePhase = 0;
    _previousPosePhase = 0;
    _blinkAt = double.negativeInfinity;
  }

  /// Set the current pose's elapsed seconds at [now] without restarting its
  /// entry transition.
  void setPoseTime(double elapsed, double now) {
    _posePhase = elapsed - (now - _tCur);
  }

  Pose? _origin(double now, List<double> shape, BloubExpression expr) {
    if (_frozenStart != null) return _frozenStart;
    final prev = _prev;
    if (prev == null) return null;
    return _posed(
        prev.def, math.max(0, now - _tPrev + _previousPosePhase), shape, expr);
  }

  Pose _blendedPose(double now) {
    final def = _cur.def;
    final shape = _shapeAtTime(now);
    final expr = _exprAtTime(now);
    final pose =
        _posed(def, math.max(0, now - _tCur + _posePhase), shape, expr);
    final since = now - _tCur;
    if (since >= def.morph) return pose;
    final origin = _origin(now, shape, expr);
    if (origin == null) return pose;
    return _blendPose(
        origin, pose, easeOutQuint(clamp(since / def.morph)), _turnOffset);
  }

  Vec2 _blendedOffset(double now, Look look) {
    final def = _cur.def;
    final offset = _offsetAtTime(now, _cur, look);
    final since = now - _tCur;
    final prev = _prev;
    if (since >= def.morph || prev == null) return offset;
    final before = _frozenOffset ?? _offsetAtTime(now, prev, look);
    final ratio = easeOutQuint(clamp(since / def.morph));
    return Vec2(
        lerp(before.x, offset.x, ratio), lerp(before.y, offset.y, ratio));
  }

  /// Transition from the visible pose to [id] starting at [now] seconds.
  /// Selecting the current state has no effect. [posePhase] offsets the
  /// target pose in seconds.
  void setState(BloubState id, double now, [double posePhase = 0]) {
    if (id == _cur) return;
    final current = _cur.def;
    final next = id.def;
    final interrupted = _prev != null && now - _tCur < current.morph;
    _frozenStart = interrupted ? _blendedPose(now) : null;
    _frozenOffset = interrupted ? _blendedOffset(now, _lookAtTime(now)) : null;

    final frozen = _frozenStart;
    if (frozen != null) {
      // Outgoing effects will only fade further during the next transition.
      frozen.arcs = frozen.arcs.where((a) => a.opacity > _visible).toList();
      frozen.dots = frozen.dots.where((d) => d.opacity > _visible).toList();
    }

    // Choose the shortest arc once. Either endpoint can keep spinning through
    // a half turn.
    final source = frozen?.sil.rot ??
        rotationAt(_cur, math.max(0, now - _tCur + _posePhase));
    final target = rotationAt(id, math.max(0, posePhase));
    _turnOffset = tau * jsRound((source - target) / tau);

    _prev = _cur;
    _tPrev = _tCur;
    _previousPosePhase = _posePhase;
    _posePhase = posePhase;
    _cur = id;
    _tCur = now;

    if (next.blinkIn && now - _blinkAt >= _forcedBlink) {
      _blinkAt = now;
    }
  }

  /// Sample a frame at [now] seconds. Sampling does not advance the clock or
  /// change the active state.
  BotFrame sample(double now) {
    final R = scale;
    final pose = _blendedPose(now);
    final alive = pose.eyeAlpha > _visible;
    final look = _lookAtTime(now);
    final offset = _blendedOffset(now, look);
    final life = liveliness(now, wander: alive ? look.wander : 0, blink: alive);

    final gaze = HeadGaze(
      yaw: lerp(pose.gaze.yaw, look.yaw, look.mix) + life.dYaw - look.spin,
      pitch: lerp(pose.gaze.pitch, look.pitch, look.mix) + life.dPitch,
      roll: pose.gaze.roll + life.dRoll,
    );

    final forced = clamp((now - _blinkAt) / _forcedBlink);
    final forcedLid = forced < 1 ? (forced * 2 - 1).abs() : 1.0;
    final closed = math.min(life.lid, forcedLid);
    final blink = look.blink;
    final lid =
        blink == null || blink == 1 ? closed : 1 - (1 - closed) * clamp(blink);

    final offX = pose.offX + life.driftX;
    final offY = pose.offY + life.driftY;

    final silhouette = pose.sil.copyWith(
      radii: List.of(pose.sil.radii),
      cx: pose.sil.cx + offX,
      cy: pose.sil.cy + offY,
      sy: pose.sil.sy * life.breath,
    );

    double bodyRadiusAt(double x, double y) =>
        radiusAtAngle(pose.sil.radii, math.atan2(y, x) - pose.sil.rot);

    final eyes = <RenderedEye>[];
    if (alive) {
      final poses =
          projectEyes(_GazeFace(gaze, pose.split, pose.eyes), pose.sil, R);
      for (final i in const [0, 1]) {
        final e = poses[i];
        final visibility = eyeVisibility(e.depth);
        if (visibility == 0) continue;
        final cfg = pose.eyes[i];
        final k = blinkScale(math.min(lid, cfg.open));
        final x = e.x + (offX + offset.x) * R;
        final y = e.y + (offY + offset.y) * R;
        eyes.add(RenderedEye(
          side: i,
          coefficients: [e.a, e.b * k, e.c, e.d * k, x, y],
          w: cfg.w * R,
          h: cfg.h * R,
          open: k,
          rest: blinkScale(cfg.open),
          alpha: pose.eyeAlpha * visibility,
        ));
      }
    }

    final dots = [
      for (final p in pose.dots)
        if (p.opacity > _visible && p.r > 0.0005)
          p.copyWith(x: (p.x + offX) * R, y: (p.y + offY) * R, r: p.r * R),
    ];

    final n = pose.notif;
    Disc? notif;
    Disc? notch;
    if (n != null) {
      final fit = bodyRadiusAt(n.x, n.y);
      final nx = (n.x * fit + offX) * R;
      final ny = (n.y * fit + offY) * R;
      notif = (x: nx, y: ny, r: n.r * R);
      notch = (x: nx, y: ny, r: n.notch * R);
    }

    return BotFrame._(
      silhouette: silhouette,
      scale: R,
      pts: _pts,
      bodyAlpha: pose.bodyAlpha,
      eyes: eyes,
      dots: dots,
      dotsBehind: pose.dotsBehind,
      arcs: [
        for (final a in pose.arcs)
          if (a.opacity > _visible) arcRender(a.seed, a.t, R, a.id, a.opacity),
      ],
      notif: notif,
      notch: notch,
    );
  }
}

class _GazeFace implements FaceGeometry {
  _GazeFace(this.gaze, this.split, this.eyes);

  @override
  final HeadGaze gaze;
  @override
  final double split;
  @override
  final List<EyeCfg> eyes;
}
