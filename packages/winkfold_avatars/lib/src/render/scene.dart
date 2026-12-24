import 'dart:math' as math;
import 'dart:ui' as ui;

import '../css/affine.dart';
import '../css/animation.dart';
import '../css/selector.dart';
import '../css/stylesheet.dart';
import '../css/transform.dart';
import '../css/values.dart';
import '../svg/document.dart';
import 'paint_servers.dart';

class _View implements StyleElement {
  _View(this.node, this.scene);

  final SvgNode node;
  final AvatarScene scene;

  @override
  String get tag => node.tag;

  @override
  StyleElement? get parentElement =>
      node.parent == null ? null : scene._views[node.parent!.index];

  @override
  String? attr(String name) =>
      node.parent == null ? (scene._rootAttrs[name] ?? node.attrs[name]) : node.attrs[name];

  @override
  bool hasClass(String name) => node.classes.contains(name);

  @override
  bool matchesPseudo(String name) => node.parent == null && scene._rootPseudo.contains(name);
}

class _RunningAnimation {
  _RunningAnimation(this.spec, this.effect, this.start);

  AnimationSpec spec;
  final KeyframeEffect effect;
  final double start;
  double pausedTotal = 0;
  double? pausedAt;

  double localTime(double now) => (pausedAt ?? now) - start - pausedTotal;
}

class _Transition {
  _Transition(this.from, this.to, this.start, this.duration, this.delay, this.easing);

  final TransformList from, to;
  final double start, duration, delay;
  final TimingFunction easing;

  bool finished(double now) => now - start - delay >= duration;

  TransformList valueAt(double now) {
    final t = now - start - delay;
    if (t <= 0) return from;
    if (t >= duration) return to;
    return interpolateTransformLists(from, to, easing.transform(t / duration));
  }
}

class _NodeState {
  bool styled = false;
  Map<String, String> vars = const {};
  TransformList staticTransform = const [];
  double staticOpacity = 1;
  TransformOrigin origin = TransformOrigin.zero;
  bool fillBox = false;
  List<_RunningAnimation> animations = const [];
  _Transition? transition;

  // Per frame.
  TransformList frameTransform = const [];
  double frameOpacity = 1;
  Affine local = Affine.identity;
}

/// One live avatar: the parsed document, its stylesheet, and the state the
/// browser would keep per element (cascade results, running animations,
/// transitions). Owners set [now], mutate the root state and call [commit].
class AvatarScene {
  AvatarScene(
    this.document,
    this.stylesheet, {
    Map<String, String> rootAttributes = const {},
    Map<String, String> rootVariables = const {},
    MediaEnvironment environment = const MediaEnvironment(),
    this.now = 0,
  })  : _rootAttrs = {...rootAttributes},
        _env = environment {
    _rootVars.addAll(rootVariables);
    _views = [for (final n in document.nodes) _View(n, this)];
    _states = [for (final _ in document.nodes) _NodeState()];
    _restyle();
  }

  final SvgDocument document;
  final Stylesheet stylesheet;

  /// The scene clock in milliseconds.
  double now;

  final Map<String, String> _rootAttrs;
  final Set<String> _rootPseudo = {};
  final Map<String, String> _rootVars = {};
  MediaEnvironment _env;
  late final List<_View> _views;
  late final List<_NodeState> _states;
  bool _dirty = false;
  bool _wantsFrames = true;

  String? rootAttribute(String name) => _rootAttrs[name];

  void setRootAttribute(String name, String? value) {
    if (_rootAttrs[name] == value) return;
    if (value == null) {
      _rootAttrs.remove(name);
    } else {
      _rootAttrs[name] = value;
    }
    _dirty = true;
  }

  void setPseudoClass(String name, bool active) {
    final changed = active ? _rootPseudo.add(name) : _rootPseudo.remove(name);
    if (changed) _dirty = true;
  }

  /// Sets an inline custom property on the root (`el.style.setProperty`).
  void setVariable(String name, String? value) {
    if (_rootVars[name] == value) return;
    if (value == null) {
      _rootVars.remove(name);
    } else {
      _rootVars[name] = value;
    }
    _dirty = true;
  }

  MediaEnvironment get environment => _env;

  set environment(MediaEnvironment env) {
    if (env.reducedMotion == _env.reducedMotion) return;
    _env = env;
    _dirty = true;
  }

  /// Applies pending state changes at time [now].
  void commit() {
    if (!_dirty) return;
    _dirty = false;
    _restyle();
  }

  /// Whether anything is still moving at [now] (checked after painting).
  bool get wantsFrames => _wantsFrames;

