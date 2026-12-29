# VibeKey Elements guide

[Back to the README](../README.md) · [简体中文](guide-zh.md)

## Map and test the controls

K1, K2, K3 and the dial button each support a tap and a long press. Turning left and right gives you two more actions. Click an action to choose a preset, record a shortcut or enter a shell command. Check commands carefully since they run under your account.

- With long press off, the action runs as soon as you press the key.
- With a long press assigned, release before 0.2 seconds for a tap. Hold for at least 0.2 seconds to trigger only the long press. Single keys stay down until you release them. Shortcuts and commands run once.
- Choose **Ignore long presses** if you only want quick taps to trigger the action.

Once the AU05 is connected and permissions are granted, choose **Test**. Use the device, click a row or press `1`, `2`, `3`, Space or the left and right arrow keys. The panel previews the mapping without running it. Choose **Done** or close the panel to resume normal use.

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

`reboot` restarts the AU05. `reset-hardware` resets hardware settings to factory defaults. To reset only the mappings, choose **Restore Default Keys** in the app.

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
- **Shortcuts don’t fire.** Exit Test mode. Click the gear to check permissions. Input Monitoring reads device events and Accessibility allows the app to send shortcuts.
- **Battery drain.** Check whether the option to stay connected is on. It suspends idle power saving. When the Mac sleeps, the app still pauses heartbeats and polling. The commands below show live logs and the last 12 hours of power events.
- **Updates and language.** Click the gear and choose **Check for Updates…**. When automatic checks are enabled, Sparkle checks every seven days by default. Choose English, French or Simplified Chinese in System Settings → General → Language & Region → Applications. Use `VIBEKEY_LANG=fr ./vibekey status` for localized status text in Terminal.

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

The app is built at `.build/release/VibeKey Elements.app`. [VibeKeyCore](../Sources/VibeKeyCore/) handles USB HID communication, device state and actions. The [menu bar app](../Sources/VibeKeyElementsApp/) and [CLI](../Sources/vibekey-cli/) share this Swift library.
