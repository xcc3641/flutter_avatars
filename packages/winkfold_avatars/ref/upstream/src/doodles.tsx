"use client";

import { DOODLES_AVATARS } from "./generated/doodles.js";
import { renderSvgFromPool, resolveFromPool, toSvgDataUri, type AvatarBaseOptions, type RenderAvatarSvgOptions, type ResolvedAvatar } from "./engine.js";
import { createAvatarComponent, type AvatarProps } from "./react/avatar-renderer.js";
import { createAvatarGroupComponent, type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import type { AvatarMotion, AvatarShape, CompiledAvatar, DoodleAvatarId } from "./generated/types.js";

export type DoodlesAvatarProps = Omit<AvatarProps, "variant" | "reaction" | "onReaction"> & { avatar?: DoodleAvatarId | (string & {}) };
export type DoodlesAvatarGroupProps = Omit<AvatarGroupProps, "variant">;

export const DoodlesAvatar = createAvatarComponent<DoodlesAvatarProps>(DOODLES_AVATARS, "DoodlesAvatar");
export const DoodlesAvatarGroup = createAvatarGroupComponent<DoodlesAvatarGroupProps>(DOODLES_AVATARS, DoodlesAvatar as ReturnType<typeof createAvatarComponent>, "DoodlesAvatarGroup");
export default DoodlesAvatar;

export const resolveDoodlesAvatar = (options: Omit<Pick<AvatarBaseOptions, "name" | "avatar" | "colors" | "shape" | "square" | "background">, "variant"> = {}): ResolvedAvatar =>
  resolveFromPool(DOODLES_AVATARS, { ...options, variant: "doodles" });

export const renderDoodlesSvg = (options: Omit<RenderAvatarSvgOptions, "variant" | "reaction"> = {}): string =>
  renderSvgFromPool(DOODLES_AVATARS, { ...options, variant: "doodles" });

export const renderDoodlesDataUri = (options: Omit<RenderAvatarSvgOptions, "variant" | "reaction"> = {}): string =>
  toSvgDataUri(renderDoodlesSvg(options));

export { DOODLES_AVATARS, PALETTES, WinkfoldProvider, useWinkfoldConfig };
export type { AvatarGroupItem, AvatarMotion, AvatarShape, CompiledAvatar, DoodleAvatarId, PaletteName, RenderAvatarSvgOptions, ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps };
