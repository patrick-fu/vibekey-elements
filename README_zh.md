<h1 align="center">
  <img src="docs/images/readme/vibekey.webp" width="100%" alt="VibeKey Elements · 优篮子 AU05 的 Mac 菜单栏工具">
</h1>

<p align="center">
  <strong>三颗键，一枚旋钮，十种操作。</strong><br>
  在 Mac 菜单栏里给优篮子 AU05 改键、试按，开关麦克风、调节降噪。
</p>

<p align="center">
  <a href="https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg"><img src="docs/images/readme/mac-zh.png" width="163" alt="下载 Mac 版 DMG"></a><br>
  <sub>Apple Silicon · macOS 13+ · 已通过 Apple 公证</sub>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="https://github.com/patrick-fu/vibekey-elements/releases">版本记录</a> · <a href="docs/guide-zh.md">使用指南</a> · <a href="docs/guide-zh.md#从源码构建">从源码构建</a>
</p>

## 短按回车，长按粘贴

打开菜单栏面板，找到中键 <kbd>K2</kbd>。保留默认的回车，把长按设为 **⌘V（粘贴）**。按满 0.2 秒就只会粘贴。

<p align="center">
<picture>
  <source media="(max-width: 640px) and (prefers-color-scheme: dark) and (prefers-reduced-motion: no-preference)" srcset="docs/images/readme/k2-zh-dark-mobile-demo.webp">
  <source media="(max-width: 640px) and (prefers-color-scheme: dark)" srcset="docs/images/readme/k2-zh-dark-mobile.webp">
  <source media="(max-width: 640px) and (prefers-reduced-motion: no-preference)" srcset="docs/images/readme/k2-zh-mobile-demo.webp">
  <source media="(max-width: 640px)" srcset="docs/images/readme/k2-zh-mobile.webp">
  <source media="(prefers-color-scheme: dark) and (prefers-reduced-motion: no-preference)" srcset="docs/images/readme/k2-zh-dark-demo.webp">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/k2-zh-dark.webp">
  <source media="(prefers-reduced-motion: no-preference)" srcset="docs/images/readme/k2-zh-demo.webp">
  <img src="docs/images/readme/k2-zh.webp" width="100%" alt="试按示例。轻点 K2 显示回车，按住 0.2 秒后面板高亮中键，显示 ⌘V 粘贴。">
</picture>
</p>

点 **试按**，按下中键或键盘上的 <kbd>2</kbd>，面板只显示结果。点 **结束** 或关闭面板后，快捷键才会执行。

## 还有三种用法

<img align="left" src="docs/images/readme/dial.png" width="54" alt="">

**转动旋钮读长文**<br>
左旋向下滚，右旋向上滚。把「旋钮按下」设为 <kbd>⌘</kbd> + <kbd>F</kbd>，就能随时查找。

<img align="left" src="docs/images/readme/mic.png" width="54" alt="">

**开会时控制麦克风**<br>
从菜单栏开关麦克风。降噪可选低、中、高三档，也可以关闭。

<img align="left" src="docs/images/readme/shell.png" width="54" alt="">

**让脚本点亮指示灯**<br>
脚本开始时用 [`vibekey hook working`](docs/guide-zh.md#状态灯) 让灯常亮，结束时用 `vibekey hook idle` 恢复默认灯效。

## 第一次连接

1. **安装应用**　[下载 DMG](https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg)，把 VibeKey Elements 拖到「应用程序」并启动。
2. **连接 AU05**　插入 2.4 GHz 接收器并打开设备，或用 USB 线连接。如果显示「等待设备响应」，按一下设备上的键唤醒它。
3. **授予权限**　按提示允许「输入监控」和「辅助功能」。点菜单栏里的三颗键和旋钮图标，开始改键。

离线也能改键。你可以选预设、录制快捷键，或给按键绑定 Shell 命令。点齿轮可以设置待机和休眠时间，或检查更新。

---

<p align="center">
  <a href="docs/guide-zh.md#排障">连接与排障</a> · <a href="docs/guide-zh.md#命令行">命令行</a> · <a href="https://github.com/patrick-fu/vibekey-elements/issues">反馈问题</a> · <a href="LICENSE">MIT 许可证</a><br>
  <sub>应用支持简体中文、英语和法语</sub>
</p>
