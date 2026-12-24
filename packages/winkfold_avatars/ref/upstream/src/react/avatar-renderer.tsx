"use client";

import {
  forwardRef,
  useCallback,
  useEffect,
  useId,
  useMemo,
  useRef,
  useState,
  type CSSProperties,
  type ImgHTMLAttributes,
  type KeyboardEvent,
  type MouseEvent,
  type MutableRefObject,
  type PointerEvent,
  type Ref,
  type SVGProps,
  type SyntheticEvent,
} from "react";
import type { AvatarPack, CompiledAvatar, ProfileReaction } from "../generated/types.js";
import {
  REACTION_CYCLE,
  REACTION_DURATIONS_MS,
  applyPointerTracking,
  buildAvatarSvg,
  escapeXml,
  resetPointerTracking,
  resolveFromPool,
  resolveShape,
  type AvatarBaseOptions,
} from "../engine.js";
import { useWinkfoldConfig } from "./config.js";
import { BASE_AVATAR_STYLE, buildAvatarImageProps, resolveSvgA11yProps } from "./shared.js";
import { useDeduplicatedAvatarStyle, useIsHydrated } from "./style-registry.js";

export interface AvatarProps
  extends Omit<SVGProps<SVGSVGElement>, "name" | "color" | "children" | "title" | "width" | "height">,
    Omit<AvatarBaseOptions, "idPrefix"> {
  src?: string | null;
  alt?: string;
  imgProps?: Omit<ImgHTMLAttributes<HTMLImageElement>, "src" | "alt" | "width" | "height">;
  onImageError?: (event: SyntheticEvent<HTMLImageElement>) => void;
  onReaction?: (reaction: ProfileReaction) => void;
  embedStyles?: boolean | "inline";
  nonce?: string;
}

function assignRef<T>(ref: Ref<T> | undefined, value: T | null) {
  if (!ref) return;
  if (typeof ref === "function") ref(value);
  else (ref as MutableRefObject<T | null>).current = value;
}

interface InteractionHookOptions {
  svgRef: MutableRefObject<SVGSVGElement | null>;
  pack: AvatarPack | null;
  interactive: boolean;
  isControlledReaction: boolean;
  onReaction?: (reaction: ProfileReaction) => void;
  onPointerEnter?: (event: PointerEvent<SVGSVGElement>) => void;
  onPointerMove?: (event: PointerEvent<SVGSVGElement>) => void;
  onPointerLeave?: (event: PointerEvent<SVGSVGElement>) => void;
  onClick?: (event: MouseEvent<SVGSVGElement>) => void;
  onKeyDown?: (event: KeyboardEvent<SVGSVGElement>) => void;
  onKeyUp?: (event: KeyboardEvent<SVGSVGElement>) => void;
}

