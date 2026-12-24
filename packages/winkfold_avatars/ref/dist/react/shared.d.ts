import type { CSSProperties, ImgHTMLAttributes } from "react";
import type { AvatarShape } from "../generated/types.js";
export declare const BASE_AVATAR_STYLE: CSSProperties;
export interface AvatarImagePropInput {
    src: string;
    alt?: string;
    title?: boolean | string;
    fallbackAlt: string;
    size: number | string;
    resolvedShape: AvatarShape;
    interactive?: boolean;
    className?: string;
    style?: CSSProperties;
    imgProps?: Omit<ImgHTMLAttributes<HTMLImageElement>, "src" | "alt" | "width" | "height">;
}
export declare function buildAvatarImageProps({ src, alt, title, fallbackAlt, size, resolvedShape, interactive, className, style, imgProps, }: AvatarImagePropInput): ImgHTMLAttributes<HTMLImageElement> & {
    "data-wf-image": "true";
    "data-wf-shape": AvatarShape;
};
export declare function resolveSvgA11yProps(svgProps: {
    role?: string;
    tabIndex?: number;
    "aria-label"?: string;
    "aria-hidden"?: boolean | "true" | "false";
}, titleText: string | undefined, fallbackName: string, interactive: boolean): {
    role: string | undefined;
    tabIndex: number | undefined;
    "aria-label": string | undefined;
    "aria-hidden": boolean | "true" | "false" | undefined;
};
export declare function buildStableKeys<T>(items: readonly T[], baseKeyOf: (item: T) => string): string[];
export declare function buildGroupLayout(shape: AvatarShape, size: number, ringWidth: number, ringColor: string, style?: CSSProperties): {
    containerStyle: CSSProperties;
    frameStyle: CSSProperties;
    badgeStyle: CSSProperties;
};
//# sourceMappingURL=shared.d.ts.map