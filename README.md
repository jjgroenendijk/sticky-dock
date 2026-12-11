<p align="center"><img src="Resources/logo.svg" width="160" alt="StickyDock logo"></p>

# StickyDock

A tiny menu bar app that stops the macOS Dock from jumping to another display.

The Dock moves to a display when you push the cursor against that display's bottom
edge. StickyDock keeps the cursor one point short of that edge on every display
except the one you choose, so the Dock stays where it is. (The same applies to the
left or right edge if your Dock is on the side.) An edge that leads to another
display is never blocked.

## Install

Download the latest `StickyDock-x.y.z.dmg` from
[Releases](https://github.com/jjgroenendijk/sticky-dock/releases/latest), open it and
drag StickyDock to Applications. Requires an Apple Silicon Mac.

The app is not notarized, so macOS blocks it the first time you open it. Go to
**System Settings → Privacy & Security**, scroll down and click **Open Anyway**.
Or run this once in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/StickyDock.app
```

## Build from source

```sh
./build.sh            # builds build/StickyDock.app
./build.sh install    # also copies it to /Applications
open /Applications/StickyDock.app
```

On first launch (either way), grant **Accessibility** permission (System Settings → Privacy &
Security → Accessibility). The app starts working as soon as you grant it.

## Menu

- **Keep Dock in Place**: the on/off toggle
- **Keep Dock On**: which display the Dock should stay on (by default, the one it is on now)
- **Launch at Login**

Requires macOS 13 or newer.
