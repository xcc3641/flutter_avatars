import 'dart:math' as math;

import '../core/decor.dart';
import '../core/engine.dart';
import '../core/math.dart';

/// Animation used when the plush character, shape or colour changes.
enum PlushTransition { flip, pop, warp, dissolve, cut }

/// Which body texture(s) to draw.
enum BodyLayer { before, after, both }

class TransitionFrame {
  const TransitionFrame({
    required this.body,
    required this.blend,
    required this.sx,
    required this.sy,
    required this.switched,
    required this.finished,
  });

  final BodyLayer body;
  final double blend;
  final double sx;
  final double sy;
  final bool switched;
  final bool finished;
}

const double _morph = BotEngine.shapeMorph;
const double shrinkTime = _morph / 2;

/// Duration of each transition in seconds.
double transitionDuration(PlushTransition t) => switch (t) {
      PlushTransition.warp => _morph,
      PlushTransition.dissolve => _morph,
      PlushTransition.flip => _morph * 2,
      PlushTransition.pop => shrinkTime + notifTime,
      PlushTransition.cut => 0,
    };

const TransitionFrame initialFrame = TransitionFrame(
    body: BodyLayer.before,
    blend: 0,
    sx: 1,
    sy: 1,
    switched: false,
    finished: false);

const TransitionFrame finalFrame = TransitionFrame(
    body: BodyLayer.after,
    blend: 1,
    sx: 1,
    sy: 1,
    switched: true,
    finished: true);

// Switch eyes and body together when the visible side changes.
TransitionFrame transitionFrame(PlushTransition transition, double s) {
  if (s < 0) return initialFrame;
  if (transition == PlushTransition.cut ||
      s >= transitionDuration(transition)) {
    return finalFrame;
  }
  final k = s / transitionDuration(transition);
  switch (transition) {
    case PlushTransition.warp:
    case PlushTransition.dissolve:
      return TransitionFrame(
          body: BodyLayer.both,
          blend: easeOutQuint(k),
          sx: 1,
          sy: 1,
          switched: true,
          finished: false);
    case PlushTransition.flip:
      final e = easeInOutCubic(k);
      final after = e >= 0.5;
      return TransitionFrame(
        body: after ? BodyLayer.after : BodyLayer.before,
        blend: after ? 1 : 0,
        sx: math.cos(math.pi * e).abs(),
        sy: 1,
        switched: after,
        finished: false,
      );
    case PlushTransition.pop:
      if (s < shrinkTime) {
        final e = 1 - easeInOutCubic(s / shrinkTime);
        return TransitionFrame(
            body: BodyLayer.before,
            blend: 0,
            sx: e,
            sy: e,
            switched: false,
            finished: false);
      }
      final t = s - shrinkTime;
      final e = easeOutQuint(clamp(t / notifTime)) * popCurve(t);
      return TransitionFrame(
          body: BodyLayer.after,
          blend: 1,
          sx: e,
          sy: e,
          switched: true,
          finished: false);
    case PlushTransition.cut:
      return finalFrame;
  }
}
