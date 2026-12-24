<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/flutter_avatars/main/doc/banner-dark.gif">
    <img src="https://raw.githubusercontent.com/xcc3641/flutter_avatars/main/doc/banner-light.gif" width="864" alt="Eight Winkfold avatars blinking and moving in a row">
  </picture>
</p>

<h1 align="center">winkfold_avatars</h1>

<p align="center">
  Animated, interactive avatars for Flutter. 86 hand-drawn characters, picked from any name.<br />
  An <b>unofficial Flutter port</b> of <a href="https://github.com/AdityaKodez/winkfold">Winkfold</a> by Aditya (<a href="https://github.com/AdityaKodez/winkfold/blob/main/LICENSE">MIT</a>).
</p>

<p align="center">
  <b>English</b> · <a href="https://github.com/xcc3641/flutter_avatars/blob/main/packages/winkfold_avatars/README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://pub.dev/packages/winkfold_avatars"><img src="https://img.shields.io/pub/v/winkfold_avatars.svg" alt="pub package" /></a>
  <a href="https://pub.dev/packages/winkfold_avatars/score"><img src="https://img.shields.io/pub/points/winkfold_avatars" alt="pub points" /></a>
  <a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT" /></a>
  <a href="https://pub.dev/packages/winkfold_avatars"><img src="https://img.shields.io/badge/platform-android%20%7C%20ios%20%7C%20web%20%7C%20macos%20%7C%20windows%20%7C%20linux-blue.svg" alt="Platform" /></a>
</p>

---

```dart
WinkfoldAvatar(name: 'Ada Lovelace')
```

The same name always gets the same character and colours. Characters blink, hop and react to touch. They are drawn natively from the original SVG and CSS, with no WebView and no network.

## Features

- **86 characters** in four packs: doodles, blocks, profiles, bloom
- **Deterministic**: hash any string (name, email, id) to a character
- **Loop animation** that respects the system reduce-motion setting
- **Interaction**: blocks eyes follow the finger, doodles and bloom tilt, tap pops, profiles cycle delight → curious → sleepy
- **`WinkfoldAvatarGroup`** with `max`, `+N` badge and overlap
- **Photo fallback**: show `src` / `image`, fall back to the avatar if it fails
- **9 palettes**, 4 shapes, pure Dart, every platform

## Install

```yaml
dependencies:
  winkfold_avatars: ^0.1.0
```

## Usage

```dart
import 'package:winkfold_avatars/winkfold_avatars.dart';

WinkfoldAvatar(
  name: 'Grace Hopper',
  size: 64,
  variant: AvatarVariant.blocks,
  colors: WinkfoldPalettes.ocean,
  shape: AvatarShape.squircle,
  interactive: true,
)

// Photo, with the avatar as fallback.
WinkfoldAvatar(name: 'Linus', src: 'https://example.com/linus.jpg')

WinkfoldAvatarGroup.names(
  const ['Ada', 'Grace', 'Linus', 'Margaret', 'Ken', 'Barbara'],
  max: 4,
  size: 40,
)
```

## Options

| Option | Default | Notes |
| --- | --- | --- |
| `name` | – | Seed for the deterministic pick. |
| `variant` | all packs | `all`, `doodles`, `blocks`, `profiles`, `bloom`. |
| `avatar` | – | Pin a character by id. |
| `colors` | Winkfold palette | Any `List<Color>`. Presets in `WinkfoldPalettes`. |
| `shape` | `auto` | `auto` (pack default), `circle`, `squircle`, `square`. |
| `motion` | `auto` | `auto` loops unless `MediaQuery.disableAnimations`. `hover` animates on hover, press or focus. `always`. `off`. |
| `interactive` | `false` | Pointer tracking, tap pop and profile reactions. |
| `reaction` | – | Drive a profile reaction yourself. |
| `src` / `image` | – | Photo. Falls back to the avatar on error. |
| `onTap`, `onReaction` | – | Callbacks. |

## Differences from the original

- Bloom grain uses the same noise algorithm and has the same statistics, but the pixels are not identical to Chrome's.
- The tap pop uses each pack's own keyframes. On the upstream demo page a global keyframe name clash makes blocks pop slightly larger.
- Group ring colour defaults to white. Pass `ringColor` to match your background.
- The group overflow panel is simplified.
- Only the SVG and CSS features the packs use are supported. This is not a general SVG renderer.

## Credits

Artwork, character data, palettes and animations come from [Winkfold (`@winkfold/avatars`)](https://github.com/AdityaKodez/winkfold) by Aditya ([@AdityaKodez](https://github.com/AdityaKodez)), MIT licensed. This port is not affiliated with or endorsed by the original author.

## License

MIT. See [LICENSE](LICENSE), which includes the upstream Winkfold notice.
