// Replays tool/compare/out/cases.json with the Flutter renderer and writes
// flutter_<sheet>.png next to the browser screenshots.
//
//   node tool/compare/browser.mjs && flutter test tool/compare/render_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:winkfold_avatars/src/data/data.dart';
import 'package:winkfold_avatars/src/engine/engine.dart';
import 'package:winkfold_avatars/src/model.dart';
import 'package:winkfold_avatars/src/render/scene_factory.dart';
import 'package:winkfold_avatars/src/svg/document.dart';

void main() {
  final file = File('tool/compare/out/cases.json');
  test('render comparison sheets', () async {
    if (!file.existsSync()) {
      markTestSkipped('run node tool/compare/browser.mjs first');
      return;
    }
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final dpr = (data['dpr'] as num).toDouble();
    final bg = parseColor(data['background'] as String)!;
    for (final sheet in (data['sheets'] as List).cast<Map<String, dynamic>>()) {
      final size = (sheet['size'] as num).toDouble();
      final cols = sheet['cols'] as int;
      final gap = (sheet['gap'] as num).toDouble();
      final width = (sheet['width'] as num).toDouble();
      final height = (sheet['height'] as num).toDouble();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)
        ..scale(dpr)
        ..drawRect(ui.Rect.fromLTWH(0, 0, width, height), ui.Paint()..color = bg);
      final cells = (sheet['cells'] as List).cast<Map<String, dynamic>>();
      for (var i = 0; i < cells.length; i++) {
        final cell = cells[i];
        final o = cell['options'] as Map<String, dynamic>;
        final built = buildAvatar(
          allAvatars,
          avatar: o['avatar'] as String?,
          name: o['name'] as String?,
          shape: o['shape'] == null ? null : AvatarShape.values.byName(o['shape'] as String),
          colors: (o['colors'] as List?)?.cast<String>(),
          background: o['background'] as String?,
        );
        final reaction = cell['reaction'] as String?;
        final scene = createAvatarScene(
          built,
          motion: AvatarMotion.values.byName(cell['motion'] as String),
          interactive: cell['interactive'] as bool? ?? false,
          reaction: reaction == null ? null : ProfileReaction.values.byName(reaction),
          extraAttributes: ((cell['attrs'] as Map?) ?? const {}).cast<String, String>(),
          variables: ((cell['vars'] as Map?) ?? const {}).cast<String, String>(),
        );
        scene.now = ((cell['time'] as num?) ?? 0).toDouble();
        final x = gap + (i % cols) * (size + gap);
        final y = gap + (i ~/ cols) * (size + gap);
        canvas
          ..save()
          ..translate(x, y);
        scene.paint(canvas, ui.Size(size, size));
        canvas.restore();
      }
      final image = await recorder.endRecording().toImage((width * dpr).round(), (height * dpr).round());
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('tool/compare/out/flutter_${sheet['name']}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    }
  });
}
