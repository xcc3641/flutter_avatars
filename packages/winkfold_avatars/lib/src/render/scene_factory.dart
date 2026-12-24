import '../css/stylesheet.dart';
import '../engine/css_builder.dart';
import '../engine/engine.dart';
import '../model.dart';
import '../svg/document.dart';
import 'scene.dart';

/// Builds a live scene for [built], wiring the root attributes Winkfold puts
/// on its `<svg>`.
AvatarScene createAvatarScene(
  BuiltAvatar built, {
  AvatarMotion motion = AvatarMotion.auto,
  bool interactive = false,
  bool includeReactionCss = false,
  ProfileReaction? reaction,
  bool reducedMotion = false,
  Map<String, String> extraAttributes = const {},
  Map<String, String> variables = const {},
  double now = 0,
}) {
  final item = built.resolved.item;
  final css = buildAvatarCss(item, motion, interactive, includeReactionCss || reaction != null);
  return AvatarScene(
    SvgDocument.parse(built.innerMarkup, built.viewBox, rootClass: built.rootClass),
    Stylesheet.parse(css),
    rootAttributes: {
      'data-wf-id': item.id,
      'data-wf-pack': item.pack.name,
      'data-wf-motion': motion.name,
      'data-wf-shape': built.resolved.shape.name,
      if (interactive) 'data-wf-interactive': 'true',
      if (reaction != null && item.pack == AvatarPack.profiles) 'data-pa-reaction': reaction.name,
      ...extraAttributes,
    },
    rootVariables: variables,
    environment: MediaEnvironment(reducedMotion: reducedMotion),
    now: now,
  );
}
