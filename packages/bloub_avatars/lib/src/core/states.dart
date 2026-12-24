import 'dart:math' as math;

import 'contour.dart';
import 'decor.dart';
import 'face.dart';
import 'math.dart';
import 'profiles.dart';

/// Badge center, radius and cutout radius in body units.
class NotifSpec {
  const NotifSpec(
      {required this.x, required this.y, required this.r, required this.notch});

  final double x;
  final double y;
  final double r;
  final double notch;
}

/// State geometry before projection, breathing and automatic gaze
/// adjustments. Positions and distances use the resting body radius as one
/// unit.
class Pose implements FaceGeometry {
  Pose({
    required this.sil,
    this.offX = 0,
    this.offY = 0,
    this.gaze = restGaze,
    this.split = eyeSplit,
    List<EyeCfg>? eyes,
    this.eyeAlpha = 1,
    this.bodyAlpha = 1,
    this.dots = const [],
    this.arcs = const [],
    this.notif,
    this.dotsBehind = false,
  }) : eyes = eyes ?? _pair(eyeW, eyeH);

  final Silhouette sil;
  final double offX;
  final double offY;
  @override
  final HeadGaze gaze;
  @override
  final double split;
  @override
  final List<EyeCfg> eyes;
  final double eyeAlpha;
  final double bodyAlpha;
  List<DotRender> dots;
  List<ArcSpec> arcs;
  final NotifSpec? notif;
  final bool dotsBehind;

  Pose copyWith({
    Silhouette? sil,
    HeadGaze? gaze,
    double? split,
    List<EyeCfg>? eyes,
  }) =>
      Pose(
        sil: sil ?? this.sil,
        offX: offX,
        offY: offY,
        gaze: gaze ?? this.gaze,
        split: split ?? this.split,
        eyes: eyes ?? this.eyes,
        eyeAlpha: eyeAlpha,
        bodyAlpha: bodyAlpha,
        dots: dots,
        arcs: arcs,
        notif: notif,
        dotsBehind: dotsBehind,
      );
}

/// Built-in animation states of the flat avatar and the engine.
enum BloubState {
  idle,
  thinking,
  wink,
  wide,
  alert,
  notify,
  exclaim,
  sleep,
  egg,
  hexagon,
  play,
  orbit,
  burst,
  comet,
  swirl;

  /// Timing and pose generator of this state.
  StateDef get def => states[index];

  /// Suggested local time in seconds for a recognizable still preview.
  double get pose => _poses[index];

  static const List<double> _poses = [
    1, 1.1, 0.8, 0.8, 0.75, 0.9, 0.8, 0.45, 0.8, 0.8, 0.9, 1.2, 0.45, 1.15, //
    0.5,
  ];
}

/// Timing and pose generator for a built-in animation state.
class StateDef {
  const StateDef({
    required this.id,
    required this.duration,
    this.minDuration,
    required this.morph,
    required this.blinkIn,
    required this.baseBody,
    required this.baseFace,
    required this.pose,
  });

  final BloubState id;

  /// Default cycle block duration in seconds.
  final double duration;

  /// Suggested minimum block length in seconds to show the full animation.
  final double? minDuration;

  /// Time in seconds to blend into this state.
  final double morph;

  /// Whether entering this state triggers a blink.
  final bool blinkIn;

  /// Whether a selected shape can replace the state silhouette.
  final bool baseBody;

  /// Whether a selected expression can replace the state face.
  final bool baseFace;

  /// Sample the pose at `local` seconds from the start of this state.
  final Pose Function(double local) pose;
}

List<EyeCfg> _pair(double w, double h) =>
    [EyeCfg(w: w, h: h), EyeCfg(w: w, h: h)];

const double _barUprightCy = -0.1875;
final List<double> _barUpright = profileFromPolygon(
    hullOfCircles(0, -0.505, 0.132, 0, 0.13, 0.075), 0, _barUprightCy);
