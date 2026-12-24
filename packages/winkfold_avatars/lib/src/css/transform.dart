import 'dart:math' as math;

import 'affine.dart';

/// The 2D transform primitives of CSS Transforms 2. Every function type
/// (`translateY`, `scaleX`, ...) is stored in its primitive form so lists can
/// be interpolated pairwise.
enum TransformKind { translate, scale, rotate, skew, matrix }

/// One transform function in primitive form.
///
/// - translate: `[x, y]` in px
/// - scale: `[x, y]`
/// - rotate: `[degrees]`
/// - skew: `[xDegrees, yDegrees]`
/// - matrix: `[a, b, c, d, e, f]`
class TransformFn {
  const TransformFn(this.kind, this.values);

  final TransformKind kind;
  final List<double> values;

  static TransformFn identityOf(TransformKind kind) => switch (kind) {
        TransformKind.translate => const TransformFn(TransformKind.translate, [0, 0]),
        TransformKind.scale => const TransformFn(TransformKind.scale, [1, 1]),
        TransformKind.rotate => const TransformFn(TransformKind.rotate, [0]),
        TransformKind.skew => const TransformFn(TransformKind.skew, [0, 0]),
        TransformKind.matrix => const TransformFn(TransformKind.matrix, [1, 0, 0, 1, 0, 0]),
      };

  factory TransformFn.fromAffine(Affine m) =>
      TransformFn(TransformKind.matrix, [m.a, m.b, m.c, m.d, m.e, m.f]);

  Affine toAffine() => switch (kind) {
        TransformKind.translate => Affine.translate(values[0], values[1]),
        TransformKind.scale => Affine.scale(values[0], values[1]),
        TransformKind.rotate => Affine.rotate(values[0]),
        TransformKind.skew => Affine.skew(values[0], values[1]),
        TransformKind.matrix =>
          Affine(values[0], values[1], values[2], values[3], values[4], values[5]),
      };

