import { type AvatarBaseOptions } from "./engine.js";
import { PALETTES, type PaletteName } from "./palettes.js";
import type { AvatarMotion, AvatarShape, AvatarVariant, ProfileReaction } from "./generated/types.js";
export interface WebAvatarOptions extends Omit<AvatarBaseOptions, "idPrefix"> {
    src?: string | null;
    alt?: string;
    embedStyles?: boolean;
    onReaction?: (reaction: ProfileReaction) => void;
}
export interface MountedAvatarHandle {
    update(next: Partial<WebAvatarOptions>): void;
    destroy(): void;
}
declare const BaseHTMLElement: {
    new (): HTMLElement;
    prototype: HTMLElement;
};
export declare class WinkfoldAvatarElement extends BaseHTMLElement {
    #private;
    static observedAttributes: readonly ["name", "variant", "avatar", "size", "colors", "shape", "square", "motion", "interactive", "reaction", "background", "title", "src", "alt", "embed-styles", "nonce"];
    connectedCallback(): void;
    disconnectedCallback(): void;
    attributeChangedCallback(): void;
}
export declare function defineWinkfoldAvatar(tagName?: string): void;
export declare function mountAvatar(target: HTMLElement, initialOptions?: WebAvatarOptions): MountedAvatarHandle;
export { PALETTES };
export type { AvatarMotion, AvatarShape, AvatarVariant, PaletteName, ProfileReaction };
//# sourceMappingURL=web.d.ts.map