import { resolveAltText, shapeBorderRadius } from "../engine.js";
export const BASE_AVATAR_STYLE = {
    display: "inline-block",
    flexShrink: 0,
    verticalAlign: "middle",
};
export function buildAvatarImageProps({ src, alt, title, fallbackAlt, size, resolvedShape, interactive, className, style, imgProps, }) {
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
export function resolveSvgA11yProps(svgProps, titleText, fallbackName, interactive) {
    const accessibleLabel = svgProps["aria-label"] ?? (titleText || (interactive ? fallbackName : undefined));
    return {
        role: svgProps.role ?? (interactive ? "button" : titleText ? "img" : undefined),
        tabIndex: svgProps.tabIndex ?? (interactive ? 0 : undefined),
        "aria-label": accessibleLabel,
        "aria-hidden": svgProps["aria-hidden"] ?? (interactive || accessibleLabel ? undefined : true),
    };
}
export function buildStableKeys(items, baseKeyOf) {
    const seen = new Map();
    const used = new Set();
    return items.map((item) => {
        const base = baseKeyOf(item);
        let count = seen.get(base) ?? 0;
        let key;
        do {
            count += 1;
            key = count === 1 ? base : `${base}#${count}`;
        } while (used.has(key));
        seen.set(base, count);
        used.add(key);
        return key;
    });
}
export function buildGroupLayout(shape, size, ringWidth, ringColor, style) {
    const containerStyle = {
        display: "inline-flex",
        alignItems: "center",
        position: "relative",
        isolation: "isolate",
        verticalAlign: "middle",
        ...style,
    };
    const frameStyle = {
        display: "block",
        borderRadius: shapeBorderRadius(shape, size),
        boxShadow: ringWidth > 0 ? `0 0 0 ${ringWidth}px ${ringColor}` : undefined,
        overflow: shape === "auto" ? "visible" : "hidden",
    };
    const badgeStyle = {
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
