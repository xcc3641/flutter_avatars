import '../data/profile_reactions.g.dart';
import '../model.dart';

const _packBaseRules = {
  AvatarPack.doodles: '{R} [data-part]{transform-box:fill-box}',
  AvatarPack.bloom: '{R} [data-part]{transform-box:fill-box}',
  AvatarPack.blocks: '{R} .m-el{transform-box:fill-box;transform-origin:center}',
  AvatarPack.profiles: profilesBaseRules,
};

const _popKeyframesBlocks =
    '@keyframes wf-avatar-pop{0%{transform:scale(1)}35%{transform:scale(1.06,.94)}70%{transform:scale(.98,1.03)}100%{transform:scale(1)}}';
const _popKeyframesFace =
    '@keyframes wf-avatar-pop{0%{transform:scale(1)}35%{transform:scale(1.07,.93)}70%{transform:scale(.97,1.03)}100%{transform:scale(1)}}';

String _blocksInteractiveCss(String sel) =>
    '$sel[data-wf-interactive="true"] .pupil-track{transform:translate(var(--wf-eye-x,0px),var(--wf-eye-y,0px));transition:transform 160ms cubic-bezier(.23,1,.32,1)}'
    '$sel[data-wf-interactive="true"][data-wf-tracking="true"] .pupil-track{transition:transform 45ms linear}'
    '$sel[data-wf-interactive="true"][data-wf-tracking="true"] .pupil-track>*{animation-play-state:paused!important}'
    '$sel[data-wf-interactive="true"][data-wf-pop="true"]{animation:wf-avatar-pop 280ms cubic-bezier(.23,1,.32,1)}';

String _faceInteractiveCss(String sel) =>
    '$sel[data-wf-interactive="true"] [data-part="face"]{transform-box:fill-box;transform-origin:center;transform:translate(var(--wf-shift-x,0px),var(--wf-shift-y,0px)) rotate(var(--wf-tilt,0deg));transition:transform 180ms cubic-bezier(.23,1,.32,1)}'
    '$sel[data-wf-interactive="true"][data-wf-tracking="true"] [data-part="face"]{transition:transform 55ms linear}'
    '$sel[data-wf-interactive="true"][data-wf-pop="true"]{animation:wf-avatar-pop 280ms cubic-bezier(.23,1,.32,1)}';

final _cssCache = <String, String>{};

/// Port of Winkfold's `buildAvatarCss`: the per-character stylesheet that
/// drives idle motion, pointer interaction and profile reactions.
///
/// [hasReaction] mirrors upstream passing a reaction to the builder; the
/// widget sets it whenever the avatar is interactive or has a reaction.
String buildAvatarCss(
  CompiledAvatar item,
  AvatarMotion motion,
  bool interactive,
  bool hasReaction, [
  String? profileReactionCss = profilesReactionCss,
]) {
  final key = '${item.id}|${motion.name}|$interactive|$hasReaction|${profileReactionCss.hashCode}';
  final cached = _cssCache[key];
  if (cached != null) return cached;

  final rootSel = '[data-wf-id="${item.id}"]';
  final parts = <String>[];

  if (motion != AvatarMotion.off || interactive || hasReaction) {
    final base = _packBaseRules[item.pack]! + (item.baseRules ?? '');
    if (base.isNotEmpty) parts.add(base.replaceAll('{R}', rootSel));
  }

  if (motion == AvatarMotion.always) {
    parts
      ..add(item.animRules.replaceAll('{S}', '$rootSel[data-wf-motion="always"]'))
      ..add(item.keyframes);
  } else if (motion == AvatarMotion.auto || motion == AvatarMotion.hover) {
    final sel = motion == AvatarMotion.auto
        ? '$rootSel[data-wf-motion="auto"]'
        : '$rootSel[data-wf-motion="hover"]:is(:hover,:focus-visible,[data-wf-active="true"])';
    parts.add(
      '@media (prefers-reduced-motion:no-preference){${item.animRules.replaceAll('{S}', sel)}${item.keyframes}}',
    );
  }

  if (interactive) {
    parts.add('$rootSel[data-wf-interactive="true"]:focus-visible{outline:2px solid currentColor;outline-offset:3px}');
    if (item.pack == AvatarPack.blocks) {
      parts.add(_blocksInteractiveCss(rootSel) + _popKeyframesBlocks);
    } else if (item.pack == AvatarPack.doodles || item.pack == AvatarPack.bloom) {
      parts.add(_faceInteractiveCss(rootSel) + _popKeyframesFace);
    }
  }

  if (item.pack == AvatarPack.profiles &&
      (interactive || hasReaction) &&
      profileReactionCss != null &&
      profileReactionCss.isNotEmpty) {
    parts.add(motion == AvatarMotion.always
        ? profileReactionCss
        : '@media (prefers-reduced-motion:no-preference){$profileReactionCss}');
  }

  return _cssCache[key] = parts.join();
}
