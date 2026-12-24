"use client";
import { jsxs as _jsxs, jsx as _jsx } from "react/jsx-runtime";
import { useEffect, useId, useMemo, useRef, useState } from "react";
import { GROUP_MEMBER_STYLES } from "../engine.js";
import { useWinkfoldConfig } from "./config.js";
import { buildGroupLayout, buildStableKeys } from "./shared.js";
import { useDeduplicatedAvatarStyle, useIsHydrated } from "./style-registry.js";
const PANEL_STYLE = {
    position: "absolute",
    insetInlineEnd: 0,
    top: "calc(100% + 8px)",
    zIndex: 2,
    width: "max-content",
    maxWidth: "min(100%, 16rem)",
    maxHeight: "10rem",
    overflowY: "auto",
    boxSizing: "border-box",
    margin: 0,
    padding: "6px 10px",
    listStyle: "none",
    borderRadius: 10,
    border: "1px solid color-mix(in srgb, currentColor 16%, transparent)",
    background: "Canvas",
    color: "CanvasText",
    boxShadow: "0 4px 16px #0002",
    fontSize: 13,
    lineHeight: 1.5,
    textAlign: "start",
    overflowWrap: "anywhere",
};
function OverflowDisclosure({ names, count, badgeStyle, }) {
    const [open, setOpen] = useState(false);
    const panelId = useId();
    const wrapper = useRef(null);
    const trigger = useRef(null);
    useEffect(() => {
        if (!open)
            return;
        const dismiss = (event) => {
            if (event.target instanceof Node && !wrapper.current?.contains(event.target))
                setOpen(false);
        };
        document.addEventListener("pointerdown", dismiss);
        return () => document.removeEventListener("pointerdown", dismiss);
    }, [open]);
    const overflowLabels = useMemo(() => (open ? names.slice(-count).map((entry) => (typeof entry === "string" ? entry : entry.name)) : []), [open, names, count]);
    const overflowKeys = useMemo(() => buildStableKeys(overflowLabels, (label) => label), [overflowLabels]);
    const triggerStyle = useMemo(() => ({ ...badgeStyle, cursor: "pointer" }), [badgeStyle]);
    return (_jsxs("span", { ref: wrapper, onBlur: (e) => { if (!e.currentTarget.contains(e.relatedTarget))
            setOpen(false); }, onKeyDown: (e) => {
            if (open && e.key === "Escape") {
                e.stopPropagation();
                trigger.current?.focus();
                setOpen(false);
            }
        }, children: [_jsxs("button", { ref: trigger, type: "button", style: triggerStyle, "data-wf-overflow": "true", "data-wf-overflow-btn": "true", "aria-label": `${count} more members`, "aria-expanded": open, "aria-controls": panelId, onClick: () => setOpen((o) => !o), children: ["+", count] }), _jsx("ul", { id: panelId, hidden: !open, "data-wf-overflow-panel": "true", "aria-label": "More members", tabIndex: open ? 0 : undefined, style: PANEL_STYLE, children: overflowLabels.map((label, idx) => (_jsx("li", { style: { paddingBlock: 2 }, children: label }, overflowKeys[idx]))) })] }));
}
export function createAvatarGroupComponent(pool, AvatarComp, displayName = "AvatarGroup") {
    function AvatarGroup({ names, max = 5, size = 36, overlap, variant, colors, shape = "circle", motion = "hover", background, embedStyles, nonce, interactive = false, onMemberClick, ringColor = "var(--wf-ring, Canvas)", ringWidth = 2, className, style, ...rest }) {
        const config = useWinkfoldConfig();
        const resolvedEmbedStyles = embedStyles ?? config.embedStyles ?? true;
        const resolvedNonce = nonce ?? config.nonce;
        const hydrated = useIsHydrated();
        useDeduplicatedAvatarStyle(interactive && resolvedEmbedStyles === true && hydrated, "wf-group-member", GROUP_MEMBER_STYLES, resolvedNonce);
        const emitInlineGroupStyle = interactive && (resolvedEmbedStyles === "inline" || (resolvedEmbedStyles === true && !hydrated));
        const visible = useMemo(() => names.slice(0, Math.max(1, max)).map((entry) => (typeof entry === "string" ? { name: entry } : entry)), [names, max]);
        const visibleKeys = useMemo(() => buildStableKeys(visible, (item) => `${item.name}:${item.avatar ?? ""}`), [visible]);
        const overflow = Math.max(0, names.length - visible.length);
        const overlapPx = overlap ?? Math.round(size * 0.2);
        const { containerStyle, frameStyle, badgeStyle } = useMemo(() => buildGroupLayout(shape, size, ringWidth, ringColor, style), [shape, size, ringWidth, ringColor, style]);
        void pool;
        return (_jsxs("div", { role: "group", "aria-label": `${names.length} avatars`, className: className, style: containerStyle, "data-wf-group": "true", ...rest, children: [emitInlineGroupStyle && _jsx("style", { nonce: resolvedNonce, children: GROUP_MEMBER_STYLES }), visible.map((item, index) => (_jsx("span", { "data-wf-member": interactive ? "" : undefined, "data-lift": interactive && motion !== "off" ? "" : undefined, style: { position: "relative", flex: "none", marginInlineStart: index ? -overlapPx : 0 }, children: _jsx(AvatarComp, { name: item.name, variant: item.variant ?? variant, avatar: item.avatar, colors: item.colors ?? colors, size: size, shape: shape, motion: motion, background: background, embedStyles: resolvedEmbedStyles, nonce: resolvedNonce, src: item.src, alt: item.alt, interactive: interactive, title: item.title ?? item.name, style: frameStyle, onClick: onMemberClick ? () => onMemberClick(item, index) : undefined }) }, visibleKeys[index]))), overflow > 0 &&
                    (interactive ? (_jsx(OverflowDisclosure, { names: names, count: overflow, badgeStyle: badgeStyle })) : (_jsxs("span", { style: badgeStyle, role: "img", "aria-label": `${overflow} more members`, "data-wf-overflow": "true", children: ["+", overflow] })))] }));
    }
    AvatarGroup.displayName = displayName;
    return AvatarGroup;
}
