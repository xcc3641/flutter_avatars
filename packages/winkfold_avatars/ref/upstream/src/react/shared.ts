import type { CSSProperties, ImgHTMLAttributes } from "react";
import type { AvatarShape } from "../generated/types.js";
import { resolveAltText, shapeBorderRadius } from "../engine.js";

export const BASE_AVATAR_STYLE: CSSProperties = {
  display: "inline-block",
  flexShrink: 0,
  verticalAlign: "middle",
};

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

export function buildAvatarImageProps({
  src, alt, title, fallbackAlt, size, resolvedShape, interactive, className, style, imgProps,
}: AvatarImagePropInput): ImgHTMLAttributes<HTMLImageElement> & { "data-wf-image": "true"; "data-wf-shape": AvatarShape } {
  return {
    ...imgProps,
    src,
    alt: resolveAltText(alt, title, fallbackAlt),
    width: typeof size === "number" ? size : undefined,
    height: typeof size === "number" ? size : undefined,
    className: [className, imgProps?.className].filter(Boolean).join(" ") || undefined,
    style: {
      ...BASE_AVATAR_STYLE,
      width: size,
      height: size,
      objectFit: "cover",
      borderRadius: shapeBorderRadius(resolvedShape, size),
      cursor: interactive ? "pointer" : undefined,
      ...style,
      ...imgProps?.style,
    },
    "data-wf-image": "true",
    "data-wf-shape": resolvedShape,
  };
}

export function resolveSvgA11yProps(
  svgProps: { role?: string; tabIndex?: number; "aria-label"?: string; "aria-hidden"?: boolean | "true" | "false" },
  titleText: string | undefined,
  fallbackName: string,
  interactive: boolean
) {
  const accessibleLabel = svgProps["aria-label"] ?? (titleText || (interactive ? fallbackName : undefined));
  return {
    role: svgProps.role ?? (interactive ? "button" : titleText ? "img" : undefined),
    tabIndex: svgProps.tabIndex ?? (interactive ? 0 : undefined),
    "aria-label": accessibleLabel,
    "aria-hidden": svgProps["aria-hidden"] ?? (interactive || accessibleLabel ? undefined : true),
  };
}

export function buildStableKeys<T>(items: readonly T[], baseKeyOf: (item: T) => string): string[] {
  const seen = new Map<string, number>();
  const used = new Set<string>();
  return items.map((item) => {
    const base = baseKeyOf(item);
    let count = seen.get(base) ?? 0;
    let key: string;
    do {
      count += 1;
      key = count === 1 ? base : `${base}#${count}`;
    } while (used.has(key));
    seen.set(base, count);
    used.add(key);
    return key;
  });
}

export function buildGroupLayout(
  shape: AvatarShape,
  size: number,
  ringWidth: number,
  ringColor: string,
  style?: CSSProperties
) {
  const containerStyle: CSSProperties = {
    display: "inline-flex",
    alignItems: "center",
    position: "relative",
    isolation: "isolate",
    verticalAlign: "middle",
    ...style,
  };
  const frameStyle: CSSProperties = {
    display: "block",
    borderRadius: shapeBorderRadius(shape, size),
    boxShadow: ringWidth > 0 ? `0 0 0 ${ringWidth}px ${ringColor}` : undefined,
    overflow: shape === "auto" ? "visible" : "hidden",
  };
  const badgeStyle: CSSProperties = {
    display: "inline-grid",
    placeItems: "center",
    verticalAlign: "middle",
    whiteSpace: "nowrap",
    boxSizing: "border-box",
    marginInlineStart: Math.max(4, Math.round(size * 0.12)),
    height: Math.max(24, Math.round(size * 0.59)),
    minWidth: Math.max(26, Math.round(size * 0.72)),
    padding: "0 0.48em",
    border: "1px solid color-mix(in srgb, currentColor 12%, transparent)",
    borderRadius: 999,
    background: "var(--wf-overflow-bg, color-mix(in srgb, CanvasText 7%, Canvas))",
    color: "var(--wf-overflow-ink, CanvasText)",
    fontSize: Math.max(11, Math.round(size * 0.27)),
    fontWeight: 600,
    fontVariantNumeric: "tabular-nums",
    letterSpacing: "-0.02em",
    lineHeight: 1,
    userSelect: "none",
    fontFamily: "inherit",
  };
  return { containerStyle, frameStyle, badgeStyle };
}
