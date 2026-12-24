import { type HTMLAttributes, type ImgHTMLAttributes, type SVGProps } from "react";
import type { AvatarId, AvatarMotion, AvatarShape, AvatarVariant, CompiledAvatar } from "../generated/types.js";
import type { PaletteName } from "../palettes.js";
import { type AvatarBaseOptions } from "../engine.js";
export interface StaticAvatarProps extends Omit<SVGProps<SVGSVGElement>, "name" | "color" | "children" | "title" | "width" | "height">, Omit<AvatarBaseOptions, "idPrefix" | "interactive"> {
    src?: string | null;
    alt?: string;
    imgProps?: Omit<ImgHTMLAttributes<HTMLImageElement>, "src" | "alt" | "width" | "height">;
    embedStyles?: boolean;
    nonce?: string;
}
export interface StaticAvatarGroupItem {
    name: string;
    variant?: AvatarVariant;
    avatar?: AvatarId | (string & {});
    colors?: readonly string[] | PaletteName;
    title?: boolean | string;
    src?: string | null;
    alt?: string;
}
export interface StaticAvatarGroupProps extends HTMLAttributes<HTMLDivElement> {
    names: readonly (string | StaticAvatarGroupItem)[];
    max?: number;
    size?: number;
    overlap?: number;
    variant?: AvatarVariant;
    colors?: readonly string[] | PaletteName;
    shape?: AvatarShape;
    motion?: AvatarMotion;
    background?: string;
    embedStyles?: boolean;
    nonce?: string;
    ringColor?: string;
    ringWidth?: number;
}
export declare function createStaticAvatarComponent<P extends StaticAvatarProps = StaticAvatarProps>(pool: readonly CompiledAvatar[], displayName: string, profileReactionCss?: string): {
    (props: P): import("react").JSX.Element;
    displayName: string;
};
export declare function createStaticAvatarGroupComponent(AvatarComp: ReturnType<typeof createStaticAvatarComponent>, displayName?: string): {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, ringColor, ringWidth, className, style, ...rest }: StaticAvatarGroupProps): import("react").JSX.Element;
    displayName: string;
};
//# sourceMappingURL=static-avatar.d.ts.map