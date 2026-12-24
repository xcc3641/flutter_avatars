// Output-for-output checks of the plush logic against Bloub v1.0.0 (MIT).
import 'package:bloub_avatars/src/core/colors.dart';
import 'package:bloub_avatars/src/core/expressions.dart';
import 'package:bloub_avatars/src/core/gaze.dart';
import 'package:bloub_avatars/src/plush/catalogue.dart';
import 'package:bloub_avatars/src/plush/motion.dart';
import 'package:bloub_avatars/src/plush/slices.dart';
import 'package:bloub_avatars/src/plush/transition.dart';
import 'package:bloub_avatars/src/plush/tint.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_utils.dart';

List<double> _d(List l) => [for (final v in l) (v as num).toDouble()];

void _expectLook(Look a, Map<String, dynamic> e, String why) {
  expectNums([a.yaw, a.pitch, a.mix, a.spin, a.wander],
      [e['yaw'], e['pitch'], e['mix'], e['spin'], e['wander']], why);
  expectNum(a.blink, e['blink'] as num?, '$why blink');
}

void _expectFace(BloubExpression a, Map<String, dynamic> e, String why) {
  expect(a.id, e['id'], reason: why);
  final g = e['gaze'] as Map<String, dynamic>;
  expectNums([a.gaze.yaw, a.gaze.pitch, a.gaze.roll, a.split],
      [g['yaw'], g['pitch'], g['roll'], e['split']], why);
  for (var i = 0; i < 2; i++) {
    final x = (e['eyes'] as List)[i] as Map<String, dynamic>;
    expectNums([a.eyes[i].w, a.eyes[i].h, a.eyes[i].open, a.eyes[i].tilt ?? 0],
        [x['w'], x['h'], x['open'], x['tilt'] ?? 0], '$why eye $i');
  }
}

void _expectPad(PlushPad a, Map<String, dynamic> e, String why) {
  expect(a.file, e['file'], reason: why);
  expect([a.x, a.y], [e['images']['x'], e['images']['y']], reason: why);
  expectNums([a.shortSide, a.kw, a.kh, a.dx, a.dy],
      [e['shortSide'], e['kw'], e['kh'], e['dx'], e['dy']], why);
}

