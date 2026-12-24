# flutter_avatars

Animated avatars for Flutter, drawn natively. No WebView, no network.

**English** · [简体中文](README.zh-CN.md)

| Package | Use it for | Install from |
| --- | --- | --- |
| [winkfold_avatars](packages/winkfold_avatars) | User avatars: a name in, always the same character out | [pub.dev](https://pub.dev/packages/winkfold_avatars) |
| [bloub_avatars](packages/bloub_avatars) | An assistant or mascot that shows what it is doing | Git |

## winkfold_avatars

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="doc/banner-dark.gif">
  <img src="doc/banner-light.gif" width="864" alt="Eight Winkfold avatars blinking and moving in a row">
</picture>

86 hand-drawn characters for profiles, member lists and comments. They blink, hop and react to touch.

```yaml
dependencies:
  winkfold_avatars: ^0.1.0
```

```dart
WinkfoldAvatar(name: 'Ada Lovelace')
```

[Documentation](packages/winkfold_avatars/README.md)

## bloub_avatars

<img src="packages/bloub_avatars/doc/demo.gif" width="640" alt="A flat and a plush Bloub avatar thinking, then morphing into a hexagon">

A flat or plush character with 14 shapes, 16 expressions and states such as thinking, notify and sleep. Suits chatbots and status indicators.

Not on pub.dev yet:

```yaml
dependencies:
  bloub_avatars:
    git:
      url: https://github.com/xcc3641/flutter_avatars.git
      path: packages/bloub_avatars
```

```dart
BloubBot(shape: BloubShape.ghost, state: BloubState.thinking)
```

[Documentation](packages/bloub_avatars/README.md)

## Credits and license

Both packages are unofficial ports, not affiliated with the original authors:

- winkfold_avatars: [Winkfold](https://github.com/AdityaKodez/winkfold) by Aditya. [MIT](packages/winkfold_avatars/LICENSE)
- bloub_avatars: [Bloub](https://github.com/meowsora/bloub) by Jérémy Perret and MeowSora. [MIT](packages/bloub_avatars/LICENSE)
