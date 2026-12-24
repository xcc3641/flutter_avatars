import 'face.dart';
import 'math.dart';

EyeCfg _eye(double w, double h, [double tilt = 0, double open = 1]) =>
    EyeCfg(w: w, h: h, tilt: tilt, open: open);

List<EyeCfg> _pair(double w, double h, [double tilt = 0, double open = 1]) =>
    [_eye(w, h, tilt, open), _eye(w, h, -tilt, open)];

/// Head orientation, eye spacing and eye shapes for a resting face.
///
/// Use one of the 16 presets, such as [BloubExpression.curious], or build a
/// custom face. Faces are compared by value.
class BloubExpression implements FaceGeometry {
  const BloubExpression({
    required this.id,
    required this.gaze,
    required this.split,
    required this.eyes,
  });

  /// A name for this face. Custom expressions may use any string.
  final String id;

  /// Resting head orientation in degrees.
  @override
  final HeadGaze gaze;

  /// Half the angular separation between the eyes, in degrees.
  @override
  final double split;

  /// Left and right eye settings before projection. Exactly two entries.
  @override
  final List<EyeCfg> eyes;

  static final BloubExpression neutral = BloubExpression(
    id: 'neutral',
    gaze: restGaze,
    split: eyeSplit,
    eyes: [_eye(eyeW, eyeH), _eye(eyeW, eyeH)],
  );
  static final BloubExpression attentive = BloubExpression(
    id: 'attentive',
    gaze: const HeadGaze(yaw: 4, pitch: 5, roll: -4),
    split: 16,
    eyes: _pair(0.21, 0.44),
  );
  static final BloubExpression surprised = BloubExpression(
    id: 'surprised',
    gaze: const HeadGaze(yaw: 3, pitch: -3, roll: 0),
    split: 19,
    eyes: _pair(0.45, 0.47),
  );
  static final BloubExpression excited = BloubExpression(
    id: 'excited',
    gaze: const HeadGaze(yaw: 6, pitch: -14, roll: 0),
    split: 19.5,
    eyes: _pair(0.4, 0.56, -10),
  );
  static final BloubExpression happy = BloubExpression(
    id: 'happy',
    gaze: const HeadGaze(yaw: 5, pitch: 9, roll: 0),
    split: 17,
    eyes: _pair(0.27, 0.17, 14),
  );
  static final BloubExpression laughing = BloubExpression(
    id: 'laughing',
    gaze: const HeadGaze(yaw: 4, pitch: 14, roll: 0),
    split: 18,
    eyes: _pair(0.34, 0.13, 20),
  );
  static final BloubExpression angry = BloubExpression(
    id: 'angry',
    gaze: const HeadGaze(yaw: 3, pitch: 7, roll: 0),
    split: 17,
    eyes: _pair(0.34, 0.15, 30),
  );
  static final BloubExpression sad = BloubExpression(
    id: 'sad',
    gaze: const HeadGaze(yaw: 3, pitch: -13, roll: 0),
    split: 16,
    eyes: _pair(0.22, 0.4, -28),
  );
  static final BloubExpression scared = BloubExpression(
    id: 'scared',
    gaze: const HeadGaze(yaw: 2, pitch: -20, roll: 0),
    split: 20.5,
    eyes: _pair(0.4, 0.6),
  );
  static final BloubExpression wary = BloubExpression(
    id: 'wary',
    gaze: const HeadGaze(yaw: 12, pitch: 6, roll: -6),
    split: 16,
    eyes: [_eye(0.21, 0.4), _eye(0.22, 0.15)],
  );
  static final BloubExpression confused = BloubExpression(
    id: 'confused',
    gaze: const HeadGaze(yaw: -14, pitch: 3, roll: 8),
    split: 16.5,
    eyes: [_eye(0.2, 0.44, -18), _eye(0.28, 0.17, 14)],
  );
  static final BloubExpression curious = BloubExpression(
    id: 'curious',
    gaze: const HeadGaze(yaw: 16, pitch: -9, roll: -15),
    split: 16.5,
    eyes: [_eye(0.24, 0.46, -8), _eye(0.2, 0.38, -8)],
  );
  static final BloubExpression proud = BloubExpression(
    id: 'proud',
    gaze: const HeadGaze(yaw: 5, pitch: 17, roll: 0),
    split: 17,
    eyes: _pair(0.3, 0.15, 18),
  );
  static final BloubExpression shy = BloubExpression(
    id: 'shy',
    gaze: const HeadGaze(yaw: -19, pitch: -14, roll: -7),
    split: 14,
    eyes: _pair(0.17, 0.3),
  );
  static final BloubExpression unimpressed = BloubExpression(
    id: 'unimpressed',
    gaze: const HeadGaze(yaw: -22, pitch: 2, roll: 0),
    split: 16,
    eyes: _pair(0.3, 0.12),
  );
  static final BloubExpression sleepy = BloubExpression(
    id: 'sleepy',
    gaze: const HeadGaze(yaw: 6, pitch: -9, roll: -3),
    split: 16,
    eyes: _pair(0.2, 0.42, 0, 0.42),
  );

  /// The 16 built-in faces, in upstream order.
  static final List<BloubExpression> values = [
    neutral,
    attentive,
    surprised,
    excited,
    happy,
    laughing,
    angry,
    sad,
    scared,
    wary,
    confused,
    curious,
    proud,
    shy,
    unimpressed,
    sleepy,
  ];

  /// Look up a preset by [id], or `null`.
  static BloubExpression? byId(String id) {
    for (final e in values) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Blend the face geometry from [a] at 0 to [b] at 1. The result uses the
  /// ID of [b].
  static BloubExpression blend(BloubExpression a, BloubExpression b, double t) {
    final f = blendFace(a, b, t);
    return BloubExpression(
        id: b.id, gaze: f.gaze, split: f.split, eyes: f.eyes);
  }

  @override
  bool operator ==(Object other) =>
      other is BloubExpression &&
      other.id == id &&
      other.gaze == gaze &&
      other.split == split &&
      other.eyes.length == eyes.length &&
      other.eyes[0] == eyes[0] &&
      other.eyes[1] == eyes[1];

  @override
  int get hashCode => Object.hash(id, gaze, split, eyes[0], eyes[1]);

  @override
  String toString() => 'BloubExpression($id)';
}

EyeCfg _lerpEyeCfg(EyeCfg a, EyeCfg b, double t) => EyeCfg(
      w: lerp(a.w, b.w, t),
      h: lerp(a.h, b.h, t),
      tilt: lerp(a.tilt ?? 0, b.tilt ?? 0, t),
      open: lerp(a.open, b.open, t),
    );

/// Plain face geometry produced by blending.
class Face implements FaceGeometry {
  const Face(this.gaze, this.split, this.eyes);

  @override
  final HeadGaze gaze;
  @override
  final double split;
  @override
  final List<EyeCfg> eyes;
}

Face blendFace(FaceGeometry a, FaceGeometry b, double t) => Face(
      HeadGaze(
        yaw: lerp(a.gaze.yaw, b.gaze.yaw, t),
        pitch: lerp(a.gaze.pitch, b.gaze.pitch, t),
        roll: lerp(a.gaze.roll, b.gaze.roll, t),
      ),
      lerp(a.split, b.split, t),
      [
        _lerpEyeCfg(a.eyes[0], b.eyes[0], t),
        _lerpEyeCfg(a.eyes[1], b.eyes[1], t)
      ],
    );
