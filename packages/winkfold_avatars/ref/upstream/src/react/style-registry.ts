"use client";

import { useEffect, useLayoutEffect, useSyncExternalStore } from "react";

const STYLE_ELEMENT_ID = "winkfold-avatar-styles";
const injectedKeys = new Set<string>();
let sharedStyleEl: HTMLStyleElement | null = null;

const emptySubscribe = () => () => {};
const useIsomorphicLayoutEffect = typeof window !== "undefined" ? useLayoutEffect : useEffect;

export function useIsHydrated(): boolean {
  return useSyncExternalStore(emptySubscribe, () => true, () => false);
}

export function ensureAvatarStyleRule(key: string, css: string, nonce?: string): void {
  if (!css || typeof document === "undefined" || injectedKeys.has(key)) return;
  let el = sharedStyleEl?.isConnected ? sharedStyleEl : (document.getElementById(STYLE_ELEMENT_ID) as HTMLStyleElement | null);
  if (!el || el.tagName !== "STYLE") {
    el = document.createElement("style");
    el.id = STYLE_ELEMENT_ID;
    el.setAttribute("data-wf-sheet", "true");
    if (nonce) el.nonce = nonce;
    document.head.appendChild(el);
  } else if (nonce && !el.nonce) {
    el.nonce = nonce;
  }
  sharedStyleEl = el;
  injectedKeys.add(key);
  el.appendChild(document.createTextNode(css));
}

export function useDeduplicatedAvatarStyle(enabled: boolean, key: string, css: string, nonce?: string): void {
  useIsomorphicLayoutEffect(() => {
    if (enabled && css) ensureAvatarStyleRule(key, css, nonce);
  }, [enabled, key, css, nonce]);
}
