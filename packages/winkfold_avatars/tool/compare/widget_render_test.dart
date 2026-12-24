// Drives the real widgets offscreen (hover, tap, touch drag) and saves what
// they paint to tool/compare/out/widgets_*.png. A visual check, not a test.
//
//   flutter test tool/compare/widget_render_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:winkfold_avatars/winkfold_avatars.dart';

final _key = GlobalKey();

Future<void> _save(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('tool/compare/out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _host(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF3F2EF),
        body: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: _key,
            child: Container(color: const Color(0xFFF3F2EF), padding: const EdgeInsets.all(12), child: child),
          ),
        ),
      ),
    );

void main() {
  testWidgets('gallery pieces', (tester) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final n in ['Ada Lovelace', 'Grace Hopper', 'Alan Turing', 'Linus', '广志', 'maria@example.com'])
            WinkfoldAvatar(name: n, size: 64),
          for (final v in AvatarVariant.values)
            WinkfoldAvatar(name: 'Pack ${v.name}', variant: v, size: 64, shape: AvatarShape.squircle, colors: WinkfoldPalettes.vivid),
        ]),
        const SizedBox(height: 16),
        WinkfoldAvatarGroup.names(const ['Ada', 'Grace', 'Alan', 'Katherine', 'Margaret', 'Linus', 'Barbara'], max: 4, size: 44),
        const SizedBox(height: 12),
        WinkfoldAvatarGroup.names(const ['Hopper', 'Turing', 'Lovelace'], variant: AvatarVariant.bloom, shape: AvatarShape.squircle),
        const SizedBox(height: 12),
        const Row(mainAxisSize: MainAxisSize.min, children: [
          WinkfoldAvatar(name: 'Broken photo', src: 'https://example.invalid/x.png', size: 56, shape: AvatarShape.circle),
          SizedBox(width: 8),
          WinkfoldAvatar(name: 'Broken photo', src: 'https://example.invalid/x.png', size: 56, shape: AvatarShape.square, variant: AvatarVariant.blocks),
        ]),
      ],
    )));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 16));
    await _save(tester, 'widgets_gallery');
  });

  testWidgets('interactions', (tester) async {
    tester.view.physicalSize = const Size(1600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final keys = List.generate(5, (i) => GlobalKey());
    final reactions = <ProfileReaction>[];
    await tester.pumpWidget(_host(Row(mainAxisSize: MainAxisSize.min, children: [
      for (final (i, id) in ['blocks/bright-eyed', 'doodles/beaming', 'bloom/giddy', 'profiles/blue-boater', 'blocks/sunny-grin'].indexed)
        Padding(
          padding: const EdgeInsets.all(8),
          child: WinkfoldAvatar(
            key: keys[i],
            avatar: id,
            size: 96,
            motion: AvatarMotion.off,
            interactive: true,
            onReaction: reactions.add,
          ),
        ),
    ])));
    await tester.pump();
    await _save(tester, 'widgets_idle');

    // Mouse hovers the top-right corner of the first three: eyes and faces follow.
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    for (var i = 0; i < 3; i++) {
      final box = tester.getRect(find.byKey(keys[i]));
      await mouse.moveTo(box.topRight + const Offset(-4, 4));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 300));
    // Keep the last hover by moving the mouse onto the profile (triggers delight).
    final profile = tester.getRect(find.byKey(keys[3]));
    await mouse.moveTo(profile.center);
    await tester.pump(const Duration(milliseconds: 280));
    // Touch-drag the last block's eyes to bottom-left while pressing.
    final touch = await tester.startGesture(tester.getRect(find.byKey(keys[4])).center);
    await touch.moveTo(tester.getRect(find.byKey(keys[4])).bottomLeft + const Offset(4, -4));
    await tester.pump(const Duration(milliseconds: 200));
    await _save(tester, 'widgets_tracking');
    await touch.up();
    await tester.pump(const Duration(milliseconds: 400));
    await _save(tester, 'widgets_released');

    // Tap the first block: pop is mid-way at ~90ms.
    await tester.tap(find.byKey(keys[0]));
    await tester.pump(const Duration(milliseconds: 90));
    await _save(tester, 'widgets_pop');
    await tester.pump(const Duration(seconds: 2));

    // Tap the profile twice: delight then curious (cycle continues).
    await tester.tap(find.byKey(keys[3]));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(keys[3]));
    await tester.pump(const Duration(milliseconds: 300));
    await _save(tester, 'widgets_reaction');
    await tester.pump(const Duration(seconds: 2));
    // ignore: avoid_print
    print('reactions: $reactions');
    expect(reactions, [ProfileReaction.delight, ProfileReaction.delight, ProfileReaction.curious]);
  });
}
