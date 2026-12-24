import type { AvatarId, AvatarMotion, AvatarPack, AvatarShape, AvatarVariant, CompiledAvatar, ProfileReaction } from "./generated/types.js";
import { type PaletteName } from "./palettes.js";
export interface AvatarBaseOptions {
    name?: string;
    variant?: AvatarVariant;
    avatar?: AvatarId | (string & {});
    size?: number | string;
    colors?: readonly string[] | PaletteName;
    shape?: AvatarShape;
    square?: boolean;
    motion?: AvatarMotion;
    interactive?: boolean;
    reaction?: ProfileReaction | null;
    background?: string;
    title?: boolean | string;
    idPrefix?: string;
    nonce?: string;
}
export interface RenderAvatarSvgOptions extends AvatarBaseOptions {
    embedStyles?: boolean;
}
export interface ResolvedAvatar {
    readonly id: string;
    readonly slug: string;
    readonly pack: AvatarPack;
    readonly name: string;
    readonly seed: string;
    readonly shape: AvatarShape;
    readonly color: string;
    readonly inkColor?: string;
    readonly backdropColor?: string;
    readonly viewBox: string;
    readonly item: CompiledAvatar;
}
export interface BuiltAvatarSvg {
    readonly resolved: ResolvedAvatar;
    readonly viewBox: string;
    readonly rootClass?: string;
    readonly dataAttributes: Record<string, string>;
    readonly css: string;
    readonly innerMarkup: string;
    readonly titleText?: string;
}
export interface AvatarStylesheetOptions {
    motions?: readonly AvatarMotion[];
    interactive?: boolean;
    profileReactionCss?: string;
}
export declare const GROUP_MEMBER_STYLES: string;
export declare const REACTION_CYCLE: readonly ProfileReaction[];
export declare const REACTION_DURATIONS_MS: Record<ProfileReaction, number>;
export declare function shapeBorderRadius(shape: AvatarShape, size?: number | string): string;
export declare function resolveAltText(alt: string | undefined, title: boolean | string | undefined, fallback: string): string;
export declare function applyPointerTracking(el: SVGSVGElement, pack: string, clientX: number, clientY: number): void;
export declare function resetPointerTracking(el: SVGSVGElement, pack: string): void;
export declare function hashSeed(input: string): number;
export declare function sanitizeCssColor(color: string | undefined): string | undefined;
export declare function escapeXml(value: string): string;
export declare function resolveShape(shape?: AvatarShape, square?: boolean): AvatarShape;
export declare function resolveFromPool(pool: readonly CompiledAvatar[], options?: Pick<AvatarBaseOptions, "name" | "variant" | "avatar" | "colors" | "shape" | "square" | "background">): ResolvedAvatar;
export declare function buildAvatarCss(item: CompiledAvatar, motion: AvatarMotion, interactive: boolean, reaction: ProfileReaction | null | undefined, profileReactionCss?: string): string;
export declare function buildAvatarStylesheet(pool: readonly CompiledAvatar[], options?: AvatarStylesheetOptions): string;
export declare function buildAvatarSvg(pool: readonly CompiledAvatar[], options?: AvatarBaseOptions, profileReactionCss?: string, embedStyles?: boolean): BuiltAvatarSvg;
export declare function serializeBuiltSvg(built: BuiltAvatarSvg, size?: number | string, nonce?: string): string;
export declare function renderSvgFromPool(pool: readonly CompiledAvatar[], options?: RenderAvatarSvgOptions, profileReactionCss?: string): string;
export declare function toSvgDataUri(svgMarkup: string): string;
//# sourceMappingURL=engine.d.ts.map