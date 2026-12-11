<div align="center">

<img src="Resources/logo.svg" width="160" alt="StickyDock icon">

# StickyDock

Keep the macOS Dock on one display.

[![Latest release](https://img.shields.io/github/v/release/jjgroenendijk/sticky-dock?style=flat-square&color=4f46e5)](https://github.com/jjgroenendijk/sticky-dock/releases/latest)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-111827?style=flat-square&logo=apple&logoColor=white)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-111827?style=flat-square)

**[Download](https://github.com/jjgroenendijk/sticky-dock/releases/latest)**

</div>

---

With more than one display, the Dock jumps to whichever screen you push the cursor against at the bottom. StickyDock is a menu bar toggle that stops this: it keeps the cursor one point short of that edge on every display except the one you choose.

## Install

1. Download the `.dmg` from the [latest release](https://github.com/jjgroenendijk/sticky-dock/releases/latest) and drag StickyDock to Applications.
2. The app is not notarized, so macOS blocks the first launch. Click **Open Anyway** in **System Settings → Privacy & Security**, or run:
   ```sh
   xattr -dr com.apple.quarantine /Applications/StickyDock.app
   ```
3. Grant **Accessibility** permission when asked. It's needed to watch and reposition the cursor.

## Build from source

```sh
./build.sh install
```