function useAvatarInteractions({
  svgRef, pack, interactive, isControlledReaction, onReaction,
  onPointerEnter, onPointerMove, onPointerLeave, onClick, onKeyDown, onKeyUp,
}: InteractionHookOptions) {
  const reactionTimerRef = useRef<number | undefined>(undefined);
  const reactionRafRef = useRef<number | undefined>(undefined);
  const popTimerRef = useRef<number | undefined>(undefined);
  const cycleIndexRef = useRef(0);
  const [localReaction, setLocalReaction] = useState<ProfileReaction | null>(null);

  const tracksPointer = interactive && (pack === "blocks" || pack === "doodles" || pack === "bloom");

  useEffect(() => () => {
    window.clearTimeout(reactionTimerRef.current);
    if (reactionRafRef.current !== undefined) window.cancelAnimationFrame(reactionRafRef.current);
    window.clearTimeout(popTimerRef.current);
  }, []);

  const triggerProfileReaction = useCallback((next: ProfileReaction) => {
    window.clearTimeout(reactionTimerRef.current);
    if (reactionRafRef.current !== undefined) window.cancelAnimationFrame(reactionRafRef.current);
    setLocalReaction(null);
    reactionRafRef.current = window.requestAnimationFrame(() => {
      reactionRafRef.current = undefined;
      setLocalReaction(next);
      onReaction?.(next);
      reactionTimerRef.current = window.setTimeout(() => setLocalReaction(null), REACTION_DURATIONS_MS[next]);
    });
  }, [onReaction]);

  const triggerPop = useCallback(() => {
    const el = svgRef.current;
    if (!el) return;
    window.clearTimeout(popTimerRef.current);
    el.removeAttribute("data-wf-pop");
    void el.getBoundingClientRect();
    el.setAttribute("data-wf-pop", "true");
    popTimerRef.current = window.setTimeout(() => el.removeAttribute("data-wf-pop"), 350);
  }, [svgRef]);

  const handlePointerEnter = useCallback((event: PointerEvent<SVGSVGElement>) => {
    if (interactive && pack === "profiles" && !isControlledReaction && event.pointerType === "mouse" && !localReaction) {
      triggerProfileReaction("delight");
    }
    onPointerEnter?.(event);
  }, [interactive, pack, isControlledReaction, localReaction, triggerProfileReaction, onPointerEnter]);

  const handlePointerMove = useCallback((event: PointerEvent<SVGSVGElement>) => {
    if (tracksPointer && svgRef.current && pack) applyPointerTracking(svgRef.current, pack, event.clientX, event.clientY);
    onPointerMove?.(event);
  }, [tracksPointer, svgRef, pack, onPointerMove]);

  const handlePointerLeave = useCallback((event: PointerEvent<SVGSVGElement>) => {
    if (tracksPointer && svgRef.current && pack) resetPointerTracking(svgRef.current, pack);
    onPointerLeave?.(event);
  }, [tracksPointer, svgRef, pack, onPointerLeave]);

  const handleClick = useCallback((event: MouseEvent<SVGSVGElement>) => {
    if (interactive) {
      if (pack === "profiles" && !isControlledReaction) {
        triggerProfileReaction(REACTION_CYCLE[cycleIndexRef.current++ % REACTION_CYCLE.length]);
      } else if (tracksPointer) {
        triggerPop();
      }
    }
    onClick?.(event);
  }, [interactive, pack, isControlledReaction, tracksPointer, triggerProfileReaction, triggerPop, onClick]);

  const handleKeyDown = useCallback((event: KeyboardEvent<SVGSVGElement>) => {
    if (interactive && (event.key === "Enter" || event.key === " ")) {
      event.preventDefault();
      if (event.key === "Enter" && !event.repeat) {
        event.currentTarget.dispatchEvent(new globalThis.MouseEvent("click", { bubbles: true }));
      }
    }
    onKeyDown?.(event);
  }, [interactive, onKeyDown]);

  const handleKeyUp = useCallback((event: KeyboardEvent<SVGSVGElement>) => {
    if (interactive && event.key === " ") {
      event.preventDefault();
      event.currentTarget.dispatchEvent(new globalThis.MouseEvent("click", { bubbles: true }));
    }
    onKeyUp?.(event);
  }, [interactive, onKeyUp]);

  return {
    localReaction,
    handlers: {
      onPointerEnter: handlePointerEnter,
      onPointerMove: handlePointerMove,
      onPointerLeave: handlePointerLeave,
      onClick: handleClick,
      onKeyDown: handleKeyDown,
      onKeyUp: handleKeyUp,
    },
  };
}

