import { jsx as _jsx, jsxs as _jsxs } from "react/jsx-runtime";
import { useId } from "react";
import { buildAvatarSvg, escapeXml, resolveShape } from "../engine.js";
import { BASE_AVATAR_STYLE, buildAvatarImageProps, buildGroupLayout, buildStableKeys } from "./shared.js";
export function createStaticAvatarComponent(pool, displayName, profileReactionCss) {
    function WinkfoldServerAvatar(props) {
        const { name, variant, avatar, size = 40, colors, shape, square, motion = "auto", reaction, background, title = false, embedStyles = true, nonce, src, alt, imgProps, className, style, ...svgProps } = props;
        const reactId = useId();
        if (src) {
            const imageProps = buildAvatarImageProps({
                src, alt, title, fallbackAlt: name?.trim() || "Avatar",
                size, resolvedShape: resolveShape(shape, square),
                className, style, imgProps,
            });
            return (
            /* eslint-disable-next-line @next/next/no-img-element */
            _jsx("img", { ...imageProps, alt: imageProps.alt ?? "" }));
        }
        const activeReaction = reaction ?? null;
        const built = buildAvatarSvg(pool, { name, variant, avatar, size, colors, shape, square, motion, interactive: false, reaction: activeReaction, background, title, idPrefix: `wfs${reactId}` }, profileReactionCss, embedStyles);
        const titleTag = built.titleText ? `<title>${escapeXml(built.titleText)}</title>` : "";
        const nonceAttr = nonce ? ` nonce="${escapeXml(nonce)}"` : "";
        const styleTag = built.css ? `<style${nonceAttr}>${built.css}</style>` : "";
        return (_jsx("svg", { xmlns: "http://www.w3.org/2000/svg", viewBox: built.viewBox, width: size, height: size, fill: "none", role: built.titleText ? "img" : undefined, "aria-label": built.titleText || undefined, "aria-hidden": built.titleText ? undefined : true, className: [built.rootClass, className].filter(Boolean).join(" ") || undefined, style: { ...BASE_AVATAR_STYLE, ...style }, ...built.dataAttributes, "data-wf-motion": motion, "data-pa-reaction": built.resolved.pack === "profiles" && activeReaction ? activeReaction : undefined, ...svgProps, dangerouslySetInnerHTML: { __html: `${titleTag}${styleTag}${built.innerMarkup}` } }));
    }
    WinkfoldServerAvatar.displayName = displayName;
    return WinkfoldServerAvatar;
}
export function createStaticAvatarGroupComponent(AvatarComp, displayName = "AvatarGroup") {
    function StaticAvatarGroup({ names, max = 5, size = 36, overlap, variant, colors, shape = "circle", motion = "hover", background, embedStyles = true, nonce, ringColor = "var(--wf-ring, Canvas)", ringWidth = 2, className, style, ...rest }) {
        const visible = names.slice(0, Math.max(1, max)).map((entry) => (typeof entry === "string" ? { name: entry } : entry));
        const visibleKeys = buildStableKeys(visible, (item) => `${item.name}:${item.avatar ?? ""}`);
        const overflow = Math.max(0, names.length - visible.length);
        const overlapPx = overlap ?? Math.round(size * 0.2);
        const { containerStyle, frameStyle, badgeStyle } = buildGroupLayout(shape, size, ringWidth, ringColor, style);
        return (_jsxs("div", { role: "group", "aria-label": `${names.length} avatars`, className: className, style: containerStyle, "data-wf-group": "true", ...rest, children: [visible.map((item, index) => (_jsx("span", { style: { position: "relative", flex: "none", marginInlineStart: index ? -overlapPx : 0 }, children: _jsx(AvatarComp, { name: item.name, variant: item.variant ?? variant, avatar: item.avatar, colors: item.colors ?? colors, size: size, shape: shape, motion: motion, background: background, embedStyles: embedStyles, nonce: nonce, src: item.src, alt: item.alt, title: item.title ?? item.name, style: frameStyle }) }, visibleKeys[index]))), overflow > 0 && (_jsxs("span", { style: badgeStyle, role: "img", "aria-label": `${overflow} more members`, "data-wf-overflow": "true", children: ["+", overflow] }))] }));
    }
    StaticAvatarGroup.displayName = displayName;
    return StaticAvatarGroup;
}
