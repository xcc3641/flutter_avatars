/// Animated, interactive, deterministic avatars — an unofficial Flutter port
/// of Winkfold (`@winkfold/avatars`).
library;

export 'src/data/data.dart' show allAvatars, blocksAvatars, bloomAvatars, doodlesAvatars, profilesAvatars;
export 'src/engine/engine.dart' show ResolvedAvatar, hashSeed, reactionCycle, reactionDurations;
export 'src/model.dart';
export 'src/palettes.dart';
export 'src/widgets/avatar.dart' show WinkfoldAvatar, avatarBorderRadius;
export 'src/widgets/avatar_group.dart';
