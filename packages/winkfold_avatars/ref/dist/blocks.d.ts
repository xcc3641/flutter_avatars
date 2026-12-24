import { BLOCKS_AVATARS } from "./generated/blocks.js";
import { type AvatarBaseOptions, type RenderAvatarSvgOptions, type ResolvedAvatar } from "./engine.js";
import { type AvatarProps } from "./react/avatar-renderer.js";
import { type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import type { AvatarMotion, AvatarShape, CompiledAvatar, BlockAvatarId } from "./generated/types.js";
export type BlocksAvatarProps = Omit<AvatarProps, "variant" | "reaction" | "onReaction"> & {
    avatar?: BlockAvatarId | (string & {});
};
export type BlocksAvatarGroupProps = Omit<AvatarGroupProps, "variant">;
export declare const BlocksAvatar: import("react").ForwardRefExoticComponent<Omit<BlocksAvatarProps, "ref"> & import("react").RefAttributes<SVGSVGElement>>;
export declare const BlocksAvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, interactive, onMemberClick, ringColor, ringWidth, className, style, ...rest }: BlocksAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export default BlocksAvatar;
export declare const resolveBlocksAvatar: (options?: Omit<Pick<AvatarBaseOptions, "name" | "avatar" | "colors" | "shape" | "square" | "background">, "variant">) => ResolvedAvatar;
export declare const renderBlocksSvg: (options?: Omit<RenderAvatarSvgOptions, "variant" | "reaction">) => string;
export declare const renderBlocksDataUri: (options?: Omit<RenderAvatarSvgOptions, "variant" | "reaction">) => string;
export { BLOCKS_AVATARS, PALETTES, WinkfoldProvider, useWinkfoldConfig };
export type { AvatarGroupItem, AvatarMotion, AvatarShape, CompiledAvatar, BlockAvatarId, PaletteName, RenderAvatarSvgOptions, ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps };
//# sourceMappingURL=blocks.d.ts.map