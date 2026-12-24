import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../css/affine.dart';
import '../css/transform.dart';
import '../css/values.dart';
import '../svg/document.dart';
import '../svg/turbulence.dart';

final _clipCache = Expando<Map<String, ui.Path?>>();
final _shaderCache = Expando<Map<String, ui.Shader?>>();

/// Resolves clip paths, gradients and filters of one document while painting.
class PaintContext {
  PaintContext(this.document, this.devicePixelRatio);

  final SvgDocument document;
  final double devicePixelRatio;

  ui.Path? clipPath(String id) {
    final cache = _clipCache[document] ??= {};
    if (cache.containsKey(id)) return cache[id];
    final el = document.byId[id];
    ui.Path? out;
    if (el != null && el.tag == 'clipPath') {
      out = ui.Path();
      for (final c in el.children) {
        final p = c.path;
        if (p == null) continue;
        final m = transformListToAffine(c.attrTransform);
        out.addPath(p, ui.Offset.zero, matrix4: m.isIdentity ? null : m.toMatrix4());
      }
    }
    return cache[id] = out;
  }

  /// Whether [node] paints with a single draw (so opacity can go on the
  /// paint instead of a layer).
  bool paintsOnce(SvgNode node) {
    if (node.filterId != null) return true;
    final p = node.paint;
    return p.fill.isNone || p.stroke.isNone || p.strokeWidth <= 0;
  }

  void paintShape(ui.Canvas canvas, SvgNode node, double alpha) {
    final path = node.path;
    if (path == null) return;
    final filterId = node.filterId;
    if (filterId != null) {
      _paintFilter(canvas, node, filterId, alpha);
      return;
    }
    final p = node.paint;
    if (!p.fill.isNone) {
      final paint = _paintFor(p.fill, p, node, alpha * p.fillOpacity);
      if (paint != null) {
        path.fillType = p.fillType;
        canvas.drawPath(path, paint..style = ui.PaintingStyle.fill);
      }
    }
    if (!p.stroke.isNone && p.strokeWidth > 0) {
      final paint = _paintFor(p.stroke, p, node, alpha * p.strokeOpacity);
      if (paint != null) {
        canvas.drawPath(
          path,
          paint
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = p.strokeWidth
            ..strokeCap = p.strokeCap
            ..strokeJoin = p.strokeJoin
            ..strokeMiterLimit = p.miterLimit,
        );
      }
    }
  }

  ui.Paint? _paintFor(PaintValue value, PaintProps props, SvgNode node, double alpha) {
    final paint = ui.Paint()..isAntiAlias = true;
    if (value.ref != null) {
      final shader = _shader(value.ref!, node);
      if (shader == null) return null;
      return paint
        ..shader = shader
        ..color = ui.Color.fromRGBO(0, 0, 0, alpha);
    }
    final c = value.current ? props.color : value.color!;
    return paint..color = c.withValues(alpha: c.a * alpha);
  }

  ui.Shader? _shader(String id, SvgNode node) {
    final el = document.byId[id];
    if (el == null) return null;
    final userSpace = el.attrs['gradientUnits'] == 'userSpaceOnUse';
    final cache = _shaderCache[document] ??= {};
    // Bounding-box gradients depend on the shape, so they are keyed by node.
    final key = userSpace ? id : '$id@${node.index}';
    if (cache.containsKey(key)) return cache[key];
    return cache[key] = _buildGradient(el, userSpace ? null : node.bounds);
  }

