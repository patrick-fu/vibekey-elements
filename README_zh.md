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
  <a href="https://patrick-fu.github.io/vibekey-elements/?lang=zh">官网试按</a> · <a href="README.md">English</a> · <a href="docs/guide-zh.md">使用指南</a> · <a href="https://github.com/patrick-fu/vibekey-elements/releases">版本记录</a>
</p>

## 短按回车，长按粘贴

打开菜单栏的「按键」页，选中右侧的 <kbd>K2</kbd> 卡片。下方的短按保留「回车」，长按选 **⌘V（粘贴）**。按满 0.2 秒就能粘贴，不会多出一个换行。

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

点 **试按**，确认按钮已变为 **结束**。按 AU05 的中键、点左侧设备图上的中键，或按键盘上的 <kbd>2</kbd>，都能预览结果。点 **结束** 或关掉面板后，按键会执行绑定的动作。

## 还有三种用法

<img align="left" src="docs/images/readme/dial.png" width="54" alt="">

**转动旋钮读长文**<br>
左旋向下滚，右旋向上滚。选中旋钮按下的卡片，点短按旁的键盘图标，录入 <kbd>⌘</kbd> + <kbd>F</kbd> 并保存，即可按下查找。

<img align="left" src="docs/images/readme/mic.png" width="54" alt="">

**开会时控制麦克风**<br>
从菜单栏开关麦克风。降噪可选低、中、高三档，也可以关闭。

<img align="left" src="docs/images/readme/shell.png" width="54" alt="">

**让脚本点亮指示灯**<br>
脚本开始时用 [`vibekey hook working`](docs/guide-zh.md#状态灯) 让灯常亮，结束时用 `vibekey hook idle` 恢复默认灯效。

## 第一次连接

1. **安装应用**　[下载 DMG](https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg)，把 VibeKey Elements 拖到「应用程序」并启动。
2. **连接 AU05**　插入 2.4 GHz 接收器并打开设备，或用 USB 线连接。如果显示「等待设备响应」，按一下设备上的键唤醒它。
3. **授予权限**　按提示允许「输入监控」和「辅助功能」。点菜单栏图标，在「设置」里确认两项权限都已授予。

离线也能改键。打开「设备」调整指示灯和休眠时间，到「设置」切换语言或检查更新。

---

<p align="center">
  <a href="docs/guide-zh.md#排障">排障</a> · <a href="docs/guide-zh.md#命令行">命令行</a> · <a href="docs/guide-zh.md#从源码构建">源码构建</a> · <a href="https://github.com/patrick-fu/vibekey-elements/issues">反馈</a> · <a href="LICENSE">MIT</a><br>
  <sub>应用支持简体中文、英语和法语</sub>
</p>
