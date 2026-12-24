export declare const PALETTES: {
    readonly sunny: readonly ["#F2B562", "#EE774D", "#F4D35E", "#F7A072", "#E88D67", "#E6B89C"];
    readonly vivid: readonly ["#108DFB", "#743FE5", "#00D85A", "#FF6A00", "#FA167F", "#F5B700", "#00C2D1"];
    readonly pastel: readonly ["#FFD6A5", "#CAFFBF", "#9BF6FF", "#BDB2FF", "#FFC6FF", "#FDFFB6", "#FFADAD"];
    readonly editorial: readonly ["#E6CCB2", "#DDB892", "#B08968", "#A3B18A", "#93A8AC", "#D4A373", "#CB997E"];
    readonly ocean: readonly ["#0077B6", "#00B4D8", "#48CAE4", "#90E0EF", "#023E8A", "#2EC4B6"];
    readonly candy: readonly ["#FF5D8F", "#FF97B7", "#A06CD5", "#62B6CB", "#F9C74F", "#F9844A"];
    readonly earth: readonly ["#DDA15E", "#BC6C25", "#606C38", "#A3B18A", "#C9ADA7", "#9A8C98"];
    readonly mono: readonly ["#18181B", "#3F3F46", "#71717A", "#A1A1AA", "#D4D4D8", "#F4F4F5"];
    readonly boring: readonly ["#92A1C6", "#146A7C", "#F0AB3D", "#C271B4", "#C20D90"];
};
export type PaletteName = keyof typeof PALETTES;
export declare const PROFILE_SOFT_BACKDROPS: readonly ["#F4EFE6", "#EAF1F7", "#F4ECF0", "#EAF3ED", "#F5EFE7", "#ECEEF6"];
export declare function normalizeColor(raw: string): string;
export declare function parseHexRgb(color: string): [number, number, number] | null;
export declare function relativeLuminance(color: string): number | null;
export declare function pickContrastInk(bgColor: string, darkInk?: string, lightInk?: string): string;
export declare function tintColor(color: string, whiteRatio?: number): string;
export declare function resolvePalette(colors?: readonly string[] | PaletteName): readonly string[] | undefined;
//# sourceMappingURL=palettes.d.ts.map