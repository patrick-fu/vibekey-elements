<p align="center">
  <img src="docs/images/app-icon.png" width="96" alt="VibeKey Elements 应用图标">
</p>

<h1 align="center">VibeKey Elements</h1>

<p align="center">
  <strong>三颗键，一枚旋钮。</strong><br>
  在 Mac 菜单栏里给优篮子 AU05 改键，控制麦克风和降噪。
</p>

<p align="center">
  <a href="https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg"><strong>下载 Mac 版</strong></a>
  &nbsp;·&nbsp; Apple Silicon &nbsp;·&nbsp; macOS 13+
</p>

<p align="center">
  <a href="README.md">English</a> · 简体中文 · <a href="https://github.com/patrick-fu/vibekey-elements/releases">版本记录</a> · <a href="docs/guide-zh.md">命令行指南</a>
</p>

<p align="center">
  <img src="docs/images/controls.png" width="720" alt="示例键位示意图，三颗键分别映射为 Fn、回车和 ⌘⌫，右侧是可按下的旋钮">
</p>

## 一颗键，短按回车，长按粘贴

在菜单栏里点「中键」的短按动作，选「Enter (回车)」。再点同一行的长按动作，选「⌘V (粘贴)」。现在轻点就能回车，按满 0.2 秒只会粘贴。两种操作都可以先在「试按」里练习，不会把内容发到当前窗口。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/zh-dark.webp">
    <img src="docs/images/zh.webp" width="460" alt="菜单栏面板示例，中键短按回车、长按粘贴，旋钮左右旋转分别向下和向上滚动">
  </picture>
</p>

- **看文档**时，把旋钮左右旋转设为向下和向上滚动。按下旋钮还能用另一个快捷键。
- **开会**时，从菜单栏开关麦克风、选择降噪档位，顺便看一眼剩余电量。
- **跑脚本**时，可以让按键执行 Shell 命令，也可以让脚本通过 [`vibekey hook`](docs/guide-zh.md#状态灯) 用灯效提示任务进度。

## 第一次连接

1. **安装。** 打开已通过 Apple 公证的 DMG，将 VibeKey Elements 拖到「应用程序」并启动。点菜单栏里三颗键和旋钮的图标。
2. **连接。** 插入 2.4 GHz 接收器并打开 AU05，或用 USB 线连接。如果显示「等待设备响应」，先唤醒 AU05。离线也能编辑映射。
3. **试按。** 按提示授予「输入监控」和「辅助功能」权限。配好一个动作，点「试按」，按一下设备上的键。点「结束」或关掉面板后，新映射就能正常执行。

## 更多用法

应用支持简体中文、英语和法语。点齿轮可以调整指示灯、待机与休眠时间，也可以手动检查更新。

[按键与排障指南](docs/guide-zh.md) · [从源码构建](docs/guide-zh.md#从源码构建) · [主页源码](docs/index.html) · [MIT 许可证](LICENSE)
