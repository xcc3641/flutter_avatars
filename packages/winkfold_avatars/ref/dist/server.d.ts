import { ALL_AVATARS, BLOCKS_AVATARS, BLOOM_AVATARS, DOODLES_AVATARS, PROFILES_AVATARS } from "./generated/index.js";
import { type StaticAvatarGroupItem, type StaticAvatarGroupProps, type StaticAvatarProps } from "./react/static-avatar.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import { buildAvatarStylesheet, hashSeed, renderAvatarDataUri, renderAvatarSvg, resolveAvatar, type AvatarBaseOptions, type AvatarId, type AvatarMotion, type AvatarPack, type AvatarShape, type AvatarStylesheetOptions, type AvatarVariant, type BlockAvatarId, type BloomAvatarId, type CompiledAvatar, type DoodleAvatarId, type ProfileAvatarId, type ProfileReaction, type ResolvedAvatar } from "./core.js";
export type ServerAvatarProps = StaticAvatarProps;
export type ServerAvatarGroupProps = StaticAvatarGroupProps;
export type ServerAvatarGroupItem = StaticAvatarGroupItem;
export type ServerBlocksAvatarProps = Omit<StaticAvatarProps, "variant" | "reaction"> & {
    avatar?: BlockAvatarId | (string & {});
};
export type ServerDoodlesAvatarProps = Omit<StaticAvatarProps, "variant" | "reaction"> & {
    avatar?: DoodleAvatarId | (string & {});
};
export type ServerProfilesAvatarProps = Omit<StaticAvatarProps, "variant"> & {
    avatar?: ProfileAvatarId | (string & {});
};
export type ServerBloomAvatarProps = Omit<StaticAvatarProps, "variant" | "reaction"> & {
    avatar?: BloomAvatarId | (string & {});
};
export declare const Avatar: {
    (props: StaticAvatarProps): import("react").JSX.Element;
    displayName: string;
};
export declare const AvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, ringColor, ringWidth, className, style, ...rest }: StaticAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export declare const BlocksAvatar: {
    (props: ServerBlocksAvatarProps): import("react").JSX.Element;
    displayName: string;
};
export declare const BlocksAvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, ringColor, ringWidth, className, style, ...rest }: StaticAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export declare const DoodlesAvatar: {
    (props: ServerDoodlesAvatarProps): import("react").JSX.Element;
    displayName: string;
};
export declare const DoodlesAvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, ringColor, ringWidth, className, style, ...rest }: StaticAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export declare const ProfilesAvatar: {
    (props: ServerProfilesAvatarProps): import("react").JSX.Element;
    displayName: string;
};
export declare const ProfilesAvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, ringColor, ringWidth, className, style, ...rest }: StaticAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export declare const BloomAvatar: {
    (props: ServerBloomAvatarProps): import("react").JSX.Element;
    displayName: string;
};
export declare const BloomAvatarGroup: {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, ringColor, ringWidth, className, style, ...rest }: StaticAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
export default Avatar;
export { ALL_AVATARS, BLOCKS_AVATARS, BLOOM_AVATARS, DOODLES_AVATARS, PALETTES, PROFILES_AVATARS, buildAvatarStylesheet, hashSeed, renderAvatarDataUri, renderAvatarSvg, resolveAvatar, };
export type { AvatarBaseOptions, AvatarId, AvatarMotion, AvatarPack, AvatarShape, AvatarStylesheetOptions, AvatarVariant, BlockAvatarId, BloomAvatarId, CompiledAvatar, DoodleAvatarId, PaletteName, ProfileAvatarId, ProfileReaction, ResolvedAvatar, };
//# sourceMappingURL=server.d.ts.map