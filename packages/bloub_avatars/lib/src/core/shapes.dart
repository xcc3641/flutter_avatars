import 'dart:math' as math;

import 'contour.dart';
import 'profiles.dart';

List<double> _normalize(List<double> radii, [double max = 1]) {
  final peak = radii.reduce(math.max);
  if (peak <= 0) return radii;
  final k = max / peak;
  return radii.map((r) => r * k).toList();
}

List<double> _union(List<List<double>> profiles) => List.generate(
    profiles[0].length, (i) => profiles.map((p) => p[i]).reduce(math.max));

List<double> _rectangle(double x0, double y0, double x1, double y1) =>
    profileFromPolygon(
        [Vec2(x0, y0), Vec2(x1, y0), Vec2(x1, y1), Vec2(x0, y1)], 0, 0);

List<CircleSpec> _hem(int n, double half, double y, double r,
        [double lift = 0]) =>
    List.generate(n, (i) {
      final t = (i / (n - 1)) * 2 - 1;
      return (x: t * half, y: y - lift * t * t, r: r);
    });

List<double> _pebble() => _normalize(
      profileAngles
          .map((a) =>
              1 + 0.075 * math.cos(2 * a + 0.5) + 0.035 * math.cos(3 * a + 2.1))
          .toList(),
      1.02,
    );

List<double> _cloud() => _normalize(
      unionOfCirclesProfile(const [
        (x: -0.44, y: 0.2, r: 0.54),
        (x: 0.46, y: 0.2, r: 0.5),
        (x: 0.02, y: 0.3, r: 0.6),
        (x: -0.24, y: -0.3, r: 0.48),
        (x: 0.3, y: -0.24, r: 0.44),
      ]),
      1.02,
    );

List<double> _droplet() => _normalize(
    profileFromPolygon(hullOfCircles(0, 0.28, 0.66, 0, -0.96, 0.05), 0, 0),
    1.04);

List<double> _ghost() => _normalize(
      _union([
        unionOfCirclesProfile(const [(x: 0, y: -0.12, r: 0.8)]),
        _rectangle(-0.8, -0.12, 0.8, 0.62),
        unionOfCirclesProfile(_hem(3, 0.54, 0.66, 0.27)),
      ]),
      1.1,
    );

List<double> _jellyfish() => _normalize(
      _union([
        profileFromPolygon(
          List.generate(41, (i) {
            final a = math.pi + (i / 40) * math.pi;
            return Vec2(math.cos(a) * 0.9, math.sin(a) * 0.86 + 0.18);
          }),
          0,
          0,
        ),
        _rectangle(-0.9, 0, 0.9, 0.3),
        unionOfCirclesProfile(_hem(6, 0.72, 0.38, 0.17, 0.08)),
      ]),
      1.1,
    );

List<double> _octopus() => _normalize(
      _union([
        unionOfCirclesProfile(const [(x: 0, y: -0.18, r: 0.78)]),
        _rectangle(-0.66, -0.1, 0.66, 0.5),
        unionOfCirclesProfile(_hem(4, 0.78, 0.6, 0.22, 0.16)),
      ]),
      1.1,
    );

List<double> _capsule() =>
    profileFromPolygon(hullOfCircles(-0.42, 0, 0.62, 0.42, 0, 0.62), 0, 0);

/// Built-in resting body outlines. All share the same 64 sample angles, so
/// any two blend smoothly.
enum BloubShape {
  circle,
  pebble,
  squircle,
  capsule,
  triangle,
  hexagon,
  cloud,
  droplet,
  square,
  diamond,
  pentagon,
  ghost,
  jellyfish,
  octopus;

  /// 64 radii in body units, sampled clockwise from the positive x-axis.
  ///
  /// The list is shared and must not be modified. Its identity is used to
  /// cache eye placement corrections.
  List<double> get radii => _radii[index];

  static final List<List<double>> _radii = [
    List.unmodifiable(List<double>.filled(profileSamples, 1)),
    List.unmodifiable(_pebble()),
    List.unmodifiable(_normalize(superellipseProfile(4.2), 1.15)),
    List.unmodifiable(_capsule()),
    List.unmodifiable(regularPolygonProfile(3, 1.12, 0.34, -90)),
    List.unmodifiable(regularPolygonProfile(6, 1.04, 0.26, 0)),
    List.unmodifiable(_cloud()),
    List.unmodifiable(_droplet()),
    List.unmodifiable(regularPolygonProfile(4, 1.2, 0.24, 45)),
    List.unmodifiable(regularPolygonProfile(4, 1.14, 0.3, -90)),
    List.unmodifiable(regularPolygonProfile(5, 1.08, 0.28, -90)),
    List.unmodifiable(_ghost()),
    List.unmodifiable(_jellyfish()),
    List.unmodifiable(_octopus()),
  ];
}
