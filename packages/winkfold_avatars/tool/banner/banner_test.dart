// Renders the README banner frames offscreen to tool/banner/out/<theme>_NNN.png.
//
//   flutter test tool/banner/banner_test.dart && sh tool/banner/make_gif.sh
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:winkfold_avatars/src/data/data.dart';
import 'package:winkfold_avatars/src/engine/engine.dart';
import 'package:winkfold_avatars/src/model.dart';
import 'package:winkfold_avatars/src/render/scene_factory.dart';

const _cells = [
  (doodlesAvatars, 'Ada Lovelace'),
  (blocksAvatars, 'Grace Hopper'),
  (profilesAvatars, 'Alan Turing'),
  (bloomAvatars, 'Katherine'),
  (doodlesAvatars, 'Margaret'),
  (blocksAvatars, 'Linus'),
  (profilesAvatars, 'Barbara'),
  (bloomAvatars, 'Hedy'),
];
const _size = 88.0, _gap = 16.0, _dpr = 2.0, _fps = 20, _seconds = 6;
const _themes = {'light': ui.Color(0xFFFFFFFF), 'dark': ui.Color(0xFF0D1117)};

void main() {
  test('banner frames', () async {
    final dir = Directory('tool/banner/out')..createSync(recursive: true);
    final width = _cells.length * _size + (_cells.length + 1) * _gap;
    final height = _size + 2 * _gap;
    final scenes = [
      for (final (pool, name) in _cells)
        createAvatarScene(buildAvatar(pool, name: name), motion: AvatarMotion.always),
    ];
    for (final MapEntry(key: theme, value: bg) in _themes.entries) {
      for (var f = 0; f < _fps * _seconds; f++) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder)
          ..scale(_dpr)
          ..drawRect(ui.Rect.fromLTWH(0, 0, width, height), ui.Paint()..color = bg);
        for (var i = 0; i < scenes.length; i++) {
          scenes[i].now = 1000 + f * 1000 / _fps;
          canvas
            ..save()
            ..translate(_gap + i * (_size + _gap), _gap);
          scenes[i].paint(canvas, const ui.Size(_size, _size));
          canvas.restore();
        }
        final image = await recorder.endRecording().toImage((width * _dpr).round(), (height * _dpr).round());
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/${theme}_${f.toString().padLeft(3, '0')}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      }
    }
  });
}
