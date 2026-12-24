import 'dart:ui' show Color;

/// Built-in palette shared by the flat avatar and custom plush shapes.
enum BloubColor {
  ink(Color(0xFF0A0A0C)),
  brown(Color(0xFF8B5E3C)),
  red(Color(0xFFE8483F)),
  orange(Color(0xFFF08A24)),
  amber(Color(0xFFF0B429)),
  green(Color(0xFF3ECF8E)),
  turquoise(Color(0xFF2FBFA0)),
  blue(Color(0xFF3B93F0)),
  purple(Color(0xFF8B5CF6)),
  pink(Color(0xFFE152B0)),
  gray(Color(0xFFA3A3A3)),
  cream(Color(0xFFF1EFE9));

  const BloubColor(this.color);

  /// Opaque palette colour.
  final Color color;
}

/// Colour of the notification badge.
const Color bloubNotifBlue = Color(0xFF2496E8);

/// Default colour behind the eye cutouts of the flat avatar.
const Color bloubPaper = Color(0xFFF9F9F9);

/// `#rrggbb` of an opaque colour.
String hexOf(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0')}';
}
