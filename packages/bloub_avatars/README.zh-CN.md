<p align="center">
  <img src="https://raw.githubusercontent.com/xcc3641/flutter_avatars/main/packages/bloub_avatars/doc/demo.gif" width="640" alt="扁平和毛绒两种 Bloub 头像在思考，然后变形成六边形">
</p>

<h1 align="center">bloub_avatars</h1>

<p align="center">
  Flutter 动画头像，扁平和毛绒两种风格。14 种可变形外形、16 种表情、15 种状态。<br />
  <a href="https://github.com/meowsora/bloub">Bloub</a>（作者 Jérémy Perret 与 MeowSora）的<b>非官方 Flutter 移植</b>。<br />
  平面头像基于 Bloub v2.0.1，毛绒头像基于 Bloub v1.0.0，两部分都是 <a href="LICENSE">MIT</a>。
</p>

<p align="center">
  <a href="https://github.com/xcc3641/flutter_avatars/blob/main/packages/bloub_avatars/README.md">English</a> · <b>简体中文</b>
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

Bloub 的引擎逐行移植成纯 Dart，直接画在 `Canvas` 上。不用 WebView，不联网，没有原生代码。Golden 测试逐帧对照原版 TypeScript 引擎：平面对照 v2.0.1，毛绒逻辑对照 v1.0.0。

## 上游版本

| 部分 | Bloub 版本 | 许可 |
| --- | --- | --- |
| `BloubBot` 和共享引擎 | v2.0.1（`acac622`） | MIT |
| `PlushBot` 和 45 张毛绒贴图 | v1.0.0（`d832de5`） | MIT |

Bloub 在 commit `e712fad5` 之后新增的毛绒内容使用 PolyForm Noncommercial 许可，本包一概不含。

### Bloub v2 改了什么

- **平面头像和引擎**：源码与 v1.0.0 完全相同，平面输出不变。v2 新增了一条测试：切换帧率上限后不保留旧节奏。本移植有同样的测试，已通过。
- **Playground**：尺寸滑杆改为 16–320 px、步长 1 px，example 已同步。
- **毛绒头像**：小尺寸自定义外形的眼睛加宽、默认视线更靠中间、染色毛发阴影更深。这些是 PolyForm Noncommercial，没有移植，`PlushBot` 保持 v1.0.0 的表现。
- **许可和构建**：毛绒许可拆分、改用 TypeScript 7 构建，都不影响本移植。

## 特性

- **`BloubBot`**：扁平头像，外形可变形，带眼睛镂空、眨眼、粒子、环绕光弧和通知角标
- **`PlushBot`**：毛绒贴图头像，6 个角色，或把 14 种外形染成任意颜色
- **15 种状态**：idle、thinking、wink、wide、alert、notify、exclaim、sleep、egg、hexagon、play、orbit、burst、comet、swirl
- **16 种表情**，也可以自定义 `BloubExpression`
- **跟随**：眼睛跟着鼠标转
- **定时序列**：`cycle`、`playing`、`block`、`elapsed` 和控制器
- **毛绒转场**：flip、pop、warp、dissolve、cut
- **静帧**：`frozenAt`，适合列表和截图

## 安装

```yaml
dependencies:
  bloub_avatars: ^0.2.0
```

## 用法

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

// 毛绒角色。
PlushBot(
  size: 96,
  character: PlushCharacter.nexo,
  state: PlushState.thinking,
)

// 用任意外形和颜色做毛绒，切换时播放转场。
PlushBot(
  shape: BloubShape.hexagon,
  color: const Color(0xFF3B93F0),
  transition: PlushTransition.warp,
)

// 定时循环多个状态（单位：秒）。
BloubBot(
  cycle: const [Block(BloubState.idle, 2), Block(BloubState.thinking, 3)],
  playing: true,
)
```

## 参数

| 参数 | 组件 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `size` | 两者 | `320` | 宽高，逻辑像素。 |
| `shape` | 两者 | `circle` | 14 种 `BloubShape` 之一。`PlushBot` 设了 `character` 时忽略。 |
| `color` | 两者 | ink | 任意不透明 `Color`，预设见 `BloubColor`。 |
| `expression` | 两者 | `neutral` | 默认表情，状态可以临时覆盖。 |
| `state` | 两者 | `idle` | 扁平用 `BloubState`，毛绒用 `PlushState`。 |
| `follow` | 两者 | `false` | 眼睛跟随鼠标。和原版一样忽略触摸。 |
| `paused` | 两者 | `false` | 等正在播放的过渡结束后停下。 |
| `frozenAt` | 两者 | – | 固定在第几秒的姿态并停表。 |
| `fps` | 两者 | 屏幕刷新率 | 帧率上限。 |
| `paper` | 扁平 | `#f9f9f9` | 眼睛后面的颜色，和背景一致时看起来像镂空。 |
| `cycle`、`playing`、`block`、`elapsed` | 扁平 | – | `Block(state, 秒)` 组成的定时序列。 |
| `gaze` | 扁平 | – | 用 `GazeScript` 编排视线。 |
| `controller` | 扁平 | – | `BloubBotController`，提供 `seek`、`renderAt`、`clock`。 |
| `character` | 毛绒 | – | `nexo`、`vita`、`cloe`、`malu`、`yoshi`、`fred`。 |
| `transition` | 毛绒 | `flip` | 身体切换方式：`flip`、`pop`、`warp`、`dissolve`、`cut`。 |
| `eyeScale` | 毛绒 | `1` | 眼睛大小，`0` 隐藏眼睛。 |

## 示例

`example/` 复刻了原版 playground：外形、颜色、表情、转场、尺寸滑杆、跟随，以及全部状态的图库。

```sh
cd example && flutter run -d chrome
```

打开 `?compare` 可以看到 5×5 对照网格，用来和原版并排比对。

## 与原版的差异

- 组件参数用枚举（`BloubShape`、`BloubState`、`PlushCharacter`）代替字符串 id，用 Flutter `Color` 代替 CSS 颜色。
- 离屏暂停靠 Flutter 的 `TickerMode`，不是 `IntersectionObserver` 和页面可见性，没有 `autoPause` 参数。
- 毛绒 warp 用贴图三角网格实现，不用 WebGL。采样方式与原着色器一致，但像素不完全相同。
- dissolve 的噪声由 Dart 生成，观感一致，但和浏览器 `feTurbulence` 不是逐像素相同。
- 扁平眼睛遮罩用图层混合模式实现，不是 SVG `<mask>`。
- 毛绒贴图加载失败时保留上一个身体；一张都没加载成功时改画扁平头像。

## 未移植

- React 和 SVG 专属参数：`className`、`style`、`layer`、`assetBase` 和服务端渲染。
- 极小 SVG 尺寸下的眼睛亚像素防抖。
- 粒子 API 的 `DotRender.color` 字段。
- Bloub v2 的毛绒改动（见上）。它们使用 PolyForm Noncommercial 许可。

## 致谢

动画数据和算法来自 [Bloub](https://github.com/meowsora/bloub)，作者 Jérémy Perret 与 MeowSora：平面头像和引擎取自 v2.0.1，毛绒头像和 45 张贴图取自 v1.0.0，都是 MIT 许可。Bloub 本身基于 Jérémy Perret 的 Bloub v0.7.0。本移植与原作者无关，也未获其背书。

## 许可

MIT。见 [LICENSE](LICENSE)，其中包含 Bloub 上游的许可声明。
