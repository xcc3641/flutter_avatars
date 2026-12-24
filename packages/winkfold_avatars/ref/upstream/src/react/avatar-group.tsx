"use client";

import { useEffect, useId, useMemo, useRef, useState, type CSSProperties } from "react";
import { GROUP_MEMBER_STYLES } from "../engine.js";
import type { CompiledAvatar } from "../generated/types.js";
import type { createAvatarComponent } from "./avatar-renderer.js";
import { useWinkfoldConfig } from "./config.js";
import { buildGroupLayout, buildStableKeys } from "./shared.js";
import type { StaticAvatarGroupItem, StaticAvatarGroupProps } from "./static-avatar.js";
import { useDeduplicatedAvatarStyle, useIsHydrated } from "./style-registry.js";

export type AvatarGroupItem = StaticAvatarGroupItem;

export interface AvatarGroupProps extends Omit<StaticAvatarGroupProps, "embedStyles"> {
  embedStyles?: boolean | "inline";
  interactive?: boolean;
  onMemberClick?: (item: AvatarGroupItem, index: number) => void;
}


const PANEL_STYLE: CSSProperties = {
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

function OverflowDisclosure({
  names,
  count,
  badgeStyle,
}: {
  names: AvatarGroupProps["names"];
  count: number;
  badgeStyle: CSSProperties;
}) {
  const [open, setOpen] = useState(false);
  const panelId = useId();
  const wrapper = useRef<HTMLSpanElement>(null);
  const trigger = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!open) return;
    const dismiss = (event: PointerEvent) => {
      if (event.target instanceof Node && !wrapper.current?.contains(event.target)) setOpen(false);
    };
    document.addEventListener("pointerdown", dismiss);
    return () => document.removeEventListener("pointerdown", dismiss);
  }, [open]);

  const overflowLabels = useMemo(
    () => (open ? names.slice(-count).map((entry) => (typeof entry === "string" ? entry : entry.name)) : []),
    [open, names, count]
  );
  const overflowKeys = useMemo(() => buildStableKeys(overflowLabels, (label) => label), [overflowLabels]);
  const triggerStyle = useMemo<CSSProperties>(() => ({ ...badgeStyle, cursor: "pointer" }), [badgeStyle]);

  return (
    <span
      ref={wrapper}
      onBlur={(e) => { if (!e.currentTarget.contains(e.relatedTarget)) setOpen(false); }}
      onKeyDown={(e) => {
        if (open && e.key === "Escape") {
          e.stopPropagation();
          trigger.current?.focus();
          setOpen(false);
        }
      }}
    >
      <button
        ref={trigger}
        type="button"
        style={triggerStyle}
        data-wf-overflow="true"
        data-wf-overflow-btn="true"
        aria-label={`${count} more members`}
        aria-expanded={open}
        aria-controls={panelId}
        onClick={() => setOpen((o) => !o)}
      >
        +{count}
      </button>
      <ul id={panelId} hidden={!open} data-wf-overflow-panel="true" aria-label="More members" tabIndex={open ? 0 : undefined} style={PANEL_STYLE}>
        {overflowLabels.map((label, idx) => (
          <li key={overflowKeys[idx]} style={{ paddingBlock: 2 }}>
            {label}
          </li>
        ))}
      </ul>
    </span>
  );
}

export function createAvatarGroupComponent<P extends AvatarGroupProps = AvatarGroupProps>(
  pool: readonly CompiledAvatar[],
  AvatarComp: ReturnType<typeof createAvatarComponent>,
  displayName = "AvatarGroup"
) {
  function AvatarGroup({
    names, max = 5, size = 36, overlap, variant, colors, shape = "circle",
    motion = "hover", background, embedStyles, nonce, interactive = false,
    onMemberClick, ringColor = "var(--wf-ring, Canvas)", ringWidth = 2,
    className, style, ...rest
  }: P) {
    const config = useWinkfoldConfig();
    const resolvedEmbedStyles = embedStyles ?? config.embedStyles ?? true;
    const resolvedNonce = nonce ?? config.nonce;
    const hydrated = useIsHydrated();
    useDeduplicatedAvatarStyle(
      interactive && resolvedEmbedStyles === true && hydrated,
      "wf-group-member",
      GROUP_MEMBER_STYLES,
      resolvedNonce
    );
    const emitInlineGroupStyle = interactive && (resolvedEmbedStyles === "inline" || (resolvedEmbedStyles === true && !hydrated));
    const visible = useMemo(
      () => names.slice(0, Math.max(1, max)).map((entry) => (typeof entry === "string" ? { name: entry } : entry)),
      [names, max]
    );
    const visibleKeys = useMemo(
      () => buildStableKeys(visible, (item) => `${item.name}:${item.avatar ?? ""}`),
      [visible]
    );
    const overflow = Math.max(0, names.length - visible.length);
    const overlapPx = overlap ?? Math.round(size * 0.2);
    const { containerStyle, frameStyle, badgeStyle } = useMemo(
      () => buildGroupLayout(shape, size, ringWidth, ringColor, style),
      [shape, size, ringWidth, ringColor, style]
    );
    void pool;

    return (
      <div role="group" aria-label={`${names.length} avatars`} className={className} style={containerStyle} data-wf-group="true" {...rest}>
        {emitInlineGroupStyle && <style nonce={resolvedNonce}>{GROUP_MEMBER_STYLES}</style>}
        {visible.map((item, index) => (
          <span
            key={visibleKeys[index]}
            data-wf-member={interactive ? "" : undefined}
            data-lift={interactive && motion !== "off" ? "" : undefined}
            style={{ position: "relative", flex: "none", marginInlineStart: index ? -overlapPx : 0 }}
          >
            <AvatarComp
              name={item.name}
              variant={item.variant ?? variant}
              avatar={item.avatar}
              colors={item.colors ?? colors}
              size={size}
              shape={shape}
              motion={motion}
              background={background}
              embedStyles={resolvedEmbedStyles}
              nonce={resolvedNonce}
              src={item.src}
              alt={item.alt}
              interactive={interactive}
              title={item.title ?? item.name}
              style={frameStyle}
              onClick={onMemberClick ? () => onMemberClick(item, index) : undefined}
            />
          </span>
        ))}
        {overflow > 0 &&
          (interactive ? (
            <OverflowDisclosure names={names} count={overflow} badgeStyle={badgeStyle} />
          ) : (
            <span style={badgeStyle} role="img" aria-label={`${overflow} more members`} data-wf-overflow="true">+{overflow}</span>
          ))}
      </div>
    );
  }

  AvatarGroup.displayName = displayName;
  return AvatarGroup;
}
