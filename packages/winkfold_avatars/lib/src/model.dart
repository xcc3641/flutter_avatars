/// The four art packs shipped with Winkfold.
enum AvatarPack { doodles, blocks, profiles, bloom }

/// Which pack a name-seeded avatar is drawn from.
///
/// [all] covers doodles, blocks and profiles; bloom has to be asked for.
enum AvatarVariant { all, doodles, blocks, profiles, bloom }

/// When the idle animation plays.
///
/// - [auto]: always, unless the platform asks for reduced motion.
/// - [hover]: only while hovered, pressed, focused or marked active.
/// - [always]: always, even with reduced motion on.
/// - [off]: never.
enum AvatarMotion { auto, hover, always, off }

/// The frame around the art.
///
/// [auto] keeps each pack's own silhouette (doodle blob, rounded block, the
/// profile bust, the bloom disc).
enum AvatarShape { auto, circle, squircle, square }

/// One-shot facial reactions of the profiles pack.
enum ProfileReaction { delight, curious, sleepy }

/// One compiled character, mirrored from Winkfold's build output.
class CompiledAvatar {
  const CompiledAvatar({
    required this.id,
    required this.slug,
    required this.pack,
    required this.name,
    required this.viewBox,
    required this.defaultBg,
    required this.animRules,
    required this.keyframes,
    required this.body,
    this.defaultInk,
    this.blobPath,
    this.defaultClip,
    this.clipTopY,
    this.topFill,
    this.framedFill,
    this.framedOverlay,
    this.framedHair,
    this.hideHeadwearOnFramed = false,
    this.rootClass,
    this.baseRules,
  });

  final String id;
  final String slug;
  final AvatarPack pack;
  final String name;
  final String viewBox;
  final String defaultBg;
  final String? defaultInk;
  final String? blobPath;
  final String? defaultClip;
  final double? clipTopY;
  final String? topFill;
  final String? framedFill;
  final String? framedOverlay;
  final String? framedHair;
  final bool hideHeadwearOnFramed;
  final String? rootClass;
  final String? baseRules;
  final String animRules;
  final String keyframes;
  final String body;
}
