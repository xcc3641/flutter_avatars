import 'dart:math' as math;

import 'math.dart';

/// Orientation of the head before projecting the eyes onto the body.
class HeadGaze {
  const HeadGaze({required this.yaw, required this.pitch, required this.roll});

  /// Horizontal turn in degrees.
  final double yaw;

  /// Vertical turn in degrees.
  final double pitch;

  /// Rotation in the image plane, in degrees.
  final double roll;

  @override
  bool operator ==(Object other) =>
      other is HeadGaze &&
      other.yaw == yaw &&
      other.pitch == pitch &&
      other.roll == roll;

  @override
  int get hashCode => Object.hash(yaw, pitch, roll);
}

/// Dimensions and orientation of one eye before the head is rotated.
class EyeCfg {
  const EyeCfg({required this.w, required this.h, this.open = 1, this.tilt});

  /// Eye width as a fraction of the resting body radius.
  final double w;

  /// Eye height as a fraction of the resting body radius.
  final double h;

  /// Resting openness from 0 (closed) to 1 (fully open).
  final double open;

  /// Eye rotation in degrees. `null` means zero.
  final double? tilt;

  @override
  bool operator ==(Object other) =>
      other is EyeCfg &&
      other.w == w &&
      other.h == h &&
      other.open == open &&
      other.tilt == tilt;

  @override
  int get hashCode => Object.hash(w, h, open, tilt);
}

/// Head orientation, eye spacing and eye shapes.
abstract class FaceGeometry {
  HeadGaze get gaze;

  /// Half the angular separation between the eyes, in degrees.
  double get split;

  /// Left and right eye settings before projection. Always two entries.
  List<EyeCfg> get eyes;
}

/// A projected eye: center and local axes.
class EyePose {
  EyePose(this.x, this.y, this.a, this.b, this.c, this.d, this.depth);

  double x;
  double y;
  double a;
  double b;
  double c;
  double d;
  double depth;
}

class Liveliness {
  const Liveliness({
    required this.dYaw,
    required this.dPitch,
    required this.dRoll,
    required this.lid,
    required this.driftX,
    required this.driftY,
    required this.breath,
  });

  final double dYaw;
  final double dPitch;
  final double dRoll;
  final double lid;
  final double driftX;
  final double driftY;
  final double breath;
}

// Measured half separation in degrees. Eye dimensions are fractions of the
// resting radius.
const double eyeSplit = 15.46;
const double eyeW = 0.186;
const double eyeH = 0.412;

const HeadGaze restGaze = HeadGaze(yaw: 28.49, pitch: 28.62, roll: -13);

double _deg(double d) => (d * math.pi) / 180;

typedef _Vec3 = (double, double, double);

(_Vec3, _Vec3) _spin(_Vec3 u, _Vec3 v, double angle) {
  final c = math.cos(angle);
  final s = math.sin(angle);
  return (
    (u.$1 * c + v.$1 * s, u.$2 * c + v.$2 * s, u.$3 * c + v.$3 * s),
    (v.$1 * c - u.$1 * s, v.$2 * c - u.$2 * s, v.$3 * c - u.$3 * s),
  );
}

// Project two tangent planes on the head sphere. Depth foreshortens the far eye.
List<EyePose> eyePoses(HeadGaze gaze, double scale, [double split = eyeSplit]) {
  _Vec3 f = (0, 0, 1);
  _Vec3 right = (1, 0, 0);
  _Vec3 down = (0, 1, 0);
  (f, right) = _spin(f, right, _deg(gaze.yaw));
  (down, f) = _spin(down, f, _deg(gaze.pitch));
  (right, down) = _spin(right, down, _deg(gaze.roll));

  EyePose build(double side) {
    final (ef, er) = _spin(f, right, _deg(split * side));
    return EyePose(
        ef.$1 * scale, ef.$2 * scale, er.$1, er.$2, down.$1, down.$2, ef.$3);
  }

  return [build(-1), build(1)];
}

final List<double> _blinks = () {
  final rng = createRng(0x5eed);
  final out = <double>[];
  var t = 1.4;
  while (t < 900) {
    out.add(t);
    t += 1.9 + rng() * 2.7;
    if (rng() < 0.18) {
      out.add(t);
      t += 0.24;
    }
  }
  return out;
}();

const double _blinkDur = 0.18;

// Leave a full resting interval between the last blink and the first one on
// the next pass.
final double _blinkPeriod = _blinks.last + 1.9 - _blinks.first;

double blinkLid(double t) {
  final phase = t.remainder(_blinkPeriod);
  var low = 0;
  var high = _blinks.length;
  while (low < high) {
    final mid = (low + high) >> 1;
    if (_blinks[mid] <= phase) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  if (low == 0) return 1;
  final start = _blinks[low - 1];
  if (phase - start >= _blinkDur) return 1;
  final k = (phase - start) / _blinkDur;
  return k < 0.45 ? 1 - k / 0.45 : (k - 0.45) / 0.55;
}

Liveliness liveliness(double t, {double wander = 1, bool blink = true}) {
  return Liveliness(
    dYaw:
        (loopNoise(t, 11.3, 0.4) * 5.5 + loopNoise(t, 3.7, 2.1) * 1.6) * wander,
    dPitch:
        (loopNoise(t, 9.1, 1.3) * 4.2 + loopNoise(t, 4.3, 0.7) * 1.3) * wander,
    dRoll: loopNoise(t, 13.7, 3.2) * 2.2 * wander,
    lid: blink ? blinkLid(t) : 1,
    driftX: loopNoise(t, 7.9, 1.9) * 0.006,
    driftY: loopNoise(t, 5.3, 0.3) * 0.007,
    breath: 1 + math.sin((t / 3.4) * math.pi * 2) * 0.005,
  );
}

double blinkScale(double lid) => 0.06 + 0.94 * clamp(lid);
