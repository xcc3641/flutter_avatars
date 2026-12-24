import { ALL_AVATARS } from "./generated/index.js";
import { type AvatarProps } from "./react/avatar-renderer.js";
import { type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import { buildAvatarStylesheet, hashSeed, renderAvatarDataUri, renderAvatarSvg, resolveAvatar, type AvatarBaseOptions, type AvatarStylesheetOptions, type AvatarId, type AvatarMotion, type AvatarPack, type AvatarShape, type AvatarVariant, type BlockAvatarId, type BloomAvatarId, type CompiledAvatar, type DoodleAvatarId, type ProfileAvatarId, type ProfileReaction, type RenderAvatarSvgOptions, type ResolvedAvatar } from "./core.js";
export declare const Avatar: import("react").ForwardRefExoticComponent<Omit<AvatarProps, "ref"> & import("react").RefAttributes<SVGSVGElement>>;
export declare const AvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, interactive, onMemberClick, ringColor, ringWidth, className, style, ...rest }: AvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export default Avatar;
export { ALL_AVATARS, PALETTES, WinkfoldProvider, buildAvatarStylesheet, hashSeed, renderAvatarDataUri, renderAvatarSvg, resolveAvatar, useWinkfoldConfig, };
export type { AvatarBaseOptions, AvatarGroupItem, AvatarGroupProps, AvatarId, AvatarMotion, AvatarPack, AvatarProps, AvatarShape, AvatarStylesheetOptions, AvatarVariant, BlockAvatarId, BloomAvatarId, CompiledAvatar, DoodleAvatarId, PaletteName, ProfileAvatarId, ProfileReaction, RenderAvatarSvgOptions, ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps, };
//# sourceMappingURL=index.d.ts.map