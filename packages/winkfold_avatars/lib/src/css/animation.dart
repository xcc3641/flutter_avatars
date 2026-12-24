import 'dart:math' as math;

import 'stylesheet.dart';
import 'transform.dart';
import 'values.dart';

enum AnimationDirection { normal, reverse, alternate, alternateReverse }

enum AnimationFillMode { none, forwards, backwards, both }

/// One layer of an element's computed `animation-*` longhands.
class AnimationSpec {
  const AnimationSpec({
    required this.name,
    required this.duration,
    required this.timing,
    required this.delay,
    required this.iterations,
    required this.direction,
    required this.fillMode,
    required this.paused,
  });

  final String name;

  /// Milliseconds.
  final double duration;
  final TimingFunction timing;

  /// Milliseconds.
  final double delay;
  final double iterations;
  final AnimationDirection direction;
  final AnimationFillMode fillMode;
  final bool paused;

  bool get fillsBackwards =>
      fillMode == AnimationFillMode.backwards || fillMode == AnimationFillMode.both;
  bool get fillsForwards =>
      fillMode == AnimationFillMode.forwards || fillMode == AnimationFillMode.both;
}

/// Builds the animation layers from computed longhand values (comma lists).
/// Lists shorter than `animation-name` repeat, as CSS specifies.
List<AnimationSpec> resolveAnimations(Map<String, String> computed) {
  final namesRaw = computed['animation-name'];
  if (namesRaw == null) return const [];
  final names = splitTopLevel(namesRaw, ',').map((s) => s.trim()).toList();
  List<String> list(String prop, String fallback) =>
      splitTopLevel(computed[prop] ?? fallback, ',').map((s) => s.trim()).toList();
  final durations = list('animation-duration', '0s');
  final timings = list('animation-timing-function', 'ease');
  final delays = list('animation-delay', '0s');
  final counts = list('animation-iteration-count', '1');
  final directions = list('animation-direction', 'normal');
  final fills = list('animation-fill-mode', 'none');
  final states = list('animation-play-state', 'running');
  final out = <AnimationSpec>[];
  for (var i = 0; i < names.length; i++) {
    final name = names[i];
    if (name == 'none' || name.isEmpty) continue;
    String at(List<String> l) => l[i % l.length];
    final count = at(counts);
    out.add(AnimationSpec(
      name: name,
      duration: math.max(0, parseTime(at(durations)) ?? 0),
      timing: parseTimingFunction(at(timings)) ?? TimingFunction.ease,
      delay: parseTime(at(delays)) ?? 0,
      iterations: count == 'infinite' ? double.infinity : math.max(0, double.tryParse(count) ?? 1),
      direction: switch (at(directions)) {
        'reverse' => AnimationDirection.reverse,
        'alternate' => AnimationDirection.alternate,
        'alternate-reverse' => AnimationDirection.alternateReverse,
        _ => AnimationDirection.normal,
      },
      fillMode: switch (at(fills)) {
        'forwards' => AnimationFillMode.forwards,
        'backwards' => AnimationFillMode.backwards,
        'both' => AnimationFillMode.both,
        _ => AnimationFillMode.none,
      },
      paused: at(states) == 'paused',
    ));
  }
  return out;
}

/// A keyframe for one property.
class PropertyKeyframe<T> {
  const PropertyKeyframe(this.offset, this.value, this.easing);

  final double offset;
  final T value;

  /// Easing toward the next keyframe; null means the animation's own.
  final TimingFunction? easing;
}

/// The keyframes of one `@keyframes` rule as seen by one element (custom
/// properties already substituted), split by animated property.
class KeyframeEffect {
  KeyframeEffect(this.transform, this.opacity);

  final List<PropertyKeyframe<TransformList?>> transform;
  final List<PropertyKeyframe<double?>> opacity;

  bool get animatesTransform => transform.isNotEmpty;
  bool get animatesOpacity => opacity.isNotEmpty;

  /// [vars] are the element's custom properties; implicit 0%/100% frames
  /// use the underlying value (`null` placeholder, filled in at sample time).
  static KeyframeEffect build(KeyframesRule rule, Map<String, String> vars) {
    final t = <double, (TransformList?, TimingFunction?)>{};
    final o = <double, (double?, TimingFunction?)>{};
    for (final block in rule.blocks) {
      TimingFunction? easing;
      String? transformRaw, opacityRaw;
      for (final d in block.declarations) {
        final value = substituteVars(d.value, vars);
        if (value == null) continue;
        switch (d.property) {
          case 'animation-timing-function':
            easing = parseTimingFunction(value) ?? easing;
          case 'transform':
            transformRaw = value;
          case 'opacity':
            opacityRaw = value;
        }
      }
      final tv = transformRaw == null ? null : parseCssTransform(transformRaw);
      final ov = opacityRaw == null ? null : parseOpacity(opacityRaw);
      for (final off in block.offsets) {
        if (tv != null) t[off] = (tv, easing);
        if (ov != null) o[off] = (ov, easing);
      }
    }
    List<PropertyKeyframe<V?>> frames<V>(Map<double, (V?, TimingFunction?)> m) {
      if (m.isEmpty) return [];
      final keys = m.keys.toList()..sort();
      final out = [for (final k in keys) PropertyKeyframe<V?>(k, m[k]!.$1, m[k]!.$2)];
      if (keys.first != 0) out.insert(0, PropertyKeyframe<V?>(0, null, null));
      if (keys.last != 1) out.add(PropertyKeyframe<V?>(1, null, null));
      return out;
    }

    return KeyframeEffect(frames(t), frames(o));
  }
}

/// Computes the iteration progress of [spec] after [localTime] ms of the
/// animation's own clock, or null when it has no effect (outside its active
/// interval without fill).
double? iterationProgress(AnimationSpec spec, double localTime) {
  final active = localTime - spec.delay;
  final total = spec.duration * spec.iterations;
  double overall;
  if (active < 0) {
    if (!spec.fillsBackwards) return null;
    overall = 0;
  } else if (spec.iterations.isFinite && active >= total) {
    if (!spec.fillsForwards) return null;
    overall = spec.iterations;
  } else {
    overall = spec.duration <= 0 ? spec.iterations : active / spec.duration;
  }
  if (overall.isInfinite) overall = 0;
  var iteration = overall.floor();
  var progress = overall - iteration;
  if (progress == 0 && overall > 0 && (overall >= spec.iterations || active >= total)) {
    // Ended exactly on an iteration boundary: hold the end of the last one.
    progress = 1;
    iteration -= 1;
  }
  final forward = switch (spec.direction) {
    AnimationDirection.normal => true,
    AnimationDirection.reverse => false,
    AnimationDirection.alternate => iteration.isEven,
    AnimationDirection.alternateReverse => iteration.isOdd,
  };
  return forward ? progress : 1 - progress;
}

/// Samples a property track at iteration [progress].
T sampleTrack<T>(
  List<PropertyKeyframe<T?>> frames,
  double progress,
  T underlying,
  TimingFunction defaultEasing,
  T Function(T a, T b, double t) lerp,
) {
  var i = 0;
  while (i < frames.length - 2 && progress >= frames[i + 1].offset) {
    i++;
  }
  final a = frames[i];
  final b = frames[i + 1];
  final from = a.value ?? underlying;
  final to = b.value ?? underlying;
  final span = b.offset - a.offset;
  if (span <= 0) return to;
  final local = (progress - a.offset) / span;
  final eased = (a.easing ?? defaultEasing).transform(local);
  return lerp(from, to, eased);
}
