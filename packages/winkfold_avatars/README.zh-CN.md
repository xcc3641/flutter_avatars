<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/flutter_avatars/main/doc/banner-dark.gif">
    <img src="https://raw.githubusercontent.com/xcc3641/flutter_avatars/main/doc/banner-light.gif" width="864" alt="一排 8 个 Winkfold 头像在眨眼、晃动">
  </picture>
</p>

<h1 align="center">winkfold_avatars</h1>

<p align="center">
  Flutter 里会动、能互动的头像。86 个手绘角色，任意名字都能生成。<br />
  <a href="https://github.com/AdityaKodez/winkfold">Winkfold</a>（作者 Aditya，<a href="https://github.com/AdityaKodez/winkfold/blob/main/LICENSE">MIT</a>）的<b>非官方 Flutter 移植</b>。
</p>

<p align="center">
  <a href="https://github.com/xcc3641/flutter_avatars/blob/main/packages/winkfold_avatars/README.md">English</a> · <b>简体中文</b>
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

同一个名字永远得到同一个角色和配色。角色会眨眼、跳动，也会对触摸做出反应。直接用原版 SVG 和 CSS 原生绘制，不用 WebView，不联网。

## 特性

- **86 个角色**，分四套：doodles、blocks、profiles、bloom
- **确定性**：任意字符串（名字、邮箱、id）都映射到固定角色
- **循环动画**，遵守系统「减少动态效果」设置
- **交互**：blocks 眼睛跟手指，doodles 和 bloom 脸会倾斜，点击弹一下，profiles 轮换 开心 → 好奇 → 犯困
- **`WinkfoldAvatarGroup`**：支持 `max`、`+N` 徽标、叠放
- **照片回退**：显示 `src` / `image`，加载失败自动换成头像
- **9 套配色**、4 种形状，纯 Dart，全平台

## 安装

```yaml
dependencies:
  winkfold_avatars: ^0.1.0
```

## 用法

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

// 照片，失败时回退成头像
WinkfoldAvatar(name: 'Linus', src: 'https://example.com/linus.jpg')

WinkfoldAvatarGroup.names(
  const ['Ada', 'Grace', 'Linus', 'Margaret', 'Ken', 'Barbara'],
  max: 4,
  size: 40,
)
```

## 参数

| 参数 | 默认 | 说明 |
| --- | --- | --- |
| `name` | – | 生成种子，同名同结果。 |
| `variant` | 全部 | `all`、`doodles`、`blocks`、`profiles`、`bloom`。 |
| `avatar` | – | 按 id 指定角色。 |
| `colors` | Winkfold 配色 | 任意 `List<Color>`，预设见 `WinkfoldPalettes`。 |
| `shape` | `auto` | `auto`（跟随角色包）、`circle`、`squircle`、`square`。 |
| `motion` | `auto` | `auto` 循环播放，`MediaQuery.disableAnimations` 时不动；`hover` 只在悬停、按下、聚焦时动；`always`；`off`。 |
| `interactive` | `false` | 跟手、点击弹跳、profiles 反应。 |
| `reaction` | – | 外部控制 profiles 反应。 |
| `src` / `image` | – | 照片，加载失败回退成头像。 |
| `onTap`、`onReaction` | – | 回调。 |

## 与原版的差异

- bloom 颗粒噪声算法相同、统计特征一致，但逐像素和 Chrome 不同。
- 点击弹跳用各角色包自己的关键帧；原版演示页有全局关键帧重名，blocks 在浏览器里会弹得略大。
- 群组描边默认白色，可用 `ringColor` 配合背景。
- 群组溢出面板做了简化。
- 只支持角色包用到的 SVG/CSS 特性，不是通用 SVG 渲染器。

## 致谢

角色美术、数据、配色和动画来自 [Winkfold (`@winkfold/avatars`)](https://github.com/AdityaKodez/winkfold)，作者 Aditya（[@AdityaKodez](https://github.com/AdityaKodez)），MIT 协议。本移植与原作者无关联、未经其背书。

## License

MIT，见 [LICENSE](LICENSE)，其中包含原版 Winkfold 的版权声明。
