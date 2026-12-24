var __classPrivateFieldGet = (this && this.__classPrivateFieldGet) || function (receiver, state, kind, f) {
    if (kind === "a" && !f) throw new TypeError("Private accessor was defined without a getter");
    if (typeof state === "function" ? receiver !== state || !f : !state.has(receiver)) throw new TypeError("Cannot read private member from an object whose class did not declare it");
    return kind === "m" ? f : kind === "a" ? f.call(receiver) : f ? f.value : state.get(receiver);
};
var __classPrivateFieldSet = (this && this.__classPrivateFieldSet) || function (receiver, state, value, kind, f) {
    if (kind === "m") throw new TypeError("Private method is not writable");
    if (kind === "a" && !f) throw new TypeError("Private accessor was defined without a setter");
    if (typeof state === "function" ? receiver !== state || !f : !state.has(receiver)) throw new TypeError("Cannot write private member to an object whose class did not declare it");
    return (kind === "a" ? f.call(receiver, value) : f ? f.value = value : state.set(receiver, value)), value;
};
var _WinkfoldAvatarElement_instances, _WinkfoldAvatarElement_shadow, _WinkfoldAvatarElement_cleanup, _WinkfoldAvatarElement_token, _WinkfoldAvatarElement_readOptions, _WinkfoldAvatarElement_render;
import { ALL_AVATARS, PROFILES_REACTION_CSS } from "./generated/index.js";
import { REACTION_CYCLE, REACTION_DURATIONS_MS, applyPointerTracking, buildAvatarSvg, escapeXml, resetPointerTracking, resolveAltText, resolveShape, shapeBorderRadius, } from "./engine.js";
import { PALETTES } from "./palettes.js";
const VALID_VARIANTS = new Set(["all", "doodles", "blocks", "profiles", "bloom"]);
const VALID_SHAPES = new Set(["auto", "circle", "squircle", "square"]);
const VALID_MOTIONS = new Set(["auto", "hover", "always", "off"]);
const VALID_REACTIONS = new Set(["delight", "curious", "sleepy"]);
const parseEnum = (val, set) => {
    const n = val?.trim().toLowerCase();
    return n && set.has(n) ? n : undefined;
};
function parseBoolAttr(value) {
    if (value === null)
        return undefined;
    const n = value.trim().toLowerCase();
    return n === "" || n === "true" || n === "1" ? true : n === "false" || n === "0" ? false : undefined;
}
function parseSizeAttr(value) {
    const t = value?.trim();
    if (!t)
        return 40;
    const n = Number(t);
    return Number.isFinite(n) ? n : t;
}
function parseColorsAttr(value) {
    const t = value?.trim();
    if (!t)
        return undefined;
    if (Object.prototype.hasOwnProperty.call(PALETTES, t))
        return t;
    const list = t.split(",").map((p) => p.trim()).filter(Boolean);
    return list.length ? list : undefined;
}
function attachAvatarInteractions(svg, pack, interactive, isControlledReaction, onReaction) {
    if (!interactive)
        return () => { };
    const tracks = pack === "blocks" || pack === "doodles" || pack === "bloom";
    let reactionTimer;
    let reactionRaf;
    let popTimer;
    let cycleIndex = 0;
    let localReaction = null;
    const triggerReaction = (next) => {
        window.clearTimeout(reactionTimer);
        if (reactionRaf !== undefined)
            window.cancelAnimationFrame(reactionRaf);
        localReaction = null;
        svg.removeAttribute("data-pa-reaction");
        reactionRaf = window.requestAnimationFrame(() => {
            reactionRaf = undefined;
            localReaction = next;
            svg.setAttribute("data-pa-reaction", next);
            onReaction?.(next);
            reactionTimer = window.setTimeout(() => {
                localReaction = null;
                if (!isControlledReaction)
                    svg.removeAttribute("data-pa-reaction");
            }, REACTION_DURATIONS_MS[next]);
        });
    };
    const triggerPop = () => {
        window.clearTimeout(popTimer);
        svg.removeAttribute("data-wf-pop");
        void svg.getBoundingClientRect();
        svg.setAttribute("data-wf-pop", "true");
        popTimer = window.setTimeout(() => svg.removeAttribute("data-wf-pop"), 350);
    };
    const onPointerEnter = (e) => {
        if (pack === "profiles" && !isControlledReaction && e.pointerType === "mouse" && !localReaction) {
            triggerReaction("delight");
        }
    };
    const onPointerMove = (e) => {
        if (tracks)
            applyPointerTracking(svg, pack, e.clientX, e.clientY);
    };
    const onPointerLeave = () => {
        if (tracks)
            resetPointerTracking(svg, pack);
    };
    const onClick = () => {
        if (pack === "profiles" && !isControlledReaction) {
            triggerReaction(REACTION_CYCLE[cycleIndex++ % REACTION_CYCLE.length]);
        }
        else if (tracks)
            triggerPop();
    };
    const onKeyDown = (e) => {
        if (e.key !== "Enter" && e.key !== " ")
            return;
        e.preventDefault();
        if (e.key === "Enter" && !e.repeat)
            onClick();
    };
    const onKeyUp = (e) => {
        if (e.key === " ") {
            e.preventDefault();
            onClick();
        }
    };
    svg.addEventListener("pointerenter", onPointerEnter);
    svg.addEventListener("pointermove", onPointerMove);
    svg.addEventListener("pointerleave", onPointerLeave);
    svg.addEventListener("click", onClick);
    svg.addEventListener("keydown", onKeyDown);
    svg.addEventListener("keyup", onKeyUp);
    return () => {
        window.clearTimeout(reactionTimer);
        if (reactionRaf !== undefined)
            window.cancelAnimationFrame(reactionRaf);
        window.clearTimeout(popTimer);
        svg.removeEventListener("pointerenter", onPointerEnter);
        svg.removeEventListener("pointermove", onPointerMove);
        svg.removeEventListener("pointerleave", onPointerLeave);
        svg.removeEventListener("click", onClick);
        svg.removeEventListener("keydown", onKeyDown);
        svg.removeEventListener("keyup", onKeyUp);
    };
}
let webInstanceCounter = 0;
const isShadowRoot = (node) => typeof ShadowRoot !== "undefined" && node instanceof ShadowRoot;
function renderIntoContainer(root, options, instanceToken, onReaction) {
    const size = options.size ?? 40;
    const interactive = Boolean(options.interactive);
    const resolvedShape = resolveShape(options.shape, options.square);
    const sizeCss = typeof size === "number" ? `${size}px` : size;
    const embedStyles = options.embedStyles ?? true;
    const nonceAttr = options.nonce ? ` nonce="${escapeXml(options.nonce)}"` : "";
    const renderSvg = () => {
        const motion = options.motion ?? "auto";
        const built = buildAvatarSvg(ALL_AVATARS, { ...options, size, motion, interactive, reaction: interactive || options.reaction ? (options.reaction ?? "delight") : null, idPrefix: instanceToken }, PROFILES_REACTION_CSS, embedStyles);
        const attrs = Object.entries({
            ...built.dataAttributes,
            "data-wf-motion": motion,
            ...(built.resolved.pack === "profiles" && options.reaction ? { "data-pa-reaction": options.reaction } : {}),
        }).map(([k, v]) => `${k}="${escapeXml(v)}"`).join(" ");
        const titleTag = built.titleText ? `<title>${escapeXml(built.titleText)}</title>` : "";
        const styleTag = built.css ? `<style${nonceAttr}>${built.css}</style>` : "";
        const a11yAttrs = interactive
            ? `role="button" tabindex="0" aria-label="${escapeXml(built.titleText || built.resolved.name)}"`
            : built.titleText ? `role="img" aria-label="${escapeXml(built.titleText)}"` : 'aria-hidden="true"';
        const hostCss = isShadowRoot(root) && embedStyles
            ? `<style${nonceAttr}>:host{display:inline-block;line-height:0;vertical-align:middle}svg{display:block;width:${sizeCss};height:${sizeCss};${interactive ? "cursor:pointer;" : ""}}</style>`
            : "";
        root.innerHTML = `${hostCss}<svg xmlns="http://www.w3.org/2000/svg" viewBox="${built.viewBox}" width="${escapeXml(String(size))}" height="${escapeXml(String(size))}" fill="none" ${built.rootClass ? `class="${escapeXml(built.rootClass)}"` : ""} ${a11yAttrs} ${attrs}>${titleTag}${styleTag}${built.innerMarkup}</svg>`;
        const svg = root.querySelector("svg");
        return svg ? attachAvatarInteractions(svg, built.resolved.pack, interactive, Boolean(options.reaction), onReaction) : () => { };
    };
    if (options.src) {
        let cleanupFallback = () => { };
        const img = document.createElement("img");
        img.src = options.src;
        img.alt = resolveAltText(options.alt, options.title, options.name?.trim() || "Avatar");
        if (typeof size === "number") {
            img.width = size;
            img.height = size;
        }
        img.setAttribute("data-wf-image", "true");
        img.setAttribute("data-wf-shape", resolvedShape);
        Object.assign(img.style, {
            display: "block", width: sizeCss, height: sizeCss, objectFit: "cover",
            borderRadius: shapeBorderRadius(resolvedShape, size),
            cursor: interactive ? "pointer" : "",
        });
        const onError = () => { cleanupFallback = renderSvg(); };
        img.addEventListener("error", onError, { once: true });
        root.innerHTML = "";
        if (isShadowRoot(root) && embedStyles) {
            const style = document.createElement("style");
            if (options.nonce)
                style.nonce = options.nonce;
            style.textContent = ":host{display:inline-block;line-height:0;vertical-align:middle}";
            root.appendChild(style);
        }
        root.appendChild(img);
        return () => { img.removeEventListener("error", onError); cleanupFallback(); };
    }
    return renderSvg();
}
const BaseHTMLElement = typeof HTMLElement !== "undefined" ? HTMLElement : class {
};
export class WinkfoldAvatarElement extends BaseHTMLElement {
    constructor() {
        super(...arguments);
        _WinkfoldAvatarElement_instances.add(this);
        _WinkfoldAvatarElement_shadow.set(this, null);
        _WinkfoldAvatarElement_cleanup.set(this, null);
        _WinkfoldAvatarElement_token.set(this, `wfw${++webInstanceCounter}`);
    }
    connectedCallback() {
        __classPrivateFieldGet(this, _WinkfoldAvatarElement_instances, "m", _WinkfoldAvatarElement_render).call(this);
    }
    disconnectedCallback() { __classPrivateFieldGet(this, _WinkfoldAvatarElement_cleanup, "f")?.call(this); __classPrivateFieldSet(this, _WinkfoldAvatarElement_cleanup, null, "f"); }
    attributeChangedCallback() { if (this.isConnected)
        __classPrivateFieldGet(this, _WinkfoldAvatarElement_instances, "m", _WinkfoldAvatarElement_render).call(this); }
}
_WinkfoldAvatarElement_shadow = new WeakMap(), _WinkfoldAvatarElement_cleanup = new WeakMap(), _WinkfoldAvatarElement_token = new WeakMap(), _WinkfoldAvatarElement_instances = new WeakSet(), _WinkfoldAvatarElement_readOptions = function _WinkfoldAvatarElement_readOptions() {
    const rawTitle = this.getAttribute("title");
    return {
        name: this.getAttribute("name") ?? undefined,
        variant: parseEnum(this.getAttribute("variant"), VALID_VARIANTS),
        avatar: this.getAttribute("avatar") ?? undefined,
        size: parseSizeAttr(this.getAttribute("size")),
        colors: parseColorsAttr(this.getAttribute("colors")),
        shape: parseEnum(this.getAttribute("shape"), VALID_SHAPES),
        square: parseBoolAttr(this.getAttribute("square")),
        motion: parseEnum(this.getAttribute("motion"), VALID_MOTIONS) ?? "auto",
        interactive: parseBoolAttr(this.getAttribute("interactive")) ?? false,
        reaction: parseEnum(this.getAttribute("reaction"), VALID_REACTIONS) ?? null,
        background: this.getAttribute("background") ?? undefined,
        title: rawTitle === null || rawTitle === "false" ? false : rawTitle === "" || rawTitle === "true" ? true : rawTitle,
        src: this.getAttribute("src") ?? undefined,
        alt: this.getAttribute("alt") ?? undefined,
        embedStyles: parseBoolAttr(this.getAttribute("embed-styles")),
        nonce: (this.nonce || this.getAttribute("nonce")) || undefined,
    };
}, _WinkfoldAvatarElement_render = function _WinkfoldAvatarElement_render() {
    const options = __classPrivateFieldGet(this, _WinkfoldAvatarElement_instances, "m", _WinkfoldAvatarElement_readOptions).call(this);
    const embedStyles = options.embedStyles ?? true;
    if (embedStyles) {
        if (!__classPrivateFieldGet(this, _WinkfoldAvatarElement_shadow, "f") && typeof this.attachShadow === "function") {
            __classPrivateFieldSet(this, _WinkfoldAvatarElement_shadow, this.attachShadow({ mode: "open" }), "f");
        }
        if (!__classPrivateFieldGet(this, _WinkfoldAvatarElement_shadow, "f"))
            return;
        if (this.innerHTML)
            this.innerHTML = "";
    }
    else if (__classPrivateFieldGet(this, _WinkfoldAvatarElement_shadow, "f")) {
        __classPrivateFieldGet(this, _WinkfoldAvatarElement_shadow, "f").innerHTML = "<slot></slot>";
    }
    __classPrivateFieldGet(this, _WinkfoldAvatarElement_cleanup, "f")?.call(this);
    __classPrivateFieldSet(this, _WinkfoldAvatarElement_cleanup, renderIntoContainer(embedStyles ? __classPrivateFieldGet(this, _WinkfoldAvatarElement_shadow, "f") : this, options, __classPrivateFieldGet(this, _WinkfoldAvatarElement_token, "f"), (reaction) => {
        this.dispatchEvent(new CustomEvent("wf-reaction", { detail: { reaction }, bubbles: true, composed: true }));
    }), "f");
};
WinkfoldAvatarElement.observedAttributes = [
    "name", "variant", "avatar", "size", "colors", "shape", "square",
    "motion", "interactive", "reaction", "background", "title", "src", "alt",
    "embed-styles", "nonce",
];
export function defineWinkfoldAvatar(tagName = "winkfold-avatar") {
    if (typeof customElements !== "undefined" && !customElements.get(tagName)) {
        customElements.define(tagName, WinkfoldAvatarElement);
    }
}
export function mountAvatar(target, initialOptions = {}) {
    const token = `wfm${++webInstanceCounter}`;
    let current = { ...initialOptions };
    let cleanup = renderIntoContainer(target, current, token, current.onReaction);
    return {
        update(next) {
            cleanup();
            current = { ...current, ...next };
            cleanup = renderIntoContainer(target, current, token, current.onReaction);
        },
        destroy() { cleanup(); target.innerHTML = ""; },
    };
}
export { PALETTES };
