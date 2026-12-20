## 0.2.0

* Flat avatar and shared engine now track Bloub v2.0.1 (tag `v2.0.1`, commit
  `acac622`). Upstream's flat and engine source is unchanged from v1.0.0, so
  output is identical. Goldens are regenerated from v2.0.1.
* Plush avatar and textures stay on Bloub v1.0.0, the last MIT plush release.
  No PolyForm Noncommercial plush work from v2 is included.
* Example size slider goes from 16 to 320 px in 1 px steps, as in the v2
  playground.
* Test that switching fps caps drops the previous cadence, matching v2.

## 0.1.0

* Initial release: unofficial Flutter port of Bloub `@meowsora/bloub` v1.0.0
  (upstream tag `v1.0.0`, commit `d832de5`).
* `BloubBot`: flat avatar with 14 morphing shapes, 16 expressions, 15 states,
  blinking, particles, orbit arcs, notification badge, pointer follow, timed
  cycles and `BloubBotController`.
* `PlushBot`: six plush characters or tinted shapes, plush states and flip,
  pop, warp, dissolve and cut transitions, using the 45 v1.0.0 textures.
* Golden tests against the upstream TypeScript engine.
