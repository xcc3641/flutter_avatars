# flutter_avatars

Flutter 动画头像，原生绘制，不用 WebView，不联网。

[English](README.md) · **简体中文**

| 包 | 适合 | 安装来源 |
| --- | --- | --- |
| [winkfold_avatars](packages/winkfold_avatars/README.zh-CN.md) | 用户头像：给一个名字，永远得到同一个角色 | [pub.dev](https://pub.dev/packages/winkfold_avatars) |
| [bloub_avatars](packages/bloub_avatars/README.zh-CN.md) | 助手或吉祥物：用动作表示正在做什么 | Git |

## winkfold_avatars

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="doc/banner-dark.gif">
  <img src="doc/banner-light.gif" width="864" alt="一排 8 个 Winkfold 头像在眨眼、晃动">
</picture>

86 个手绘角色，适合个人主页、成员列表和评论区。会眨眼、跳动，也会对触摸做出反应。

```yaml
dependencies:
  winkfold_avatars: ^0.1.0
```

```dart
WinkfoldAvatar(name: 'Ada Lovelace')
```

[完整文档](packages/winkfold_avatars/README.zh-CN.md)

## bloub_avatars

<img src="packages/bloub_avatars/doc/demo.gif" width="640" alt="扁平和毛绒两种 Bloub 头像在思考，然后变形成六边形">

扁平或毛绒角色，14 种外形、16 种表情，有思考、通知、睡觉等状态。适合聊天机器人和状态提示。

还没发布到 pub.dev，用 git 依赖：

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

[完整文档](packages/bloub_avatars/README.zh-CN.md)

## 致谢与许可

两个包都是非官方移植，与原作者无关联：

- winkfold_avatars：[Winkfold](https://github.com/AdityaKodez/winkfold)，作者 Aditya。[MIT](packages/winkfold_avatars/LICENSE)
- bloub_avatars：[Bloub](https://github.com/meowsora/bloub)，作者 Jérémy Perret 与 MeowSora。[MIT](packages/bloub_avatars/LICENSE)
