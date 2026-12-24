import 'dart:math' as math;

/// A CSS easing function.
abstract class TimingFunction {
  const TimingFunction();

  double transform(double t);

  static const linear = _Linear();
  static const ease = CubicBezier(.25, .1, .25, 1);
  static const easeIn = CubicBezier(.42, 0, 1, 1);
  static const easeOut = CubicBezier(0, 0, .58, 1);
  static const easeInOut = CubicBezier(.42, 0, .58, 1);
}

class _Linear extends TimingFunction {
  const _Linear();

  @override
  double transform(double t) => t;

  @override
  String toString() => 'linear';
}

/// `cubic-bezier(x1, y1, x2, y2)`, solved like browsers do (Newton's method
/// with a bisection fallback).
class CubicBezier extends TimingFunction {
  const CubicBezier(this.x1, this.y1, this.x2, this.y2);

  final double x1, y1, x2, y2;

  double _sample(double a1, double a2, double t) {
    final c = 3 * a1;
    final b = 3 * (a2 - a1) - c;
    final a = 1 - c - b;
    return ((a * t + b) * t + c) * t;
  }

  double _sampleDerivX(double t) {
    final c = 3 * x1;
    final b = 3 * (x2 - x1) - c;
    final a = 1 - c - b;
    return (3 * a * t + 2 * b) * t + c;
  }

  double _solveX(double x) {
    const eps = 1e-7;
    var t = x;
    for (var i = 0; i < 8; i++) {
      final err = _sample(x1, x2, t) - x;
      if (err.abs() < eps) return t;
      final d = _sampleDerivX(t);
      if (d.abs() < 1e-6) break;
      t -= err / d;
    }
    var lo = 0.0, hi = 1.0;
    t = x;
    if (t < lo) return lo;
    if (t > hi) return hi;
    while (lo < hi) {
      final v = _sample(x1, x2, t);
      if ((v - x).abs() < eps) return t;
      if (x > v) {
        lo = t;
      } else {
        hi = t;
      }
      t = (hi - lo) / 2 + lo;
      if (hi - lo < eps) break;
    }
    return t;
  }

  @override
  double transform(double t) {
    if (t <= 0) {
      if (x1 > 0) return y1 / x1 * t;
      if (y1 == 0 && x2 > 0) return y2 / x2 * t;
      return 0;
    }
    if (t >= 1) {
      if (x2 < 1) return 1 + (y2 - 1) / (x2 - 1) * (t - 1);
      return 1;
    }
    return _sample(y1, y2, _solveX(t));
  }

  @override
  bool operator ==(Object other) =>
      other is CubicBezier && other.x1 == x1 && other.y1 == y1 && other.x2 == x2 && other.y2 == y2;

  @override
  int get hashCode => Object.hash(x1, y1, x2, y2);

  @override
  String toString() => 'cubic-bezier($x1,$y1,$x2,$y2)';
}

enum StepPosition { jumpStart, jumpEnd, jumpNone, jumpBoth }

class Steps extends TimingFunction {
  const Steps(this.count, this.position);

  final int count;
  final StepPosition position;

  @override
  double transform(double t) {
    final jumps = switch (position) {
      StepPosition.jumpNone => count - 1,
      StepPosition.jumpBoth => count + 1,
      _ => count,
    };
    var step = (t * count).floor();
    if (position == StepPosition.jumpStart || position == StepPosition.jumpBoth) step += 1;
    if (t >= 0 && step < 0) step = 0;
    if (t <= 1 && step > jumps) step = jumps;
    return jumps <= 0 ? 0 : step / jumps;
  }
}

final _cubicRe = RegExp(r'^cubic-bezier\(([^)]*)\)$');
final _stepsRe = RegExp(r'^steps\(\s*(\d+)\s*(?:,\s*([a-z-]+)\s*)?\)$');

TimingFunction? parseTimingFunction(String raw) {
  final v = raw.trim();
  switch (v) {
    case 'linear':
      return TimingFunction.linear;
    case 'ease':
      return TimingFunction.ease;
    case 'ease-in':
      return TimingFunction.easeIn;
    case 'ease-out':
      return TimingFunction.easeOut;
    case 'ease-in-out':
      return TimingFunction.easeInOut;
    case 'step-start':
      return const Steps(1, StepPosition.jumpStart);
    case 'step-end':
      return const Steps(1, StepPosition.jumpEnd);
  }
  final cubic = _cubicRe.firstMatch(v);
  if (cubic != null) {
    final n = cubic[1]!.split(',').map((s) => double.tryParse(s.trim())).toList();
    if (n.length != 4 || n.contains(null)) return null;
    return CubicBezier(n[0]!, n[1]!, n[2]!, n[3]!);
  }
  final steps = _stepsRe.firstMatch(v);
  if (steps != null) {
    final pos = switch (steps[2]) {
      'jump-start' || 'start' => StepPosition.jumpStart,
      'jump-none' => StepPosition.jumpNone,
      'jump-both' => StepPosition.jumpBoth,
      _ => StepPosition.jumpEnd,
    };
    return Steps(int.parse(steps[1]!), pos);
  }
  return null;
}

