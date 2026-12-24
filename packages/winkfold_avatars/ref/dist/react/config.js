"use client";
import { jsx as _jsx } from "react/jsx-runtime";
import { createContext, useContext, useMemo } from "react";
const WinkfoldConfigContext = createContext({});
export function WinkfoldProvider({ embedStyles, nonce, children }) {
    const parent = useContext(WinkfoldConfigContext);
    const resolvedEmbedStyles = embedStyles ?? parent.embedStyles;
    const resolvedNonce = nonce ?? parent.nonce;
    const value = useMemo(() => ({ embedStyles: resolvedEmbedStyles, nonce: resolvedNonce }), [resolvedEmbedStyles, resolvedNonce]);
    return _jsx(WinkfoldConfigContext.Provider, { value: value, children: children });
}
export function useWinkfoldConfig() {
    return useContext(WinkfoldConfigContext);
}
