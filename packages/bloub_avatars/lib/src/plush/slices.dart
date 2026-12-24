import 'dart:math' as math;

import 'catalogue.dart';

/// One slice of an eye texture: destination rect and normalized source span.
class PadPiece {
  const PadPiece({
    required this.vertical,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.s0,
    required this.s1,
  });

  /// Whether the slice samples the vertical (`y`) texture.
  final bool vertical;
  final double x;
  final double y;
  final double w;
  final double h;

  /// Start and end of the sampled span along the long axis, from 0 to 1.
  final double s0;
  final double s1;
}

const double stripLength = 0.5;
const int stripCount = 3;

// Mirror the rounded ends and repeat only the middle strip to preserve the felt
// texture.
List<PadPiece> padPieces(PlushPad pad, double w, double h) {
  final shortSide = math.min(w, h);
  final horizontal = w >= h;
  final e = (math.max(w, h) - shortSide) / 2;
  final sa = horizontal ? pad.kw * shortSide : pad.kh * shortSide;
  final sb = horizontal ? pad.kh * shortSide : pad.kw * shortSide;
  final l = stripLength * shortSide;
  final total = sa + 2 * l;

  PadPiece makePiece(double a0, double a1, double i0, double i1) => horizontal
      ? PadPiece(
          vertical: false,
          x: a0,
          y: -sb / 2,
          w: a1 - a0,
          h: sb,
          s0: i0 / total,
          s1: i1 / total,
        )
      : PadPiece(
          vertical: true,
          x: -sb / 2,
          y: a0,
          w: sb,
          h: a1 - a0,
          s0: i0 / total,
          s1: i1 / total,
        );

  final out = <PadPiece>[];
  void addPair(double a0, double a1, double i0, double i1) {
    out.add(makePiece(a0, a1, i0, i1));
    out.add(makePiece(-a1, -a0, total - i1, total - i0));
  }

  final p = math.max(l, e / stripCount);
  if (p == l) {
    addPair(-e - sa / 2, math.min(-e + l, 0.0), 0, sa / 2 + math.min(e, l));
  } else {
    addPair(-e - sa / 2, -e, 0, sa / 2);
  }
  for (var k = p == l ? 1 : 0; k * p < e - 1e-9 * shortSide; k++) {
    final a0 = -e + k * p;
    final a1 = math.min(a0 + p, 0.0);
    final i0 = sa / 2 + (k % 2) * l;
    addPair(a0, a1, i0, i0 + ((a1 - a0) / p) * l);
  }
  return out;
}

/// Largest absolute x and y reached by [pieces].
({double x, double y}) padExtent(List<PadPiece> pieces) {
  var x = 0.0;
  var y = 0.0;
  for (final m in pieces) {
    x = math.max(x, math.max(m.x.abs(), (m.x + m.w).abs()));
    y = math.max(y, math.max(m.y.abs(), (m.y + m.h).abs()));
  }
  return (x: x, y: y);
}