/// Parses `1.2s` / `340ms` into milliseconds.
double? parseTime(String raw) {
  final v = raw.trim();
  if (v.endsWith('ms')) return double.tryParse(v.substring(0, v.length - 2));
  if (v.endsWith('s')) {
    final n = double.tryParse(v.substring(0, v.length - 1));
    return n == null ? null : n * 1000;
  }
  return null;
}

/// Splits on [sep] at parenthesis depth zero.
List<String> splitTopLevel(String value, String sep) {
  final out = <String>[];
  var depth = 0;
  var start = 0;
  for (var i = 0; i < value.length; i++) {
    final ch = value[i];
    if (ch == '(') {
      depth++;
    } else if (ch == ')') {
      depth--;
    } else if (depth == 0 && ch == sep) {
      out.add(value.substring(start, i));
      start = i + 1;
    }
  }
  out.add(value.substring(start));
  return out;
}

/// Splits a value into whitespace-separated tokens, keeping functions whole.
List<String> tokenize(String value) {
  final out = <String>[];
  var depth = 0;
  final buf = StringBuffer();
  for (var i = 0; i < value.length; i++) {
    final ch = value[i];
    if (ch == '(') depth++;
    if (ch == ')') depth--;
    if (depth == 0 && (ch == ' ' || ch == '\t' || ch == '\n')) {
      if (buf.isNotEmpty) out.add(buf.toString());
      buf.clear();
    } else {
      buf.write(ch);
    }
  }
  if (buf.isNotEmpty) out.add(buf.toString());
  return out;
}

/// Replaces `var(--x, fallback)` references with values from [vars].
/// Returns null when a reference cannot be resolved (the declaration is then
/// "invalid at computed-value time").
String? substituteVars(String value, Map<String, String> vars, [int depth = 0]) {
  if (!value.contains('var(')) return value;
  if (depth > 16) return null;
  final out = StringBuffer();
  var i = 0;
  while (i < value.length) {
    final at = value.indexOf('var(', i);
    if (at < 0) {
      out.write(value.substring(i));
      break;
    }
    out.write(value.substring(i, at));
    var level = 0;
    var end = at + 3;
    for (; end < value.length; end++) {
      if (value[end] == '(') level++;
      if (value[end] == ')') {
        level--;
        if (level == 0) break;
      }
    }
    if (end >= value.length) return null;
    final inner = value.substring(at + 4, end);
    final comma = splitTopLevel(inner, ',');
    final name = comma.first.trim();
    final fallback = comma.length > 1 ? comma.sublist(1).join(',').trim() : null;
    final resolved = vars[name] ?? fallback;
    if (resolved == null) return null;
    final nested = substituteVars(resolved, vars, depth + 1);
    if (nested == null) return null;
    out.write(nested);
    i = end + 1;
  }
  return out.toString();
}

/// One axis of `transform-origin`.
class OriginComponent {
  const OriginComponent.percent(this.value) : isPercent = true;
  const OriginComponent.px(this.value) : isPercent = false;

  final double value;
  final bool isPercent;

  double resolve(double start, double extent) =>
      isPercent ? start + extent * value / 100 : start + value;
}

class TransformOrigin {
  const TransformOrigin(this.x, this.y);

  static const zero = TransformOrigin(OriginComponent.px(0), OriginComponent.px(0));
  static const center = TransformOrigin(OriginComponent.percent(50), OriginComponent.percent(50));

  final OriginComponent x, y;
}

OriginComponent? _originToken(String t) {
  switch (t) {
    case 'left' || 'top':
      return const OriginComponent.percent(0);
    case 'center':
      return const OriginComponent.percent(50);
    case 'right' || 'bottom':
      return const OriginComponent.percent(100);
  }
  if (t.endsWith('%')) {
    final n = double.tryParse(t.substring(0, t.length - 1));
    return n == null ? null : OriginComponent.percent(n);
  }
  final px = t.endsWith('px') ? t.substring(0, t.length - 2) : t;
  final n = double.tryParse(px);
  return n == null ? null : OriginComponent.px(n);
}

TransformOrigin? parseTransformOrigin(String raw) {
  final tokens = tokenize(raw.trim());
  if (tokens.isEmpty) return null;
  if (tokens.length == 1) {
    final t = tokens.first;
    final c = _originToken(t);
    if (c == null) return null;
    if (t == 'top' || t == 'bottom') {
      return TransformOrigin(const OriginComponent.percent(50), c);
    }
    return TransformOrigin(c, const OriginComponent.percent(50));
  }
  var a = tokens[0], b = tokens[1];
  const vertical = {'top', 'bottom'};
  const horizontal = {'left', 'right'};
  if (vertical.contains(a) || horizontal.contains(b)) {
    final tmp = a;
    a = b;
    b = tmp;
  }
  final x = _originToken(a);
  final y = _originToken(b);
  if (x == null || y == null) return null;
  return TransformOrigin(x, y);
}

double? parseOpacity(String raw) {
  final v = raw.trim();
  final n = v.endsWith('%')
      ? (double.tryParse(v.substring(0, v.length - 1)) ?? double.nan) / 100
      : double.tryParse(v);
  if (n == null || n.isNaN) return null;
  return math.max(0, math.min(1, n));
}