export function createAvatarComponent<P extends AvatarProps = AvatarProps>(
  pool: readonly CompiledAvatar[],
  displayName: string,
  profileReactionCss?: string
) {
  const AvatarComponent = forwardRef<SVGSVGElement, P>(function WinkfoldAvatar(props, forwardedRef) {
    const {
      name, variant, avatar, size = 40, colors, shape, square,
      motion = "auto", interactive = false, reaction, background, title = false,
      embedStyles, nonce, src, alt, imgProps, onImageError, onReaction,
      className, style, onPointerMove, onPointerEnter, onPointerLeave,
      onClick, onKeyDown, onKeyUp, ...svgProps
    } = props as AvatarProps;

    const config = useWinkfoldConfig();
    const resolvedEmbedStyles = embedStyles ?? config.embedStyles ?? true;
    const resolvedNonce = nonce ?? config.nonce;

    const reactId = useId();
    const isHydrated = useIsHydrated();
    const svgRef = useRef<SVGSVGElement | null>(null);
    const [failedSrc, setFailedSrc] = useState<string | null>(null);

    const showImage = Boolean(src) && failedSrc !== src;
    const isControlledReaction = reaction !== undefined;
    const wantsCss = resolvedEmbedStyles !== false;

    const built = useMemo(
      () =>
        showImage
          ? null
          : buildAvatarSvg(
              pool,
              {
                name, variant, avatar, size, colors, shape, square, motion, interactive,
                reaction: interactive || Boolean(reaction) ? "delight" : null,
                background, title, idPrefix: `wf${reactId}`,
              },
              profileReactionCss,
              wantsCss
            ),
      [showImage, name, variant, avatar, size, colors, shape, square, motion, interactive, reaction, background, title, wantsCss, reactId]
    );

    const pack = built?.resolved.pack ?? null;
    const { localReaction, handlers } = useAvatarInteractions({
      svgRef, pack, interactive, isControlledReaction, onReaction,
      onPointerEnter, onPointerMove, onPointerLeave, onClick, onKeyDown, onKeyUp,
    });

    const activeReaction = isControlledReaction ? reaction : localReaction;
    const styleKey = built ? `${built.resolved.id}|${motion}|${Number(interactive)}|${Number(interactive || Boolean(activeReaction))}` : "";
    const css = built?.css ?? "";
    useDeduplicatedAvatarStyle(!showImage && resolvedEmbedStyles === true && isHydrated && Boolean(css), styleKey, css, resolvedNonce);

    const inlineCss = resolvedEmbedStyles === "inline" || (resolvedEmbedStyles === true && !isHydrated) ? css : "";
    const innerHtml = useMemo(() => {
      if (!built) return undefined;
      const titleTag = built.titleText ? `<title>${escapeXml(built.titleText)}</title>` : "";
      const nonceAttr = resolvedNonce ? ` nonce="${escapeXml(resolvedNonce)}"` : "";
      const styleTag = inlineCss ? `<style${nonceAttr}>${inlineCss}</style>` : "";
      return { __html: `${titleTag}${styleTag}${built.innerMarkup}` };
    }, [built, inlineCss, resolvedNonce]);

    const handleRef = useCallback((node: SVGSVGElement | null) => {
      svgRef.current = node;
      assignRef(forwardedRef, node);
    }, [forwardedRef]);

    const handleImgError = useCallback((event: SyntheticEvent<HTMLImageElement>) => {
      if (src) setFailedSrc(src);
      imgProps?.onError?.(event);
      onImageError?.(event);
    }, [src, imgProps, onImageError]);

    if (showImage && src) {
      const fallbackAlt = name?.trim() || (alt === undefined && title === true ? resolveFromPool(pool, { name, variant, avatar }).name : "Avatar");
      const imageProps = buildAvatarImageProps({
        src, alt, title, fallbackAlt, size,
        resolvedShape: resolveShape(shape, square),
        interactive, className, style, imgProps,
      });
      return (
        /* eslint-disable-next-line @next/next/no-img-element */
        <img {...imageProps} alt={imageProps.alt ?? ""} onError={handleImgError} />
      );
    }

    if (!built) return null;
    const a11yProps = resolveSvgA11yProps(svgProps, built.titleText, built.resolved.name, interactive);
    const mergedClass = [built.rootClass, className].filter(Boolean).join(" ") || undefined;
    const mergedStyle: CSSProperties = { ...BASE_AVATAR_STYLE, cursor: interactive ? "pointer" : undefined, ...style };
    return (
      <svg
        ref={handleRef}
        xmlns="http://www.w3.org/2000/svg"
        viewBox={built.viewBox}
        width={size}
        height={size}
        fill="none"
        {...built.dataAttributes}
        data-wf-motion={motion}
        data-pa-reaction={pack === "profiles" && activeReaction ? activeReaction : undefined}
        {...svgProps}
        {...a11yProps}
        className={mergedClass}
        style={mergedStyle}
        {...handlers}
        dangerouslySetInnerHTML={innerHtml}
      />
    );
  });

  AvatarComponent.displayName = displayName;
  return AvatarComponent;
}