  void _restyle() {
    final env = _env;
    final rules = [
      for (final r in stylesheet.rules)
        if (r.appliesIn(env)) r,
    ];
    final nodes = document.nodes;
    for (var i = 0; i < nodes.length; i++) {
      final node = nodes[i];
      if (!node.rendered) continue;
      final view = _views[i];
      final matched = <(int, StyleRule)>[];
      for (final rule in rules) {
        var best = -1;
        for (final sel in rule.selectors) {
          if (sel.specificity > best && sel.matches(view)) best = sel.specificity;
        }
        if (best >= 0) matched.add((best, rule));
      }
      matched.sort((a, b) {
        final c = a.$1.compareTo(b.$1);
        return c != 0 ? c : a.$2.order.compareTo(b.$2.order);
      });
      final props = <String, String>{};
      for (final m in matched) {
        for (final d in m.$2.declarations) {
          if (!d.important) props[d.property] = d.value;
        }
      }
      if (node.parent == null) props.addAll(_rootVars);
      for (final m in matched) {
        for (final d in m.$2.declarations) {
          if (d.important) props[d.property] = d.value;
        }
      }
      _apply(node, _states[i], props);
    }
  }

  void _apply(SvgNode node, _NodeState st, Map<String, String> props) {
    final parentVars = node.parent == null ? const <String, String>{} : _states[node.parent!.index].vars;
    var vars = parentVars;
    for (final e in props.entries) {
      if (e.key.startsWith('--')) {
        if (identical(vars, parentVars)) vars = {...parentVars};
        vars[e.key] = e.value.trim();
      }
    }
    st.vars = vars;

    String? resolved(String prop) {
      final raw = props[prop];
      return raw == null ? null : substituteVars(raw, vars);
    }

    final cssTransform = resolved('transform');
    final parsedTransform = cssTransform == null ? null : parseCssTransform(cssTransform);
    final newStatic = parsedTransform ?? node.attrTransform;
    final cssOpacity = resolved('opacity');
    st.staticOpacity = (cssOpacity == null ? null : parseOpacity(cssOpacity)) ?? node.attrOpacity ?? 1;
    final originRaw = resolved('transform-origin');
    st.origin = (originRaw == null ? null : parseTransformOrigin(originRaw)) ?? TransformOrigin.zero;
    final box = resolved('transform-box');
    st.fillBox = box == 'fill-box' || box == 'content-box' || box == 'border-box';

    // Transitions on `transform`.
    if (st.styled && !transformListsEqual(st.staticTransform, newStatic)) {
      final spec = _transitionFor(props, vars);
      if (spec != null && spec.$1 + spec.$2 > 0) {
        final running = st.transition;
        final from = running != null && !running.finished(now) ? running.valueAt(now) : st.staticTransform;
        st.transition = _Transition(from, newStatic, now, spec.$1, spec.$2, spec.$3);
      } else {
        st.transition = null;
      }
    }
    st.staticTransform = newStatic;

    // Animations, matched by name so unchanged ones keep running.
    final specs = resolveAnimations({
      for (final e in props.entries)
        if (e.key.startsWith('animation-')) e.key: substituteVars(e.value, vars) ?? e.value,
    });
    final old = st.animations;
    if (specs.isEmpty && old.isEmpty) {
      st.styled = true;
      return;
    }
    final used = <_RunningAnimation>{};
    final next = <_RunningAnimation>[];
    for (final spec in specs) {
      _RunningAnimation? match;
      for (final r in old) {
        if (!used.contains(r) && r.spec.name == spec.name) {
          match = r;
          break;
        }
      }
      if (match != null) {
        used.add(match);
        if (spec.paused && match.pausedAt == null) {
          match.pausedAt = now;
        } else if (!spec.paused && match.pausedAt != null) {
          match.pausedTotal += now - match.pausedAt!;
          match.pausedAt = null;
        }
        match.spec = spec;
        next.add(match);
      } else {
        final rule = stylesheet.keyframesNamed(spec.name, _env);
        if (rule == null) continue;
        final run = _RunningAnimation(spec, KeyframeEffect.build(rule, vars), now);
        if (spec.paused) run.pausedAt = now;
        next.add(run);
      }
    }
    st.animations = next;
    st.styled = true;
  }

  (double, double, TimingFunction)? _transitionFor(Map<String, String> props, Map<String, String> vars) {
    final propsRaw = props['transition-property'];
    if (propsRaw == null) return null;
    final names = splitTopLevel(propsRaw, ',').map((s) => s.trim()).toList();
    final index = names.lastIndexWhere((n) => n == 'transform' || n == 'all');
    if (index < 0) return null;
    List<String> list(String p, String fallback) =>
        splitTopLevel(substituteVars(props[p] ?? fallback, vars) ?? fallback, ',').map((s) => s.trim()).toList();
    final durations = list('transition-duration', '0s');
    final delays = list('transition-delay', '0s');
    final timings = list('transition-timing-function', 'ease');
    return (
      math.max(0, parseTime(durations[index % durations.length]) ?? 0),
      parseTime(delays[index % delays.length]) ?? 0,
      parseTimingFunction(timings[index % timings.length]) ?? TimingFunction.ease,
    );
  }

