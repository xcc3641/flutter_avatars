import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:winkfold_avatars/src/data/data.dart';
import 'package:winkfold_avatars/src/engine/engine.dart';
import 'package:winkfold_avatars/src/model.dart';

void main() {
  final cases = (jsonDecode(File('test/fixtures/engine_goldens.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();

  test('hashSeed matches Winkfold FNV-1a', () {
    expect(hashSeed('Winkfold'), 1246817621);
    expect(hashSeed(''), 2166136261);
  });

  test('pool holds all 86 characters', () {
    expect(allAvatars, hasLength(86));
    expect(allAvatars.map((a) => a.id).toSet(), hasLength(86));
  });

  test('matches the upstream engine for ${cases.length} option sets', () {
    for (final c in cases) {
      final o = c['options'] as Map<String, dynamic>;
      final built = buildAvatar(
        allAvatars,
        name: o['name'] as String?,
        variant: o['variant'] == null ? null : AvatarVariant.values.byName(o['variant'] as String),
        avatar: o['avatar'] as String?,
        colors: (o['colors'] as List?)?.cast<String>(),
        shape: o['shape'] == null ? null : AvatarShape.values.byName(o['shape'] as String),
        square: o['square'] as bool?,
        background: o['background'] as String?,
        title: o['title'],
        idPrefix: o['idPrefix'] as String?,
      );
      final r = built.resolved;
      final reason = jsonEncode(o);
      expect(r.id, c['id'], reason: reason);
      expect(r.seed, c['seed'], reason: reason);
      expect(r.shape.name, c['shape'], reason: reason);
      expect(r.color, c['color'], reason: reason);
      expect(r.inkColor, c['inkColor'], reason: reason);
      expect(r.backdropColor, c['backdropColor'], reason: reason);
      expect(built.viewBox, c['viewBox'], reason: reason);
      expect(built.rootClass, c['rootClass'], reason: reason);
      expect(built.titleText, c['titleText'], reason: reason);
      expect(built.innerMarkup.length, c['markupLength'], reason: reason);
      expect(sha1.convert(utf8.encode(built.innerMarkup)).toString(), c['markupSha1'], reason: reason);
    }
  });
}
