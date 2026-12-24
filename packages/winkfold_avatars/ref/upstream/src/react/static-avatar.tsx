import { useId, type CSSProperties, type HTMLAttributes, type ImgHTMLAttributes, type SVGProps } from "react";
import type { AvatarId, AvatarMotion, AvatarShape, AvatarVariant, CompiledAvatar } from "../generated/types.js";
import type { PaletteName } from "../palettes.js";
import { buildAvatarSvg, escapeXml, resolveShape, type AvatarBaseOptions } from "../engine.js";
import { BASE_AVATAR_STYLE, buildAvatarImageProps, buildGroupLayout, buildStableKeys } from "./shared.js";

export interface StaticAvatarProps
  extends Omit<SVGProps<SVGSVGElement>, "name" | "color" | "children" | "title" | "width" | "height">,
    Omit<AvatarBaseOptions, "idPrefix" | "interactive"> {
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

export function createStaticAvatarComponent<P extends StaticAvatarProps = StaticAvatarProps>(
  pool: readonly CompiledAvatar[],
  displayName: string,
  profileReactionCss?: string
) {
  function WinkfoldServerAvatar(props: P) {
    const {
      name, variant, avatar, size = 40, colors, shape, square,
      motion = "auto", reaction, background, title = false, embedStyles = true,
      nonce, src, alt, imgProps, className, style, ...svgProps
    } = props as StaticAvatarProps;

    const reactId = useId();

    if (src) {
      const imageProps = buildAvatarImageProps({
        src, alt, title, fallbackAlt: name?.trim() || "Avatar",
        size, resolvedShape: resolveShape(shape, square),
        className, style, imgProps,
      });
      return (
        /* eslint-disable-next-line @next/next/no-img-element */
        <img {...imageProps} alt={imageProps.alt ?? ""} />
      );
    }

    const activeReaction = reaction ?? null;
    const built = buildAvatarSvg(
      pool,
      { name, variant, avatar, size, colors, shape, square, motion, interactive: false, reaction: activeReaction, background, title, idPrefix: `wfs${reactId}` },
      profileReactionCss,
      embedStyles
    );
    const titleTag = built.titleText ? `<title>${escapeXml(built.titleText)}</title>` : "";
    const nonceAttr = nonce ? ` nonce="${escapeXml(nonce)}"` : "";
    const styleTag = built.css ? `<style${nonceAttr}>${built.css}</style>` : "";

    return (
      <svg
        xmlns="http://www.w3.org/2000/svg"
        viewBox={built.viewBox}
        width={size}
        height={size}
        fill="none"
        role={built.titleText ? "img" : undefined}
        aria-label={built.titleText || undefined}
        aria-hidden={built.titleText ? undefined : true}
        className={[built.rootClass, className].filter(Boolean).join(" ") || undefined}
        style={{ ...BASE_AVATAR_STYLE, ...style } as CSSProperties}
        {...built.dataAttributes}
        data-wf-motion={motion}
        data-pa-reaction={built.resolved.pack === "profiles" && activeReaction ? activeReaction : undefined}
        {...svgProps}
        dangerouslySetInnerHTML={{ __html: `${titleTag}${styleTag}${built.innerMarkup}` }}
      />
    );
  }

  WinkfoldServerAvatar.displayName = displayName;
  return WinkfoldServerAvatar;
}

export function createStaticAvatarGroupComponent(
  AvatarComp: ReturnType<typeof createStaticAvatarComponent>,
  displayName = "AvatarGroup"
) {
  function StaticAvatarGroup({
    names, max = 5, size = 36, overlap, variant, colors, shape = "circle",
    motion = "hover", background, embedStyles = true, nonce, ringColor = "var(--wf-ring, Canvas)",
    ringWidth = 2, className, style, ...rest
  }: StaticAvatarGroupProps) {
    const visible = names.slice(0, Math.max(1, max)).map((entry) => (typeof entry === "string" ? { name: entry } : entry));
    const visibleKeys = buildStableKeys(visible, (item) => `${item.name}:${item.avatar ?? ""}`);
    const overflow = Math.max(0, names.length - visible.length);
    const overlapPx = overlap ?? Math.round(size * 0.2);
    const { containerStyle, frameStyle, badgeStyle } = buildGroupLayout(shape, size, ringWidth, ringColor, style);

    return (
      <div role="group" aria-label={`${names.length} avatars`} className={className} style={containerStyle} data-wf-group="true" {...rest}>
        {visible.map((item, index) => (
          <span key={visibleKeys[index]} style={{ position: "relative", flex: "none", marginInlineStart: index ? -overlapPx : 0 }}>
            <AvatarComp
              name={item.name}
              variant={item.variant ?? variant}
              avatar={item.avatar}
              colors={item.colors ?? colors}
              size={size}
              shape={shape}
              motion={motion}
              background={background}
              embedStyles={embedStyles}
              nonce={nonce}
              src={item.src}
              alt={item.alt}
              title={item.title ?? item.name}
              style={frameStyle}
            />
          </span>
        ))}
        {overflow > 0 && (
          <span style={badgeStyle} role="img" aria-label={`${overflow} more members`} data-wf-overflow="true">+{overflow}</span>
        )}
      </div>
    );
  }

  StaticAvatarGroup.displayName = displayName;
  return StaticAvatarGroup;
}
