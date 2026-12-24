import { PROFILES_BASE_RULES } from "./generated/profile-reactions.js";
import type {
  AvatarId,
  AvatarMotion,
  AvatarPack,
  AvatarShape,
  AvatarVariant,
  CompiledAvatar,
  ProfileReaction,
} from "./generated/types.js";
import {
  normalizeColor,
  pickContrastInk,
  relativeLuminance,
  resolvePalette,
  tintColor,
  type PaletteName,
} from "./palettes.js";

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

export const GROUP_MEMBER_STYLES =
  `[data-wf-member]:focus-within{z-index:1}` +
  `[data-wf-member]>svg:focus-visible{outline:2px solid currentColor;outline-offset:3px}` +
  `@media(hover:hover)and (pointer:fine){[data-wf-member]:hover{z-index:1}}` +
  `@media(hover:hover)and (pointer:fine)and (prefers-reduced-motion:no-preference){[data-wf-member][data-lift]>svg,[data-wf-member][data-lift]>img{transition:translate 160ms cubic-bezier(.23,1,.32,1)}[data-wf-member][data-lift]:hover>svg,[data-wf-member][data-lift]:hover>img{translate:0 -2px}}` +
  `@media(prefers-reduced-motion:no-preference){[data-wf-overflow-panel]{transform-origin:top right;transition:opacity 160ms cubic-bezier(.23,1,.32,1),transform 170ms cubic-bezier(.23,1,.32,1)}@starting-style{[data-wf-overflow-panel]:not([hidden]){opacity:0;transform:translateY(-4px) scale(.96)}}[data-wf-overflow-btn]{transition:transform 160ms cubic-bezier(.23,1,.32,1)}[data-wf-overflow-btn]:active{transform:scale(.97);transition-duration:90ms}}`;

export const REACTION_CYCLE: readonly ProfileReaction[] = ["delight", "curious", "sleepy"];
export const REACTION_DURATIONS_MS: Record<ProfileReaction, number> = {
  delight: 1020,
  curious: 1140,
  sleepy: 1560,
};

export function shapeBorderRadius(shape: AvatarShape, size?: number | string): string {
  if (shape === "square") return "0px";
  if (shape === "squircle") return typeof size === "number" ? `${Math.round(size * 0.24)}px` : "24%";
  return "9999px";
}

export function resolveAltText(alt: string | undefined, title: boolean | string | undefined, fallback: string): string {
  return alt ?? (typeof title === "string" ? title : title === true ? fallback : "");
}

export function applyPointerTracking(el: SVGSVGElement, pack: string, clientX: number, clientY: number): void {
  const box = el.getBoundingClientRect();
  if (box.width <= 0 || box.height <= 0) return;
  const nx = Math.max(-1, Math.min(1, ((clientX - box.left) / box.width - 0.5) * 2));
  const ny = Math.max(-1, Math.min(1, ((clientY - box.top) / box.height - 0.5) * 2));
  if (!el.hasAttribute("data-wf-tracking")) el.setAttribute("data-wf-tracking", "true");
  if (pack === "blocks") {
    el.style.setProperty("--wf-eye-x", `${(nx * 7.5).toFixed(2)}px`);
    el.style.setProperty("--wf-eye-y", `${(ny * 6.5).toFixed(2)}px`);
  } else {
    el.style.setProperty("--wf-shift-x", `${(nx * 2.4).toFixed(2)}px`);
    el.style.setProperty("--wf-shift-y", `${(ny * 2.0).toFixed(2)}px`);
    el.style.setProperty("--wf-tilt", `${(nx * 5.5).toFixed(2)}deg`);
  }
}

export function resetPointerTracking(el: SVGSVGElement, pack: string): void {
  el.removeAttribute("data-wf-tracking");
  if (pack === "blocks") {
    el.style.setProperty("--wf-eye-x", "0px");
    el.style.setProperty("--wf-eye-y", "0px");
  } else {
    el.style.setProperty("--wf-shift-x", "0px");
    el.style.setProperty("--wf-shift-y", "0px");
    el.style.setProperty("--wf-tilt", "0deg");
  }
}

