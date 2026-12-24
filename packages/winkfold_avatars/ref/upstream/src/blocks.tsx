"use client";

import { BLOCKS_AVATARS } from "./generated/blocks.js";
import { renderSvgFromPool, resolveFromPool, toSvgDataUri, type AvatarBaseOptions, type RenderAvatarSvgOptions, type ResolvedAvatar } from "./engine.js";
import { createAvatarComponent, type AvatarProps } from "./react/avatar-renderer.js";
import { createAvatarGroupComponent, type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import type { AvatarMotion, AvatarShape, CompiledAvatar, BlockAvatarId } from "./generated/types.js";

export type BlocksAvatarProps = Omit<AvatarProps, "variant" | "reaction" | "onReaction"> & { avatar?: BlockAvatarId | (string & {}) };
export type BlocksAvatarGroupProps = Omit<AvatarGroupProps, "variant">;

export const BlocksAvatar = createAvatarComponent<BlocksAvatarProps>(BLOCKS_AVATARS, "BlocksAvatar");
export const BlocksAvatarGroup = createAvatarGroupComponent<BlocksAvatarGroupProps>(BLOCKS_AVATARS, BlocksAvatar as ReturnType<typeof createAvatarComponent>, "BlocksAvatarGroup");
export default BlocksAvatar;

export const resolveBlocksAvatar = (options: Omit<Pick<AvatarBaseOptions, "name" | "avatar" | "colors" | "shape" | "square" | "background">, "variant"> = {}): ResolvedAvatar =>
  resolveFromPool(BLOCKS_AVATARS, { ...options, variant: "blocks" });

export const renderBlocksSvg = (options: Omit<RenderAvatarSvgOptions, "variant" | "reaction"> = {}): string =>
  renderSvgFromPool(BLOCKS_AVATARS, { ...options, variant: "blocks" });

export const renderBlocksDataUri = (options: Omit<RenderAvatarSvgOptions, "variant" | "reaction"> = {}): string =>
  toSvgDataUri(renderBlocksSvg(options));

export { BLOCKS_AVATARS, PALETTES, WinkfoldProvider, useWinkfoldConfig };
export type { AvatarGroupItem, AvatarMotion, AvatarShape, CompiledAvatar, BlockAvatarId, PaletteName, RenderAvatarSvgOptions, ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps };
