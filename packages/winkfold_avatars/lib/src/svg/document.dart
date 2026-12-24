import 'dart:math' as math;
import 'dart:ui';

import 'package:path_parsing/path_parsing.dart';

import '../css/transform.dart';
import '../css/values.dart';

const _renderedTags = {'svg', 'g', 'path', 'rect', 'circle', 'ellipse', 'polygon', 'polyline', 'line'};
const _shapeTags = {'path', 'rect', 'circle', 'ellipse', 'polygon', 'polyline', 'line'};

/// One element of a parsed avatar.
class SvgNode {
  SvgNode(this.tag, this.attrs, this.parent);

  final String tag;
  final Map<String, String> attrs;
  final SvgNode? parent;
  final List<SvgNode> children = [];

  /// Pre-order index inside the document.
  int index = 0;

  late final Set<String> classes = {
    for (final c in (attrs['class'] ?? '').split(RegExp(r'\s+')))
      if (c.isNotEmpty) c,
  };

  /// Whether the element paints (as opposed to defs, gradients, clip paths).
  bool rendered = false;

  bool get isShape => _shapeTags.contains(tag);

  /// The geometry of a shape element, in its own user space.
  Path? path;

  /// Tight geometry bounds of [path] (no stroke), as `getBBox()` reports.
  Rect? bounds;

  /// The `transform` presentation attribute.
  TransformList attrTransform = const [];

  /// The `opacity` presentation attribute.
  double? attrOpacity;

  late PaintProps paint;

  String? clipPathId;
  String? filterId;
}

/// A paint server reference: a color, a gradient id, or nothing.
class PaintValue {
  const PaintValue.none()
      : color = null,
        ref = null,
        current = false;
  const PaintValue.color(Color this.color)
      : ref = null,
        current = false;
  const PaintValue.ref(String this.ref)
      : color = null,
        current = false;
  const PaintValue.currentColor()
      : color = null,
        ref = null,
        current = true;

  final Color? color;
  final String? ref;
  final bool current;

  bool get isNone => color == null && ref == null && !current;
}

/// Inherited SVG paint properties after resolving presentation attributes.
class PaintProps {
  const PaintProps({
    required this.fill,
    required this.stroke,
    required this.color,
    required this.strokeWidth,
    required this.strokeCap,
    required this.strokeJoin,
    required this.miterLimit,
    required this.fillType,
    required this.fillOpacity,
    required this.strokeOpacity,
  });

  /// The outer `<svg>` carries `fill="none"`, like Winkfold's markup.
  static const root = PaintProps(
    fill: PaintValue.none(),
    stroke: PaintValue.none(),
    color: Color(0xFF000000),
    strokeWidth: 1,
    strokeCap: StrokeCap.butt,
    strokeJoin: StrokeJoin.miter,
    miterLimit: 4,
    fillType: PathFillType.nonZero,
    fillOpacity: 1,
    strokeOpacity: 1,
  );

  final PaintValue fill;
  final PaintValue stroke;
  final Color color;
  final double strokeWidth;
  final StrokeCap strokeCap;
  final StrokeJoin strokeJoin;
  final double miterLimit;
  final PathFillType fillType;
  final double fillOpacity;
  final double strokeOpacity;

  PaintProps inherit(Map<String, String> a) {
    final colorAttr = a['color'];
    final color = colorAttr == null ? this.color : (parseColor(colorAttr) ?? this.color);
    PaintValue paint(String? raw, PaintValue inherited) {
      if (raw == null || raw == 'inherit') return inherited;
      return parsePaint(raw) ?? inherited;
    }

    double number(String? raw, double inherited) =>
        raw == null ? inherited : (double.tryParse(raw.replaceAll('px', '')) ?? inherited);

    return PaintProps(
      fill: paint(a['fill'], fill),
      stroke: paint(a['stroke'], stroke),
      color: color,
      strokeWidth: number(a['stroke-width'], strokeWidth),
      strokeCap: switch (a['stroke-linecap']) {
        'round' => StrokeCap.round,
        'square' => StrokeCap.square,
        'butt' => StrokeCap.butt,
        _ => strokeCap,
      },
      strokeJoin: switch (a['stroke-linejoin']) {
        'round' => StrokeJoin.round,
        'bevel' => StrokeJoin.bevel,
        'miter' => StrokeJoin.miter,
        _ => strokeJoin,
      },
      miterLimit: number(a['stroke-miterlimit'], miterLimit),
      fillType: switch (a['fill-rule']) {
        'evenodd' => PathFillType.evenOdd,
        'nonzero' => PathFillType.nonZero,
        _ => fillType,
      },
      fillOpacity: a['fill-opacity'] == null ? fillOpacity : (parseOpacity(a['fill-opacity']!) ?? fillOpacity),
      strokeOpacity:
          a['stroke-opacity'] == null ? strokeOpacity : (parseOpacity(a['stroke-opacity']!) ?? strokeOpacity),
    );
  }
}

