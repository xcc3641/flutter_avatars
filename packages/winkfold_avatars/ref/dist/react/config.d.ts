import { type ReactNode } from "react";
export interface WinkfoldConfig {
    readonly embedStyles?: boolean | "inline";
    readonly nonce?: string;
}
export interface WinkfoldProviderProps extends WinkfoldConfig {
    children: ReactNode;
}
export declare function WinkfoldProvider({ embedStyles, nonce, children }: WinkfoldProviderProps): import("react").JSX.Element;
export declare function useWinkfoldConfig(): WinkfoldConfig;
//# sourceMappingURL=config.d.ts.map