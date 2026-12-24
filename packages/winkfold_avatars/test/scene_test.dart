import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:winkfold_avatars/src/css/affine.dart';
import 'package:winkfold_avatars/src/css/stylesheet.dart';
import 'package:winkfold_avatars/src/data/data.dart';
import 'package:winkfold_avatars/src/engine/engine.dart';
import 'package:winkfold_avatars/src/model.dart';
import 'package:winkfold_avatars/src/render/scene.dart';
import 'package:winkfold_avatars/src/render/scene_factory.dart';
import 'package:winkfold_avatars/src/svg/document.dart';

void frame(AvatarScene s, double now) {
  s.now = now;
  s.paint(ui.Canvas(ui.PictureRecorder()), const ui.Size(100, 100));
}

SvgNode find(AvatarScene s, bool Function(SvgNode) test) => s.document.nodes.firstWhere(test);

AvatarScene scene(String markup, String css, {Map<String, String> attrs = const {}}) => AvatarScene(
      SvgDocument.parse(markup, '0 0 100 100'),
      Stylesheet.parse(css),
      rootAttributes: attrs,
    );

void main() {
  test('cascade: specificity, order and !important', () {
    final s = scene(
      '<g class="a" data-part="x"><rect width="10" height="10" fill="#000"/></g>',
      '[data-part="x"]{opacity:.2}.a{opacity:.4}[m] .a{opacity:.6}.a{opacity:.8!important}[m] .a{opacity:.1}',
      attrs: {'m': ''},
    );
    frame(s, 0);
    expect(s.debugOpacity(find(s, (n) => n.tag == 'g')), .8);
  });

  test('root attributes switch rules and restart animations by name', () {
    final s = scene(
      '<g class="p"><rect width="10" height="10" fill="#000"/></g>',
      '[on] .p{animation:spin 1000ms linear infinite}@keyframes spin{from{transform:translateX(0px)}to{transform:translateX(100px)}}',
    );
    final g = find(s, (n) => n.tag == 'g');
    frame(s, 500);
    expect(s.debugLocalMatrix(g).e, 0);
    s
      ..now = 500
      ..setRootAttribute('on', '')
      ..commit();
    frame(s, 750);
    expect(s.debugLocalMatrix(g).e, closeTo(25, 1e-6));
  });

  test('paused play state freezes the element clock', () {
    final s = scene(
      '<g class="t"><rect class="k" width="10" height="10" fill="#000"/></g>',
      '.k{animation:m 1000ms linear infinite}[track] .t>*{animation-play-state:paused!important}'
          '@keyframes m{from{transform:translateX(0px)}to{transform:translateX(100px)}}',
    );
    final rect = find(s, (n) => n.tag == 'rect');
    frame(s, 200);
    s
      ..setRootAttribute('track', '')
      ..commit();
    frame(s, 900);
    expect(s.debugLocalMatrix(rect).e, closeTo(20, 1e-6));
    s
      ..now = 900
      ..setRootAttribute('track', null)
      ..commit();
    frame(s, 1000);
    expect(s.debugLocalMatrix(rect).e, closeTo(30, 1e-6));
  });

  test('transform transitions start from the current value', () {
    final s = scene(
      '<g class="t"><rect width="10" height="10" fill="#000"/></g>',
      '.t{transform:translate(var(--x,0px),0px);transition:transform 100ms linear}',
    );
    final g = find(s, (n) => n.tag == 'g');
    s
      ..now = 0
      ..setVariable('--x', '10px')
      ..commit();
    frame(s, 50);
    expect(s.debugLocalMatrix(g).e, closeTo(5, 1e-6));
    s
      ..setVariable('--x', '0px')
      ..commit();
    frame(s, 100);
    expect(s.debugLocalMatrix(g).e, closeTo(2.5, 1e-6));
    frame(s, 200);
    expect(s.debugLocalMatrix(g).e, 0);
    expect(s.wantsFrames, isFalse);
  });

  test('fill-box origin uses the element bounds; CSS transform replaces the attribute', () {
    final s = scene(
      '<g class="f" transform="translate(50 0)"><rect x="20" y="20" width="20" height="40" fill="#000"/></g>',
      '.f{transform-box:fill-box;transform-origin:center;transform:scale(2)}',
    );
    frame(s, 0);
    final m = s.debugLocalMatrix(find(s, (n) => n.tag == 'g'));
    expect(m.closeTo(Affine.translate(30, 40) * Affine.scale(2) * Affine.translate(-30, -40)), isTrue);
  });

  test('a profile reaction overrides the idle animation and holds its end', () {
    final built = buildAvatar(allAvatars, avatar: 'profiles/bald-moustache');
    final s = createAvatarScene(built, interactive: true, includeReactionCss: true);
    final eye = find(s, (n) => n.attrs['data-pa-part'] == 'eye');
    final lid = find(s, (n) => n.attrs['data-pa-part'] == 'lid');
    frame(s, 0);
    expect(s.debugOpacity(lid), 0);
    s
      ..now = 0
      ..setRootAttribute('data-pa-reaction', 'sleepy')
      ..commit();
    frame(s, 1510 * .55);
    expect(s.debugOpacity(lid), 1);
    expect(s.debugLocalMatrix(eye).d, closeTo(.075, 1e-3));
    frame(s, 1700);
    expect(s.debugOpacity(lid), 0);
    expect(s.debugLocalMatrix(eye).isIdentity, isTrue);
  });

  test('reduced motion drops media-gated idle animation', () {
    final built = buildAvatar(allAvatars, avatar: 'blocks/bright-eyed');
    final s = createAvatarScene(built, reducedMotion: true);
    frame(s, 900);
    expect(s.wantsFrames, isFalse);
    s
      ..environment = const MediaEnvironment()
      ..commit();
    frame(s, 1000);
    expect(s.wantsFrames, isTrue);
  });

  test('every avatar parses and paints in every shape', () {
    for (final item in allAvatars) {
      for (final shape in AvatarShape.values) {
        final s = createAvatarScene(
          buildAvatar(allAvatars, avatar: item.id, shape: shape, background: '#EAF1F7'),
          interactive: true,
          includeReactionCss: true,
          motion: AvatarMotion.always,
        );
        frame(s, 1234);
        expect(s.document.nodes.where((n) => n.isShape && n.path != null), isNotEmpty, reason: item.id);
      }
    }
  });
}
