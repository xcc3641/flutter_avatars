import { ALL_AVATARS, BLOCKS_AVATARS, BLOOM_AVATARS, DOODLES_AVATARS, PROFILES_AVATARS, PROFILES_BASE_RULES, PROFILES_REACTION_CSS, } from "./generated/index.js";
import { buildAvatarCss, buildAvatarStylesheet as buildStylesheetFromPool, buildAvatarSvg, hashSeed, renderSvgFromPool, resolveFromPool, resolveShape, serializeBuiltSvg, toSvgDataUri, } from "./engine.js";
import { PALETTES, normalizeColor, pickContrastInk, relativeLuminance, resolvePalette, tintColor } from "./palettes.js";
export { ALL_AVATARS, BLOCKS_AVATARS, BLOOM_AVATARS, DOODLES_AVATARS, PALETTES, PROFILES_AVATARS, PROFILES_BASE_RULES, PROFILES_REACTION_CSS, buildAvatarCss, buildAvatarSvg, hashSeed, normalizeColor, pickContrastInk, relativeLuminance, renderSvgFromPool, resolveFromPool, resolvePalette, resolveShape, serializeBuiltSvg, tintColor, toSvgDataUri, };
export const resolveAvatar = (options = {}) => resolveFromPool(ALL_AVATARS, options);
export const renderAvatarSvg = (options = {}) => renderSvgFromPool(ALL_AVATARS, options, PROFILES_REACTION_CSS);
export const renderAvatarDataUri = (options = {}) => toSvgDataUri(renderAvatarSvg(options));
export const buildAvatarStylesheet = (pool = ALL_AVATARS, options = {}) => buildStylesheetFromPool(pool, { profileReactionCss: PROFILES_REACTION_CSS, ...options });