export function hashSeed(input: string): number {
  let hash = 2166136261;
  for (let i = 0; i < input.length; i++) {
    hash ^= input.charCodeAt(i);
    hash = Math.imul(hash, 16777619);
  }
  return hash >>> 0;
}

const SAFE_COLOR_RE = /^(?:#[0-9a-fA-F]{3,8}|(?:rgb|rgba|hsl|hsla|oklch|oklab|lab|lch|color-mix)\([^<>;\"']+\)|[a-zA-Z]{3,24})$/;
const XML_SPECIAL_RE = /[&<>\"']/;
const ID_UNSAFE_RE = /[^a-zA-Z0-9_-]/g;

export function sanitizeCssColor(color: string | undefined): string | undefined {
  if (!color) return undefined;
  const n = normalizeColor(color);
  if (n.length === 7 && n.charCodeAt(0) === 35) {
    let ok = true;
    for (let i = 1; i < 7; i++) {
      const c = n.charCodeAt(i);
      if (!((c >= 48 && c <= 57) || (c >= 65 && c <= 70))) { ok = false; break; }
    }
    if (ok) return n;
  }
  return SAFE_COLOR_RE.test(n) ? n : undefined;
}

export function escapeXml(value: string): string {
  if (!XML_SPECIAL_RE.test(value)) return value;
  return value.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;").replaceAll('"', "&quot;").replaceAll("'", "&#39;");
}

export function resolveShape(shape?: AvatarShape, square?: boolean): AvatarShape {
  return shape ?? (square === true ? "square" : square === false ? "circle" : "auto");
}

interface PoolIndex {
  byId: Map<string, CompiledAvatar>;
  bySlug: Map<string, CompiledAvatar>;
  byVariant: Record<AvatarVariant, readonly CompiledAvatar[]>;
}

const poolIndexCache = new WeakMap<readonly CompiledAvatar[], PoolIndex>();

function getPoolIndex(pool: readonly CompiledAvatar[]): PoolIndex {
  let index = poolIndexCache.get(pool);
  if (index) return index;

  const byId = new Map<string, CompiledAvatar>();
  const bySlug = new Map<string, CompiledAvatar>();
  const buckets: Record<AvatarVariant, CompiledAvatar[]> = { all: [], doodles: [], blocks: [], profiles: [], bloom: [] };

  for (let i = 0; i < pool.length; i++) {
    const entry = pool[i];
    const idLower = entry.id.toLowerCase();
    const slugLower = entry.slug.toLowerCase();
    byId.set(idLower, entry);
    if (!bySlug.has(slugLower)) bySlug.set(slugLower, entry);
    buckets[entry.pack].push(entry);
    if (entry.pack !== "bloom") buckets.all.push(entry);
  }

  index = {
    byId,
    bySlug,
    byVariant: {
      all: buckets.all.length ? buckets.all : pool,
      doodles: buckets.doodles.length ? buckets.doodles : pool,
      blocks: buckets.blocks.length ? buckets.blocks : pool,
      profiles: buckets.profiles.length ? buckets.profiles : pool,
      bloom: buckets.bloom.length ? buckets.bloom : pool,
    },
  };
  poolIndexCache.set(pool, index);
  return index;
}

export function resolveFromPool(
  pool: readonly CompiledAvatar[],
  options: Pick<AvatarBaseOptions, "name" | "variant" | "avatar" | "colors" | "shape" | "square" | "background"> = {}
): ResolvedAvatar {
  if (!pool.length) throw new Error("Winkfold avatar pool is empty.");
  const index = getPoolIndex(pool);
  const seed = options.name?.trim() || "Winkfold";
  const shape = resolveShape(options.shape, options.square);

  let item: CompiledAvatar | undefined;
  if (options.avatar) {
    item = index.byId.get(options.avatar) ?? index.bySlug.get(options.avatar);
    if (!item) {
      const q = options.avatar.trim().toLowerCase();
      item = index.byId.get(q) ?? index.bySlug.get(q);
    }
  }
  if (!item) {
    const list = index.byVariant[options.variant ?? "all"] ?? index.byVariant.all;
    item = list[hashSeed(seed) % list.length] ?? list[0];
  }

  const palette = resolvePalette(options.colors);
  const paletteColor = sanitizeCssColor(palette ? palette[hashSeed(`${seed}::wf-color`) % palette.length] : undefined);
  const backdropColor = sanitizeCssColor(options.background);

  let color = paletteColor ?? item.defaultBg;
  let inkColor = item.defaultInk;
  if (item.pack === "doodles") {
    inkColor = paletteColor ? pickContrastInk(paletteColor, item.defaultInk ?? "#22204F") : (item.defaultInk ?? "#22204F");
  } else if (item.pack === "profiles" && paletteColor) {
    const lum = relativeLuminance(paletteColor);
    color = lum !== null && lum < 0.16 ? tintColor(paletteColor, 0.42) : paletteColor;
  } else if (item.pack === "bloom") {
    inkColor = paletteColor ? pickContrastInk(paletteColor, item.defaultInk) : undefined;
  }

  const viewBox = shape === "auto" ? item.viewBox
    : item.pack === "profiles" ? "8 8 104 104"
    : item.pack === "bloom" ? "10 10 108 108"
    : item.viewBox;

  return { id: item.id, slug: item.slug, pack: item.pack, name: item.name, seed, shape, color, inkColor, backdropColor, viewBox, item };
}

const PACK_BASE_RULES: Record<AvatarPack, string> = {
  doodles: "{R} [data-part]{transform-box:fill-box}",
  bloom: "{R} [data-part]{transform-box:fill-box}",
  blocks: "{R} .m-el{transform-box:fill-box;transform-origin:center}",
  profiles: PROFILES_BASE_RULES,
};

const POP_KEYFRAME_BLOCKS = "@keyframes wf-avatar-pop{0%{transform:scale(1)}35%{transform:scale(1.06,.94)}70%{transform:scale(.98,1.03)}100%{transform:scale(1)}}";
const POP_KEYFRAME_FACE = "@keyframes wf-avatar-pop{0%{transform:scale(1)}35%{transform:scale(1.07,.93)}70%{transform:scale(.97,1.03)}100%{transform:scale(1)}}";

const blocksInteractiveCss = (sel: string) =>
  `${sel}[data-wf-interactive="true"] .pupil-track{transform:translate(var(--wf-eye-x,0px),var(--wf-eye-y,0px));transition:transform 160ms cubic-bezier(.23,1,.32,1)}` +
  `${sel}[data-wf-interactive="true"][data-wf-tracking="true"] .pupil-track{transition:transform 45ms linear}` +
  `${sel}[data-wf-interactive="true"][data-wf-tracking="true"] .pupil-track>*{animation-play-state:paused!important}` +
  `${sel}[data-wf-interactive="true"][data-wf-pop="true"]{animation:wf-avatar-pop 280ms cubic-bezier(.23,1,.32,1)}`;

const faceInteractiveCss = (sel: string) =>
  `${sel}[data-wf-interactive="true"] [data-part="face"]{transform-box:fill-box;transform-origin:center;transform:translate(var(--wf-shift-x,0px),var(--wf-shift-y,0px)) rotate(var(--wf-tilt,0deg));transition:transform 180ms cubic-bezier(.23,1,.32,1)}` +
  `${sel}[data-wf-interactive="true"][data-wf-tracking="true"] [data-part="face"]{transition:transform 55ms linear}` +
  `${sel}[data-wf-interactive="true"][data-wf-pop="true"]{animation:wf-avatar-pop 280ms cubic-bezier(.23,1,.32,1)}`;

const cssCache = new WeakMap<CompiledAvatar, { slots: (string | undefined)[]; profileCss?: string }>();

export function buildAvatarCss(
  item: CompiledAvatar,
  motion: AvatarMotion,
  interactive: boolean,
  reaction: ProfileReaction | null | undefined,
  profileReactionCss?: string
): string {
  const hasReaction = Boolean(reaction);
  const hasProfileCss = Boolean(profileReactionCss);
  const motionCode = motion === "auto" ? 0 : motion === "hover" ? 1 : motion === "always" ? 2 : 3;
  const slot = (motionCode << 3) | (interactive ? 4 : 0) | (hasReaction ? 2 : 0) | (hasProfileCss ? 1 : 0);

  let entry = cssCache.get(item);
  if (entry?.slots[slot] !== undefined && (!hasProfileCss || entry.profileCss === profileReactionCss)) {
    return entry.slots[slot]!;
  }

  const rootSel = `[data-wf-id="${item.id}"]`;
  const parts: string[] = [];

  if (motion !== "off" || interactive || hasReaction) {
    const base = PACK_BASE_RULES[item.pack] + (item.baseRules ?? "");
    if (base) parts.push(base.replaceAll("{R}", rootSel));
  }

  if (motion === "always") {
    parts.push(item.animRules.replaceAll("{S}", `${rootSel}[data-wf-motion="always"]`), item.keyframes);
  } else if (motion === "auto" || motion === "hover") {
    const sel = motion === "auto"
      ? `${rootSel}[data-wf-motion="auto"]`
      : `${rootSel}[data-wf-motion="hover"]:is(:hover,:focus-visible,[data-wf-active="true"])`;
    parts.push(`@media (prefers-reduced-motion:no-preference){${item.animRules.replaceAll("{S}", sel)}${item.keyframes}}`);
  }

  if (interactive) {
    parts.push(`${rootSel}[data-wf-interactive="true"]:focus-visible{outline:2px solid currentColor;outline-offset:3px}`);
    if (item.pack === "blocks") parts.push(blocksInteractiveCss(rootSel) + POP_KEYFRAME_BLOCKS);
    else if (item.pack === "doodles" || item.pack === "bloom") parts.push(faceInteractiveCss(rootSel) + POP_KEYFRAME_FACE);
  }

  if (item.pack === "profiles" && (interactive || hasReaction) && profileReactionCss) {
    parts.push(motion === "always" ? profileReactionCss : `@media (prefers-reduced-motion:no-preference){${profileReactionCss}}`);
  }

  const css = parts.join("");
  if (!entry) { entry = { slots: new Array(32) }; cssCache.set(item, entry); }
  if (hasProfileCss) entry.profileCss = profileReactionCss;
  entry.slots[slot] = css;
  return css;
}

const TOKEN_RE = /__(BLOB|BG|SKIN|INK|RX|CLIP|CLIP_SHAPE|ART_ID|FRAMED_FILL)__/g;
const TOKEN_IDS: Record<string, number> = { BLOB: 0, BG: 1, SKIN: 2, INK: 3, RX: 4, CLIP: 5, CLIP_SHAPE: 6, ART_ID: 7, FRAMED_FILL: 8 };

interface CompiledTemplate { parts: string[]; tokens: number[] }
interface BodyVariants {
  base: CompiledTemplate;
  framedCircle?: CompiledTemplate;
  framedBox?: CompiledTemplate;
  bloomRecolored?: CompiledTemplate;
}

const bodyTemplateCache = new WeakMap<CompiledAvatar, BodyVariants>();
const BLOOM_STOP_RE = /stop-color="(#[\da-f]{6})"(?: stop-opacity="([\d.]+)")?/gi;

function compileTemplate(markup: string): CompiledTemplate {
  const parts: string[] = [];
  const tokens: number[] = [];
  let last = 0;
  TOKEN_RE.lastIndex = 0;
  let m: RegExpExecArray | null;
  while ((m = TOKEN_RE.exec(markup)) !== null) {
    parts.push(markup.slice(last, m.index));
    tokens.push(TOKEN_IDS[m[1]]);
    last = m.index + m[0].length;
  }
  parts.push(markup.slice(last));
  return { parts, tokens };
}

function recolorBloomStops(markup: string): string {
  return markup.replace(BLOOM_STOP_RE, (_, original: string, opacity?: string) => {
    const lightness = relativeLuminance(original) ?? 0.42;
    const stopOpacity = Number(opacity ?? 1) * (0.12 + 0.35 * Math.abs(lightness - 0.42));
    return `stop-color="${lightness >= 0.42 ? "#FFFFFF" : "#000000"}" stop-opacity="${+stopOpacity.toFixed(3)}"`;
  });
}

function getBodyVariants(item: CompiledAvatar): BodyVariants {
  let v = bodyTemplateCache.get(item);
  if (v) return v;
  const base = compileTemplate(item.body);
  let framedCircle: CompiledTemplate | undefined;
  let framedBox: CompiledTemplate | undefined;
  let bloomRecolored: CompiledTemplate | undefined;
  if (item.pack === "profiles" && (item.hideHeadwearOnFramed || item.framedHair)) {
    const circleSrc = item.hideHeadwearOnFramed ? item.body.replace(/<g data-layer="headwear">[\s\S]*?<\/g>/, "") : item.body;
    if (item.hideHeadwearOnFramed) framedCircle = compileTemplate(circleSrc);
    const boxSrc = item.framedHair ? circleSrc.replace(/<g data-layer="hair">[\s\S]*?<\/g>/, `<g data-layer="hair">${item.framedHair}</g>`) : circleSrc;
    framedBox = boxSrc === circleSrc ? framedCircle : compileTemplate(boxSrc);
  } else if (item.pack === "bloom") {
    bloomRecolored = compileTemplate(recolorBloomStops(item.body));
  }
  v = { base, framedCircle, framedBox, bloomRecolored };
  bodyTemplateCache.set(item, v);
  return v;
}

function renderTemplate(tpl: CompiledTemplate, values: readonly string[]): string {
  let out = tpl.parts[0];
  for (let i = 0; i < tpl.tokens.length; i++) out += values[tpl.tokens[i]] + tpl.parts[i + 1];
  return out;
}

export function buildAvatarStylesheet(
  pool: readonly CompiledAvatar[],
  options: AvatarStylesheetOptions = {}
): string {
  const motions = new Set<AvatarMotion>(options.motions ?? ["auto", "hover", "always"]);
  const interactive = options.interactive ?? true;
  const hasAlways = motions.has("always");
  const hasAuto = motions.has("auto");
  const hasHover = motions.has("hover");
  const wantsAnim = hasAlways || hasAuto || hasHover;

  const motionParts: string[] = [];
  if (hasAuto) motionParts.push('[data-wf-motion="auto"]');
  if (hasAlways) motionParts.push('[data-wf-motion="always"]');
  if (hasHover) motionParts.push('[data-wf-motion="hover"]:is(:hover,:focus-visible,[data-wf-active="true"])');
  const motionSel = motionParts.length === 1 ? motionParts[0] : `:is(${motionParts.join(",")})`;

  const parts: string[] = [
    `winkfold-avatar{display:inline-block;line-height:0;vertical-align:middle}winkfold-avatar>svg{display:block}`,
  ];
  const animBlocks: string[] = [];
  const keyframes: string[] = [];
  const packs = new Set<AvatarPack>();

  for (const item of pool) {
    if (!packs.has(item.pack)) {
      const pr = PACK_BASE_RULES[item.pack].replaceAll("{R}", `[data-wf-pack="${item.pack}"]`);
      if (pr) parts.push(pr);
      packs.add(item.pack);
    }
    const rootSel = `[data-wf-id="${item.id}"]`;
    if (item.baseRules) parts.push(item.baseRules.replaceAll("{R}", rootSel));
    if (wantsAnim && item.keyframes) keyframes.push(item.keyframes);
    if (wantsAnim && item.animRules) {
      animBlocks.push(`&${rootSel}{${item.animRules.replaceAll("{S} ", "")}}`);
    }
  }

  if (keyframes.length) parts.push(keyframes.join(""));
  if (animBlocks.length) {
    const nested = `${motionSel}{${animBlocks.join("")}}`;
    parts.push(hasAlways ? nested : `@media (prefers-reduced-motion:no-preference){${nested}}`);
  }

  if (interactive) {
    parts.push(`[data-wf-interactive="true"]{cursor:pointer}[data-wf-interactive="true"]:focus-visible{outline:2px solid currentColor;outline-offset:3px}`);
    parts.push(GROUP_MEMBER_STYLES);
    if (packs.has("blocks")) parts.push(blocksInteractiveCss('[data-wf-pack="blocks"]'));
    if (packs.has("doodles") || packs.has("bloom")) {
      const sel = packs.has("doodles") && packs.has("bloom")
        ? ':is([data-wf-pack="doodles"],[data-wf-pack="bloom"])'
        : packs.has("doodles") ? '[data-wf-pack="doodles"]' : '[data-wf-pack="bloom"]';
      parts.push(faceInteractiveCss(sel));
    }
    if (packs.has("blocks") || packs.has("doodles") || packs.has("bloom")) parts.push(POP_KEYFRAME_BLOCKS);
    if (packs.has("profiles") && options.profileReactionCss) {
      parts.push(
        hasAlways
          ? options.profileReactionCss
          : `@media (prefers-reduced-motion:no-preference){${options.profileReactionCss}}`
      );
    }
  }

  if (hasAlways && (hasAuto || hasHover || (interactive && packs.has("profiles") && options.profileReactionCss))) {
    parts.push(`@media (prefers-reduced-motion:reduce){[data-wf-id]:not([data-wf-motion="always"]) *{animation:none!important}}`);
  }

  return parts.join("");
}

const wrapClip = (id: string, shapeEl: string, inner: string) =>
  `<defs><clipPath id="${id}">${shapeEl}</clipPath></defs><g clip-path="url(#${id})">${inner}</g>`;

export function buildAvatarSvg(
  pool: readonly CompiledAvatar[],
  options: AvatarBaseOptions = {},
  profileReactionCss?: string,
  embedStyles = true
): BuiltAvatarSvg {
  const resolved = resolveFromPool(pool, options);
  const { item, shape, color, inkColor, backdropColor } = resolved;
  const motion: AvatarMotion = options.motion ?? "auto";
  const interactive = Boolean(options.interactive);
  const reaction = item.pack === "profiles" ? (options.reaction ?? null) : null;
  const isBoxFramed = shape === "squircle" || shape === "square";

  const uniqueToken = options.idPrefix
    ? options.idPrefix.replace(ID_UNSAFE_RE, "")
    : `wf-${hashSeed(`${item.id}:${resolved.seed}:${shape}:${color}`).toString(36)}`;
  const frameClipId = `${uniqueToken}-frame`;

  const blobMarkup = item.pack === "doodles" && shape === "auto" && item.blobPath
    ? `<path fill="${color}" d="${item.blobPath}"/>`
    : "";

  let clipShape = item.defaultClip ?? '<circle cx="60" cy="60" r="52"/>';
  if (item.pack === "profiles" && shape !== "auto") {
    if (item.clipTopY !== undefined) {
      if (isBoxFramed) clipShape = `<rect x="8" y="${item.clipTopY}" width="104" height="${+(112 - item.clipTopY).toFixed(2)}"/>`;
    } else if (shape === "squircle") clipShape = '<rect x="8" y="8" width="104" height="104" rx="25"/>';
    else if (shape === "square") clipShape = '<rect x="8" y="8" width="104" height="104"/>';
  } else if (item.pack === "bloom") {
    clipShape = shape === "circle" ? '<circle cx="64" cy="64" r="54"/>'
      : shape === "squircle" ? '<rect x="10" y="10" width="108" height="108" rx="26"/>'
      : shape === "square" ? '<rect x="10" y="10" width="108" height="108"/>'
      : (item.defaultClip ?? '<circle cx="64" cy="64" r="54"/>');
  }

  const variants = getBodyVariants(item);
  const tpl = item.pack === "profiles" && shape !== "auto"
    ? (isBoxFramed ? variants.framedBox ?? variants.base : variants.framedCircle ?? variants.base)
    : item.pack === "bloom" && inkColor && variants.bloomRecolored
      ? variants.bloomRecolored
      : variants.base;

  const body = renderTemplate(tpl, [
    blobMarkup,
    color,
    color,
    inkColor ?? item.defaultInk ?? "#22204F",
    shape === "auto" ? "26" : "0",
    `${uniqueToken}-head`,
    clipShape,
    uniqueToken,
    isBoxFramed && item.framedFill ? item.framedFill : "",
  ]);

  let innerMarkup = body;
  if (item.pack === "doodles") {
    if (shape === "auto") {
      if (backdropColor) innerMarkup = `<circle cx="50" cy="50" r="50" fill="${backdropColor}"/><g transform="translate(7 7) scale(0.86)">${body}</g>`;
    } else {
      const shapeEl = shape === "circle" ? '<circle cx="50" cy="50" r="50"/>' : shape === "squircle" ? '<rect x="0" y="0" width="100" height="100" rx="24"/>' : '<rect x="0" y="0" width="100" height="100"/>';
      innerMarkup = wrapClip(frameClipId, shapeEl, `<rect x="0" y="0" width="100" height="100" fill="${color}"/><g transform="translate(-5 -5) scale(1.1)">${body}</g>`);
    }
  } else if (item.pack === "blocks" && (shape === "circle" || shape === "squircle")) {
    innerMarkup = wrapClip(frameClipId, shape === "circle" ? '<circle cx="100" cy="100" r="100"/>' : '<rect x="0" y="0" width="200" height="200" rx="48"/>', body);
  } else if (item.pack === "profiles") {
    if (shape === "auto") {
      if (backdropColor) innerMarkup = `<circle cx="60" cy="60" r="56" fill="${backdropColor}"/>${body}`;
    } else {
      const shapeEl = shape === "circle" ? '<circle cx="60" cy="60" r="52"/>' : shape === "squircle" ? '<rect x="8" y="8" width="104" height="104" rx="25"/>' : '<rect x="8" y="8" width="104" height="104"/>';
      const fill = backdropColor || item.topFill;
      innerMarkup = wrapClip(frameClipId, shapeEl, `${fill ? `<rect x="8" y="8" width="104" height="104" fill="${fill}"/>` : ""}${body}${item.framedOverlay ?? ""}`);
    }
  } else if (item.pack === "bloom" && backdropColor) {
    innerMarkup = shape === "auto"
      ? `<circle cx="64" cy="64" r="64" fill="${backdropColor}"/>${body}`
      : wrapClip(frameClipId, clipShape, `<rect x="10" y="10" width="108" height="108" fill="${backdropColor}"/>${body}`);
  }

  const dataAttributes: Record<string, string> = {
    "data-wf-id": item.id,
    "data-wf-pack": item.pack,
    "data-wf-motion": motion,
    "data-wf-shape": shape,
    ...(interactive ? { "data-wf-interactive": "true" } : {}),
    ...(reaction ? { "data-pa-reaction": reaction } : {}),
  };

  const titleText = typeof options.title === "string"
    ? options.title.trim() || undefined
    : options.title === true ? options.name?.trim() || item.name : undefined;

  return {
    resolved,
    viewBox: resolved.viewBox,
    rootClass: item.rootClass,
    dataAttributes,
    css: embedStyles ? buildAvatarCss(item, motion, interactive, reaction, profileReactionCss) : "",
    innerMarkup,
    titleText,
  };
}

export function serializeBuiltSvg(built: BuiltAvatarSvg, size: number | string = 40, nonce?: string): string {
  const sizeAttr = typeof size === "number" ? String(size) : escapeXml(String(size));
  const titleAttr = built.titleText ? ` role="img" aria-label="${escapeXml(built.titleText)}"` : ' aria-hidden="true"';
  const classAttr = built.rootClass ? ` class="${built.rootClass}"` : "";
  let dataStr = "";
  for (const [k, v] of Object.entries(built.dataAttributes)) dataStr += ` ${k}="${escapeXml(v)}"`;
  const titleTag = built.titleText ? `<title>${escapeXml(built.titleText)}</title>` : "";
  const nonceAttr = nonce ? ` nonce="${escapeXml(nonce)}"` : "";
  const styleTag = built.css ? `<style${nonceAttr}>${built.css}</style>` : "";
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${built.viewBox}" width="${sizeAttr}" height="${sizeAttr}" fill="none"${titleAttr}${classAttr}${dataStr}>${titleTag}${styleTag}${built.innerMarkup}</svg>`;
}

export function renderSvgFromPool(
  pool: readonly CompiledAvatar[],
  options: RenderAvatarSvgOptions = {},
  profileReactionCss?: string
): string {
  return serializeBuiltSvg(
    buildAvatarSvg(pool, options, profileReactionCss, options.embedStyles ?? true),
    options.size,
    options.nonce
  );
}

export function toSvgDataUri(svgMarkup: string): string {
  return `data:image/svg+xml;utf8,${encodeURIComponent(svgMarkup)}`;
}
