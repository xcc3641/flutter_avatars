import 'dart:ui' show Color;

import '../core/expressions.dart';
import '../core/face.dart';
import '../core/shapes.dart';

/// Animation states of [PlushBot]-style avatars.
enum PlushState { idle, wink, wide, thinking, notify, asleep, failed }

/// WebP textures and placement measurements for one plush eye.
class PlushPad {
  const PlushPad({
    required this.file,
    required this.x,
    required this.y,
    required this.shortSide,
    required this.kw,
    required this.kh,
    required this.dx,
    required this.dy,
  });

  /// Filename of the horizontal eye texture (identifies the pad).
  final String file;

  /// Filename of the horizontal eye texture.
  final String x;

  /// Filename of the vertical eye texture.
  final String y;

  /// Shorter dimension of the resting eye in body radius units.
  final double shortSide;

  /// Width multiplier for the rounded part of the eye texture.
  final double kw;

  /// Height multiplier for the rounded part of the eye texture.
  final double kh;

  /// Horizontal adjustment in body radius units.
  final double dx;

  /// Vertical adjustment in body radius units.
  final double dy;

  PlushPad withOffset(double dx, double dy) => PlushPad(
        file: file,
        x: x,
        y: y,
        shortSide: shortSide,
        kw: kw,
        kh: kh,
        dx: dx,
        dy: dy,
      );

  @override
  bool operator ==(Object other) =>
      other is PlushPad &&
      other.file == file &&
      other.shortSide == shortSide &&
      other.kw == kw &&
      other.kh == kh &&
      other.dx == dx &&
      other.dy == dy;

  @override
  int get hashCode => Object.hash(file, shortSide, kw, kh, dx, dy);
}

typedef _Metrics = (double, double, double, double);

PlushPad _pad(String id, int i, EyeCfg eye, _Metrics m) {
  final (w, h, dx, dy) = m;
  final shortSide = eye.w < eye.h ? eye.w : eye.h;
  final dw = eye.w > eye.h ? eye.w - shortSide : 0.0;
  final dh = eye.h > eye.w ? eye.h - shortSide : 0.0;
  final name = '$id-eye$i';
  return PlushPad(
    file: '$name-x.webp',
    x: '$name-x.webp',
    y: '$name-y.webp',
    shortSide: shortSide,
    kw: (w - dw) / shortSide,
    kh: (h - dh) / shortSide,
    dx: dx,
    dy: dy,
  );
}

EyeCfg _eye(double w, double h, [double tilt = 0]) =>
    EyeCfg(w: w, h: h, tilt: tilt, open: 1);

/// Preset plush characters with their own textures, colour and face.
enum PlushCharacter {
  nexo(
    BloubShape.squircle,
    Color(0xFFE45206),
    16,
    [0.205, 0.43, -28, 0.205, 0.43, 35],
    (1, -7, -1),
    [
      (0.8463031722054379, 1.1432813538461537, 0.035, -0.065),
      (0.8463031722054379, 1.1432813538461537, -0.015, -0.058),
    ],
  ),
  vita(
    BloubShape.hexagon,
    Color(0xFF22C377),
    17,
    [0.27, 0.51, 3, 0.49, 0.13, -4],
    (-4, 5, 8),
    [
      (
        1.1065201648485468,
        1.3715440577454037,
        0.034055756216271146,
        -0.05281578999623958
      ),
      (
        0.9879326262863181,
        0.704834060505008,
        -0.026029860323685244,
        -0.05510519721699535
      ),
    ],
  ),
  cloe(
    BloubShape.triangle,
    Color(0xFFDF2986),
    20,
    [0.33, 0.12, 28, 0.34, 0.11, -26],
    (3, 16, 0),
    [
      (
        0.7330933320692096,
        0.5707016106480031,
        0.024552162164021694,
        -0.038398427223289566
      ),
      (
        0.7626944185432071,
        0.5431152830931956,
        -0.041541687753233185,
        -0.03950575553898529
      ),
    ],
  ),
  malu(
    BloubShape.circle,
    Color(0xFF9A55EF),
    15,
    [0.23, 0.42, -3, 0.19, 0.18, 0],
    (9, 4, -8),
    [
      (
        1.0586630508735577,
        1.201687371851717,
        0.009231984564124829,
        -0.0044476764477897265
      ),
      (
        0.8266234890168364,
        0.8621901641452211,
        -0.026116871314858032,
        0.0003016649469345866
      ),
    ],
  ),
  yoshi(
    BloubShape.capsule,
    Color(0xFFE94741),
    18,
    [0.3, 0.16, 17, 0.31, 0.15, -18],
    (11, 20, 2),
    [
      (
        0.8527194256418902,
        0.7757119056093287,
        0.03916727618687797,
        0.007869041986432974
      ),
      (
        0.8797267768823489,
        0.7829079218623657,
        -0.028381687537700435,
        0.012892774756514975
      ),
    ],
  ),
  fred(
    BloubShape.hexagon,
    Color(0xFFEFB428),
    21,
    [0.46, 0.5, 0, 0.48, 0.5, 0],
    (7, -3, 0),
    [
      (
        1.7586780224155572,
        1.667393362265376,
        0.039353114938410254,
        -0.035566855454058126
      ),
      (
        1.8556643796915675,
        1.6423739844251715,
        -0.055407781997306026,
        -0.03778285688705488
      ),
    ],
  );

  const PlushCharacter(
      this.shape, this.ink, this._split, this._eyes, this._gaze, this._metrics);

  /// Outline used to position the eyes and morph the body.
  final BloubShape shape;

  /// Preset colour used for matching details such as thinking dots.
  final Color ink;

  final double _split;
  final List<double> _eyes;
  final (double, double, double) _gaze;
  final List<_Metrics> _metrics;

  /// WebP body filename relative to the asset directory.
  String get body => '$name-body.webp';

  List<EyeCfg> get _eyeCfgs => [
        _eye(_eyes[0], _eyes[1], _eyes[2]),
        _eye(_eyes[3], _eyes[4], _eyes[5]),
      ];

  /// Textures and offsets for the left and right eyes.
  List<PlushPad> get pads => _pads[index];

  /// Default expression.
  BloubExpression get face => _faces[index];

  static final List<List<PlushPad>> _pads = [
    for (final c in values)
      List.unmodifiable([
        _pad(c.name, 0, c._eyeCfgs[0], c._metrics[0]),
        _pad(c.name, 1, c._eyeCfgs[1], c._metrics[1]),
      ]),
  ];

  static final List<BloubExpression> _faces = [
    for (final c in values)
      BloubExpression(
        id: 'plush-${c.name}',
        gaze: HeadGaze(yaw: c._gaze.$1, pitch: c._gaze.$2, roll: c._gaze.$3),
        split: c._split,
        eyes: c._eyeCfgs,
      ),
  ];
}

// The generic eye uses the upright circular pad with the character offsets
// removed.
final PlushPad genericPad = PlushCharacter.fred.pads[0].withOffset(0, 0);

/// Generic eye pads used by custom shapes.
final List<PlushPad> genericPads = List.unmodifiable([genericPad, genericPad]);

/// Body texture of a custom shape.
String shapeBody(BloubShape shape) => 'shape-${shape.name}.webp';

/// Ball texture for thinking dots and the badge.
const String ballFile = 'ball.webp';