void main() {
  final p = goldens()['plush'] as Map<String, dynamic>;

  test('characters', () {
    for (final c in p['characters'] as List) {
      final ch = PlushCharacter.values.byName(c['id'] as String);
      expect(ch.shape.name, c['shape']);
      expect(hexOf(ch.ink), c['ink']);
      expect(ch.body, c['body']);
      _expectFace(ch.face, c['face'] as Map<String, dynamic>, ch.name);
      for (var i = 0; i < 2; i++) {
        _expectPad(ch.pads[i], (c['pads'] as List)[i] as Map<String, dynamic>,
            '${ch.name} pad $i');
      }
    }
  });

  test('pad slices', () {
    final pads = [
      for (final c in PlushCharacter.values) ...c.pads,
      genericPad,
    ];
    final byFile = {for (final pad in pads) pad.file: pad};
    for (final c in p['pieces'] as List) {
      final pad = c['file'] == genericPad.file
          ? genericPad
          : byFile[c['file']]!;
      final w = (c['w'] as num).toDouble();
      final h = (c['h'] as num).toDouble();
      // Generic and fred eye 0 share a file; offsets do not affect slices.
      final pieces = padPieces(pad, w, h);
      final e = c['pieces'] as List;
      expect(pieces.length, e.length, reason: '${c['file']} $w x $h');
      for (var i = 0; i < e.length; i++) {
        final x = e[i] as Map<String, dynamic>;
        final a = pieces[i];
        expect(a.vertical ? 'y' : 'x', x['src']);
        expectNums([a.x, a.y, a.w, a.h], [x['x'], x['y'], x['w'], x['h']],
            'piece $i');
        final vb = (x['viewBox'] as String).split(' ').map(double.parse).toList();
        final (s0, span) = a.vertical ? (vb[1], vb[3]) : (vb[0], vb[2]);
        expectNums([a.s0, a.s1 - a.s0], [s0, span], 'piece $i span');
      }
      final ext = padExtent(pieces);
      expectNums([ext.x, ext.y], [c['extent']['x'], c['extent']['y']], 'extent');
    }
  });

  test('eyelids', () {
    for (final c in p['lids'] as List) {
      final m = _d(c['m'] as List);
      final open = (c['open'] as num).toDouble();
      final rest = (c['rest'] as num).toDouble();
      final u = unsquash(m, open);
      if (c['unsquash'] == null) {
        expect(u, isNull);
      } else {
        expectNums(u!, c['unsquash'] as List, 'unsquash');
      }
      final rc = restCapsule(m, open, rest, 40, 60);
      expectNums([rc.w, rc.h], [c['rest_']['w'], c['rest_']['h']], 'rest');
      final lid = lidMask(m, open, rest, (x: 20, y: 30), (x: 26, y: 41));
      final e = c['lid'] as Map<String, dynamic>?;
      if (e == null) {
        expect(lid, isNull);
        continue;
      }
      expectNums([lid!.x, lid.y, lid.s], [e['x'], e['y'], e['s']], 'lid');
      final bands = e['bands'] as List;
      for (var i = 0; i < bands.length; i++) {
        final b = bands[i] as Map<String, dynamic>;
        final a = lid.bands[i];
        expectNums([a.w, a.h, a.r, a.alpha], [b['w'], b['h'], b['r'], b['alpha']],
            'band $i');
      }
    }
  });

  test('face growth', () {
    for (final c in p['growth'] as List) {
      final out = faceGrowth([
        (m: [0.9, 0.1, -0.2, 0.95, -20, -5], w: 30, h: 50),
        (m: [0.8, 0.1, -0.2, 0.95, 25, -8], w: 28, h: 44),
      ], (c['scale'] as num).toDouble());
      final e = c['out'] as List;
      for (var i = 0; i < 2; i++) {
        expectNums([out[i].x, out[i].y], [e[i]['x'], e[i]['y']], 'growth');
      }
    }
  });

  test('thinking dots and sleep symbols through toggles', () {
    var dots = noDots;
    const toggles = [(0.5, true), (1.9, false), (2.05, true), (4.0, false)];
    for (final s in p['dotSamples'] as List) {
      final t = (s['t'] as num).toDouble();
      for (final (at, on) in toggles) {
        if ((at - t).abs() < 1e-9 ||
            (at > t - 0.1 && at <= t && (at - t).abs() >= 1e-9)) {
          dots = dotsToggle(
              dots, on, at, on ? PlushState.thinking : PlushState.idle);
        }
      }
      final tr = s['track'] as Map<String, dynamic>;
      expectNums([dots.phase, dots.from, dots.exit],
          [tr['phase'], tr['from'], tr['exit']], 'track');
      expect(dots.on, tr['on']);
      final ds = thinkingDots(dots, t);
      final ed = s['dots'] as List;
      expect(ds.length, ed.length, reason: 'dots @$t');
      for (var i = 0; i < ds.length; i++) {
        expectNums([ds[i].x, ds[i].y, ds[i].r, ds[i].opacity],
            [ed[i]['x'], ed[i]['y'], ed[i]['r'], ed[i]['opacity']], 'dot');
      }
      final zs = sleepZs(dots, t);
      final ez = s['zs'] as List;
      expect(zs.length, ez.length, reason: 'zs @$t');
      for (var i = 0; i < zs.length; i++) {
        expectNums([zs[i].x, zs[i].y, zs[i].size, zs[i].opacity],
            [ez[i]['x'], ez[i]['y'], ez[i]['size'], ez[i]['opacity']], 'z');
      }
    }
  });

  test('pad fades, failure faces, shake and entrances', () {
    final fade = padFadeToggle(noPadFade, PlushCharacter.nexo.pads, 1);
    expectNums([0.9, 1, 1.1, 1.3, 1.5].map((t) => padFadeLevel(fade, t.toDouble())).toList(),
        p['fades'] as List, 'fades');
    final refade = padFadeToggle(fade, PlushCharacter.vita.pads, 1.2);
    expectNums([refade.start, refade.at],
        [p['refade']['start'], p['refade']['at']], 'refade');

    for (final c in p['failed'] as List) {
      final ch = PlushCharacter.values.byName(c['id'] as String);
      _expectFace(failedFace(ch.face), c['face'] as Map<String, dynamic>,
          '${ch.name} failed');
      final pads = failedPads(ch.pads, ch.face);
      for (var i = 0; i < 2; i++) {
        _expectPad(pads[i], (c['pads'] as List)[i] as Map<String, dynamic>,
            '${ch.name} failed pad');
      }
    }

    expectNums([for (var i = 0; i < 12; i++) shake(i * 0.08 - 0.04)],
        p['shakes'] as List, 'shake');

    for (final e in p['entered'] as List) {
      final g = enter(lookOf(PlushState.idle),
          PlushState.values.byName(e['state'] as String));
      const ts = [0, 0.1, 0.3, 0.5, 0.7, 1];
      for (var i = 0; i < ts.length; i++) {
        _expectLook(g(ts[i].toDouble()),
            (e['looks'] as List)[i] as Map<String, dynamic>, 'enter');
      }
    }
  });

  test('body transitions', () {
    for (final c in p['transitions'] as List) {
      final tr = PlushTransition.values.byName(c['id'] as String);
      for (final f in c['frames'] as List) {
        final a = transitionFrame(tr, (f['s'] as num).toDouble());
        final e = f['f'] as Map<String, dynamic>;
        expect(a.body.name, e['body'], reason: '$tr ${f['s']}');
        expect([a.switched, a.finished], [e['switched'], e['finished']]);
        expectNums([a.blend, a.sx, a.sy], [e['blend'], e['sx'], e['sy']],
            '$tr ${f['s']}');
      }
    }
  });

  test('tint ramps', () {
    for (final r in p['ramps'] as List) {
      final hex = int.parse((r['hex'] as String).substring(1), radix: 16);
      expect(tintRamp(hex).toList(), r['ramp'], reason: r['hex'] as String);
    }
  });
}
