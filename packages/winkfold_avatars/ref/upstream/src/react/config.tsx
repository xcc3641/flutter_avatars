"use client";

import { createContext, useContext, useMemo, type ReactNode } from "react";

export interface WinkfoldConfig {
  readonly embedStyles?: boolean | "inline";
  readonly nonce?: string;
}

export interface WinkfoldProviderProps extends WinkfoldConfig {
  children: ReactNode;
}

const WinkfoldConfigContext = createContext<WinkfoldConfig>({});

export function WinkfoldProvider({ embedStyles, nonce, children }: WinkfoldProviderProps) {
  const parent = useContext(WinkfoldConfigContext);
  const resolvedEmbedStyles = embedStyles ?? parent.embedStyles;
  const resolvedNonce = nonce ?? parent.nonce;
  const value = useMemo<WinkfoldConfig>(
    () => ({ embedStyles: resolvedEmbedStyles, nonce: resolvedNonce }),
    [resolvedEmbedStyles, resolvedNonce]
  );
  return <WinkfoldConfigContext.Provider value={value}>{children}</WinkfoldConfigContext.Provider>;
}

export function useWinkfoldConfig(): WinkfoldConfig {
  return useContext(WinkfoldConfigContext);
}
