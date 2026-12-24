import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../core/engine.dart';
import '../core/geometry.dart';
import '../core/math.dart';
import '../flat/flat_painter.dart';
import 'body_paint.dart';
import 'catalogue.dart';
import 'motion.dart';
import 'slices.dart';
import 'transition.dart';

/// A plush body: texture, outline and colour.
class BodySpec {
  const BodySpec({
    required this.key,
    required this.ink,
    required this.file,
    required this.image,
    required this.radii,
    required this.shapeIndex,
    required this.pads,
    required this.face,
    required this.character,
  });

  final String key;
  final Color ink;
  final String file;
  final ui.Image? image;
  final List<double> radii;
  final int shapeIndex;
  final List<PlushPad> pads;
  final PlushCharacter? character;
  final Object? face;
}

/// A body change in progress.
class BodyChange {
  BodyChange({
    required this.before,
    required this.after,
    required this.transition,
    required this.startTime,
    required this.switched,
  });

  BodyChange.settled(BodySpec body, this.transition)
      : before = body,
        after = body,
        startTime = double.negativeInfinity,
        switched = true;

  final BodySpec before;
  final BodySpec after;
  final PlushTransition transition;
  final double startTime;
  bool switched;

  BodySpec get body => switched ? after : before;
}

/// Everything the plush layer needs besides the engine frame.
class PlushScene {
  late BodyChange change;
  bool frozen = false;
  bool fallback = false;
  List<PlushPad> pads = const [];
  PadFade padFade = noPadFade;
  double eyeScale = 1;
  Map<String, ui.Image> eyeImages = const {};
  ui.Image? dot;
  ui.Image? notif;
  DotsTrack dots = noDots;
  DotsTrack zs = noDots;
  Color ink = const Color(0xFF0A0A0C);
  Color paper = const Color(0xFFF9F9F9);
}

const double _ballSize = 0.8;
const double _zStroke = 0.24;
const Color _seam = Color(0xFF1C1A1D);
const double _seamShadow = 0.42;
const double _seamStroke = 0.2;

double _r1(double v) => jsRound(v * 10) / 10;

final Paint _plus = Paint()
  ..blendMode = BlendMode.plus
  ..filterQuality = FilterQuality.medium;

void _ball(Canvas canvas, ui.Image? image, Color fill, double x, double y,
    double r, double opacity) {
  if (image == null) {
    canvas.drawCircle(Offset(x, y), r,
        Paint()..color = fill.withValues(alpha: fill.a * clamp(opacity)));
    return;
  }
  final radius = r / _ballSize;
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    Rect.fromLTWH(x - radius, y - radius, 2 * radius, 2 * radius),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(0, 0, 0, clamp(opacity)),
  );
}

void _drawPad(Canvas canvas, Map<String, ui.Image> images, PlushPad pad,
    List<PadPiece> pieces, double opacity, List<double>? axes) {
  if (opacity <= 0) return;
  canvas.save();
  if (axes != null) {
    canvas.transform(matrixOf([axes[0], axes[1], axes[2], axes[3], 0, 0]));
  }
  canvas.saveLayer(
      null, Paint()..color = Color.fromRGBO(0, 0, 0, clamp(opacity)));
  for (final s in pieces) {
    final image = images[s.vertical ? pad.y : pad.x];
    if (image == null) continue;
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final src = s.vertical
        ? Rect.fromLTRB(0, s.s0 * ih, iw, s.s1 * ih)
        : Rect.fromLTRB(s.s0 * iw, 0, s.s1 * iw, ih);
    canvas.drawImageRect(image, src, Rect.fromLTWH(s.x, s.y, s.w, s.h), _plus);
  }
  canvas.restore();
  canvas.restore();
}

