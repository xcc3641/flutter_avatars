import { type ImgHTMLAttributes, type SVGProps, type SyntheticEvent } from "react";
import type { CompiledAvatar, ProfileReaction } from "../generated/types.js";
import { type AvatarBaseOptions } from "../engine.js";
export interface AvatarProps extends Omit<SVGProps<SVGSVGElement>, "name" | "color" | "children" | "title" | "width" | "height">, Omit<AvatarBaseOptions, "idPrefix"> {
    src?: string | null;
    alt?: string;
    imgProps?: Omit<ImgHTMLAttributes<HTMLImageElement>, "src" | "alt" | "width" | "height">;
    onImageError?: (event: SyntheticEvent<HTMLImageElement>) => void;
    onReaction?: (reaction: ProfileReaction) => void;
    embedStyles?: boolean | "inline";
    nonce?: string;
}
export declare function createAvatarComponent<P extends AvatarProps = AvatarProps>(pool: readonly CompiledAvatar[], displayName: string, profileReactionCss?: string): import("react").ForwardRefExoticComponent<import("react").PropsWithoutRef<P> & import("react").RefAttributes<SVGSVGElement>>;
//# sourceMappingURL=avatar-renderer.d.ts.map