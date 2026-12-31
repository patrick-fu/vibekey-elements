# VibeKey Elements guide

[Back to the README](../README.md) · [简体中文](guide-zh.md)

## Map and test the controls

Open **Controls** in the menu bar panel. Click a control on the AU05 image or select its card on the right. The editor below has separate short and long press actions for K1, K2, K3 and the dial button. Left and right turns each have their own action.

- **Pick a preset.** Click the current action to choose Return, Paste, scrolling or another preset.
- **Record a shortcut.** Click the keyboard icon beside the action, press the combination, check the result and choose **Save**. Try `⌃⇧⇥` for left and `⌃⇥` for right to switch tabs in apps that support these shortcuts.
- **Run a script.** Click the terminal icon, enter a shell command and save. Check commands carefully since they run under your account.

### Short and long presses

- With long press off, the action runs as soon as you press the key.
- With a long press assigned, release before 0.2 seconds for a tap. Hold for at least 0.2 seconds to trigger only the long press. Single keys stay down until you release them. Shortcuts and commands run once.
- Choose **Ignore long presses** if you only want quick taps to trigger the action.

### Preview a mapping

Pressing the AU05 normally runs its actions, even with the panel open. Once connected and authorized, choose **Test** in **Controls**. Check that the button now says **Done**. Keys and dial actions are previewed. The mic and noise controls still change the device.

- Use the AU05 or click the keys and dial on the device image. Cards on the right select a control for editing.
- Press `1`, `2` or `3` for the keys, Space for the dial button, and the left or right arrow for dial turns. Leave text fields and the shortcut recorder first.
- Choose **Done** in **Controls** or close the panel to run actions again. Escape dismisses an active editor or confirmation and returns to Controls before exiting Test.

**In 1.7.0 and 1.7.1**, standby, a disconnect or switching tabs can end Test. Check the button when you return. If it says **Test**, click it again. The latest source keeps Test active through those changes.

## Command line

Open the [DMG](https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg) and run the included `vibekey` executable in Terminal. Dragging the app into Applications installs only the menu bar app.

```sh
cd "/Volumes/VibeKey Elements"
./vibekey help
./vibekey status
```

`status` waits up to two seconds for a device response. Run `./vibekey monitor` to watch key presses, dial turns and device notifications. Press Control-C to stop. Run `./vibekey config` to see the configuration path and values. If `~/.config/vibekey/config.json` is missing or unreadable, the CLI shows defaults. Remove personal paths, commands and credentials before sharing output.

The following commands change device settings. Run only the ones you need.

| Command | Effect |
| --- | --- |
| `./vibekey set-nr 2` | Set noise reduction to medium. Levels range from 0 (off) to 3 (high) |
| `./vibekey set-standby 1800` | Enter standby after 30 minutes. Use seconds, or 0 for never |
| `./vibekey set-sleep 3600` | Enter deep sleep after one hour |
| `./vibekey led 0 breathing 80` | Pulse channel 0 at 80% brightness. Channels range from 0 to 3 and brightness from 0 to 100. Modes include `solid`, `breathing`, `off` and `auto` |
| `./vibekey reset-led` | Return the lights to hardware control |

`reboot` restarts the AU05. `reset-hardware` resets hardware settings to factory defaults. To reset only the mappings, choose **Settings → Restore Default Keys**.

## Status lights

Call `./vibekey hook working` when a script starts and `./vibekey hook idle` when it finishes. For recurring use, copy the executable out of the DMG and use its full path in your script.

| State | Light |
| --- | --- |
| `thinking` | Breathing at 80% |
| `working` | Solid at 100% |
| `error` | Breathing at 100% |
| `idle` | Hardware control |

## Troubleshooting

- **Receiver only.** The receiver is connected. Switch on the AU05 or press a key to wake it. You can still edit mappings while waiting for the device to respond. Mic and noise controls require a response.
- **Shortcuts don’t fire.** Exit Test in **Controls**. Open **Settings → System Permissions**. Input Monitoring reads device events and Accessibility allows the app to send shortcuts.
- **Battery drain.** Check the standby timer and **Keep alive** in **Device**. Keep alive suspends idle power saving. The app still pauses heartbeats and polling when the Mac sleeps.
- **Updates and language.** Choose **Settings → Check for Updates…**. When automatic checks are enabled, Sparkle checks every seven days by default. In **Settings → General → Language**, select System Default, English, French or Simplified Chinese. Use `VIBEKEY_LANG=fr ./vibekey status` for localized status text in Terminal.

```sh
log stream --predicate 'subsystem == "com.patrickfu.vibekey"' --level debug
log show --predicate 'subsystem == "com.patrickfu.vibekey" and category == "Power"' --last 12h
```

Stop the live stream with Control-C. The app also writes local events to `~/Library/Logs/VibeKeyElements/events.jsonl` with file permissions `0600`. Review the log before sharing.

## Build from source

On an Apple Silicon Mac with Xcode 15 or later, run these commands from the repository root.

```sh
swift test --parallel
./scripts/build-app.sh arm64
.build/release/vibekey help
```

The app is built at `.build/release/VibeKey Elements.app`. [VibeKeyCore](../Sources/VibeKeyCore/) handles USB HID communication, device state and actions. [VibeKeyElementsUI](../Sources/VibeKeyElementsUI/) provides the panel and shortcut recorder. The [menu bar app](../Sources/VibeKeyElementsApp/) and [CLI](../Sources/vibekey-cli/) share the core library.
