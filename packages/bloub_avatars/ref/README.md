Upstream reference, vendored for golden generation only (not part of the package).

- `bloub-v2.0.1/`: the MIT flat and shared-engine sources of
  [meowsora/bloub](https://github.com/meowsora/bloub) at tag `v2.0.1` (commit
  acac622): `src/core/`, `src/components/BloubBot.tsx`, `player.ts`,
  `src/utils/` and `src/index.ts`, without tests. `LICENSE` is the v2.0.1
  licence file. Engine and flat goldens are generated from this tree.
- `bloub-v1.0.0/`: the `src/` tree at tag `v1.0.0` (commit d832de5), MIT
  licensed (see `bloub-v1.0.0/LICENSE`). Plush goldens are generated from its
  `src/plush/`. Its `src/core/` is byte-identical to the v2.0.1 one.

Nothing from `src/plush/`, `PlushBot.tsx` or plush artwork after commit
e712fad5 (PolyForm Noncommercial) is included. Textures are in
`../assets/plush/` (from v1.0.0).

Regenerate fixtures with `bun tool/goldens.ts`.
