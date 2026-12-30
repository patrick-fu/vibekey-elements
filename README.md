<h1 align="center">
  <img src="docs/images/readme/vibekey.webp" width="100%" alt="VibeKey Elements · Mac menu bar controls for the Ulanzi AU05">
</h1>

<p align="center">
  <strong>Three keys. One dial. Ten actions.</strong><br>
  Map your Ulanzi AU05 keys and control the mic and noise reduction from the Mac menu bar.
</p>

<p align="center">
  <a href="https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg"><img src="docs/images/readme/mac-en.png" width="213" alt="Download for Mac (DMG)"></a><br>
  <sub>Apple Silicon · macOS 13+ · Notarized by Apple</sub>
</p>

<p align="center">
  <a href="README_zh.md">简体中文</a> · <a href="https://github.com/patrick-fu/vibekey-elements/releases">Releases</a> · <a href="docs/guide.md">Guide</a> · <a href="docs/guide.md#build-from-source">Build</a>
</p>

## Tap for Return. Hold to paste.

In the menu bar panel, find the middle key <kbd>K2</kbd>. Keep Return for a short press. Choose **⌘V (Paste)** under **Long press**. Hold for 0.2 seconds to paste without adding a line break.

<p align="center">
<picture>
  <source media="(max-width: 640px) and (prefers-color-scheme: dark) and (prefers-reduced-motion: no-preference)" srcset="docs/images/readme/k2-en-dark-mobile-demo.webp">
  <source media="(max-width: 640px) and (prefers-color-scheme: dark)" srcset="docs/images/readme/k2-en-dark-mobile.webp">
  <source media="(max-width: 640px) and (prefers-reduced-motion: no-preference)" srcset="docs/images/readme/k2-en-mobile-demo.webp">
  <source media="(max-width: 640px)" srcset="docs/images/readme/k2-en-mobile.webp">
  <source media="(prefers-color-scheme: dark) and (prefers-reduced-motion: no-preference)" srcset="docs/images/readme/k2-en-dark-demo.webp">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/k2-en-dark.webp">
  <source media="(prefers-reduced-motion: no-preference)" srcset="docs/images/readme/k2-en-demo.webp">
  <img src="docs/images/readme/k2-en.webp" width="100%" alt="Test mode shows Return for a tap on K2. Holding it for 0.2 seconds highlights the middle row and shows ⌘V (Paste).">
</picture>
</p>

Choose **Test** and press the middle key or <kbd>2</kbd> on your keyboard. The panel previews the action without typing into the active window. Choose **Done** or close the panel to use the shortcut.

## More ways to use the AU05

<img align="left" src="docs/images/readme/dial.png" width="54" alt="">

**Read with the dial**<br>
Turn left to scroll down and right to scroll up. Assign <kbd>⌘</kbd> + <kbd>F</kbd> to the dial press to search the page.

<img align="left" src="docs/images/readme/mic.png" width="54" alt="">

**Control the mic during a call**<br>
Switch the mic on or off and set noise reduction to Off, Low, Mid or High.

<img align="left" src="docs/images/readme/shell.png" width="54" alt="">

**Light up the AU05 from a script**<br>
Call [`vibekey hook working`](docs/guide.md#status-lights) at the start of a script and `vibekey hook idle` at the end.

## Connect your AU05

1. **Install the app.** [Download the DMG](https://github.com/patrick-fu/vibekey-elements/releases/latest/download/VibeKey-Elements-macOS-arm64.dmg), drag VibeKey Elements to Applications and launch it.
2. **Connect the device.** Plug in the 2.4 GHz receiver and turn on the AU05, or connect it by USB. If you see “Receiver only”, press a key on the device to wake it.
3. **Grant access.** Allow Input Monitoring and Accessibility when prompted. Click the three keys and dial in the menu bar to start mapping.

Even while disconnected, you can pick a preset, record a shortcut or bind a shell command to a key. Click the gear to set standby and sleep timers or check for updates.

---

<p align="center">
  <a href="docs/guide.md#troubleshooting">Troubleshooting</a> · <a href="docs/guide.md#command-line">CLI</a> · <a href="https://github.com/patrick-fu/vibekey-elements/issues">Issues</a> · <a href="LICENSE">MIT</a><br>
  <sub>Available in English, French and Simplified Chinese</sub>
</p>
