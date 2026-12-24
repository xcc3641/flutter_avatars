import { DOODLES_AVATARS } from "./generated/doodles.js";
import { type AvatarBaseOptions, type RenderAvatarSvgOptions, type ResolvedAvatar } from "./engine.js";
import { type AvatarProps } from "./react/avatar-renderer.js";
import { type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import type { AvatarMotion, AvatarShape, CompiledAvatar, DoodleAvatarId } from "./generated/types.js";
export type DoodlesAvatarProps = Omit<AvatarProps, "variant" | "reaction" | "onReaction"> & {
    avatar?: DoodleAvatarId | (string & {});
};
export type DoodlesAvatarGroupProps = Omit<AvatarGroupProps, "variant">;
export declare const DoodlesAvatar: import("react").ForwardRefExoticComponent<Omit<DoodlesAvatarProps, "ref"> & import("react").RefAttributes<SVGSVGElement>>;
export declare const DoodlesAvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, interactive, onMemberClick, ringColor, ringWidth, className, style, ...rest }: DoodlesAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export default DoodlesAvatar;
export declare const resolveDoodlesAvatar: (options?: Omit<Pick<AvatarBaseOptions, "name" | "avatar" | "colors" | "shape" | "square" | "background">, "variant">) => ResolvedAvatar;
export declare const renderDoodlesSvg: (options?: Omit<RenderAvatarSvgOptions, "variant" | "reaction">) => string;
export declare const renderDoodlesDataUri: (options?: Omit<RenderAvatarSvgOptions, "variant" | "reaction">) => string;
export { DOODLES_AVATARS, PALETTES, WinkfoldProvider, useWinkfoldConfig };
export type { AvatarGroupItem, AvatarMotion, AvatarShape, CompiledAvatar, DoodleAvatarId, PaletteName, RenderAvatarSvgOptions, ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps };
//# sourceMappingURL=doodles.d.ts.map