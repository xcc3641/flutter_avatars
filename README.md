<p align="center">
  <img src="doc/demo.gif" width="640" alt="A flat and a plush Bloub avatar thinking, then morphing into a hexagon">
</p>

<h1 align="center">bloub_avatars</h1>

<p align="center">
  Animated flat and plush avatars for Flutter. 14 morphing shapes, 16 expressions, 15 states.<br />
  An <b>unofficial Flutter port</b> of <a href="https://github.com/meowsora/bloub">Bloub</a> v1.0.0 by Jérémy Perret and MeowSora (<a href="https://github.com/meowsora/bloub/blob/v1.0.0/LICENSE">MIT</a>).
</p>

<p align="center">
  <b>English</b> · <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT" /></a>
  <img src="https://img.shields.io/badge/platform-android%20%7C%20ios%20%7C%20web%20%7C%20macos%20%7C%20windows%20%7C%20linux-blue.svg" alt="Platform" />
</p>

---

```dart
BloubBot(shape: BloubShape.ghost, state: BloubState.thinking)
```

The Bloub engine is ported line by line to pure Dart and drawn on a `Canvas`. It needs no WebView, no network and no native code. Golden tests check every frame against the original TypeScript engine.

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

This package is not published to pub.dev. Use a path or git dependency:

```yaml
dependencies:
  bloub_avatars:
    path: ../bloub_avatars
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
- Anything added to Bloub after v1.0.0. Later plush work is licensed under PolyForm Noncommercial and is not included.

## Credits

Animation data, algorithms and the 45 plush textures come from [Bloub](https://github.com/meowsora/bloub) v1.0.0 by Jérémy Perret and MeowSora, MIT licensed. Bloub itself builds on Bloub v0.7.0 by Jérémy Perret. This port is not affiliated with or endorsed by the original authors.

## License

MIT. See [LICENSE](LICENSE), which includes the upstream Bloub notice.
