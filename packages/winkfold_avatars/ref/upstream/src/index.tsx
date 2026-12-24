"use client";

import { ALL_AVATARS, PROFILES_REACTION_CSS } from "./generated/index.js";
import { createAvatarComponent, type AvatarProps } from "./react/avatar-renderer.js";
import { createAvatarGroupComponent, type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import {
  buildAvatarStylesheet, hashSeed, renderAvatarDataUri, renderAvatarSvg, resolveAvatar,
  type AvatarBaseOptions, type AvatarStylesheetOptions, type AvatarId, type AvatarMotion, type AvatarPack,
  type AvatarShape, type AvatarVariant, type BlockAvatarId, type BloomAvatarId, type CompiledAvatar,
  type DoodleAvatarId, type ProfileAvatarId, type ProfileReaction, type RenderAvatarSvgOptions, type ResolvedAvatar,
} from "./core.js";

export const Avatar = createAvatarComponent(ALL_AVATARS, "Avatar", PROFILES_REACTION_CSS);
export const AvatarGroup = createAvatarGroupComponent(ALL_AVATARS, Avatar);
export default Avatar;

export {
  ALL_AVATARS, PALETTES, WinkfoldProvider, buildAvatarStylesheet, hashSeed,
  renderAvatarDataUri, renderAvatarSvg, resolveAvatar, useWinkfoldConfig,
};
export type {
  AvatarBaseOptions, AvatarGroupItem, AvatarGroupProps, AvatarId, AvatarMotion, AvatarPack,
  AvatarProps, AvatarShape, AvatarStylesheetOptions, AvatarVariant, BlockAvatarId, BloomAvatarId,
  CompiledAvatar, DoodleAvatarId, PaletteName, ProfileAvatarId, ProfileReaction, RenderAvatarSvgOptions,
  ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps,
};
