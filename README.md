<div align="center">

<img src="Resources/logo.svg" width="180" alt="StickyDock icon">

# StickyDock

**Pin your macOS Dock to one display. For good.**

A tiny menu bar app that stops the Dock from jumping to whichever screen your cursor happens to brush against.

[![Latest release](https://img.shields.io/github/v/release/jjgroenendijk/sticky-dock?style=for-the-badge&color=4f46e5&label=release)](https://github.com/jjgroenendijk/sticky-dock/releases/latest)
[![Release build](https://img.shields.io/github/actions/workflow/status/jjgroenendijk/sticky-dock/release.yml?style=for-the-badge&label=build)](https://github.com/jjgroenendijk/sticky-dock/actions/workflows/release.yml)
[![Downloads](https://img.shields.io/github/downloads/jjgroenendijk/sticky-dock/total?style=for-the-badge&color=06b6d4)](https://github.com/jjgroenendijk/sticky-dock/releases)
<br>
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-111827?style=flat-square&logo=apple&logoColor=white)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-111827?style=flat-square)
![Swift](https://img.shields.io/badge/Swift-native-f05138?style=flat-square&logo=swift&logoColor=white)

### [⬇️ Download the latest release](https://github.com/jjgroenendijk/sticky-dock/releases/latest)

</div>

---

## 😤 The problem

You have more than one display. You move your cursor down to the bottom of the *other* screen, maybe to reach a scroll bar or a window edge, and **whoosh**: the Dock moves over there. Again.

## 📌 The fix

StickyDock sits in your menu bar and keeps the Dock exactly where you want it. One toggle, no configuration.

| | |
|---|---|
| 🎚️ **One-click toggle** | Turn it on or off from the menu bar. |
| 🖥️ **Choose the display** | Pick which display keeps the Dock. By default, it's wherever the Dock is now. |
| 🔌 **Remembers your choice** | Your pick survives unplugging and reconnecting displays. |
| 🧭 **Any Dock position** | Works with the Dock at the bottom, left or right. |
| 🚀 **Launch at login** | Set it once and forget about it. |
| 🪶 **Featherweight** | A single native Swift file. No Electron, no background daemons, no network access. |

## ⚙️ How it works

macOS moves the Dock to a display when the cursor is pushed against that display's Dock edge. StickyDock watches mouse movement and keeps the cursor **one point short of that edge** on every display except the one you chose. The Dock never gets the signal to move.

Edges that lead to *another* display are never blocked, so you can still move the cursor freely between your screens.

```text
┌──────────────┐ ┌──────────────┐
│   Display 2  │ │   Display 3  │
│              │ │              │
└──────────────┘ └──── ✋ ──────┘   ← outer edge: cursor stops 1pt short
        ┌──────────────┐
        │   Display 1  │            ← edges into another display stay open
        │ [▭▭▭ Dock ▭▭]│            ← the Dock stays here 📌
        └──────────────┘
```

## 📦 Install

1. Download `StickyDock-x.y.z.dmg` from the [latest release](https://github.com/jjgroenendijk/sticky-dock/releases/latest).
2. Open it and drag **StickyDock** to **Applications**.
3. Launch it. The app isn't notarized, so macOS blocks it the first time. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. Or run this once:
   ```sh
   xattr -dr com.apple.quarantine /Applications/StickyDock.app
   ```
4. Grant **Accessibility** permission when asked (**System Settings → Privacy & Security → Accessibility**). StickyDock starts working as soon as you grant it.

> [!NOTE]
> StickyDock needs Accessibility access because it watches mouse movement and repositions the cursor. It does nothing else with it: no keystrokes, no screen contents, no network.

## 🎛️ Menu

| Item | What it does |
|---|---|
| **Keep Dock in Place** | The on/off toggle. The icon dims when it's off. |
| **Keep Dock On ›** | Choose which display keeps the Dock. |
| **Launch at Login** | Start StickyDock automatically. |
| **Quit StickyDock** | Quit the app. |

## 🛠️ Build from source

Requires the Xcode Command Line Tools.

```sh
git clone https://github.com/jjgroenendijk/sticky-dock.git
cd sticky-dock
./build.sh            # builds build/StickyDock.app
./build.sh install    # also copies it to /Applications
```

> [!TIP]
> Local builds are ad-hoc signed, so macOS asks for Accessibility permission again after every rebuild. To keep the permission across rebuilds, sign with your own certificate: `SIGN_IDENTITY="Apple Development: …" ./build.sh install`

| Path | What it is |
|---|---|
| `Sources/main.swift` | The whole app |
| `Resources/logo.svg` | App icon (turned into `.icns` at build time) |
| `scripts/` | Icon and DMG packaging helpers |
| `.github/workflows/release.yml` | Publishes a new release on every push to `main` |

## ❓ FAQ

<details>
<summary><b>Can I still reach the very bottom of my other displays?</b></summary>
<br>
Almost: the last row of pixels at the Dock edge is blocked on the other displays. In practice you won't notice.
</details>

<details>
<summary><b>The Dock is on the wrong display when I turn StickyDock on.</b></summary>
<br>
Move it once by pushing the cursor against the bottom of the display you picked. StickyDock only blocks the other displays.
</details>

<details>
<summary><b>Does it work with auto-hide?</b></summary>
<br>
Yes. Pick the display in the <b>Keep Dock On</b> menu, because StickyDock can't detect a hidden Dock's display on its own.
</details>

<details>
<summary><b>Intel Mac?</b></summary>
<br>
Releases are Apple Silicon only. On an Intel Mac, build from source after changing the <code>-target</code> line in <code>build.sh</code> to <code>x86_64-apple-macos13.0</code>.
</details>

---

<div align="center">
<sub>Made with 📌 for people with too many monitors.</sub>
</div>
