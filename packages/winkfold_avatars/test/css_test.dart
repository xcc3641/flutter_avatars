import 'package:flutter_test/flutter_test.dart';
import 'package:winkfold_avatars/src/css/affine.dart';
import 'package:winkfold_avatars/src/css/animation.dart';
import 'package:winkfold_avatars/src/css/selector.dart';
import 'package:winkfold_avatars/src/css/stylesheet.dart';
import 'package:winkfold_avatars/src/css/transform.dart';
import 'package:winkfold_avatars/src/css/values.dart';

class _El implements StyleElement {
  _El(this.tag, {this.attrs = const {}, this.classes = const {}, this.parent, this.pseudo = const {}});
  @override
  final String tag;
  final Map<String, String> attrs;
  final Set<String> classes;
  final _El? parent;
  final Set<String> pseudo;
  @override
  StyleElement? get parentElement => parent;
  @override
  String? attr(String name) => attrs[name];
  @override
  bool hasClass(String name) => classes.contains(name);
  @override
  bool matchesPseudo(String name) => pseudo.contains(name);
}

TransformList t(String s) => parseCssTransform(s)!;

void main() {
  group('selectors', () {
    final root = _El('svg', attrs: {'data-wf-id': 'blocks/a', 'data-wf-motion': 'hover'}, pseudo: {'hover'});
    final g = _El('g', classes: {'pupil-track'}, parent: root);
    final rect = _El('rect', classes: {'m-el', 'e02-pl'}, parent: g);

    test('descendant, child and attribute matching', () {
      expect(parseSelectorList('[data-wf-id="blocks/a"] .e02-pl')!.single.matches(rect), isTrue);
      expect(parseSelectorList('[data-wf-id="blocks/b"] .e02-pl')!.single.matches(rect), isFalse);
      expect(parseSelectorList('[data-wf-id] .pupil-track>*')!.single.matches(rect), isTrue);
      expect(parseSelectorList('[data-wf-id]>*')!.single.matches(rect), isFalse);
      expect(parseSelectorList('[data-wf-motion]')!.single.matches(root), isTrue);
    });

    test(':is() matches any argument and takes its most specific one', () {
      final sel = parseSelectorList('[data-wf-motion="hover"]:is(:hover,:focus-visible,[data-wf-active="true"]) .m-el')!.single;
      expect(sel.matches(rect), isTrue);
      expect(sel.specificity, 3000);
      final notHovered = _El('svg', attrs: {'data-wf-motion': 'hover'});
      expect(sel.matches(_El('rect', classes: {'m-el'}, parent: notHovered)), isFalse);
    });

    test('specificity counts ids, classes/attributes, types', () {
      expect(parseSelectorList('[a][b][c][d] [e]')!.single.specificity, 5000);
      expect(parseSelectorList('g.x#y')!.single.specificity, 1001001);
      expect(parseSelectorList('[a] .b, [c]')!.map((s) => s.specificity), [2000, 1000]);
    });

    test('unsupported syntax drops the rule', () {
      expect(parseSelectorList('a::before'), isNull);
      expect(parseSelectorList('a:not(.b)'), isNull);
    });
  });

  group('stylesheet', () {
    test('parses media blocks, keyframes and !important', () {
      final sheet = Stylesheet.parse(
        '.a{opacity:.5}@media (prefers-reduced-motion:no-preference){.b{transform:none!important}'
        '@keyframes k{0%,100%{transform:scale(1)}50%{transform:scale(2);animation-timing-function:linear}}}',
      );
      expect(sheet.rules, hasLength(2));
      expect(sheet.rules[1].declarations.single.important, isTrue);
      expect(sheet.rules[1].appliesIn(const MediaEnvironment(reducedMotion: true)), isFalse);
      expect(sheet.rules[1].appliesIn(const MediaEnvironment()), isTrue);
      final k = sheet.keyframesNamed('k', const MediaEnvironment())!;
      expect(k.blocks.first.offsets, [0, 1]);
      expect(sheet.keyframesNamed('k', const MediaEnvironment(reducedMotion: true)), isNull);
    });

    test('expands the animation shorthand into longhands', () {
      final d = {
        for (final x in parseDeclarations('animation:e02-hop 3.2s cubic-bezier(.22,1,.36,1) .04s infinite'))
          x.property: x.value,
      };
      expect(d['animation-name'], 'e02-hop');
      expect(d['animation-duration'], '3.2s');
      expect(d['animation-timing-function'], 'cubic-bezier(.22,1,.36,1)');
      expect(d['animation-delay'], '.04s');
      expect(d['animation-iteration-count'], 'infinite');
      expect(d['animation-play-state'], 'running');
      final none = {for (final x in parseDeclarations('animation:none')) x.property: x.value};
      expect(none['animation-name'], 'none');
      final spec = resolveAnimations({
        for (final x in parseDeclarations('animation:pa-x 980ms cubic-bezier(.42,0,.35,1) both')) x.property: x.value,
      }).single;
      expect(spec.duration, 980);
      expect(spec.fillMode, AnimationFillMode.both);
      expect(spec.iterations, 1);
    });

    test('expands the transition shorthand', () {
      final d = {for (final x in parseDeclarations('transition:transform 45ms linear')) x.property: x.value};
      expect(d, {
        'transition-property': 'transform',
        'transition-duration': '45ms',
        'transition-timing-function': 'linear',
        'transition-delay': '0s',
      });
    });
  });

  group('values', () {
    test('var() substitution with fallbacks and nesting', () {
      expect(substituteVars('translate(var(--x,0px),var(--y,0px))', {'--x': '2px'}), 'translate(2px,0px)');
      expect(substituteVars('var(--a)', {'--a': 'var(--b, 3)'}), '3');
      expect(substituteVars('var(--missing)', {}), isNull);
      expect(
        substituteVars('var(--pa-delight-brow,translateY(-2px) rotate(-6deg))', {}),
        'translateY(-2px) rotate(-6deg)',
      );
    });

    test('timing functions', () {
      expect(TimingFunction.linear.transform(.3), .3);
      expect(TimingFunction.ease.transform(.5), closeTo(.8024, 1e-3));
      expect(TimingFunction.easeInOut.transform(.5), closeTo(.5, 1e-6));
      final overshoot = parseTimingFunction('cubic-bezier(.34,1.56,.64,1)')!;
      expect(overshoot.transform(.5), greaterThan(1));
      expect(parseTimingFunction('steps(4)')!.transform(.3), .25);
      expect(parseTimingFunction('step-start')!.transform(.1), 1);
    });

    test('transform-origin keywords and percentages', () {
      TransformOrigin o(String s) => parseTransformOrigin(s)!;
      double x(String s) => o(s).x.resolve(10, 100);
      double y(String s) => o(s).y.resolve(10, 100);
      expect([x('center'), y('center')], [60, 60]);
      expect([x('center bottom'), y('center bottom')], [60, 110]);
      expect([x('top center'), y('top center')], [60, 10]);
      expect([x('right top'), y('right top')], [110, 10]);
      expect([x('50% 80%'), y('50% 80%')], [60, 90]);
      expect([x('top'), y('top')], [60, 10]);
    });

    test('times', () {
      expect(parseTime('3.2s'), 3200);
      expect(parseTime('280ms'), 280);
      expect(parseTime('.04s'), 40);
    });
  });

  group('transforms', () {
    test('parse CSS functions into primitives', () {
      expect(t('translateY(-1.1px) scale(1.2,1.12)'), [
        const TransformFn(TransformKind.translate, [0, -1.1]),
        const TransformFn(TransformKind.scale, [1.2, 1.12]),
      ]);
      expect(t('none'), isEmpty);
      expect(t('rotate(.5turn)').single.values.single, 180);
      expect(parseCssTransform('rotate(1deg) bogus'), isNull);
    });

    test('SVG rotate(a cx cy) pivots around the centre', () {
      final m = transformListToAffine(parseSvgTransform('rotate(90 10 10)'));
      final p = m.apply(const Offset(20, 10));
      expect(p.dx, closeTo(10, 1e-9));
      expect(p.dy, closeTo(20, 1e-9));
    });

    test('matching lists interpolate per function', () {
      final r = interpolateTransformLists(t('translate(0px,0px) rotate(0deg)'), t('translate(4px,-2px) rotate(10deg)'), .5);
      expect(r, [
        const TransformFn(TransformKind.translate, [2, -1]),
        const TransformFn(TransformKind.rotate, [5]),
      ]);
    });

    test('rotation interpolates numerically, not by shortest path', () {
      final r = interpolateTransformLists(t('rotate(0deg)'), t('rotate(720deg)'), .25);
      expect(r.single.values.single, 180);
    });

    test('none and shorter lists pad with identity', () {
      expect(interpolateTransformLists(const [], t('scaleY(.5)'), .5),
          [const TransformFn(TransformKind.scale, [1, .75])]);
      expect(interpolateTransformLists(t('translateY(2px)'), t('translateY(0px) scale(2)'), .5), [
        const TransformFn(TransformKind.translate, [0, 1]),
        const TransformFn(TransformKind.scale, [1.5, 1.5]),
      ]);
    });

    test('mismatched suffix falls back to matrix interpolation', () {
      final from = t('translateY(-3px) rotate(-1.2deg)');
      final to = t('translateY(0) scale(1,1) rotate(0deg)');
      final r = interpolateTransformLists(from, to, 0);
      expect(r.first, const TransformFn(TransformKind.translate, [0, -3]));
      expect(r.last.kind, TransformKind.matrix);
      expect(transformListToAffine(r).closeTo(transformListToAffine(from)), isTrue);
      expect(transformListToAffine(interpolateTransformLists(from, to, 1)).closeTo(transformListToAffine(to)), isTrue);
    });

    test('2D decomposition round-trips', () {
      for (final m in [
        Affine.translate(3, -4) * Affine.rotate(30) * Affine.scale(2, .5),
        Affine.scale(-1, 1),
        Affine.skew(10, 0) * Affine.rotate(-70),
        Affine.identity,
      ]) {
        expect(recomposeMatrix2D(decomposeMatrix2D(m)).closeTo(m, 1e-9), isTrue, reason: '$m');
      }
    });

    test('matrix interpolation takes the short way round', () {
      final r = interpolateMatrix2D(Affine.rotate(170), Affine.rotate(-170), .5);
      expect(r.closeTo(Affine.rotate(180), 1e-9), isTrue);
    });
  });

  group('animation timing', () {
    AnimationSpec spec({double delay = 0, double iterations = double.infinity, AnimationFillMode fill = AnimationFillMode.none, AnimationDirection dir = AnimationDirection.normal}) =>
        AnimationSpec(name: 'a', duration: 1000, timing: TimingFunction.linear, delay: delay, iterations: iterations, direction: dir, fillMode: fill, paused: false);

    test('delay without backwards fill has no effect', () {
      expect(iterationProgress(spec(delay: 40), 20), isNull);
      expect(iterationProgress(spec(delay: 40, fill: AnimationFillMode.both), 20), 0);
      expect(iterationProgress(spec(delay: 40), 540), .5);
    });

    test('iterations repeat and finite ones end', () {
      expect(iterationProgress(spec(), 2250), .25);
      expect(iterationProgress(spec(iterations: 1), 1200), isNull);
      expect(iterationProgress(spec(iterations: 1, fill: AnimationFillMode.forwards), 1200), 1);
      expect(iterationProgress(spec(dir: AnimationDirection.alternate), 1250), .75);
    });

    test('implicit end keyframes use the underlying value and keyframe easing', () {
      final sheet = Stylesheet.parse(
        '@keyframes k{40%{opacity:1;animation-timing-function:linear}60%{opacity:0}}'
        '@keyframes b{0%{transform:var(--b,translateY(-2px))}100%{transform:none}}',
      );
      final effect = KeyframeEffect.build(sheet.keyframesNamed('k', const MediaEnvironment())!, const {});
      expect(effect.opacity.map((f) => f.offset), [0, .4, .6, 1]);
      double at(double p) => sampleTrack<double>(effect.opacity, p, 0.25, TimingFunction.linear, (a, b, t) => a + (b - a) * t);
      expect(at(0), .25);
      expect(at(.5), .5);
      expect(at(.8), closeTo(.125, 1e-9));
      final brow = KeyframeEffect.build(sheet.keyframesNamed('b', const MediaEnvironment())!, {'--b': 'scaleY(.5)'});
      expect(brow.transform.first.value, [const TransformFn(TransformKind.scale, [1, .5])]);
    });
  });
}