void _eye(Canvas canvas, PlushScene scene, RenderedEye eye, PlushPad pad,
    PlushPad? previous, double fade, double sleep, double dx, double dy) {
  final old = previous != null && previous.file != pad.file && fade < 1
      ? previous
      : null;
  final m = eye.coefficients;
  final capsule = restCapsule(m, eye.open, eye.rest, eye.w, eye.h);
  // Stabilize the slice boundaries before they size the slices.
  final w = r4(capsule.w);
  final h = r4(capsule.h);
  if (w <= 0 || h <= 0) return;
  final pieces = padPieces(pad, w, h);
  final axes = unsquash(m, eye.open);
  final lid = lidMask(m, eye.open, eye.rest, (x: w / 2, y: h / 2),
      padExtent(pieces));
  final ox = r4(pad.dx * bodyRadius + dx);
  final oy = r4(pad.dy * bodyRadius + dy);
  final scale = scene.eyeScale;

  void place() {
    canvas.translate(ox, oy);
    canvas.transform(matrixOf(m));
    if (scale != 1) canvas.scale(scale);
  }

  if (sleep < 1) {
    canvas.saveLayer(null, Paint());
    canvas.save();
    place();
    canvas.saveLayer(
        null, Paint()..color = Color.fromRGBO(0, 0, 0, clamp(eye.alpha)));
    if (old != null) {
      _drawPad(canvas, scene.eyeImages, old, padPieces(old, w, h),
          (1 - sleep) * (1 - fade), axes);
    }
    _drawPad(canvas, scene.eyeImages, pad, pieces,
        (1 - sleep) * (old != null ? fade : 1), axes);
    canvas.restore();
    canvas.restore();

    if (lid != null) {
      final cx = r4(ox + lid.x);
      final cy = r4(oy + lid.y);
      canvas.saveLayer(null, Paint()..blendMode = BlendMode.dstIn);
      canvas
        ..translate(cx, cy)
        ..scale(1, r4(lid.s))
        ..translate(-cx, -cy);
      place();
      if (axes != null) {
        canvas.transform(matrixOf([axes[0], axes[1], axes[2], axes[3], 0, 0]));
      }
      for (final band in lid.bands) {
        final bw = r4(band.w);
        final bh = r4(band.h);
        final r = math.min(r4(band.r), math.min(bw, bh));
        canvas.drawRRect(
          RRect.fromLTRBR(-bw, -bh, bw, bh, Radius.circular(r)),
          Paint()..color = Color.fromRGBO(255, 255, 255, band.alpha),
        );
      }
      canvas.restore();
    }
    canvas.restore();
  }

  if (sleep > 0) {
    canvas.save();
    place();
    final path = Path()
      ..moveTo(_r1(-eye.w / 2), 0)
      ..quadraticBezierTo(0, _r1(eye.w * _seamShadow), _r1(eye.w / 2), 0);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = _r1(eye.w * _seamStroke)
        ..color = _seam.withValues(alpha: clamp(sleep * eye.alpha)),
    );
    canvas.restore();
  }
}

/// Paint the plush layer for [frame] into a square of [size].
void paintPlush(Canvas canvas, Size size, BotFrame frame, double time,
    double clock, PlushScene scene, bool hideEyes) {
  if (scene.fallback) {
    paintFlatFrame(canvas, size,
        hideEyes ? frame.withEyes(const []) : frame, scene.ink, scene.paper);
    return;
  }
  final change = scene.change;
  if (change.after.image == null) return;

  canvas.save();
  canvas.scale(size.width / viewBoxSize, size.height / viewBoxSize);
  canvas.translate(halfViewBox, halfViewBox);
  canvas.clipRect(plushView);

  final step = scene.frozen
      ? finalFrame
      : transitionFrame(change.transition, clock - change.startTime);
  final fade = padFadeLevel(scene.padFade, clock);
  final sleep = dotsVisibility(scene.zs, time);
  final eyes = hideEyes ? const <RenderedEye>[] : frame.eyes;

  final recoil = scene.eyeScale == 1 || eyes.isEmpty
      ? null
      : faceGrowth([
          for (final eye in eyes)
            (
              m: [
                ...eye.coefficients.take(4),
                eye.coefficients[4] + scene.pads[eye.side].dx * bodyRadius,
                eye.coefficients[5] + scene.pads[eye.side].dy * bodyRadius,
              ],
              w: eye.w,
              h: eye.h,
            ),
        ], scene.eyeScale);

  final alpha = clamp(frame.bodyAlpha);
  canvas.saveLayer(
      plushView, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
  if (step.sx != 1 || step.sy != 1) canvas.scale(step.sx, step.sy);

  final before = change.before.image;
  final after = change.after.image!;
  if (step.body == BodyLayer.both && before != null) {
    if (change.transition == PlushTransition.warp) {
      paintWarp(canvas, before, after, change.before.radii, change.after.radii,
          step.blend);
    } else {
      paintDissolve(canvas, before, after, step.blend);
    }
  } else {
    final image = step.body == BodyLayer.before ? before : after;
    if (image != null) paintBodyImage(canvas, image);
  }

  for (var i = 0; i < eyes.length; i++) {
    final eye = eyes[i];
    _eye(
      canvas,
      scene,
      eye,
      scene.pads[eye.side],
      scene.padFade.from?[eye.side],
      fade,
      sleep,
      recoil?[i].x ?? 0,
      recoil?[i].y ?? 0,
    );
  }
  canvas.restore();

  final ink = change.body.ink;
  for (final dot in thinkingDots(scene.dots, time)) {
    _ball(canvas, scene.dot, ink, dot.x * bodyRadius, dot.y * bodyRadius,
        dot.r * bodyRadius, dot.opacity);
  }
  for (final z in sleepZs(scene.zs, time)) {
    final h = (z.size * bodyRadius) / 2;
    final cx = z.x * bodyRadius;
    final cy = z.y * bodyRadius;
    final path = Path()
      ..moveTo(_r1(cx - h), _r1(cy - h))
      ..lineTo(_r1(cx + h), _r1(cy - h))
      ..lineTo(_r1(cx - h), _r1(cy + h))
      ..lineTo(_r1(cx + h), _r1(cy + h));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = _r1(z.size * bodyRadius * _zStroke)
        ..color = ink.withValues(alpha: clamp(z.opacity)),
    );
  }
  final notif = frame.notif;
  if (notif != null) {
    _ball(canvas, scene.notif, const Color(0xFF2496E8), notif.x, notif.y,
        notif.r, 1);
  }
  canvas.restore();
}
