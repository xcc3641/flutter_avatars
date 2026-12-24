# @winkfold/avatars

[![npm version](https://img.shields.io/npm/v/%40winkfold%2Favatars)](https://www.npmjs.com/package/@winkfold/avatars) [![npm downloads](https://img.shields.io/npm/dw/%40winkfold%2Favatars)](https://www.npmjs.com/package/@winkfold/avatars) [![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](./LICENSE) [![Zero dependencies](https://img.shields.io/badge/dependencies-0-brightgreen.svg)](https://www.npmjs.com/package/@winkfold/avatars)

Drop-in animated, interactive, deterministic SVG avatars for React, React Server Components, Web Components, and the web — built as a modern, zero-dependency replacement for `boring-avatars`.

<p align="center">
  <img src="https://winkfold.akoder.xyz/api/avatar?avatar=doodles/winking&shape=circle&format=png&size=72" alt="Doodles Winking" width="56" height="56" />
  <img src="https://winkfold.akoder.xyz/api/avatar?avatar=doodles/starry-grin&shape=circle&format=png&size=72" alt="Doodles Starry Grin" width="56" height="56" />
  <img src="https://winkfold.akoder.xyz/api/avatar?avatar=blocks/bright-eyed&shape=squircle&format=png&size=72" alt="Blocks Bright Eyed" width="56" height="56" />
  <img src="https://winkfold.akoder.xyz/api/avatar?avatar=blocks/cheeky-bleb&shape=squircle&format=png&size=72" alt="Blocks Cheeky Bleb" width="56" height="56" />
  <img src="https://winkfold.akoder.xyz/api/avatar?avatar=profiles/blue-boater&shape=circle&format=png&size=72" alt="Profiles Blue Boater" width="56" height="56" />
  <img src="https://winkfold.akoder.xyz/api/avatar?avatar=profiles/tabby-cat&shape=circle&format=png&size=72" alt="Profiles Tabby Cat" width="56" height="56" />
  <img src="https://winkfold.akoder.xyz/api/avatar?avatar=bloom/chuckle&shape=circle&format=png&size=72" alt="Bloom Chuckle" width="56" height="56" />
  <img src="https://winkfold.akoder.xyz/api/avatar?avatar=bloom/wink&shape=circle&format=png&size=72" alt="Bloom Wink" width="56" height="56" />
</p>

[Live Demo](https://winkfold.akoder.xyz) · [Docs](https://winkfold.akoder.xyz/docs) · [Library](https://winkfold.akoder.xyz/library) · [Hosted API](https://winkfold.akoder.xyz/docs#server-api) · [Sponsor](https://winkfold.akoder.xyz/sponsor) · [GitHub](https://github.com/adityakodez/winkfold) · [Migration Guide](https://github.com/adityakodez/winkfold/blob/main/MIGRATION.md) · [Changelog](https://github.com/adityakodez/winkfold/blob/main/CHANGELOG.md)

- **Zero runtime dependencies** — pure inline SVG, works in Next.js App Router (RSC + SSR), Vite, Remix, Astro, Vue, Svelte, plain HTML, and Node/Edge.
- **Drop-in `boring-avatars` API** — `name`, `size`, `variant`, `colors`, `square`, `title`, plus `shape`, `motion`, `interactive`, `reaction`, and `src` photo-with-fallback.
- **86 handcrafted characters** — **Doodles** (20), **Blocks** (26), **Profiles** (32), and **Bloom** (8). All four packs support custom palettes.
- **Interactive micro-delight & keyboard a11y** — cursor eye-tracking on `blocks`, click/hover/keyboard reactions (`delight`, `curious`, `sleepy`) on `profiles`, playful face tilt on `doodles` and `bloom`.
- **Tree-shakeable subpaths & first-class strict CSP** — import only `/blocks`, `/doodles`, `/profiles`, `/bloom` (each with its own `*AvatarGroup`), `/server` (0 KB client JS), `/web`, `/styles.css`, or zero-React `/core`.

## Installation

```bash
npm install @winkfold/avatars
```

## Quick start

```tsx
import Avatar, { AvatarGroup, PALETTES } from "@winkfold/avatars";

export function UserBadge({ photoUrl }: { photoUrl?: string }) {
  return (
    <>
      <Avatar
        src={photoUrl}
        name="Maria Mitchell"
        variant="blocks"
        size={48}
        shape="circle"
        colors={PALETTES.vivid}
        interactive
      />
      <AvatarGroup
        names={["Ada Lovelace", "Grace Hopper", "Alan Turing", "Katherine Johnson", "Margaret Hamilton"]}
        max={3}
        size={36}
        interactive
      />
    </>
  );
}
```

## Migrating from `boring-avatars`

Swap the import and pick any Winkfold variant (`all`, `doodles`, `blocks`, `profiles`, or `bloom`):

```diff
- import Avatar from "boring-avatars";
+ import Avatar from "@winkfold/avatars";

  <Avatar
    size={40}
    name="Maria Mitchell"
-   variant="beam"
+   variant="blocks"
    colors={["#92A1C6", "#146A7C", "#F0AB3D", "#C271B4", "#C20D90"]}
  />
```

| `boring-avatars` | `@winkfold/avatars` | Notes |
| --- | --- | --- |
| `name`, `size`, `colors`, `title` | `name`, `size`, `colors`, `title` | Drop-in compatible (`colors="boring"` matches the default `boring-avatars` palette). |
| `variant` (`marble`, `beam`, `pixel`, `sunset`, `ring`, `bauhaus`) | `variant` (`all`, `doodles`, `blocks`, `profiles`, `bloom`) | Defaults to `"all"` (Doodles + Blocks + Profiles). |
| `square` | `square` or `shape` | `square={true}` → `"square"`, `square={false}` → `"circle"`, omitted → `"auto"`. |
| — | `avatar="blocks/sunny-grin"` | Pin a specific character by ID or slug. |
| — | `motion`, `interactive`, `reaction`, `src`, `embedStyles`, `nonce` | Animation, micro-interactions, photo fallback, and strict-CSP controls. |

Upgrading from `@winkfold/avatars@1.x`? Runtime React and `/core` APIs are 100% additive; only raw `./assets/*` exports were removed in `2.0.0`. See [MIGRATION.md](https://github.com/adityakodez/winkfold/blob/main/MIGRATION.md) and [CHANGELOG.md](https://github.com/adityakodez/winkfold/blob/main/CHANGELOG.md).

## React Server Components (0 KB client JS) & Strict CSP

```tsx
import "@winkfold/avatars/styles.css";
import { Avatar, BlocksAvatarGroup } from "@winkfold/avatars/server";

export function StaticTeam() {
  return (
    <>
      <Avatar name="Maria Mitchell" variant="blocks" shape="circle" embedStyles={false} />
      <BlocksAvatarGroup names={["Ada", "Grace", "Alan"]} embedStyles={false} />
    </>
  );
}
```

For interactive client apps, configure strict CSP once at the root with `<WinkfoldProvider>`:

```tsx
import "@winkfold/avatars/styles.css";
import { WinkfoldProvider } from "@winkfold/avatars";

export function Providers({ children }: { children: React.ReactNode }) {
  return <WinkfoldProvider embedStyles={false}>{children}</WinkfoldProvider>;
}
```

Prefer automatic style injection with a nonce-based CSP? Pass `nonce={cspNonce}` on `<WinkfoldProvider>`, `Avatar`, `AvatarGroup`, `/server`, `/core`, or `<winkfold-avatar>`. All text attributes (`title`, `name`, `nonce`) are XML-escaped via `escapeXml`, and all color inputs (`colors`, `background`) are validated against `SAFE_COLOR_RE`.

## Web Component (Vue, Svelte, Astro, plain HTML)

```html
<script type="module">
  import "@winkfold/avatars/web/register";
</script>

<winkfold-avatar name="Maria Mitchell" variant="blocks" shape="circle" size="48" interactive></winkfold-avatar>
```

## Tree-shakeable imports

```tsx
import { BlocksAvatar, BlocksAvatarGroup } from "@winkfold/avatars/blocks";
import { DoodlesAvatar, DoodlesAvatarGroup } from "@winkfold/avatars/doodles";
import { ProfilesAvatar, ProfilesAvatarGroup } from "@winkfold/avatars/profiles";
import { BloomAvatar, BloomAvatarGroup } from "@winkfold/avatars/bloom";
import { Avatar } from "@winkfold/avatars/server";
import { defineWinkfoldAvatar, mountAvatar } from "@winkfold/avatars/web";
import { renderAvatarSvg, renderAvatarDataUri, buildAvatarStylesheet } from "@winkfold/avatars/core";
```

## Sponsors

- **Title Sponsor:** [Openinary](https://openinary.dev/?utm_source=winkfold&utm_medium=readme) — *The open-source Cloudinary alternative*
- **Avatar Pack Sponsors ($9/mo):** Open spots across Doodles, Blocks, Profiles, and Bloom — [Sponsor a pack →](https://winkfold.akoder.xyz/sponsor)

## Artwork Provenance & License

Both the source code and all 86 bundled SVG avatars (Doodles, Blocks, Profiles, and Bloom) are original artwork created for Winkfold by Aditya (`adityakodez`) and licensed under [MIT](./LICENSE) (see [NOTICE](./NOTICE)).
