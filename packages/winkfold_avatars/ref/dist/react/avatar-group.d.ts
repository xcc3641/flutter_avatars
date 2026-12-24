import type { CompiledAvatar } from "../generated/types.js";
import type { createAvatarComponent } from "./avatar-renderer.js";
import type { StaticAvatarGroupItem, StaticAvatarGroupProps } from "./static-avatar.js";
export type AvatarGroupItem = StaticAvatarGroupItem;
export interface AvatarGroupProps extends Omit<StaticAvatarGroupProps, "embedStyles"> {
    embedStyles?: boolean | "inline";
    interactive?: boolean;
    onMemberClick?: (item: AvatarGroupItem, index: number) => void;
}
export declare function createAvatarGroupComponent<P extends AvatarGroupProps = AvatarGroupProps>(pool: readonly CompiledAvatar[], AvatarComp: ReturnType<typeof createAvatarComponent>, displayName?: string): {
    ({ names, max, size, overlap, variant, colors, shape, motion, background, embedStyles, nonce, interactive, onMemberClick, ringColor, ringWidth, className, style, ...rest }: P): import("react").JSX.Element;
    displayName: string;
};
//# sourceMappingURL=avatar-group.d.ts.map