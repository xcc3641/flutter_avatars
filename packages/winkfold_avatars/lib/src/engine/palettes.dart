import 'dart:math' as math;

/// Named palettes from Winkfold, as `#RRGGBB` strings.
const Map<String, List<String>> winkfoldPaletteHex = {
  'sunny': ['#F2B562', '#EE774D', '#F4D35E', '#F7A072', '#E88D67', '#E6B89C'],
  'vivid': ['#108DFB', '#743FE5', '#00D85A', '#FF6A00', '#FA167F', '#F5B700', '#00C2D1'],
  'pastel': ['#FFD6A5', '#CAFFBF', '#9BF6FF', '#BDB2FF', '#FFC6FF', '#FDFFB6', '#FFADAD'],
  'editorial': ['#E6CCB2', '#DDB892', '#B08968', '#A3B18A', '#93A8AC', '#D4A373', '#CB997E'],
  'ocean': ['#0077B6', '#00B4D8', '#48CAE4', '#90E0EF', '#023E8A', '#2EC4B6'],
  'candy': ['#FF5D8F', '#FF97B7', '#A06CD5', '#62B6CB', '#F9C74F', '#F9844A'],
  'earth': ['#DDA15E', '#BC6C25', '#606C38', '#A3B18A', '#C9ADA7', '#9A8C98'],
  'mono': ['#18181B', '#3F3F46', '#71717A', '#A1A1AA', '#D4D4D8', '#F4F4F5'],
  'boring': ['#92A1C6', '#146A7C', '#F0AB3D', '#C271B4', '#C20D90'],
};

int _hexNibble(int c) {
  if (c >= 48 && c <= 57) return c - 48;
  if (c >= 65 && c <= 70) return c - 55;
  if (c >= 97 && c <= 102) return c - 87;
  return -1;
}

int _parseHexInt(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return -1;
  final start = s.codeUnitAt(0) == 35 ? 1 : 0;
  final n = s.length - start;
  if (n == 6) {
    var value = 0;
    for (var i = 0; i < 6; i++) {
      final v = _hexNibble(s.codeUnitAt(start + i));
      if (v < 0) return -1;
      value = (value << 4) | v;
    }
    return value;
  }
  if (n == 3) {
    var value = 0;
    for (var i = 0; i < 3; i++) {
      final v = _hexNibble(s.codeUnitAt(start + i));
      if (v < 0) return -1;
      value = (value << 8) | (v << 4) | v;
    }
    return value;
  }
  return -1;
}

/// Uppercases 6-digit hex and expands 3-digit hex; anything else is trimmed.
String normalizeColor(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return s;
  final start = s.codeUnitAt(0) == 35 ? 1 : 0;
  final n = s.length - start;
  if (n == 6) {
    for (var i = start; i < s.length; i++) {
      if (_hexNibble(s.codeUnitAt(i)) < 0) return s;
    }
    return '#${s.substring(start).toUpperCase()}';
  }
  if (n == 3) {
    for (var i = start; i < s.length; i++) {
      if (_hexNibble(s.codeUnitAt(i)) < 0) return s;
    }
    final h = s.substring(start).toUpperCase();
    return '#${h[0]}${h[0]}${h[1]}${h[1]}${h[2]}${h[2]}';
  }
  return s;
}

double _srgbToLinear(int channel) {
  final s = channel / 255;
  return s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
}

double? relativeLuminance(String color) {
  final rgb = _parseHexInt(color);
  if (rgb < 0) return null;
  return 0.2126 * _srgbToLinear((rgb >> 16) & 255) +
      0.7152 * _srgbToLinear((rgb >> 8) & 255) +
      0.0722 * _srgbToLinear(rgb & 255);
}

String pickContrastInk(
  String bgColor, [
  String darkInk = '#22204F',
  String lightInk = '#FAF9F5',
]) {
  final lum = relativeLuminance(bgColor);
  return lum != null && lum < 0.22 ? lightInk : darkInk;
}

String tintColor(String color, [double whiteRatio = 0.82]) {
  final rgb = _parseHexInt(color);
  if (rgb < 0) return color;
  String mix(int c) => (c * (1 - whiteRatio) + 255 * whiteRatio)
      .round()
      .clamp(0, 255)
      .toRadixString(16)
      .padLeft(2, '0');
  return '#${mix((rgb >> 16) & 255)}${mix((rgb >> 8) & 255)}${mix(rgb & 255)}'
      .toUpperCase();
}

List<String>? resolvePalette(List<String>? colors) {
  if (colors == null) return null;
  final cleaned = [
    for (final c in colors)
      if (normalizeColor(c).isNotEmpty) normalizeColor(c),
  ];
  return cleaned.isEmpty ? null : cleaned;
}