  @override
  bool operator ==(Object other) {
    if (other is! TransformFn || other.kind != kind) return false;
    for (var i = 0; i < values.length; i++) {
      if (values[i] != other.values[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(kind, Object.hashAll(values));

  @override
  String toString() => '${kind.name}(${values.join(', ')})';
}

/// A transform list; empty means `none`.
typedef TransformList = List<TransformFn>;

Affine transformListToAffine(TransformList list) {
  var m = Affine.identity;
  for (final fn in list) {
    m = m * fn.toAffine();
  }
  return m;
}

bool transformListsEqual(TransformList a, TransformList b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// Interpolates two transform lists the way CSS Transforms 2 describes:
/// the shorter list is padded with identity functions, matching primitives
/// are interpolated pairwise, and everything from the first mismatch on is
/// interpolated as one decomposed 2D matrix.
TransformList interpolateTransformLists(TransformList from, TransformList to, double t) {
  final n = math.max(from.length, to.length);
  final out = <TransformFn>[];
  var i = 0;
  for (; i < n; i++) {
    final a = i < from.length ? from[i] : null;
    final b = i < to.length ? to[i] : null;
    final kind = (a ?? b)!.kind;
    if (kind == TransformKind.matrix) break;
    final fa = a ?? TransformFn.identityOf(kind);
    final fb = b ?? TransformFn.identityOf(kind);
    if (fa.kind != fb.kind) break;
    out.add(TransformFn(kind, [
      for (var k = 0; k < fa.values.length; k++) _lerp(fa.values[k], fb.values[k], t),
    ]));
  }
  if (i < n) {
    final ma = transformListToAffine(i < from.length ? from.sublist(i) : const []);
    final mb = transformListToAffine(i < to.length ? to.sublist(i) : const []);
    out.add(TransformFn.fromAffine(interpolateMatrix2D(ma, mb, t)));
  }
  return out;
}

/// A 2D matrix split into translate / scale / angle / residual, as in the
/// "Decomposing a 2D matrix" algorithm of CSS Transforms.
class Decomposed2D {
  Decomposed2D({
    required this.tx,
    required this.ty,
    required this.sx,
    required this.sy,
    required this.angle,
    required this.m11,
    required this.m12,
    required this.m21,
    required this.m22,
  });

  double tx, ty, sx, sy, angle, m11, m12, m21, m22;

  @override
  String toString() =>
      'Decomposed2D(t: $tx,$ty s: $sx,$sy angle: $angle m: $m11 $m12 $m21 $m22)';
}

Decomposed2D decomposeMatrix2D(Affine m) {
  var row0x = m.a, row0y = m.b, row1x = m.c, row1y = m.d;
  var sx = math.sqrt(row0x * row0x + row0y * row0y);
  var sy = math.sqrt(row1x * row1x + row1y * row1y);
  final det = row0x * row1y - row0y * row1x;
  if (det < 0) {
    if (row0x < row1y) {
      sx = -sx;
    } else {
      sy = -sy;
    }
  }
  if (sx != 0) {
    row0x /= sx;
    row0y /= sx;
  }
  if (sy != 0) {
    row1x /= sy;
    row1y /= sy;
  }
  final angle = math.atan2(row0y, row0x);
  if (angle != 0) {
    final sn = -row0y;
    final cs = row0x;
    final m11 = row0x, m12 = row0y, m21 = row1x, m22 = row1y;
    row0x = cs * m11 + sn * m21;
    row0y = cs * m12 + sn * m22;
    row1x = -sn * m11 + cs * m21;
    row1y = -sn * m12 + cs * m22;
  }
  return Decomposed2D(
    tx: m.e,
    ty: m.f,
    sx: sx,
    sy: sy,
    angle: angle * 180 / math.pi,
    m11: row0x,
    m12: row0y,
    m21: row1x,
    m22: row1y,
  );
}

Affine recomposeMatrix2D(Decomposed2D d) {
  final residual = Affine(d.m11, d.m12, d.m21, d.m22, 0, 0);
  return Affine.translate(d.tx, d.ty) *
      residual *
      Affine.rotate(d.angle) *
      Affine.scale(d.sx, d.sy);
}

Affine interpolateMatrix2D(Affine from, Affine to, double t) {
  final a = decomposeMatrix2D(from);
  final b = decomposeMatrix2D(to);
  if ((a.sx < 0 && b.sy < 0) || (a.sy < 0 && b.sx < 0)) {
    a.sx = -a.sx;
    a.sy = -a.sy;
    a.angle += a.angle < 0 ? 180 : -180;
  }
  if (a.angle == 0) a.angle = 360;
  if (b.angle == 0) b.angle = 360;
  if ((a.angle - b.angle).abs() > 180) {
    if (a.angle > b.angle) {
      a.angle -= 360;
    } else {
      b.angle -= 360;
    }
  }
  return recomposeMatrix2D(Decomposed2D(
    tx: _lerp(a.tx, b.tx, t),
    ty: _lerp(a.ty, b.ty, t),
    sx: _lerp(a.sx, b.sx, t),
    sy: _lerp(a.sy, b.sy, t),
    angle: _lerp(a.angle, b.angle, t),
    m11: _lerp(a.m11, b.m11, t),
    m12: _lerp(a.m12, b.m12, t),
    m21: _lerp(a.m21, b.m21, t),
    m22: _lerp(a.m22, b.m22, t),
  ));
}

final _fnRe = RegExp(r'([a-zA-Z]+)\s*\(([^)]*)\)');
final _numRe = RegExp(r'([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)([a-zA-Z%]*)');

List<(double, String)> _args(String raw) => [
      for (final m in _numRe.allMatches(raw)) (double.parse(m[1]!), m[2]!.toLowerCase()),
    ];

double _angle((double, String) v) => switch (v.$2) {
      'rad' => v.$1 * 180 / math.pi,
      'turn' => v.$1 * 360,
      'grad' => v.$1 * 0.9,
      _ => v.$1,
    };

/// Parses a CSS `transform` value (`none` or a function list). Returns null
/// when the value is not understood, so callers can ignore it like a browser.
TransformList? parseCssTransform(String value) {
  final v = value.trim();
  if (v.isEmpty) return null;
  if (v == 'none') return const [];
  final out = <TransformFn>[];
  var consumed = 0;
  for (final m in _fnRe.allMatches(v)) {
    if (v.substring(consumed, m.start).trim().isNotEmpty) return null;
    consumed = m.end;
    final args = _args(m[2]!);
    final fn = _cssFunction(m[1]!, args);
    if (fn == null) return null;
    out.addAll(fn);
  }
  if (v.substring(consumed).trim().isNotEmpty) return null;
  return out;
}

List<TransformFn>? _cssFunction(String name, List<(double, String)> a) {
  double at(int i, [double fallback = 0]) => i < a.length ? a[i].$1 : fallback;
  switch (name) {
    case 'translate':
      if (a.isEmpty) return null;
      return [TransformFn(TransformKind.translate, [at(0), at(1)])];
    case 'translateX':
      return [TransformFn(TransformKind.translate, [at(0), 0])];
    case 'translateY':
      return [TransformFn(TransformKind.translate, [0, at(0)])];
    case 'scale':
      if (a.isEmpty) return null;
      return [TransformFn(TransformKind.scale, [at(0), a.length > 1 ? at(1) : at(0)])];
    case 'scaleX':
      return [TransformFn(TransformKind.scale, [at(0, 1), 1])];
    case 'scaleY':
      return [TransformFn(TransformKind.scale, [1, at(0, 1)])];
    case 'rotate':
      if (a.isEmpty) return null;
      return [TransformFn(TransformKind.rotate, [_angle(a[0])])];
    case 'skew':
      return [
        TransformFn(TransformKind.skew, [
          a.isNotEmpty ? _angle(a[0]) : 0,
          a.length > 1 ? _angle(a[1]) : 0,
        ]),
      ];
    case 'skewX':
      return [TransformFn(TransformKind.skew, [a.isNotEmpty ? _angle(a[0]) : 0, 0])];
    case 'skewY':
      return [TransformFn(TransformKind.skew, [0, a.isNotEmpty ? _angle(a[0]) : 0])];
    case 'matrix':
      if (a.length != 6) return null;
      return [TransformFn(TransformKind.matrix, [for (final x in a) x.$1])];
  }
  return null;
}

/// Parses an SVG `transform` attribute (unitless numbers, `rotate(a cx cy)`).
TransformList parseSvgTransform(String value) {
  final out = <TransformFn>[];
  for (final m in _fnRe.allMatches(value)) {
    final a = [for (final x in _args(m[2]!)) x.$1];
    double at(int i, [double fallback = 0]) => i < a.length ? a[i] : fallback;
    switch (m[1]) {
      case 'translate':
        out.add(TransformFn(TransformKind.translate, [at(0), at(1)]));
      case 'scale':
        out.add(TransformFn(TransformKind.scale, [at(0, 1), a.length > 1 ? at(1) : at(0, 1)]));
      case 'rotate':
        if (a.length >= 3) {
          out
            ..add(TransformFn(TransformKind.translate, [a[1], a[2]]))
            ..add(TransformFn(TransformKind.rotate, [a[0]]))
            ..add(TransformFn(TransformKind.translate, [-a[1], -a[2]]));
        } else {
          out.add(TransformFn(TransformKind.rotate, [at(0)]));
        }
      case 'skewX':
        out.add(TransformFn(TransformKind.skew, [at(0), 0]));
      case 'skewY':
        out.add(TransformFn(TransformKind.skew, [0, at(0)]));
      case 'matrix':
        if (a.length == 6) out.add(TransformFn(TransformKind.matrix, a));
    }
  }
  return out;
}