  ui.Shader? _buildGradient(SvgNode el, ui.Rect? bbox) {
    final colors = <ui.Color>[];
    final stops = <double>[];
    var last = 0.0;
    for (final s in el.children) {
      if (s.tag != 'stop') continue;
      final rawOffset = (s.attrs['offset'] ?? '0').trim();
      var off = rawOffset.endsWith('%')
          ? (double.tryParse(rawOffset.substring(0, rawOffset.length - 1)) ?? 0) / 100
          : (double.tryParse(rawOffset) ?? 0);
      off = math.max(last, off.clamp(0.0, 1.0));
      last = off;
      final rawColor = s.attrs['stop-color'] ?? 'black';
      final base = rawColor == 'currentColor' ? s.paint.color : (parseColor(rawColor) ?? const ui.Color(0xFF000000));
      final op = parseOpacity(s.attrs['stop-opacity'] ?? '1') ?? 1;
      colors.add(base.withValues(alpha: base.a * op));
      stops.add(off);
    }
    if (colors.isEmpty) return null;
    if (colors.length == 1) {
      colors.add(colors.first);
      stops.add(1);
    }
    double len(String key, double fallback, double extent) {
      final raw = el.attrs[key];
      if (raw == null) return fallback;
      if (raw.endsWith('%')) return (double.tryParse(raw.substring(0, raw.length - 1)) ?? 0) / 100 * extent;
      return double.tryParse(raw) ?? fallback;
    }

    // Bounding-box units are resolved in a unit square, then mapped.
    final unit = bbox != null;
    final extent = unit ? 1.0 : document.viewBox.width;
    var m = Affine.identity;
    if (bbox != null) {
      m = Affine.translate(bbox.left, bbox.top) * Affine.scale(bbox.width, bbox.height);
    }
    final gt = el.attrs['gradientTransform'];
    if (gt != null) m = m * transformListToAffine(parseSvgTransform(gt));
    final matrix = m.isIdentity ? null : m.toMatrix4();
    if (el.tag == 'radialGradient') {
      final cx = len('cx', unit ? .5 : extent / 2, extent);
      final cy = len('cy', unit ? .5 : extent / 2, extent);
      final r = len('r', unit ? .5 : extent / 2, extent);
      final fx = len('fx', cx, extent);
      final fy = len('fy', cy, extent);
      final focal = fx != cx || fy != cy ? ui.Offset(fx, fy) : null;
      return ui.Gradient.radial(
        ui.Offset(cx, cy),
        r,
        colors,
        stops,
        _spread(el.attrs['spreadMethod']),
        matrix,
        focal,
      );
    }
    if (el.tag == 'linearGradient') {
      return ui.Gradient.linear(
        ui.Offset(len('x1', 0, extent), len('y1', 0, extent)),
        ui.Offset(len('x2', unit ? 1 : extent, extent), len('y2', 0, extent)),
        colors,
        stops,
        _spread(el.attrs['spreadMethod']),
        matrix,
      );
    }
    return null;
  }

  ui.TileMode _spread(String? raw) => switch (raw) {
        'reflect' => ui.TileMode.mirror,
        'repeat' => ui.TileMode.repeated,
        _ => ui.TileMode.clamp,
      };

  void _paintFilter(ui.Canvas canvas, SvgNode node, String filterId, double alpha) {
    final filter = document.byId[filterId];
    final bbox = node.bounds;
    if (filter == null || bbox == null) return;
    final noise = NoiseFilterSpec.fromFilter(filter);
    if (noise == null) return;
    double frac(String key, double fallback) {
      final raw = filter.attrs[key];
      if (raw == null) return fallback;
      if (raw.endsWith('%')) return (double.tryParse(raw.substring(0, raw.length - 1)) ?? 0) / 100;
      return double.tryParse(raw) ?? fallback;
    }

    final userSpace = filter.attrs['filterUnits'] == 'userSpaceOnUse';
    final region = userSpace
        ? ui.Rect.fromLTWH(frac('x', bbox.left), frac('y', bbox.top), frac('width', bbox.width), frac('height', bbox.height))
        : ui.Rect.fromLTWH(
            bbox.left + frac('x', -.1) * bbox.width,
            bbox.top + frac('y', -.1) * bbox.height,
            frac('width', 1.2) * bbox.width,
            frac('height', 1.2) * bbox.height,
          );
    final m = canvas.getTransform();
    final sx = math.sqrt(m[0] * m[0] + m[1] * m[1]) * devicePixelRatio;
    final sy = math.sqrt(m[4] * m[4] + m[5] * m[5]) * devicePixelRatio;
    final pw = (region.width * sx).ceil().clamp(1, 1024);
    final ph = (region.height * sy).ceil().clamp(1, 1024);
    final image = NoiseImageCache.instance.image(noise, region, pw, ph);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, pw.toDouble(), ph.toDouble()),
      region,
      ui.Paint()
        ..filterQuality = ui.FilterQuality.low
        ..color = ui.Color.fromRGBO(0, 0, 0, alpha),
    );
  }
}

/// A `feTurbulence` optionally followed by a `feColorMatrix type="matrix"`.
class NoiseFilterSpec {
  const NoiseFilterSpec({
    required this.baseFrequencyX,
    required this.baseFrequencyY,
    required this.octaves,
    required this.seed,
    required this.fractalNoise,
    required this.stitch,
    required this.matrix,
  });

  final double baseFrequencyX, baseFrequencyY;
  final int octaves;
  final int seed;
  final bool fractalNoise;
  final bool stitch;

  /// Row-major 4x5 color matrix (identity when absent).
  final List<double> matrix;