  void _sample() {
    var wants = false;
    final nodes = document.nodes;
    for (var i = 0; i < nodes.length; i++) {
      if (!nodes[i].rendered) continue;
      final st = _states[i];
      final underlying = st.staticTransform;
      var transform = underlying;
      final tr = st.transition;
      if (tr != null) {
        if (tr.finished(now)) {
          st.transition = null;
        } else {
          transform = tr.valueAt(now);
          wants = true;
        }
      }
      var opacity = st.staticOpacity;
      for (final run in st.animations) {
        final spec = run.spec;
        final local = run.localTime(now);
        if (run.pausedAt == null) {
          final end = spec.delay + spec.duration * spec.iterations;
          if (local < end) wants = true;
        }
        final progress = iterationProgress(spec, local);
        if (progress == null) continue;
        final effect = run.effect;
        if (effect.animatesTransform) {
          transform = sampleTrack<TransformList>(
            effect.transform,
            progress,
            underlying,
            spec.timing,
            interpolateTransformLists,
          );
        }
        if (effect.animatesOpacity) {
          opacity = sampleTrack<double>(
            effect.opacity,
            progress,
            st.staticOpacity,
            spec.timing,
            (a, b, t) => a + (b - a) * t,
          ).clamp(0.0, 1.0);
        }
      }
      st.frameTransform = transform;
      st.frameOpacity = opacity;
    }
    _wantsFrames = wants;
  }

  /// Computes local matrices bottom-up so `transform-box: fill-box` sees the
  /// children's current (animated) geometry, like `getBBox()`.
  ui.Rect? _layout(SvgNode node) {
    ui.Rect? box;
    if (node.isShape) {
      box = node.bounds;
    } else {
      for (final c in node.children) {
        if (!c.rendered) continue;
        final cb = _layout(c);
        if (cb == null) continue;
        final mapped = _states[c.index].local.mapRect(cb);
        box = box == null ? mapped : box.expandToInclude(mapped);
      }
    }
    final st = _states[node.index];
    final t = st.frameTransform;
    if (t.isEmpty || node.parent == null) {
      st.local = Affine.identity;
    } else {
      final ref = st.fillBox
          ? (box ?? ui.Rect.zero)
          : ui.Rect.fromLTWH(0, 0, document.viewBox.width, document.viewBox.height);
      final ox = st.origin.x.resolve(ref.left, ref.width);
      final oy = st.origin.y.resolve(ref.top, ref.height);
      st.local = Affine.translate(ox, oy) * transformListToAffine(t) * Affine.translate(-ox, -oy);
    }
    return box;
  }

  /// Paints the avatar at [now] into a [size] box.
  void paint(ui.Canvas canvas, ui.Size size, {double devicePixelRatio = 1}) {
    _sample();
    _layout(document.root);
    final w = size.width, h = size.height;
    final vb = document.viewBox;
    if (w <= 0 || h <= 0 || vb.width <= 0 || vb.height <= 0) return;
    canvas.save();
    final rootTransform = _states[0].frameTransform;
    if (rootTransform.isNotEmpty) {
      canvas
        ..translate(w / 2, h / 2)
        ..transform(transformListToAffine(rootTransform).toMatrix4())
        ..translate(-w / 2, -h / 2);
    }
    canvas.clipRect(ui.Offset.zero & size);
    final s = math.min(w / vb.width, h / vb.height);
    canvas
      ..translate((w - vb.width * s) / 2 - vb.left * s, (h - vb.height * s) / 2 - vb.top * s)
      ..scale(s);
    final ctx = PaintContext(document, devicePixelRatio);
    for (final c in document.root.children) {
      _paintNode(canvas, c, ctx);
    }
    canvas.restore();
  }

  void _paintNode(ui.Canvas canvas, SvgNode node, PaintContext ctx) {
    if (!node.rendered) return;
    final st = _states[node.index];
    final opacity = st.frameOpacity;
    if (opacity <= 0) return;
    canvas.save();
    if (!st.local.isIdentity) canvas.transform(st.local.toMatrix4());
    final clipId = node.clipPathId;
    if (clipId != null) {
      final clip = ctx.clipPath(clipId);
      if (clip != null) canvas.clipPath(clip);
    }
    final singlePaint = node.isShape && node.children.isEmpty && ctx.paintsOnce(node);
    final layer = opacity < 1 && !singlePaint;
    if (layer) {
      canvas.saveLayer(null, ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, opacity));
    }
    final alpha = layer ? 1.0 : opacity;
    if (node.isShape) ctx.paintShape(canvas, node, alpha);
    for (final c in node.children) {
      _paintNode(canvas, c, ctx);
    }
    if (layer) canvas.restore();
    canvas.restore();
  }

  /// Test hook: the current local matrix of [node] after the last paint.
  Affine debugLocalMatrix(SvgNode node) => _states[node.index].local;

  /// Test hook: the root's transform list after the last paint.
  TransformList get debugRootTransform => _states[0].frameTransform;

  /// Test hook: the opacity of [node] after the last paint.
  double debugOpacity(SvgNode node) => _states[node.index].frameOpacity;
}
