import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../core/contour.dart';
import '../core/decor.dart';
import '../core/engine.dart';
import '../core/geometry.dart';

const Rect _view =
    Rect.fromLTWH(-halfViewBox, -halfViewBox, viewBoxSize, viewBoxSize);

/// Outline of the body as a Flutter path.
Path bodyPathOf(BotFrame frame) {
  final pts = frame.bodyPoints;
  final path = Path()..moveTo(pts[0].x, pts[0].y);
  for (final c in frame.bodyCubics) {
    path.cubicTo(c.c1x, c.c1y, c.c2x, c.c2y, c.x, c.y);
  }
  return path..close();
}

/// Affine `[a, b, c, d, e, f]` as a 4x4 column-major matrix.
Float64List matrixOf(List<double> m) => Float64List.fromList([
      m[0], m[1], 0, 0, //
      m[2], m[3], 0, 0, //
      0, 0, 1, 0, //
      m[4], m[5], 0, 1,
    ]);

/// The eye capsule before its transform.
RRect capsuleOf(double w, double h) {
  final hw = math.max(w, 0.01) / 2;
  final hh = math.max(h, 0.01) / 2;
  final r = math.min(hw, hh);
  return RRect.fromLTRBR(-hw, -hh, hw, hh, Radius.circular(r));
}

Path _arcPath(ArcRender arc, List<ArcSegment> segments) {
  final path = Path();
  for (final s in segments) {
    final steps = math.max(2, ((s.to - s.from) / 0.03).ceil());
    for (var i = 0; i <= steps; i++) {
      final (x, y) = arc.point(s.from + (s.to - s.from) * i / steps);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
  }
  return path;
}

/// Draw the back or front halves of the orbits.
void paintArcs(Canvas canvas, List<ArcRender> arcs, {required bool front}) {
  for (final arc in arcs) {
    final segments = front ? arc.front : arc.back;
    if (segments.isEmpty) continue;
    final g = arc.gradient;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = arc.width
      ..color = Color.fromRGBO(0, 0, 0, arc.opacity.clamp(0.0, 1.0))
      ..shader = ui.Gradient.linear(
        Offset(g[0], g[1]),
        Offset(g[2], g[3]),
        [for (final c in arc.stops) Color(0xFF000000 | c)],
        const [0, 0.5, 1],
      );
    canvas.drawPath(_arcPath(arc, segments), paint);
  }
}

void _paintDots(Canvas canvas, BotFrame frame, Color ink, Color paper) {
  for (final dot in frame.dots) {
    final base = dot.depth == null
        ? ink
        : Color.lerp(paper, ink, dot.depth!.clamp(0.0, 1.0))!;
    final paint = Paint()
      ..color = base.withValues(alpha: base.a * dot.opacity.clamp(0.0, 1.0));
    final shape = dot.shape;
    if (shape != null) {
      final path = Path()..moveTo(shape[0].x, shape[0].y);
      for (final p in shape.skip(1)) {
        path.lineTo(p.x, p.y);
      }
      path.close();
      canvas
        ..save()
        ..translate(dot.x, dot.y)
        ..rotate((dot.rot ?? 0) * math.pi / 180)
        ..scale(bodyRadius);
      canvas.drawPath(path, paint);
      canvas.restore();
    } else {
      canvas.drawCircle(Offset(dot.x, dot.y), dot.r, paint);
    }
  }
}

/// Paints one flat frame inside a square of [size].
void paintFlatFrame(
    Canvas canvas, Size size, BotFrame frame, Color ink, Color paper) {
  canvas.save();
  canvas.scale(size.width / viewBoxSize, size.height / viewBoxSize);
  canvas.translate(halfViewBox, halfViewBox);
  canvas.clipRect(_view);

  paintArcs(canvas, frame.arcs, front: false);
  if (frame.dotsBehind) _paintDots(canvas, frame, ink, paper);

  final body = bodyPathOf(frame);
  final alpha = frame.bodyAlpha.clamp(0.0, 1.0);
  if (alpha < 1) {
    canvas.saveLayer(
        _view, Paint()..color = Color.fromRGBO(0, 0, 0, alpha.toDouble()));
  }
  canvas.drawPath(body, Paint()..color = paper);

  // The body is the ink layer minus eye and badge cutouts, like the SVG mask.
  canvas.saveLayer(_view, Paint());
  canvas.drawPath(body, Paint()..color = ink);
  for (final eye in frame.eyes) {
    canvas
      ..save()
      ..transform(matrixOf(eye.coefficients));
    canvas.drawRRect(
      capsuleOf(eye.w, eye.h),
      Paint()
        ..blendMode = BlendMode.dstOut
        ..color = Color.fromRGBO(0, 0, 0, eye.alpha.clamp(0.0, 1.0)),
    );
    canvas.restore();
  }
  final notch = frame.notch;
  if (notch != null) {
    canvas.drawCircle(Offset(notch.x, notch.y), notch.r,
        Paint()..blendMode = BlendMode.dstOut);
  }
  canvas.restore();
  if (alpha < 1) canvas.restore();

  if (!frame.dotsBehind) _paintDots(canvas, frame, ink, paper);
  final notif = frame.notif;
  if (notif != null) {
    canvas.drawCircle(Offset(notif.x, notif.y), notif.r,
        Paint()..color = const Color(0xFF000000 | notifBlue));
  }

  paintArcs(canvas, frame.arcs, front: true);
  canvas.restore();
}

/// Points through which the outline passes, for hit tests and tests.
List<Offset> bodyOffsets(BotFrame frame) =>
    [for (final Vec2 p in frame.bodyPoints) Offset(p.x, p.y)];
