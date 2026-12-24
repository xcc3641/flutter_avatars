export const PALETTES = {
  sunny: ["#F2B562", "#EE774D", "#F4D35E", "#F7A072", "#E88D67", "#E6B89C"],
  vivid: ["#108DFB", "#743FE5", "#00D85A", "#FF6A00", "#FA167F", "#F5B700", "#00C2D1"],
  pastel: ["#FFD6A5", "#CAFFBF", "#9BF6FF", "#BDB2FF", "#FFC6FF", "#FDFFB6", "#FFADAD"],
  editorial: ["#E6CCB2", "#DDB892", "#B08968", "#A3B18A", "#93A8AC", "#D4A373", "#CB997E"],
  ocean: ["#0077B6", "#00B4D8", "#48CAE4", "#90E0EF", "#023E8A", "#2EC4B6"],
  candy: ["#FF5D8F", "#FF97B7", "#A06CD5", "#62B6CB", "#F9C74F", "#F9844A"],
  earth: ["#DDA15E", "#BC6C25", "#606C38", "#A3B18A", "#C9ADA7", "#9A8C98"],
  mono: ["#18181B", "#3F3F46", "#71717A", "#A1A1AA", "#D4D4D8", "#F4F4F5"],
  boring: ["#92A1C6", "#146A7C", "#F0AB3D", "#C271B4", "#C20D90"],
} as const;

export type PaletteName = keyof typeof PALETTES;

export const PROFILE_SOFT_BACKDROPS = [
  "#F4EFE6", "#EAF1F7", "#F4ECF0", "#EAF3ED", "#F5EFE7", "#ECEEF6",
] as const;

const SRGB_TO_LINEAR = Float64Array.from({ length: 256 }, (_, i) => {
  const s = i / 255;
  return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
});

const paletteCache = new WeakMap<readonly string[], { snapshot: readonly string[]; result: readonly string[] | undefined }>();

function trimFast(raw: string): string {
  const len = raw.length;
  if (!len) return raw;
  const a = raw.charCodeAt(0), b = raw.charCodeAt(len - 1);
  return a <= 32 || a > 126 || b <= 32 || b > 126 ? raw.trim() : raw;
}

function hexNibble(c: number): number {
  return c >= 48 && c <= 57 ? c - 48 : c >= 65 && c <= 70 ? c - 55 : c >= 97 && c <= 102 ? c - 87 : -1;
}

function parseHexInt(raw: string): number {
  const s = trimFast(raw);
  const start = s.charCodeAt(0) === 35 ? 1 : 0;
  const n = s.length - start;
  if (n === 6) {
    const a = hexNibble(s.charCodeAt(start)), b = hexNibble(s.charCodeAt(start + 1));
    const c = hexNibble(s.charCodeAt(start + 2)), d = hexNibble(s.charCodeAt(start + 3));
    const e = hexNibble(s.charCodeAt(start + 4)), f = hexNibble(s.charCodeAt(start + 5));
    return (a | b | c | d | e | f) < 0 ? -1 : (a << 20) | (b << 16) | (c << 12) | (d << 8) | (e << 4) | f;
  }
  if (n === 3) {
    const r = hexNibble(s.charCodeAt(start)), g = hexNibble(s.charCodeAt(start + 1)), b = hexNibble(s.charCodeAt(start + 2));
    return (r | g | b) < 0 ? -1 : (r << 20) | (r << 16) | (g << 12) | (g << 8) | (b << 4) | b;
  }
  return -1;
}

export function normalizeColor(raw: string): string {
  const s = trimFast(raw);
  const start = s.charCodeAt(0) === 35 ? 1 : 0;
  const n = s.length - start;
  if (n === 6) {
    let upper = start === 1;
    for (let i = start; i < s.length; i++) {
      const c = s.charCodeAt(i);
      if (hexNibble(c) < 0) return s;
      if (c >= 97) upper = false;
    }
    return upper ? s : `#${s.slice(start).toUpperCase()}`;
  }
  if (n === 3) {
    if (hexNibble(s.charCodeAt(start)) < 0 || hexNibble(s.charCodeAt(start + 1)) < 0 || hexNibble(s.charCodeAt(start + 2)) < 0) return s;
    const h = s.slice(start).toUpperCase();
    return `#${h[0]}${h[0]}${h[1]}${h[1]}${h[2]}${h[2]}`;
  }
  return s;
}

export function parseHexRgb(color: string): [number, number, number] | null {
  const rgb = parseHexInt(color);
  return rgb < 0 ? null : [(rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255];
}

export function relativeLuminance(color: string): number | null {
  const rgb = parseHexInt(color);
  if (rgb < 0) return null;
  return 0.2126 * SRGB_TO_LINEAR[(rgb >> 16) & 255] + 0.7152 * SRGB_TO_LINEAR[(rgb >> 8) & 255] + 0.0722 * SRGB_TO_LINEAR[rgb & 255];
}

export function pickContrastInk(bgColor: string, darkInk = "#22204F", lightInk = "#FAF9F5"): string {
  const lum = relativeLuminance(bgColor);
  return lum !== null && lum < 0.22 ? lightInk : darkInk;
}

export function tintColor(color: string, whiteRatio = 0.82): string {
  const rgb = parseHexInt(color);
  if (rgb < 0) return `color-mix(in srgb, ${color} ${Math.round((1 - whiteRatio) * 100)}%, #ffffff)`;
  const mix = (c: number) => Math.max(0, Math.min(255, Math.round(c * (1 - whiteRatio) + 255 * whiteRatio))).toString(16).padStart(2, "0");
  return `#${mix((rgb >> 16) & 255)}${mix((rgb >> 8) & 255)}${mix(rgb & 255)}`.toUpperCase();
}

export function resolvePalette(colors?: readonly string[] | PaletteName): readonly string[] | undefined {
  if (!colors) return undefined;
  if (typeof colors === "string") return PALETTES[colors];
  const cached = paletteCache.get(colors);
  if (cached && cached.snapshot.length === colors.length && cached.snapshot.every((v, i) => v === colors[i])) {
    return cached.result;
  }
  const cleaned = colors.map(normalizeColor).filter(Boolean);
  const result = cleaned.length > 0 ? cleaned : undefined;
  paletteCache.set(colors, { snapshot: colors.slice(), result });
  return result;
}