  static NoiseFilterSpec? fromFilter(SvgNode filter) {
    SvgNode? turb;
    SvgNode? cm;
    for (final c in filter.children) {
      if (c.tag == 'feTurbulence') turb ??= c;
      if (c.tag == 'feColorMatrix') cm ??= c;
    }
    if (turb == null) return null;
    final bf = (turb.attrs['baseFrequency'] ?? '0').trim().split(RegExp(r'[\s,]+')).map(double.parse).toList();
    var matrix = const <double>[1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];
    if (cm != null && (cm.attrs['type'] ?? 'matrix') == 'matrix') {
      final v = (cm.attrs['values'] ?? '').trim().split(RegExp(r'[\s,]+')).where((s) => s.isNotEmpty).map(double.parse).toList();
      if (v.length == 20) matrix = v;
    }
    return NoiseFilterSpec(
      baseFrequencyX: bf.first,
      baseFrequencyY: bf.length > 1 ? bf[1] : bf.first,
      octaves: int.tryParse(turb.attrs['numOctaves'] ?? '1') ?? 1,
      seed: (double.tryParse(turb.attrs['seed'] ?? '0') ?? 0).round(),
      fractalNoise: turb.attrs['type'] == 'fractalNoise',
      stitch: turb.attrs['stitchTiles'] == 'stitch',
      matrix: matrix,
    );
  }

  String get key => '$baseFrequencyX,$baseFrequencyY,$octaves,$seed,$fractalNoise,$stitch,${matrix.join(',')}';
}

/// Rasterises noise filters once per output size.
class NoiseImageCache {
  NoiseImageCache._();

  static final instance = NoiseImageCache._();

  final _images = <String, ui.Image>{};
  final _generators = <int, Turbulence>{};

  ui.Image image(NoiseFilterSpec spec, ui.Rect region, int width, int height) {
    final key = '${spec.key}|$region|$width|$height';
    final hit = _images.remove(key);
    if (hit != null) return _images[key] = hit;
    final pixels = noisePixels(spec, region, width, height, _generators[spec.seed] ??= Turbulence(spec.seed));
    final image = _rasterize(pixels, width, height);
    _images[key] = image;
    if (_images.length > 24) _images.remove(_images.keys.first)!.dispose();
    return image;
  }

  /// Draws the pixel grid as flat-colored triangles and snapshots it, so the
  /// image is available synchronously on the first frame.
  static ui.Image _rasterize(Uint32List argb, int width, int height) {
    final count = width * height;
    final positions = Float32List(count * 12);
    final colors = Int32List(count * 6);
    var p = 0, c = 0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final color = argb[y * width + x].toSigned(32);
        final x0 = x.toDouble(), y0 = y.toDouble(), x1 = x0 + 1, y1 = y0 + 1;
        positions
          ..[p++] = x0
          ..[p++] = y0
          ..[p++] = x1
          ..[p++] = y0
          ..[p++] = x0
          ..[p++] = y1
          ..[p++] = x1
          ..[p++] = y0
          ..[p++] = x1
          ..[p++] = y1
          ..[p++] = x0
          ..[p++] = y1;
        for (var k = 0; k < 6; k++) {
          colors[c++] = color;
        }
      }
    }
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawVertices(
      ui.Vertices.raw(ui.VertexMode.triangles, positions, colors: colors),
      ui.BlendMode.dst,
      ui.Paint(),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    return image;
  }
}

/// Evaluates [spec] at the pixel centres of a [width] x [height] grid
/// covering [region] (user space). Returns non-premultiplied ARGB.
Uint32List noisePixels(NoiseFilterSpec spec, ui.Rect region, int width, int height, Turbulence turbulence) {
  final m = spec.matrix;
  final needed = [
    for (var ch = 0; ch < 4; ch++) m[ch] != 0 || m[5 + ch] != 0 || m[10 + ch] != 0 || m[15 + ch] != 0,
  ];
  final tile = spec.stitch ? Rect4(region.left, region.top, region.width, region.height) : null;
  final out = Uint32List(width * height);
  final v = Float64List(4);
  int byte(double x) => (x.clamp(0.0, 1.0) * 255).round();
  for (var y = 0; y < height; y++) {
    final uy = region.top + (y + 0.5) * region.height / height;
    for (var x = 0; x < width; x++) {
      final ux = region.left + (x + 0.5) * region.width / width;
      for (var ch = 0; ch < 4; ch++) {
        v[ch] = needed[ch]
            ? turbulence.channelValue(
                ch,
                ux,
                uy,
                baseFrequencyX: spec.baseFrequencyX,
                baseFrequencyY: spec.baseFrequencyY,
                octaves: spec.octaves,
                fractalNoise: spec.fractalNoise,
                stitchTile: tile,
              )
            : 0;
      }
      double row(int r) => m[r * 5] * v[0] + m[r * 5 + 1] * v[1] + m[r * 5 + 2] * v[2] + m[r * 5 + 3] * v[3] + m[r * 5 + 4];
      out[y * width + x] = (byte(row(3)) << 24) | (byte(row(0)) << 16) | (byte(row(1)) << 8) | byte(row(2));
    }
  }
  return out;
}
