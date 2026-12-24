import { PROFILES_AVATARS } from "./generated/profiles.js";
import { type AvatarBaseOptions, type RenderAvatarSvgOptions, type ResolvedAvatar } from "./engine.js";
import { type AvatarProps } from "./react/avatar-renderer.js";
import { type AvatarGroupItem, type AvatarGroupProps } from "./react/avatar-group.js";
import { WinkfoldProvider, useWinkfoldConfig, type WinkfoldConfig, type WinkfoldProviderProps } from "./react/config.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import type { AvatarMotion, AvatarShape, CompiledAvatar, ProfileAvatarId, ProfileReaction } from "./generated/types.js";
export type ProfilesAvatarProps = Omit<AvatarProps, "variant"> & {
    avatar?: ProfileAvatarId | (string & {});
};
export type ProfilesAvatarGroupProps = Omit<AvatarGroupProps, "variant">;
export declare const ProfilesAvatar: import("react").ForwardRefExoticComponent<Omit<ProfilesAvatarProps, "ref"> & import("react").RefAttributes<SVGSVGElement>>;
export declare const ProfilesAvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, interactive, onMemberClick, ringColor, ringWidth, className, style, ...rest }: ProfilesAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export default ProfilesAvatar;
export declare const resolveProfilesAvatar: (options?: Omit<Pick<AvatarBaseOptions, "name" | "avatar" | "colors" | "shape" | "square" | "background">, "variant">) => ResolvedAvatar;
export declare const renderProfilesSvg: (options?: Omit<RenderAvatarSvgOptions, "variant">) => string;
export declare const renderProfilesDataUri: (options?: Omit<RenderAvatarSvgOptions, "variant">) => string;
export { PROFILES_AVATARS, PALETTES, WinkfoldProvider, useWinkfoldConfig };
export type { AvatarGroupItem, AvatarMotion, AvatarShape, CompiledAvatar, ProfileAvatarId, PaletteName, ProfileReaction, RenderAvatarSvgOptions, ResolvedAvatar, WinkfoldConfig, WinkfoldProviderProps };
//# sourceMappingURL=profiles.d.ts.map