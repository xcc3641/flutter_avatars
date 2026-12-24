# Avatar reference

Use the [playground](https://bloub.meowsora.com/) to compare shapes, expressions, and animations in both styles.

| Component  | Import from             | Choose it for                                                                  |
| ---------- | ----------------------- | ------------------------------------------------------------------------------ |
| `BloubBot` | `@meowsora/bloub`       | Flat SVG shapes, animations that change the body outline, and timed sequences. |
| `PlushBot` | `@meowsora/bloub/plush` | Textured characters, custom tints, and transitions between characters.         |

Use `expression` for the resting face and `state` for what the avatar is doing. With `expression="curious"`, switching from `state="wink"` to `state="idle"` brings back the curious face.

## Appearance

Without props, both components render a 320 × 320 px circle in `ink` with a `neutral` expression.

| Prop                 | What it controls                                                                                                  |
| -------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `size`               | Width and height of the SVG in CSS pixels.                                                                        |
| `shape`              | Resting body outline, such as `ghost` or `octopus`.                                                               |
| `color`              | Body color. Use a palette name or a six-digit hex value such as `#3b93f0`.                                        |
| `expression`         | A face preset or a custom `BotExpression` object.                                                                 |
| `className`, `style` | CSS classes and inline styles on the root SVG.                                                                    |
| `ariaLabel`          | Accessible name for the SVG. If the avatar conveys status, describe it in words, such as "Assistant is thinking". |

### Presets

| Prop         | Accepted names                                                                                                                                                        |
| ------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `shape`      | `circle`, `pebble`, `squircle`, `capsule`, `triangle`, `hexagon`, `cloud`, `droplet`, `square`, `diamond`, `pentagon`, `ghost`, `jellyfish`, `octopus`                |
| `color`      | `ink`, `cream`, `brown`, `red`, `orange`, `amber`, `green`, `turquoise`, `blue`, `purple`, `pink`, `gray`                                                             |
| `expression` | `neutral`, `attentive`, `surprised`, `excited`, `happy`, `laughing`, `angry`, `sad`, `scared`, `wary`, `confused`, `curious`, `proud`, `shy`, `unimpressed`, `sleepy` |

To build a picker, import `SHAPES`, `COLORS`, and `EXPRESSIONS` from `@meowsora/bloub`. Pass each item's `id` to the corresponding prop. Each color also has a `hex` value.

A custom `BotExpression` defines head orientation (`gaze`), eye spacing (`split`), and the shape of each eye (`eyes`). Give it a string `id` and pass a new object when the face changes.

### Flat colors

On `BloubBot`, `paper` sets the color behind the eyes and affects distant particles. It accepts CSS colors and defaults to `#f9f9f9`. Match it to the background to make the eyes look like cutouts.

### Plush characters and transitions

On `PlushBot`, choose a `character` to use its artwork, color, and default face. The preset overrides `shape` and `color`. You can still set `expression` to change the resting face.

| Prop         | Options                                                                                                                                         |
| ------------ | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| `character`  | `nexo`, `vita`, `cloe`, `malu`, `yoshi`, `fred`. Omit it to customize the body.                                                                 |
| `eyeScale`   | Multiplier for eye size and spacing. The default is 1. Set it to 0 to hide the eyes.                                                            |
| `transition` | Animation when changing the character, shape, or color. Choose `flip` (default), `pop`, `warp`, or `dissolve`. Use `cut` to skip the animation. |

The current avatar stays visible until the new body and eye textures are ready. If a replacement fails to load, the current avatar stays in place. Only `warp` uses WebGL 2. If WebGL initialization fails, the avatar switches without animating.

The plush entry exports `PLUSH_CHARACTERS` with each preset's details. `PLUSH_SHAPES`, `PLUSH_TRANSITIONS`, and `PLUSH_STATES` are arrays of IDs.

## Animation states

Set `state` to one animation at a time. The default is `idle`. To return to the resting face after a gesture, change the state back to `idle` or use a [flat animation cycle](#flat-animation-cycles).

| State                    | Style | What you see                                                                                   |
| ------------------------ | ----- | ---------------------------------------------------------------------------------------------- |
| `idle`                   | Both  | The avatar rests with its selected expression.                                                 |
| `thinking`               | Both  | The flat avatar turns into three pulsing dots. The plush avatar shows the dots above its head. |
| `wink`                   | Both  | One eye closes.                                                                                |
| `wide`                   | Both  | Both eyes open wide.                                                                           |
| `notify`                 | Both  | A blue badge appears.                                                                          |
| `alert`, `exclaim`       | Flat  | The avatar becomes a tilted, shaking exclamation mark or an upright one.                       |
| `sleep`                  | Flat  | The avatar shrinks to a bouncing dot.                                                          |
| `egg`, `hexagon`, `play` | Flat  | The body becomes an egg, a hexagon, or a triangular play button.                               |
| `orbit`, `swirl`         | Flat  | Rings surround a spinning triangle in `orbit` or the selected shape in `swirl`.                |
| `burst`, `comet`         | Flat  | The avatar shrinks and reappears amid particles or comet trails.                               |
| `asleep`                 | Plush | The eyes close and Zs float above the avatar.                                                  |
| `failed`                 | Plush | The avatar shakes its head as it changes to a sad expression.                                  |

`BloubBot` uses your `expression` in `idle` and `swirl`. `PlushBot` uses it in `idle` and `thinking`. Other states supply their own faces. In the exported `STATES` array, `baseFace` and `baseBody` indicate whether each flat state uses your expression and shape.

## Motion and still frames

Both components accept these controls. Time values are in seconds.

| Prop           | Effect                                                                                                       |
| -------------- | ------------------------------------------------------------------------------------------------------------ |
| `follow`       | Track a mouse or pen in `idle`. Flat avatars can also follow in `swirl`.                                     |
| `paused`       | Stop advancing the cycle and let transitions settle. Pointer tracking can still move the avatar.             |
| `frozenAt`     | Show a fixed pose at a time within the current state. This stops the clock and skips plush body transitions. |
| `initialPhase` | Start at an offset within the state or cycle. Read once on mount and ignored when `frozenAt` is set.         |
| `fps`          | Limit frames per second. Omit it or pass 0 to follow the display refresh rate.                               |
| `autoPause`    | Pause offscreen or in a hidden tab by default. Set to `false` to keep running.                               |

For a still preview or a reduced motion setting, use `frozenAt`. The `POSES` export gives a suggested time for each flat state.

```tsx
import { BloubBot, POSES } from '@meowsora/bloub'

function WinkPreview() {
  return <BloubBot state="wink" frozenAt={POSES.wink} size={96} />
}

export { WinkPreview }
```

## Flat animation cycles

Pass `playing` to `BloubBot` to loop the built-in sequence. To choose the order and timing, pass an array of blocks to `cycle`. Each block has a state and a positive duration in seconds, including the transition into that state. Use `makeBlock` for the state's default duration.

```tsx
import { BloubBot, makeBlock } from '@meowsora/bloub'

const cycle = [makeBlock('idle'), { state: 'thinking', duration: 3 }, makeBlock('wink')] as const

function LoopingAvatar() {
  return <BloubBot size={96} cycle={cycle} playing />
}

export { LoopingAvatar }
```

`defaultCycle().blocks` returns the built-in blocks in `SEQUENCE` order. You can add `swirl` to a custom cycle.

Passing `cycle={[]}` resets progress to zero and displays the selected `state`, which defaults to `idle`. When you supply blocks again, playback starts at the selected `block` or the first block if the index is missing or invalid.

### Playback controls

- Set `playing={false}` to stay on the current block while its animation continues. Use `paused` to let the avatar come to rest.
- Change `block` to jump to a zero-based index. Set `elapsed` to start partway through a block on mount or when playback resumes. Changing `elapsed` alone leaves the current position unchanged.
- Use `onBlockChange`, `onStateChange`, and `onElapsedChange` to display the current block, animation, and elapsed seconds within the block.
- To build a timeline, use `totalDuration(cycle)` for its length, `offsetOf(cycle, index)` for a block's start, and `blockAt(cycle, seconds)` to locate a time. `blockAt` wraps in either direction.

Pass a ref of type `BloubBotRef` to access the root `svg` and two playback methods.

| Method                | Effect                                                                                                     |
| --------------------- | ---------------------------------------------------------------------------------------------------------- |
| `seek(index, offset)` | Move live playback to a block and an optional offset in seconds. The offset defaults to 0.                 |
| `renderAt(seconds)`   | Preview a frame at a time in the cycle without moving the clock. The next live frame replaces the preview. |

### Custom gaze and rendering

Pass a `gaze` function that maps elapsed seconds to a `Look`. For a full turn, pass the built-in `spinLook` function. Active pointer tracking takes priority over the script.

Use `layer` to replace the body, eyes, particles, and badge with your own SVG content. Orbit paths still pass behind and in front of that content. The layer receives a `BotLayerContext` with `frame()` for geometry, `time()` for the displayed frame, and `clock()` for live playback.

To sample geometry outside React, create a `BotEngine` and call `sample(seconds)`. It returns a `BotFrame` without advancing an internal clock. If a transition continues while playback is paused, call `setPoseTime(elapsed, now)` to restore the pose's elapsed seconds at the current time without restarting the transition.

## Server rendering and plush assets

You can render both avatars directly from a React Server Component. The engine, cycle helpers, and preset data also work on the server. For refs and function props such as `gaze`, `layer`, and playback callbacks, use a Client Component.

`BloubBot` renders its SVG directly in the initial HTML. `PlushBot` renders an SVG placeholder by default and loads the textures after hydration. The bundled WebP files use `new URL(..., import.meta.url)`, which bundlers such as Vite resolve at build time.

To include a plush preset in the initial HTML, serve the contents of `node_modules/@meowsora/bloub/dist/plush/assets/` at a public URL such as `/avatars/`. Pass that URL, including the trailing slash, to `assetBase`.

```tsx
import { PlushBot } from '@meowsora/bloub/plush'

function ServerAvatar() {
  return <PlushBot character="nexo" assetBase="/avatars/" size={96} />
}

export { ServerAvatar }
```

For this example, the browser should be able to load `/avatars/nexo-body.webp`. Custom shapes still need the browser to tint their textures. If tinting fails, the avatar keeps its last loaded body or falls back to a flat silhouette on the first load.

When hosting images on another origin, allow anonymous CORS requests for tinting and live `warp` transitions. A frozen preset uses ordinary SVG images even when `transition="warp"`.
