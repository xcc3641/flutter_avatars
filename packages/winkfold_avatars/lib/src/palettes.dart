import 'dart:ui';

/// Winkfold's named palettes. Pass one as `colors:`.
abstract final class WinkfoldPalettes {
  static const sunny = [Color(0xFFF2B562), Color(0xFFEE774D), Color(0xFFF4D35E), Color(0xFFF7A072), Color(0xFFE88D67), Color(0xFFE6B89C)];
  static const vivid = [Color(0xFF108DFB), Color(0xFF743FE5), Color(0xFF00D85A), Color(0xFFFF6A00), Color(0xFFFA167F), Color(0xFFF5B700), Color(0xFF00C2D1)];
  static const pastel = [Color(0xFFFFD6A5), Color(0xFFCAFFBF), Color(0xFF9BF6FF), Color(0xFFBDB2FF), Color(0xFFFFC6FF), Color(0xFFFDFFB6), Color(0xFFFFADAD)];
  static const editorial = [Color(0xFFE6CCB2), Color(0xFFDDB892), Color(0xFFB08968), Color(0xFFA3B18A), Color(0xFF93A8AC), Color(0xFFD4A373), Color(0xFFCB997E)];
  static const ocean = [Color(0xFF0077B6), Color(0xFF00B4D8), Color(0xFF48CAE4), Color(0xFF90E0EF), Color(0xFF023E8A), Color(0xFF2EC4B6)];
  static const candy = [Color(0xFFFF5D8F), Color(0xFFFF97B7), Color(0xFFA06CD5), Color(0xFF62B6CB), Color(0xFFF9C74F), Color(0xFFF9844A)];
  static const earth = [Color(0xFFDDA15E), Color(0xFFBC6C25), Color(0xFF606C38), Color(0xFFA3B18A), Color(0xFFC9ADA7), Color(0xFF9A8C98)];
  static const mono = [Color(0xFF18181B), Color(0xFF3F3F46), Color(0xFF71717A), Color(0xFFA1A1AA), Color(0xFFD4D4D8), Color(0xFFF4F4F5)];

  /// boring-avatars' default palette.
  static const boring = [Color(0xFF92A1C6), Color(0xFF146A7C), Color(0xFFF0AB3D), Color(0xFFC271B4), Color(0xFFC20D90)];

  static const all = {
    'sunny': sunny,
    'vivid': vivid,
    'pastel': pastel,
    'editorial': editorial,
    'ocean': ocean,
    'candy': candy,
    'earth': earth,
    'mono': mono,
    'boring': boring,
  };
}