const _namedColors = {
  'black': 0xFF000000,
  'white': 0xFFFFFFFF,
  'red': 0xFFFF0000,
  'green': 0xFF008000,
  'blue': 0xFF0000FF,
  'gray': 0xFF808080,
  'grey': 0xFF808080,
  'transparent': 0x00000000,
};

/// Parses `#rgb`, `#rrggbb`, `#rrggbbaa`, `rgb()/rgba()` and a few names.
Color? parseColor(String raw) {
  final v = raw.trim();
  if (v.startsWith('#')) {
    final h = v.substring(1);
    final n = int.tryParse(h, radix: 16);
    if (n == null) return null;
    switch (h.length) {
      case 3:
        final r = (n >> 8) & 0xF, g = (n >> 4) & 0xF, b = n & 0xF;
        return Color.fromARGB(255, r * 17, g * 17, b * 17);
      case 4:
        final r = (n >> 12) & 0xF, g = (n >> 8) & 0xF, b = (n >> 4) & 0xF, al = n & 0xF;
        return Color.fromARGB(al * 17, r * 17, g * 17, b * 17);
      case 6:
        return Color(0xFF000000 | n);
      case 8:
        return Color(((n & 0xFF) << 24) | (n >> 8));
    }
    return null;
  }
  final rgb = RegExp(r'^rgba?\(([^)]*)\)$').firstMatch(v);
  if (rgb != null) {
    final p = rgb[1]!.split(RegExp(r'[\s,/]+')).where((s) => s.isNotEmpty).toList();
    if (p.length < 3) return null;
    int ch(String s) => s.endsWith('%')
        ? (double.parse(s.substring(0, s.length - 1)) * 2.55).round()
        : double.parse(s).round();
    final alpha = p.length > 3 ? (parseOpacity(p[3]) ?? 1) : 1.0;
    return Color.fromARGB((alpha * 255).round(), ch(p[0]), ch(p[1]), ch(p[2]));
  }
  final named = _namedColors[v.toLowerCase()];
  return named == null ? null : Color(named);
}

PaintValue? parsePaint(String raw) {
  final v = raw.trim();
  if (v == 'none') return const PaintValue.none();
  if (v == 'currentColor') return const PaintValue.currentColor();
  final url = RegExp(r'^url\(\s*#([^)\s]+)\s*\)').firstMatch(v);
  if (url != null) return PaintValue.ref(url[1]!);
  final c = parseColor(v);
  return c == null ? null : PaintValue.color(c);
}

/// A parsed avatar SVG. Immutable and shared between widgets showing the
/// same markup; per-widget state lives in `AvatarScene`.
class SvgDocument {
  SvgDocument._(this.root, this.nodes, this.byId, this.viewBox);

  final SvgNode root;
  final List<SvgNode> nodes;
  final Map<String, SvgNode> byId;
  final Rect viewBox;

  static final _cache = <String, SvgDocument>{};

  /// Parses the inner markup of an avatar (everything inside `<svg>`).
  static SvgDocument parse(String innerMarkup, String viewBox, {String? rootClass}) {
    final key = '$viewBox|$rootClass|$innerMarkup';
    final cached = _cache[key];
    if (cached != null) return cached;
    if (_cache.length > 256) _cache.remove(_cache.keys.first);
    final vb = viewBox.split(RegExp(r'[\s,]+')).map(double.parse).toList();
    final root = SvgNode('svg', {if (rootClass != null) 'class': rootClass}, null);
    _parseMarkup(innerMarkup, root);
    final nodes = <SvgNode>[];
    final byId = <String, SvgNode>{};
    void visit(SvgNode n, bool inRendered, PaintProps inherited) {
      n.index = nodes.length;
      nodes.add(n);
      final id = n.attrs['id'];
      if (id != null) byId[id] = n;
      n.rendered = inRendered && _renderedTags.contains(n.tag);
      n.paint = n.parent == null ? PaintProps.root : inherited.inherit(n.attrs);
      final t = n.attrs['transform'];
      if (t != null) n.attrTransform = parseSvgTransform(t);
      final o = n.attrs['opacity'];
      if (o != null) n.attrOpacity = parseOpacity(o);
      n.clipPathId = _urlId(n.attrs['clip-path']);
      n.filterId = _urlId(n.attrs['filter']);
      if (n.isShape) _buildGeometry(n);
      for (final c in n.children) {
        visit(c, n.rendered, n.paint);
      }
    }

    visit(root, true, PaintProps.root);
    return _cache[key] = SvgDocument._(root, nodes, byId, Rect.fromLTWH(vb[0], vb[1], vb[2], vb[3]));
  }
}

