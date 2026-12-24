import { BLOOM_AVATARS } from "./generated/bloom.js";
import { type AvatarBaseOptions, type RenderAvatarSvgOptions, type ResolvedAvatar } from "./engine.js";
import { type AvatarProps } from "./react/avatar-renderer.js";
import { type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import type { AvatarMotion, AvatarShape, CompiledAvatar, BloomAvatarId } from "./generated/types.js";
export type BloomAvatarProps = Omit<AvatarProps, "variant" | "reaction" | "onReaction"> & {
    avatar?: BloomAvatarId | (string & {});
};
export type BloomAvatarGroupProps = Omit<AvatarGroupProps, "variant">;
export declare const BloomAvatar: import("react").ForwardRefExoticComponent<Omit<BloomAvatarProps, "ref"> & import("react").RefAttributes<SVGSVGElement>>;
export declare const BloomAvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, interactive, onMemberClick, ringColor, ringWidth, className, style, ...rest }: BloomAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export default BloomAvatar;
export declare const resolveBloomAvatar: (options?: Omit<Pick<AvatarBaseOptions, "name" | "avatar" | "colors" | "shape" | "square" | "background">, "variant">) => ResolvedAvatar;
export declare const renderBloomSvg: (options?: Omit<RenderAvatarSvgOptions, "variant" | "reaction">) => string;
export declare const renderBloomDataUri: (options?: Omit<RenderAvatarSvgOptions, "variant" | "reaction">) => string;
export { BLOOM_AVATARS, PALETTES, WinkfoldProvider, useWinkfoldConfig };
export type { AvatarGroupItem, AvatarMotion, AvatarShape, CompiledAvatar, BloomAvatarId, PaletteName, RenderAvatarSvgOptions, ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps };
//# sourceMappingURL=bloom.d.ts.map