final List<double> _barItalic = profileFromPolygon(
    hullOfCircles(0, -0.2535, 0.1345, 0, 0.2535, 0.1345), 0, 0);

/// The teardrop under the alert bar, in body units. Rounded like upstream's
/// SVG path data.
final List<Vec2> tear = hullOfCircles(0, 0, 0.118, 0, 0.172, 0.012)
    .map((p) => Vec2(r2(p.x), r2(p.y)))
    .toList();

const double _triOrbit = 0.213;

// A transition needs both starting angles before it samples either complete
// pose.
double rotationAt(BloubState id, double t) {
  if (id == BloubState.orbit) {
    return -tau * 1.25 * t * easeInOutCubic(clamp(t / 0.35));
  }
  return id == BloubState.alert ? (17.7 * math.pi) / 180 : 0;
}

Silhouette _spinningTriangle(double rot) => silhouetteOf(
      triangleProfile,
      rot: rot,
      cx: -_triOrbit * math.sin(rot),
      cy: _triOrbit * math.cos(rot),
    );

/// A thinking dot's pulse strength (0 to 1) at [t] seconds.
double dotPulse(double t, int index) {
  final p = ((((t - index * 0.5) / 1.5) % 1) + 1) % 1;
  return p < 0.5 ? 0.5 - 0.5 * math.cos(2 * p * tau) : 0;
}

/// All built-in states, in [BloubState] order.
final List<StateDef> states = [
  StateDef(
    id: BloubState.idle,
    duration: 2.4,
    morph: 0.45,
    blinkIn: false,
    baseFace: true,
    baseBody: true,
    pose: (_) => Pose(sil: circle(1)),
  ),
  StateDef(
    id: BloubState.thinking,
    duration: 2.6,
    morph: 0.4,
    baseFace: false,
    baseBody: false,
    blinkIn: true,
    pose: (t) {
      final mid = dotPulse(t, 1);
      final emerge = 0.3 + 0.7 * easeOutCubic(clamp(t / 0.3));
      return Pose(
        sil: circle(dotR * (1 + (dotPeak - 1) * mid), cx: dotX[1]),
        eyeAlpha: 0,
        dots: [0, 2].map((i) {
          final k = dotPulse(t, i);
          return DotRender(
            x: dotX[i] * emerge,
            y: 0,
            r: dotR * (1 + (dotPeak - 1) * k),
            opacity: 0.55 + 0.45 * k,
          );
        }).toList(),
      );
    },
  ),
  StateDef(
    id: BloubState.wink,
    duration: 1.6,
    morph: 0.3,
    blinkIn: true,
    baseFace: false,
    baseBody: true,
    pose: (_) => Pose(
      sil: circle(1),
      gaze: const HeadGaze(yaw: -5.37, pitch: 4.55, roll: 6.7),
      split: 16.25,
      eyes: const [EyeCfg(w: 0.236, h: 0.464), EyeCfg(w: 0.447, h: 0.089)],
    ),
  ),
  StateDef(
    id: BloubState.wide,
    duration: 1.8,
    morph: 0.55,
    blinkIn: true,
    baseFace: false,
    baseBody: true,
    pose: (_) => Pose(
      sil: circle(1),
      gaze: const HeadGaze(yaw: 6.92, pitch: -21.96, roll: 11.6),
      split: 18.43,
      eyes: _pair(0.356, 0.875),
    ),
  ),
  StateDef(
    id: BloubState.alert,
    duration: 2.4,
    minDuration: 2,
    morph: 0.45,
    baseFace: false,
    baseBody: false,
    blinkIn: false,
    pose: (t) {
      final p = clamp(t / 1.5);
      final travel = easeInOutCubic(p) * 0.82 - 0.087;
      final back = t > 1.6 ? clamp((t - 1.6) / 0.4) : 0.0;
      final x = travel * (1 - back) + 0.1 * back;
      final buzz = math.sin(t * 2.5 * tau) * 0.005;
      final tilt = rotationAt(BloubState.alert, t);
      return Pose(
        sil: Silhouette(
            radii: List.of(_barItalic), rot: tilt, cx: x, cy: -0.325 - buzz),
        eyeAlpha: 0,
        dots: [
          DotRender(
            x: x - math.sin(tilt) * 0.58,
            y: -0.325 + math.cos(tilt) * 0.58 + buzz * 2.8,
            r: 0.118,
            shape: tear,
            rot: (tilt * 180) / math.pi,
            opacity: 1,
          ),
        ],
      );
    },
  ),
  StateDef(
    id: BloubState.notify,
    duration: 2.2,
    morph: 0.5,
    blinkIn: true,
    baseFace: false,
    baseBody: true,
    pose: (t) {
      final r = notifR * popCurve(t);
      const a = (notifAngle * math.pi) / 180;
      return Pose(
        sil: circle(1),
        gaze: const HeadGaze(yaw: -21.94, pitch: -5.82, roll: -12.2),
        split: 18.89,
        eyes: _pair(0.505, 0.498),
        notif: NotifSpec(
          x: math.cos(a) * notifDist,
          y: math.sin(a) * notifDist,
          r: r,
          notch: r + notifMargin,
        ),
      );
    },
  ),
  StateDef(
    id: BloubState.exclaim,
    duration: 2,
    morph: 0.45,
    baseFace: false,
    baseBody: false,
    blinkIn: false,
    pose: (_) => Pose(
      sil: Silhouette(radii: List.of(_barUpright), cy: _barUprightCy),
      eyeAlpha: 0,
      dots: const [DotRender(x: -0.012, y: 0.526, r: 0.113, opacity: 1)],
    ),
  ),
  StateDef(
    id: BloubState.sleep,
    duration: 2.4,
    morph: 0.5,
    baseFace: false,
    baseBody: false,
    blinkIn: false,
    pose: (t) => Pose(
      sil: circle(0.1585, cy: 0.11 + math.sin(t * (tau / 0.6)) * 0.19),
      eyeAlpha: 0,
    ),
  ),
  StateDef(
    id: BloubState.egg,
    duration: 1.8,
    morph: 0.4,
    baseFace: false,
    baseBody: false,
    blinkIn: true,
    pose: (_) => Pose(
      sil: silhouetteOf(eggProfile),
      gaze: const HeadGaze(yaw: 19.97, pitch: 26.01, roll: -17.1),
      split: 11.07,
      eyes: _pair(0.164, 0.385),
    ),
  ),
  StateDef(
    id: BloubState.hexagon,
    duration: 1.6,
    morph: 0.4,
    baseFace: false,
    baseBody: false,
    blinkIn: true,
    pose: (_) => Pose(
      sil: silhouetteOf(hexagonProfile),
      gaze: const HeadGaze(yaw: 23.11, pitch: 24.42, roll: -13.3),
      split: 13.37,
      eyes: _pair(0.177, 0.411),
    ),
  ),
  StateDef(
    id: BloubState.play,
    duration: 2,
    morph: 0.5,
    baseFace: false,
    baseBody: false,
    blinkIn: true,
    pose: (t) {
      final fade = clamp(t / 0.35) * clamp((2.2 - t) / 0.5);
      var i = 0;
      return Pose(
        sil: _spinningTriangle(0),
        gaze: const HeadGaze(yaw: 12, pitch: -8, roll: -6),
        split: 15,
        eyes: _pair(0.18, 0.34),
        arcs: swoosh
            .map((s) => ArcSpec(
                  id: 'sw${i++}',
                  seed: s.withCx(0.45 - t * 0.42),
                  t: t,
                  opacity: fade,
                ))
            .toList(),
      );
    },
  ),
  StateDef(
    id: BloubState.orbit,
    duration: 3.4,
    minDuration: 2.5,
    morph: 0.6,
    baseFace: false,
    baseBody: false,
    blinkIn: false,
    pose: (t) {
      final rot = rotationAt(BloubState.orbit, t);
      final back = easeInOutCubic(clamp((t - 1.6) / 0.9));
      final tri = _spinningTriangle(rot);
      final ball = circle(1, rot: rot);
      final sil = Silhouette(
        radii: List.generate(tri.radii.length,
            (i) => tri.radii[i] + (ball.radii[i] - tri.radii[i]) * back),
        rot: rot,
        cx: tri.cx * (1 - back),
        cy: tri.cy * (1 - back),
      );
      final fade = clamp(t / 0.8) * clamp((3.6 - t) / 0.9);
      return Pose(
        sil: sil,
        gaze: HeadGaze(
          yaw: restGaze.yaw + math.sin(t * 6.5) * 65 * (1 - back),
          pitch: -4 + back * 32,
          roll: -13,
        ),
        eyes: _pair(0.18, 0.34 + back * 0.07),
        arcs: List.generate(
          rings.length,
          (i) => ArcSpec(
            id: 'rg$i',
            seed: rings[i],
            t: t,
            opacity: fade * clamp((t - i * 0.13) / 0.3),
          ),
        ),
      );
    },
  ),
  StateDef(
    id: BloubState.burst,
    duration: 2.6,
    minDuration: 2.4,
    morph: 0.4,
    baseFace: false,
    baseBody: false,
    blinkIn: false,
    pose: (t) {
      final collapse = 1 - 0.834 * easeOutQuint(clamp(t / 0.7));
      final regrow = easeOutQuint(clamp((t - 1.7) / 0.7));
      return Pose(
        sil: circle(collapse + (1 - collapse) * regrow),
        eyeAlpha: clamp((t - 1.85) / 0.4),
        dots: particles(t),
        dotsBehind: true,
      );
    },
  ),
  StateDef(
    id: BloubState.comet,
    duration: 2.4,
    minDuration: 2.4,
    morph: 0.45,
    baseFace: false,
    baseBody: false,
    blinkIn: false,
    pose: (t) {
      final collapse = 1 - (1 - cometDot) * easeOutQuint(clamp(t / 0.55));
      final regrow = easeOutQuint(clamp((t - 1.85) / 0.6));
      final fade = clamp((t - 0.15) / 0.25) * clamp((1.95 - t) / 0.3);
      return Pose(
        sil: circle(collapse + (1 - collapse) * regrow,
            cy: math.sin(clamp(t / 1.7) * math.pi) * 0.035),
        eyeAlpha: clamp((t - 2) / 0.35),
        arcs: List.generate(
          cometRibbons.length,
          (i) => ArcSpec(
              id: 'cm$i', seed: cometRibbons[i], t: t, opacity: fade),
        ),
      );
    },
  ),
  StateDef(
    id: BloubState.swirl,
    duration: 1.3,
    minDuration: 1.3,
    morph: 0.3,
    baseFace: true,
    baseBody: true,
    blinkIn: true,
    pose: (t) => Pose(
      sil: circle(1),
      arcs: List.generate(
        3,
        (i) => ArcSpec(
          id: 'sw$i',
          seed: rings[i],
          t: t,
          opacity: clamp((t - i * 0.06) / 0.14) * clamp((1.22 - t) / 0.34),
        ),
      ),
    ),
  ),
];

/// Playback order used by `defaultCycle()`. [BloubState.swirl] is available
/// separately.
const List<BloubState> sequence = [
  BloubState.idle,
  BloubState.thinking,
  BloubState.wink,
  BloubState.wide,
  BloubState.alert,
  BloubState.notify,
  BloubState.exclaim,
  BloubState.sleep,
  BloubState.egg,
  BloubState.hexagon,
  BloubState.play,
  BloubState.orbit,
  BloubState.burst,
  BloubState.comet,
];