String? _urlId(String? raw) {
  if (raw == null) return null;
  return RegExp(r'url\(\s*#([^)\s]+)\s*\)').firstMatch(raw)?[1];
}

String _decodeEntities(String v) => v.contains('&')
    ? v
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&')
    : v;

final _attrRe = RegExp(r'''([^\s=/>]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''');

/// A small XML reader for Winkfold's generated markup: elements and
/// attributes only, text and comments skipped.
void _parseMarkup(String s, SvgNode root) {
  final stack = <SvgNode>[root];
  var i = 0;
  while (true) {
    final lt = s.indexOf('<', i);
    if (lt < 0) break;
    if (s.startsWith('<!--', lt)) {
      final end = s.indexOf('-->', lt);
      i = end < 0 ? s.length : end + 3;
      continue;
    }
    if (s.startsWith('<?', lt) || s.startsWith('<!', lt)) {
      final end = s.indexOf('>', lt);
      i = end < 0 ? s.length : end + 1;
      continue;
    }
    final gt = _tagEnd(s, lt);
    if (gt < 0) break;
    final inner = s.substring(lt + 1, gt);
    i = gt + 1;
    if (inner.startsWith('/')) {
      final name = inner.substring(1).trim();
      for (var k = stack.length - 1; k > 0; k--) {
        if (stack[k].tag == name) {
          stack.length = k;
          break;
        }
      }
      continue;
    }
    final selfClosing = inner.endsWith('/');
    final body = selfClosing ? inner.substring(0, inner.length - 1) : inner;
    final nameEnd = body.indexOf(RegExp(r'[\s/]'));
    final name = nameEnd < 0 ? body : body.substring(0, nameEnd);
    final attrs = <String, String>{
      for (final m in _attrRe.allMatches(nameEnd < 0 ? '' : body.substring(nameEnd)))
        m[1]!: _decodeEntities(m[2] ?? m[3] ?? ''),
    };
    final parent = stack.last;
    final node = SvgNode(name, attrs, parent);
    parent.children.add(node);
    if (!selfClosing) stack.add(node);
  }
}

int _tagEnd(String s, int from) {
  String? quote;
  for (var j = from + 1; j < s.length; j++) {
    final ch = s[j];
    if (quote != null) {
      if (ch == quote) quote = null;
    } else if (ch == '"' || ch == "'") {
      quote = ch;
    } else if (ch == '>') {
      return j;
    }
  }
  return -1;
}

double _num(Map<String, String> a, String key, [double fallback = 0]) {
  final raw = a[key];
  if (raw == null) return fallback;
  return double.tryParse(raw.trim().replaceAll('px', '')) ?? fallback;
}

