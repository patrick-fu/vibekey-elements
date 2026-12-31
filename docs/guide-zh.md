# VibeKey Elements 使用指南

[返回首页](../README_zh.md) · [English](guide.md)

## 改键和试按

打开菜单栏图标，选择「按键」。在左侧 AU05 图上点要改的控件，或选右侧对应卡片。下方编辑区可以分别设置 K1、K2、K3 和旋钮按下的短按与长按。左旋和右旋各有一个独立动作。

- **选预设**　点当前动作，从列表选择回车、粘贴、滚动等操作。
- **录制快捷键**　点对应行的键盘图标，按下组合键，核对结果后点「保存」。例如给左旋录入 `⌃⇧⇥`，给右旋录入 `⌃⇥`，即可在支持这组快捷键的应用中切换标签页。
- **运行脚本**　点终端图标，填写 Shell 命令并保存。命令会以你的账号运行，请先确认内容。

### 短按和长按

- 没有设置长按时，按下立即触发。
- 设置长按后，0.2 秒内松手触发短按。按满 0.2 秒只触发长按。单键会保持到松手，组合键和命令只执行一次。
- 若只想在轻点时执行动作，长按一栏选「忽略长按」。

### 先确认试按状态

普通模式下，按 AU05 会执行绑定的动作，即使面板正开着。连接并授权后，在「按键」页点「试按」，确认按钮已变为「结束」。按键和旋钮的映射只在面板中预览，麦克风和降噪开关仍会调节设备。

- 操作 AU05，或点左侧设备图上的键帽或旋钮。右侧卡片只用于选择要编辑的控件。
- 键盘上的 `1`、`2`、`3` 对应三颗键，空格对应按下旋钮，左右方向键对应旋转。请先退出输入框和快捷键录制。
- 要恢复执行，在「按键」页点「结束」或关闭面板。按 Esc 会先退出录制或编辑、收起确认框、返回「按键」页，再退出试按。

**使用 1.7.0 或 1.7.1 时**，待机、断连或切换页签可能结束试按。回来后先看按钮，若显示「试按」就重新开启。新版源码在这些状态变化期间会保持试按。

## 命令行

打开 [DMG](https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg) 后，可以直接在终端运行随附的 `vibekey`。拖动应用到「应用程序」只会安装菜单栏应用。

```sh
cd "/Volumes/VibeKey Elements"
./vibekey help
./vibekey status
```

`status` 最多等待设备回复 2 秒。用 `./vibekey monitor` 观察按键、旋钮和设备通知，按 Control-C 退出。`./vibekey config` 显示配置路径和内容。如果 `~/.config/vibekey/config.json` 不存在或无法读取，命令会显示默认值。分享配置前先删去私人路径、命令和凭据。

以下命令会改动设备设置，按需单独运行。

| 命令 | 效果 |
| --- | --- |
| `./vibekey set-nr 2` | 降噪调至中档。0 关闭，1 低，2 中，3 高 |
| `./vibekey set-standby 1800` | 闲置 30 分钟后待机。单位为秒，0 表示从不待机 |
| `./vibekey set-sleep 3600` | 1 小时后深度休眠 |
| `./vibekey led 0 breathing 80` | 通道 0 以 80% 亮度呼吸。通道为 0 至 3，亮度为 0 至 100，模式可选 `solid`、`breathing`、`off`、`auto` |
| `./vibekey reset-led` | 让设备恢复默认灯效 |

`reboot` 会重启 AU05。`reset-hardware` 会把硬件设置恢复到出厂状态。只想重置按键时，打开「设置 → 恢复默认按键」。

## 状态灯

脚本可以在任务开始时执行 `./vibekey hook working`，结束后执行 `./vibekey hook idle`。需要长期使用时，先将 DMG 里的可执行文件复制到本机，在脚本里用它的完整路径。

| 状态 | 指示灯 |
| --- | --- |
| `thinking` | 80% 亮度呼吸 |
| `working` | 100% 亮度常亮 |
| `error` | 100% 亮度呼吸 |
| `idle` | 恢复硬件默认控制 |

## 排障

- **等待设备响应。** 接收器已连接。打开 AU05 或按键唤醒它。此时仍可改键，麦克风与降噪需要等设备回复。
- **按了没反应。** 检查「按键」页是否还在试按，再到「设置 → 系统授权检测」检查授权。「输入监控」用于读取设备事件，「辅助功能」用于发送快捷键。
- **待机耗电。** 在「设备」页检查「保持连接」和闲置待机时间。启用保持连接会暂停闲置省电。Mac 休眠时仍会暂停心跳和轮询。
- **更新与语言。** 打开「设置 → 检查更新…」。启用自动检查后，Sparkle 默认每 7 天检查一次。在「设置 → 通用 → 语言」选择跟随系统、简体中文、英语或法语。命令行可用 `VIBEKEY_LANG=fr ./vibekey status` 切换本地化状态文字。

```sh
log stream --predicate 'subsystem == "com.patrickfu.vibekey"' --level debug
log show --predicate 'subsystem == "com.patrickfu.vibekey" and category == "Power"' --last 12h
```

实时查看时用 Control-C 退出。应用还会将本机事件写入 `~/Library/Logs/VibeKeyElements/events.jsonl`，文件权限为 `0600`。分享前请检查日志内容。

## 从源码构建

在装有 Xcode 15 或更高版本的 Apple Silicon Mac 上，进入仓库根目录运行以下命令。

```sh
swift test --parallel
./scripts/build-app.sh arm64
.build/release/vibekey help
```

生成的应用位于 `.build/release/VibeKey Elements.app`。[VibeKeyCore](../Sources/VibeKeyCore/) 负责 USB HID 通信、设备状态和动作执行，[VibeKeyElementsUI](../Sources/VibeKeyElementsUI/) 实现面板与快捷键录制。[菜单栏应用](../Sources/VibeKeyElementsApp/) 和 [CLI](../Sources/vibekey-cli/) 共用核心库。
