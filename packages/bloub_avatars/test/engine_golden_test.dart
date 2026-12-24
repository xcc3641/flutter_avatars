// Output-for-output checks against the TypeScript engine of Bloub v2.0.1.
// Fixtures come from `bun tool/goldens.ts`.
import 'package:bloub_avatars/src/core/contour.dart';
import 'package:bloub_avatars/src/core/cycles.dart';
import 'package:bloub_avatars/src/core/decor.dart';
import 'package:bloub_avatars/src/core/engine.dart';
import 'package:bloub_avatars/src/core/expressions.dart';
import 'package:bloub_avatars/src/core/face.dart';
import 'package:bloub_avatars/src/core/gaze.dart';
import 'package:bloub_avatars/src/core/math.dart';
import 'package:bloub_avatars/src/core/shapes.dart';
import 'package:bloub_avatars/src/core/states.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_utils.dart';

BloubState _state(String id) => BloubState.values.byName(id);
List<double>? _shape(String? id) =>
    id == null ? null : BloubShape.values.byName(id).radii;
BloubExpression? _expr(String? id) =>
    id == null ? null : BloubExpression.byId(id);

Look? _look(Map<String, dynamic>? j) => j == null
    ? null
    : Look(
        yaw: (j['yaw'] as num).toDouble(),
        pitch: (j['pitch'] as num).toDouble(),
        mix: (j['mix'] as num).toDouble(),
        spin: (j['spin'] as num).toDouble(),
        wander: (j['wander'] as num).toDouble(),
        blink: (j['blink'] as num?)?.toDouble(),
      );

void _expectFrame(BotFrame f, Map<String, dynamic> g, String why) {
  expectPath(f.bodyPath, g['bodyPath'] as String, '$why body');
  expectNum(f.bodyAlpha, g['bodyAlpha'] as num, '$why bodyAlpha');
  expect(f.dotsBehind, g['dotsBehind'], reason: '$why dotsBehind');

  final eyes = g['eyes'] as List;
  expect(f.eyes.length, eyes.length, reason: '$why eye count');
  for (var i = 0; i < eyes.length; i++) {
    final e = eyes[i] as Map<String, dynamic>;
    final a = f.eyes[i];
    expect(a.side, e['side'], reason: '$why eye side');
    expectNums(a.coefficients, e['m'] as List, '$why eye $i m', tol: 1e-6);
    expectPath(a.matrix, e['matrix'] as String, '$why eye $i matrix',
        tol: 0.0101);
    expectNum(a.w, e['w'] as num, '$why eye w');
    expectNum(a.h, e['h'] as num, '$why eye h');
    expectNum(a.open, e['open'] as num, '$why eye open');
    expectNum(a.rest, e['rest'] as num, '$why eye rest');
    expectNum(a.alpha, e['alpha'] as num, '$why eye alpha');
  }

  final dots = g['dots'] as List;
  expect(f.dots.length, dots.length, reason: '$why dot count');
  for (var i = 0; i < dots.length; i++) {
    final d = dots[i] as Map<String, dynamic>;
    final a = f.dots[i];
    expectNum(a.x, d['x'] as num, '$why dot x');
    expectNum(a.y, d['y'] as num, '$why dot y');
    expectNum(a.r, d['r'] as num, '$why dot r');
    expectNum(a.opacity, d['opacity'] as num, '$why dot opacity');
    expectNum(a.depth, d['depth'] as num?, '$why dot depth');
    expectNum(a.rot, d['rot'] as num?, '$why dot rot');
    if (d['d'] != null) {
      expectPath(polyPath(a.shape!), d['d'] as String, '$why dot path');
    } else {
      expect(a.shape, isNull);
    }
  }

  final arcs = g['arcs'] as List;
  expect(f.arcs.length, arcs.length, reason: '$why arc count');
  for (var i = 0; i < arcs.length; i++) {
    final r = arcs[i] as Map<String, dynamic>;
    final a = f.arcs[i];
    expect(a.id, r['id'], reason: '$why arc id');
    expectPath(a.frontPath, r['front'] as String, '$why arc front');
    expectPath(a.backPath, r['back'] as String, '$why arc back');
    expectNum(a.width, r['width'] as num, '$why arc width');
    expectNum(a.opacity, r['opacity'] as num, '$why arc opacity');
    final grad = r['grad'] as Map<String, dynamic>;
    expectNums(a.gradient, [grad['x1'], grad['y1'], grad['x2'], grad['y2']],
        '$why arc grad', tol: 0.0101);
    expect(a.stops.map(wheelHex).toList(), grad['stops'], reason: '$why stops');
  }

  for (final key in ['notif', 'notch']) {
    final n = g[key] as Map<String, dynamic>?;
    final a = key == 'notif' ? f.notif : f.notch;
    if (n == null) {
      expect(a, isNull, reason: '$why $key');
    } else {
      expectNum(a!.x, n['x'] as num, '$why $key x');
      expectNum(a.y, n['y'] as num, '$why $key y');
      expectNum(a.r, n['r'] as num, '$why $key r');
    }
  }
}