void _buildGeometry(SvgNode n) {
  final a = n.attrs;
  switch (n.tag) {
    case 'path':
      final d = a['d'];
      if (d == null || d.trim().isEmpty) return;
      final proxy = BoundsPathProxy();
      writeSvgPathDataToPath(d, proxy);
      n.path = proxy.path;
      n.bounds = proxy.bounds;
    case 'rect':
      final w = _num(a, 'width'), h = _num(a, 'height');
      if (w <= 0 || h <= 0) return;
      final rect = Rect.fromLTWH(_num(a, 'x'), _num(a, 'y'), w, h);
      var rx = a.containsKey('rx') ? _num(a, 'rx') : null;
      var ry = a.containsKey('ry') ? _num(a, 'ry') : null;
      rx ??= ry;
      ry ??= rx;
      final path = Path();
      if (rx != null && ry != null && (rx > 0 || ry > 0)) {
        rx = math.min(rx, w / 2);
        ry = math.min(ry, h / 2);
        path.addRRect(RRect.fromRectXY(rect, rx, ry));
      } else {
        path.addRect(rect);
      }
      n.path = path;
      n.bounds = rect;
    case 'circle':
      final r = _num(a, 'r');
      if (r <= 0) return;
      final rect = Rect.fromCircle(center: Offset(_num(a, 'cx'), _num(a, 'cy')), radius: r);
      n.path = Path()..addOval(rect);
      n.bounds = rect;
    case 'ellipse':
      final rx = _num(a, 'rx'), ry = _num(a, 'ry');
      if (rx <= 0 || ry <= 0) return;
      final rect = Rect.fromCenter(center: Offset(_num(a, 'cx'), _num(a, 'cy')), width: rx * 2, height: ry * 2);
      n.path = Path()..addOval(rect);
      n.bounds = rect;
    case 'line':
      final p1 = Offset(_num(a, 'x1'), _num(a, 'y1'));
      final p2 = Offset(_num(a, 'x2'), _num(a, 'y2'));
      n.path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy);
      n.bounds = Rect.fromPoints(p1, p2);
    case 'polygon' || 'polyline':
      final nums = RegExp(r'[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?')
          .allMatches(a['points'] ?? '')
          .map((m) => double.parse(m[0]!))
          .toList();
      if (nums.length < 4) return;
      final pts = [for (var k = 0; k + 1 < nums.length; k += 2) Offset(nums[k], nums[k + 1])];
      n.path = Path()..addPolygon(pts, n.tag == 'polygon');
      var r = Rect.fromPoints(pts.first, pts.first);
      for (final p in pts) {
        r = r.expandToInclude(Rect.fromPoints(p, p));
      }
      n.bounds = r;
  }
}

/// Builds a [Path] while tracking tight bounds (curve extrema, not control
/// points), matching SVG's `getBBox()`.
class BoundsPathProxy extends PathProxy {
  final Path path = Path();
  double _minX = double.infinity, _minY = double.infinity;
  double _maxX = -double.infinity, _maxY = -double.infinity;
  double _x = 0, _y = 0;

  Rect? get bounds => _minX.isFinite ? Rect.fromLTRB(_minX, _minY, _maxX, _maxY) : null;

  void _add(double x, double y) {
    if (x < _minX) _minX = x;
    if (y < _minY) _minY = y;
    if (x > _maxX) _maxX = x;
    if (y > _maxY) _maxY = y;
  }

  @override
  void moveTo(double x, double y) {
    path.moveTo(x, y);
    _add(x, y);
    _x = x;
    _y = y;
  }

  @override
  void lineTo(double x, double y) {
    path.lineTo(x, y);
    _add(x, y);
    _x = x;
    _y = y;
  }

  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) {
    path.cubicTo(x1, y1, x2, y2, x3, y3);
    _add(x3, y3);
    for (final t in cubicExtrema(_x, x1, x2, x3)) {
      _add(cubicAt(_x, x1, x2, x3, t), cubicAt(_y, y1, y2, y3, t));
    }
    for (final t in cubicExtrema(_y, y1, y2, y3)) {
      _add(cubicAt(_x, x1, x2, x3, t), cubicAt(_y, y1, y2, y3, t));
    }
    _x = x3;
    _y = y3;
  }

  @override
  void close() => path.close();
}

double cubicAt(double p0, double p1, double p2, double p3, double t) {
  final mt = 1 - t;
  return mt * mt * mt * p0 + 3 * mt * mt * t * p1 + 3 * mt * t * t * p2 + t * t * t * p3;
}

/// Parameters in (0, 1) where the cubic's derivative is zero.
List<double> cubicExtrema(double p0, double p1, double p2, double p3) {
  final a = -p0 + 3 * p1 - 3 * p2 + p3;
  final b = 2 * (p0 - 2 * p1 + p2);
  final c = p1 - p0;
  final out = <double>[];
  void push(double t) {
    if (t > 0 && t < 1) out.add(t);
  }

  if (a.abs() < 1e-12) {
    if (b.abs() > 1e-12) push(-c / b);
    return out;
  }
  final disc = b * b - 4 * a * c;
  if (disc < 0) return out;
  final sq = math.sqrt(disc);
  push((-b + sq) / (2 * a));
  push((-b - sq) / (2 * a));
  return out;
}
