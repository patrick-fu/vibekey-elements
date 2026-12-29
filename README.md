<p align="center">
  <img src="docs/images/app-icon.png" width="96" alt="VibeKey Elements app icon">
</p>

<h1 align="center">VibeKey Elements</h1>

<p align="center">
  <strong>Three keys. One dial.</strong><br>
  Map your Ulanzi AU05 keys and control the mic and noise reduction from the Mac menu bar.
</p>

<p align="center">
  <a href="https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg"><strong>Download for Mac</strong></a>
  &nbsp;·&nbsp; Apple Silicon &nbsp;·&nbsp; macOS 13+
</p>

<p align="center">
  English · <a href="README_zh.md">简体中文</a> · <a href="https://github.com/patrick-fu/vibekey-elements/releases">Release notes</a> · <a href="docs/guide.md">CLI guide</a>
</p>

<p align="center">
  <img src="docs/images/controls.png" width="720" alt="Illustration of sample mappings for Fn, Return and ⌘⌫ next to a clickable dial">
</p>

## Tap for Return. Hold to paste.

Click the middle key’s tap action in the menu bar panel and choose **Enter**. Select **⌘V (Paste)** in the long press column. A quick tap now sends Return. Hold for 0.2 seconds and you get just Paste. Choose **Test** to try both without typing into the active window.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/en-dark.webp">
    <img src="docs/images/en.webp" width="500" alt="Menu bar panel with Return and Paste on the middle key and scrolling in both directions on the dial">
  </picture>
</p>

- **Reading a long document?** Set the dial to scroll down and up. Press it to trigger another shortcut.
- **On a call?** Switch the mic on or off, adjust noise reduction and check the battery from the menu bar.
- **Running a script?** Assign a shell command to a key or use [`vibekey hook`](docs/guide.md#status-lights) to show progress on the device.

## Connect your AU05

1. **Install the app.** Open the Apple-notarized DMG, drag VibeKey Elements to Applications and launch it. Look for the three keys and dial in the menu bar.
2. **Connect the device.** Plug in the 2.4 GHz receiver and turn on your AU05, or connect it by USB. Wake the device if you see “Receiver only”. You can edit mappings while disconnected.
3. **Try a key.** Allow Input Monitoring and Accessibility when prompted. Assign an action, choose **Test** and press a key on the AU05. Choose **Done** or close the panel to use your new shortcut.

## More options

The app speaks English, French and Simplified Chinese. Click the gear to adjust the lights, set standby and sleep timers or check for updates.

[Mappings and troubleshooting](docs/guide.md) · [Build from source](docs/guide.md#build-from-source) · [Website source](docs/index.html) · [MIT license](LICENSE)
