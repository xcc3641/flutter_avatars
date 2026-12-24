import '../model.dart';
import 'blocks.g.dart';
import 'bloom.g.dart';
import 'doodles.g.dart';
import 'profiles.g.dart';

export 'blocks.g.dart';
export 'bloom.g.dart';
export 'doodles.g.dart';
export 'profile_reactions.g.dart';
export 'profiles.g.dart';

const allAvatars = <CompiledAvatar>[
  ...doodlesAvatars,
  ...blocksAvatars,
  ...profilesAvatars,
  ...bloomAvatars,
];
