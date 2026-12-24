## 0.1.0

* Initial release: unofficial Flutter port of Winkfold `@winkfold/avatars` 2.0.0
  (upstream commit `3cfce6d`).
* 86 characters in four packs (doodles, blocks, profiles, bloom), deterministic
  pick by name, nine palettes, `auto` / `circle` / `squircle` / `square` shapes.
* Native renderer for the upstream SVG + CSS: loop animations, bloom grain,
  `motion` modes, reduced-motion support.
* Interaction: eye tracking (blocks), face tilt (doodles, bloom), tap pop,
  profile reactions (delight / curious / sleepy), hover delight.
* `WinkfoldAvatarGroup` with `max`, `+N` badge and overlap.
* Photo `src` / `image` with fallback to the avatar when loading fails.
