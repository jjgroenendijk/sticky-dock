<p align="center"><img src="Resources/logo.svg" width="160" alt="StickyDock logo"></p>

# StickyDock

A tiny menu bar app that stops the macOS Dock from jumping to another display.

The Dock moves to a display when you push the cursor against that display's bottom
edge. StickyDock keeps the cursor one point short of that edge on every display
except the one you choose, so the Dock stays where it is. (The same applies to the
left or right edge if your Dock is on the side.) An edge that leads to another
display is never blocked.

## Build & run

```sh
./build.sh            # builds build/StickyDock.app
./build.sh install    # also copies it to ~/Applications
open ~/Applications/StickyDock.app
```

On first launch, grant **Accessibility** permission (System Settings → Privacy &
Security → Accessibility). The app starts working as soon as you grant it.

## Menu

- **Keep Dock in Place**: the on/off toggle
- **Keep Dock On**: which display the Dock should stay on (by default, the one it is on now)
- **Launch at Login**

Requires macOS 13 or newer.
