import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:winkfold_avatars/src/engine/css_builder.dart';
import 'package:winkfold_avatars/src/engine/palettes.dart';
import 'package:winkfold_avatars/winkfold_avatars.dart';

void main() {
  test('per-avatar stylesheets match upstream buildAvatarCss byte for byte', () {
    final goldens = (jsonDecode(File('test/fixtures/css_goldens.json').readAsStringSync()) as Map)
        .cast<String, String>();
    expect(goldens, hasLength(allAvatars.length * 16));
    for (final e in goldens.entries) {
      final p = e.key.split('|');
      final item = allAvatars.firstWhere((a) => a.id == p[0]);
      final css = buildAvatarCss(item, AvatarMotion.values.byName(p[1]), p[2] == 'true', p[3] == 'true');
      expect(sha1.convert(utf8.encode(css)).toString(), e.value, reason: e.key);
    }
  });

  test('Color palettes mirror the hex palettes', () {
    for (final e in winkfoldPaletteHex.entries) {
      final colors = WinkfoldPalettes.all[e.key]!;
      expect(
        colors.map((c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}'),
        e.value,
        reason: e.key,
      );
    }
  });
}
