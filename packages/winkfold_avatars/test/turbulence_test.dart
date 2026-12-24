import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:winkfold_avatars/src/svg/turbulence.dart';

void main() {
  final noise = Turbulence(17);
  double r(double x, double y) => noise.channelValue(
        0,
        x,
        y,
        baseFrequencyX: .89,
        baseFrequencyY: .89,
        octaves: 2,
        fractalNoise: true,
        stitchTile: const Rect4(0, 0, 128, 128),
      );

  test('matches the alpha statistics Chrome renders for the bloom grain', () {
    // Measured from Chrome: feTurbulence(.89, 2 octaves, seed 17,
    // stitch) + alpha = R - .15, 512px over a 128-unit tile.
    var sum = 0.0, sq = 0.0;
    const n = 256;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final a = (r((x + .5) / 2, (y + .5) / 2) - .15).clamp(0.0, 1.0);
        sum += a;
        sq += a * a;
      }
    }
    final mean = sum / (n * n);
    final std = math.sqrt(sq / (n * n) - mean * mean);
    expect(mean, closeTo(.3499, .003));
    expect(std, closeTo(.1181, .003));
  });

  test('is deterministic and seed dependent', () {
    expect(Turbulence(17).turbulence(0, 3.3, 7.1, baseFrequencyX: .89, baseFrequencyY: .89, octaves: 2, fractalSum: true),
        noise.turbulence(0, 3.3, 7.1, baseFrequencyX: .89, baseFrequencyY: .89, octaves: 2, fractalSum: true));
    expect(Turbulence(18).turbulence(0, 3.3, 7.1, baseFrequencyX: .89, baseFrequencyY: .89, octaves: 2, fractalSum: true),
        isNot(noise.turbulence(0, 3.3, 7.1, baseFrequencyX: .89, baseFrequencyY: .89, octaves: 2, fractalSum: true)));
  });

  test('stitching makes the tile seamless', () {
    for (final y in [1.3, 40.7, 99.9]) {
      // The right/bottom edge continues into the left/top edge.
      expect(r(128 - 1e-6, y), closeTo(r(1e-6, y), 1e-3));
      expect(r(y, 128 - 1e-6), closeTo(r(y, 1e-6), 1e-3));
    }
  });

  test('values stay in range and vary smoothly', () {
    var prev = r(10, 20);
    for (var i = 1; i < 50; i++) {
      final v = r(10 + i * .05, 20);
      expect(v, inInclusiveRange(0, 1));
      expect((v - prev).abs(), lessThan(.2));
      prev = v;
    }
  });
}
