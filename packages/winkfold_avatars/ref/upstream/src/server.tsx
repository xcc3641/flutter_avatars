import { ALL_AVATARS, BLOCKS_AVATARS, BLOOM_AVATARS, DOODLES_AVATARS, PROFILES_AVATARS, PROFILES_REACTION_CSS } from "./generated/index.js";
import {
  createStaticAvatarComponent, createStaticAvatarGroupComponent,
  type StaticAvatarGroupItem, type StaticAvatarGroupProps, type StaticAvatarProps,
} from "./react/static-avatar.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import {
  buildAvatarStylesheet, hashSeed, renderAvatarDataUri, renderAvatarSvg, resolveAvatar,
  type AvatarBaseOptions, type AvatarId, type AvatarMotion, type AvatarPack, type AvatarShape,
  type AvatarStylesheetOptions, type AvatarVariant, type BlockAvatarId, type BloomAvatarId,
  type CompiledAvatar, type DoodleAvatarId, type ProfileAvatarId, type ProfileReaction, type ResolvedAvatar,
} from "./core.js";

export type ServerAvatarProps = StaticAvatarProps;
export type ServerAvatarGroupProps = StaticAvatarGroupProps;
export type ServerAvatarGroupItem = StaticAvatarGroupItem;
export type ServerBlocksAvatarProps = Omit<StaticAvatarProps, "variant" | "reaction"> & { avatar?: BlockAvatarId | (string & {}) };
export type ServerDoodlesAvatarProps = Omit<StaticAvatarProps, "variant" | "reaction"> & { avatar?: DoodleAvatarId | (string & {}) };
export type ServerProfilesAvatarProps = Omit<StaticAvatarProps, "variant"> & { avatar?: ProfileAvatarId | (string & {}) };
export type ServerBloomAvatarProps = Omit<StaticAvatarProps, "variant" | "reaction"> & { avatar?: BloomAvatarId | (string & {}) };

type ServerAvatarComp = ReturnType<typeof createStaticAvatarComponent>;

export const Avatar = createStaticAvatarComponent<ServerAvatarProps>(ALL_AVATARS, "ServerAvatar", PROFILES_REACTION_CSS);
export const AvatarGroup = createStaticAvatarGroupComponent(Avatar, "ServerAvatarGroup");
export const BlocksAvatar = createStaticAvatarComponent<ServerBlocksAvatarProps>(BLOCKS_AVATARS, "ServerBlocksAvatar");
export const BlocksAvatarGroup = createStaticAvatarGroupComponent(BlocksAvatar as ServerAvatarComp, "ServerBlocksAvatarGroup");
export const DoodlesAvatar = createStaticAvatarComponent<ServerDoodlesAvatarProps>(DOODLES_AVATARS, "ServerDoodlesAvatar");
export const DoodlesAvatarGroup = createStaticAvatarGroupComponent(DoodlesAvatar as ServerAvatarComp, "ServerDoodlesAvatarGroup");
export const ProfilesAvatar = createStaticAvatarComponent<ServerProfilesAvatarProps>(PROFILES_AVATARS, "ServerProfilesAvatar", PROFILES_REACTION_CSS);
export const ProfilesAvatarGroup = createStaticAvatarGroupComponent(ProfilesAvatar as ServerAvatarComp, "ServerProfilesAvatarGroup");
export const BloomAvatar = createStaticAvatarComponent<ServerBloomAvatarProps>(BLOOM_AVATARS, "ServerBloomAvatar");
export const BloomAvatarGroup = createStaticAvatarGroupComponent(BloomAvatar as ServerAvatarComp, "ServerBloomAvatarGroup");
export default Avatar;

export {
  ALL_AVATARS, BLOCKS_AVATARS, BLOOM_AVATARS, DOODLES_AVATARS, PALETTES, PROFILES_AVATARS,
  buildAvatarStylesheet, hashSeed, renderAvatarDataUri, renderAvatarSvg, resolveAvatar,
};
export type {
  AvatarBaseOptions, AvatarId, AvatarMotion, AvatarPack, AvatarShape, AvatarStylesheetOptions,
  AvatarVariant, BlockAvatarId, BloomAvatarId, CompiledAvatar, DoodleAvatarId, PaletteName,
  ProfileAvatarId, ProfileReaction, ResolvedAvatar,
};
