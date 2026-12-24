import 'math.dart';

/// Gaze override applied on top of a pose or expression.
class Look {
  const Look({
    required this.yaw,
    required this.pitch,
    required this.mix,
    required this.spin,
    required this.wander,
    this.blink,
  });

  /// Target horizontal rotation in degrees.
  final double yaw;

  /// Target vertical rotation in degrees.
  final double pitch;

  /// Blend from the pose direction at 0 to the target direction at 1.
  final double mix;

  /// Additional rotation in degrees subtracted from yaw after blending.
  final double spin;

  /// Automatic gaze drift multiplier. Use 0 to disable drift.
  final double wander;

  /// Blink strength from 0 (disabled) to 1 (full). `null` means 1.
  final double? blink;

  Look copyWith({double? spin}) => Look(
        yaw: yaw,
        pitch: pitch,
        mix: mix,
        spin: spin ?? this.spin,
        wander: wander,
        blink: blink,
      );

  @override
  bool operator ==(Object other) =>
      other is Look &&
      other.yaw == yaw &&
      other.pitch == pitch &&
      other.mix == mix &&
      other.spin == spin &&
      other.wander == wander &&
      other.blink == blink;

  @override
  int get hashCode => Object.hash(yaw, pitch, mix, spin, wander, blink);
}

/// Compute a gaze target from the elapsed seconds since the script started.
typedef GazeScript = Look Function(double t);

const double yawMax = 16;
const double pitchMax = 13;
const double gazePitch = 10;
const double gazeTurn = 26;
const double gazeSpin = 360;

/// Duration in seconds of the turn into or out of pointer tracking.
const double turnTime = 1.1;

/// Duration of the full turn produced by [spinLook], in seconds.
const double spinTime = 1.5;

/// Gaze script that makes one full turn over [spinTime] seconds and settles
/// into the pose.
Look spinLook(double t) => Look(
      yaw: 0,
      pitch: 0,
      mix: 0,
      spin: gazeSpin * (1 - easeInOutCubic(clamp(t / spinTime))),
      wander: 1,
    );

/// Convert normalized pointer offsets and turn progress into a gaze target.
///
/// [nx] and [ny] are in `[-1, 1]`, positive to the right and downwards.
Look lookTarget({
  required double nx,
  required double ny,
  required double turnProgress,
  required bool pointer,
}) =>
    Look(
      yaw: -gazeTurn + nx * yawMax,
      pitch: gazePitch - ny * pitchMax,
      mix: turnProgress,
      spin: gazeSpin * (1 - turnProgress),
      wander: pointer ? 0 : 1,
    );