void main() {
  final g = goldens();

  test('rng is bit-identical', () {
    final rng = createRng(12345);
    expectNums([for (var i = 0; i < 20; i++) rng()], g['rng'] as List, 'rng',
        tol: 0);
  });

  test('shape radii', () {
    for (final s in g['shapes'] as List) {
      final shape = BloubShape.values.byName(s['id'] as String);
      expectNums(shape.radii, s['radii'] as List, shape.name, tol: 1e-9);
    }
  });

  test('orbit seeds, particles, pop and liveliness', () {
    void seeds(List<ArcSeed> a, List e) {
      for (var i = 0; i < a.length; i++) {
        final s = e[i] as Map<String, dynamic>;
        expectNums(
          [a[i].a, a[i].k, a[i].tilt, a[i].speed, a[i].phase, a[i].sweep, //
            a[i].hue, a[i].hueSpan, a[i].width, a[i].cx, a[i].cy],
          [s['a'], s['k'], s['tilt'], s['speed'], s['phase'], s['sweep'], //
            s['hue'], s['hueSpan'], s['width'], s['cx'], s['cy']],
          'seed $i',
          tol: 1e-12,
        );
      }
    }

    seeds(rings, g['rings'] as List);
    seeds(swoosh, g['swoosh'] as List);
    seeds(cometRibbons, g['comet'] as List);

    final ts = [0, 0.1, 0.33, 0.5, 0.7, 0.95, 1.2];
    final ps = g['particles'] as List;
    for (var i = 0; i < ts.length; i++) {
      final a = particles(ts[i].toDouble());
      final e = ps[i] as List;
      expect(a.length, e.length);
      for (var j = 0; j < a.length; j++) {
        final d = e[j] as Map<String, dynamic>;
        expectNums([a[j].x, a[j].y, a[j].r, a[j].depth!, a[j].opacity],
            [d['x'], d['y'], d['r'], d['depth'], d['opacity']], 'particle');
      }
    }

    expectNums([0, 0.1, 0.2, 0.3, 0.45, 0.6].map((t) => popCurve(t.toDouble())).toList(),
        g['pop'] as List, 'pop');

    final lts = [-3.1, 0, 1.45, 1.5, 2.2, 7.77, 123.4, 1e4 + 0.3];
    final ls = g['liveliness'] as List;
    for (var i = 0; i < lts.length; i++) {
      final a = liveliness(lts[i].toDouble());
      final e = ls[i] as Map<String, dynamic>;
      expectNums(
        [a.dYaw, a.dPitch, a.dRoll, a.lid, a.driftX, a.driftY, a.breath],
        [e['dYaw'], e['dPitch'], e['dRoll'], e['lid'], e['driftX'], //
          e['driftY'], e['breath']],
        'liveliness ${lts[i]}',
        tol: 1e-9,
      );
    }
  });

  test('eye projection', () {
    final gs = [
      [28.49, 28.62, -13.0], [-26.0, 10.0, 0.0], [80.0, -20.0, 5.0], //
      [0.0, 0.0, 0.0],
    ];
    final es = g['eyePoses'] as List;
    for (var i = 0; i < gs.length; i++) {
      final a = eyePoses(
          HeadGaze(yaw: gs[i][0], pitch: gs[i][1], roll: gs[i][2]), 100, 16);
      for (var j = 0; j < 2; j++) {
        final e = (es[i] as List)[j] as Map<String, dynamic>;
        final p = a[j];
        expectNums([p.x, p.y, p.a, p.b, p.c, p.d, p.depth],
            [e['x'], e['y'], e['a'], e['b'], e['c'], e['d'], e['depth']], 'eye');
      }
    }
  });

  test('cycles', () {
    final c = g['cycles'] as Map<String, dynamic>;
    final blocks = defaultCycle();
    expect(blocks.map((b) => [b.state.name, b.duration]).toList(), c['blocks']);
    expect(sequence.map((s) => s.name).toList(), g['sequence']);
    final times = [-50, -3.3, -0.0000000001, 0, 0.1, 2.4, 2.39999999999, 5, //
      17.3, 31.1, 1000];
    final custom = [
      const Block(BloubState.idle, 1.2),
      const Block(BloubState.wink, 0),
      const Block(BloubState.thinking, 0.7),
    ];
    for (var i = 0; i < times.length; i++) {
      for (final (list, key) in [(blocks, 'at'), (custom, 'customAt')]) {
        final a = blockAt(list, times[i].toDouble());
        final e = (c[key] as List)[i] as Map<String, dynamic>;
        expect(a.index, e['index'], reason: '$key ${times[i]}');
        expectNum(a.elapsed, e['elapsed'] as num, '$key ${times[i]}',
            tol: 1e-9);
      }
    }
    expectNums([for (var i = 0; i < blocks.length; i++) offsetOf(blocks, i)],
        c['offsets'] as List, 'offsets');
  });

  group('engine scenarios', () {
    for (final s in g['engine'] as List) {
      final sc = s as Map<String, dynamic>;
      test(sc['name'], () {
        final engine = BotEngine(
          scale: 100,
          initial: _state(sc['initial'] as String? ?? 'idle'),
          shape: _shape(sc['shape'] as String?),
          expression: _expr(sc['expression'] as String?),
        );
        final ops = sc['ops'] as List;
        final samples = (sc['samples'] as List).cast<num>();
        final events = [
          for (var i = 0; i < ops.length; i++)
            (t: (ops[i]['now'] as num).toDouble(), k: 0, i: i),
          for (var i = 0; i < samples.length; i++)
            (t: samples[i].toDouble(), k: 1, i: i),
        ]..sort((a, b) {
            final c = a.t.compareTo(b.t);
            if (c != 0) return c;
            final k = a.k.compareTo(b.k);
            return k != 0 ? k : a.i.compareTo(b.i);
          });
        final frames = sc['frames'] as List;
        for (final e in events) {
          if (e.k == 1) {
            _expectFrame(engine.sample(e.t), frames[e.i] as Map<String, dynamic>,
                '${sc['name']} @${e.t}');
            continue;
          }
          final o = ops[e.i] as Map<String, dynamic>;
          final now = (o['now'] as num).toDouble();
          switch (o['op']) {
            case 'setState':
              engine.setState(_state(o['id'] as String), now,
                  (o['phase'] as num?)?.toDouble() ?? 0);
            case 'reset':
              engine.reset(_state(o['id'] as String), now);
            case 'setLook':
              final look = _look(o['look'] as Map<String, dynamic>?);
              final morph = (o['morph'] as num?)?.toDouble();
              if (morph == null) {
                engine.setLook(look, now);
              } else {
                engine.setLook(look, now, morph);
              }
            case 'setShape':
              engine.setShape(_shape(o['shape'] as String?), now);
            case 'setExpression':
              engine.setExpression(_expr(o['expression'] as String?), now);
            case 'setPoseTime':
              engine.setPoseTime((o['elapsed'] as num).toDouble(), now);
          }
        }
        expect(engine.quiet(3), sc['quietAt3']);
      });
    }
  });
}
