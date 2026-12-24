"use client";

import { BLOOM_AVATARS } from "./generated/bloom.js";
import { renderSvgFromPool, resolveFromPool, toSvgDataUri, type AvatarBaseOptions, type RenderAvatarSvgOptions, type ResolvedAvatar } from "./engine.js";
import { createAvatarComponent, type AvatarProps } from "./react/avatar-renderer.js";
import { createAvatarGroupComponent, type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import type { AvatarMotion, AvatarShape, CompiledAvatar, BloomAvatarId } from "./generated/types.js";

export type BloomAvatarProps = Omit<AvatarProps, "variant" | "reaction" | "onReaction"> & { avatar?: BloomAvatarId | (string & {}) };
export type BloomAvatarGroupProps = Omit<AvatarGroupProps, "variant">;

export const BloomAvatar = createAvatarComponent<BloomAvatarProps>(BLOOM_AVATARS, "BloomAvatar");
export const BloomAvatarGroup = createAvatarGroupComponent<BloomAvatarGroupProps>(BLOOM_AVATARS, BloomAvatar as ReturnType<typeof createAvatarComponent>, "BloomAvatarGroup");
export default BloomAvatar;

export const resolveBloomAvatar = (options: Omit<Pick<AvatarBaseOptions, "name" | "avatar" | "colors" | "shape" | "square" | "background">, "variant"> = {}): ResolvedAvatar =>
  resolveFromPool(BLOOM_AVATARS, { ...options, variant: "bloom" });

export const renderBloomSvg = (options: Omit<RenderAvatarSvgOptions, "variant" | "reaction"> = {}): string =>
  renderSvgFromPool(BLOOM_AVATARS, { ...options, variant: "bloom" });

export const renderBloomDataUri = (options: Omit<RenderAvatarSvgOptions, "variant" | "reaction"> = {}): string =>
  toSvgDataUri(renderBloomSvg(options));

export { BLOOM_AVATARS, PALETTES, WinkfoldProvider, useWinkfoldConfig };
export type { AvatarGroupItem, AvatarMotion, AvatarShape, CompiledAvatar, BloomAvatarId, PaletteName, RenderAvatarSvgOptions, ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps };
