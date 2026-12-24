<p align="center">
  <img src="https://raw.githubusercontent.com/xcc3641/flutter_avatars/main/packages/bloub_avatars/doc/demo.gif" width="640" alt="A flat and a plush Bloub avatar thinking, then morphing into a hexagon">
</p>

<h1 align="center">bloub_avatars</h1>

<p align="center">
  Animated flat and plush avatars for Flutter. 14 morphing shapes, 16 expressions, 15 states.<br />
  An <b>unofficial Flutter port</b> of <a href="https://github.com/meowsora/bloub">Bloub</a> by Jérémy Perret and MeowSora.<br />
  Flat avatars follow Bloub v2.0.1, plush avatars Bloub v1.0.0. Both parts are <a href="LICENSE">MIT</a>.
</p>

<p align="center">
  <b>English</b> · <a href="https://github.com/xcc3641/flutter_avatars/blob/main/packages/bloub_avatars/README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://pub.dev/packages/bloub_avatars"><img src="https://img.shields.io/pub/v/bloub_avatars.svg" alt="pub package" /></a>
  <a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT" /></a>
  <img src="https://img.shields.io/badge/platform-android%20%7C%20ios%20%7C%20web%20%7C%20macos%20%7C%20windows%20%7C%20linux-blue.svg" alt="Platform" />
</p>

---

```dart
BloubBot(shape: BloubShape.ghost, state: BloubState.thinking)
```

The Bloub engine is ported line by line to pure Dart and drawn on a `Canvas`. It needs no WebView, no network and no native code. Golden tests check every frame against the original TypeScript engine: v2.0.1 for the flat avatar, v1.0.0 for the plush logic.

## Upstream versions

| Part | Bloub version | License |
| --- | --- | --- |
| `BloubBot` and the shared engine | v2.0.1 (`acac622`) | MIT |
| `PlushBot` and the 45 plush textures | v1.0.0 (`d832de5`) | MIT |

Plush work added to Bloub after commit `e712fad5` is licensed under PolyForm Noncommercial. None of it is included.

### What Bloub v2 changed

- **Flat avatar and engine**: the source is identical to v1.0.0, so the flat output does not change. v2 adds a test that switching frame-rate caps drops the old cadence. This port has the same test, and it passes.
- **Playground**: the size slider now goes from 16 to 320 px in 1 px steps. The example matches it.
- **Plush avatar**: wider eyes on small custom shapes, a more centred neutral gaze and deeper tinted fur. These are PolyForm Noncommercial, so they are not ported. `PlushBot` behaves like v1.0.0.
- **Licensing and build**: the plush licence split and a TypeScript 7 build. Neither affects this port.

## Features

- **`BloubBot`**: flat avatar with a morphing outline, eye cutouts, blinking, particles, orbit arcs and a notification badge
- **`PlushBot`**: textured plush avatar with 6 characters, or any of the 14 shapes tinted to any colour
- **15 states**: idle, thinking, wink, wide, alert, notify, exclaim, sleep, egg, hexagon, play, orbit, burst, comet, swirl
- **16 expressions**, plus custom `BloubExpression` faces
- **Follow**: the eyes track the mouse
- **Timed sequences** with `cycle`, `playing`, `block`, `elapsed` and a controller
- **Plush transitions**: flip, pop, warp, dissolve, cut
- **Still frames** with `frozenAt`, for lists and screenshots

## Install

```yaml
dependencies:
  bloub_avatars: ^0.2.0
```

## Usage

```dart
import 'package:bloub_avatars/bloub_avatars.dart';

BloubBot(
  size: 96,
  shape: BloubShape.ghost,
  color: BloubColor.purple.color,
  expression: BloubExpression.curious,
  state: BloubState.wink,
  follow: true,
)

// Plush character.
PlushBot(
  size: 96,
  character: PlushCharacter.nexo,
  state: PlushState.thinking,
)

// Plush made from any shape and colour. Changes play a transition.
PlushBot(
  shape: BloubShape.hexagon,
  color: const Color(0xFF3B93F0),
  transition: PlushTransition.warp,
)

// A timed loop of states (durations in seconds).
BloubBot(
  cycle: const [Block(BloubState.idle, 2), Block(BloubState.thinking, 3)],
  playing: true,
)
```

## Options

| Option | Widget | Default | Notes |
| --- | --- | --- | --- |
| `size` | both | `320` | Width and height in logical pixels. |
| `shape` | both | `circle` | One of the 14 `BloubShape` values. Ignored by `PlushBot` when `character` is set. |
| `color` | both | ink | Any opaque `Color`. Presets in `BloubColor`. |
| `expression` | both | `neutral` | Resting face. States can override it for a moment. |
| `state` | both | `idle` | `BloubState` for flat, `PlushState` for plush. |
| `follow` | both | `false` | Eyes follow the mouse. Touch input is ignored, as upstream. |
| `paused` | both | `false` | Stop after running transitions settle. |
| `frozenAt` | both | – | Draw a fixed pose at this many seconds and stop the clock. |
| `fps` | both | display rate | Frame rate cap. |
| `paper` | flat | `#f9f9f9` | Colour behind the eyes. Match the background to make them look cut out. |
| `cycle`, `playing`, `block`, `elapsed` | flat | – | Timed sequence of `Block(state, seconds)`. |
| `gaze` | flat | – | `GazeScript` that scripts where the avatar looks. |
| `controller` | flat | – | `BloubBotController` with `seek`, `renderAt` and `clock`. |
| `character` | plush | – | `nexo`, `vita`, `cloe`, `malu`, `yoshi`, `fred`. |
| `transition` | plush | `flip` | How the body changes: `flip`, `pop`, `warp`, `dissolve`, `cut`. |
| `eyeScale` | plush | `1` | Eye size. `0` hides the eyes. |

## Example

`example/` is a copy of the upstream playground: shapes, colours, expressions, transitions, a size slider, follow and a gallery of every state.

```sh
cd example && flutter run -d chrome
```

Open `?compare` to see the 5-by-5 grid used to check this port against the original side by side.

## Differences from the original

- Widgets take enums (`BloubShape`, `BloubState`, `PlushCharacter`) instead of string ids, and Flutter `Color` instead of CSS colours.
- Pausing when off screen uses Flutter's `TickerMode`, not `IntersectionObserver` and page visibility. There is no `autoPause` prop.
- The plush warp uses a textured triangle mesh instead of WebGL. It matches the shader's sampling but not every pixel.
- The dissolve noise is generated in Dart. It looks the same, but is not the browser's `feTurbulence` pixel for pixel.
- The flat eye mask is drawn with layer blend modes instead of an SVG `<mask>`.
- If a plush texture fails to load, the last body stays on screen. With nothing loaded, the flat avatar is drawn instead.

## Not ported

- React and SVG-specific props: `className`, `style`, `layer`, `assetBase` and server-side rendering.
- Subpixel eye stabilisation for very small SVG sizes.
- The `DotRender.color` field of the particle API.
- Plush changes from Bloub v2 (see above). They are licensed under PolyForm Noncommercial.

## Credits

Animation data and algorithms come from [Bloub](https://github.com/meowsora/bloub) by Jérémy Perret and MeowSora: the flat avatar and engine from v2.0.1, the plush avatar and its 45 textures from v1.0.0. Both are MIT licensed. Bloub itself builds on Bloub v0.7.0 by Jérémy Perret. This port is not affiliated with or endorsed by the original authors.

## License

MIT. See [LICENSE](LICENSE), which includes the upstream Bloub notice.
