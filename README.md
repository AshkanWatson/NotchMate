<p align="center">
  <img src="Documentation/icon.png" width="128" height="128" alt="NotchMate icon">
</p>

<h1 align="center">NotchMate</h1>

<p align="center">
  A free, open-source notch companion for macOS.<br>
  Hover the MacBook notch to reveal a clock, your battery and what's playing, then move away and it hides again.
</p>

<p align="center">
  <a href="https://github.com/AshkanWatson/NotchMate/actions/workflows/ci.yml"><img src="https://github.com/AshkanWatson/NotchMate/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/AshkanWatson/NotchMate/releases"><img src="https://img.shields.io/github/v/release/AshkanWatson/NotchMate?sort=semver" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-black" alt="macOS 13+">
  <img src="https://img.shields.io/badge/Swift-5.9%2B-orange" alt="Swift 5.9+">
</p>

---

## What is NotchMate?

The notch takes up the middle of your menu bar and does nothing with it. NotchMate turns it into a small, useful
surface:

- **At rest**, NotchMate is exactly the size and shape of the notch, so on a notched MacBook you don't see it.
- **Hover over the notch** and a panel springs out of it with the time, date, battery and media controls.
- **Move away**, or click anywhere else, and it shrinks back.

It's made for MacBooks with a notch: MacBook Pro 14" and 16" (2021 and later) and MacBook Air (M2 and later). On
other Macs it can draw a *virtual notch* instead.

NotchMate is a menu bar app with no Dock icon. It uses only public macOS APIs, doesn't need Accessibility or
Screen Recording permission, and collects no data.

## Screenshots

**Main interface:** date and battery beside the notch, clock and Now Playing below.

![The expanded NotchMate panel with the clock and Now Playing](Documentation/Screenshots/main-interface.png)

| At rest | Hovering |
|---|---|
| ![NotchMate at rest: a notch shape in the menu bar](Documentation/Screenshots/compact.png) | ![The panel expanded from the notch](Documentation/Screenshots/notch-interaction.png) |

| Settings | Matching the system appearance (optional) |
|---|---|
| ![The NotchMate settings window](Documentation/Screenshots/settings.png) | ![The panel in the light system appearance](Documentation/Screenshots/system-appearance.png) |

> These are unedited crops of the real app, [captured automatically](CI_CD.md#screenshots) on a GitHub Actions Mac.
> That Mac has no notch and no battery, so you see the **virtual notch** and no battery level.

## Features

| | |
|---|---|
| **Real notch detection** | Reads the notch's size and position from macOS, with nothing hard-coded per model. |
| **Clock and date** | A large clock, with the date beside the notch. |
| **Battery** | Charge level and charging state, updated live. Hidden on Macs without a battery. |
| **Now Playing** | Track, artist and previous/play/pause/next for **Music** and **Spotify**. |
| **Multiple displays** | Uses the notched display by default and adapts when displays or resolutions change. |
| **Virtual notch** | A menu-bar-height notch for displays without one. You can turn it off. |
| **Native animation** | An interruptible spring animation that respects *Reduce motion*. |
| **Configurable** | Hover delays and area, panel size and style, display, widgets, haptics, launch at login. |
| **No third-party dependencies** | Only Swift, SwiftUI, AppKit and IOKit. |

## Requirements

| | |
|---|---|
| **macOS** | 13 Ventura or later. Automated tests run on macOS 15. |
| **Recommended Mac** | MacBook Pro 14"/16" (2021 and later) or MacBook Air (M2 and later). |
| **Other Macs** | Supported with the virtual notch. |
| **Processor** | Apple silicon or Intel: the app is universal. |
| **Permissions** | None for the notch, clock and battery. *Automation* for Now Playing (optional). |

## Installation

1. Download **`NotchMate-x.y.z.dmg`** from the [Releases page](https://github.com/AshkanWatson/NotchMate/releases).
2. Open it and drag **NotchMate** onto **Applications**.
3. Open NotchMate from Applications. Its icon appears in the menu bar.
4. Move your pointer to the notch.

### First launch

Each release's notes say whether it is **signed and notarized** or an **unsigned build**. A notarized release just
opens. macOS blocks an unsigned one the first time; if you trust the download:

1. Try to open NotchMate once, then dismiss the warning.
2. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to NotchMate.
3. Confirm. You only need to do this once per version.

### Permissions

The first time you expand the notch while Music or Spotify is running, macOS asks whether NotchMate may control it.
If you decline, everything except Now Playing still works. You can change this in **System Settings → Privacy &
Security → Automation**.

### Uninstalling

Turn off *Launch at login* if you enabled it, quit NotchMate from its menu bar icon, and move it to the Trash.

## Usage

Hover over the notch to open the panel. The gear in the panel, or **Settings…** in the menu bar icon, opens the
settings:

| Setting | Default | Notes |
|---|---|---|
| Launch at login | Off | |
| Expand when hovering over the notch | On | When off, open the panel from the menu bar icon. |
| Open delay | 0.12 s | Stops the panel opening when you only pass the top of the screen. |
| Close delay | 0.35 s | Grace period if the pointer slips out. |
| Hover area padding | 8 pt | Extra hover area around the notch. |
| Haptic feedback on expand | On | |
| Panel style | Notch (always black) | Or *Match system appearance*. |
| Panel width / height | 520 × 170 pt | Limited to what fits the display. |
| Show on | Display with a notch, else main display | Or *Built-in display*, or *Display with the menu bar*. |
| Virtual notch on displays without one | On | With adjustable width. |
| Widgets | All on | Clock, Battery, Now Playing. |

## Development

You need **Xcode 16 or later** and a version of macOS that runs it.
[SwiftLint](https://github.com/realm/SwiftLint) is optional (`brew install swiftlint`).

```bash
git clone https://github.com/AshkanWatson/NotchMate.git
cd NotchMate
open NotchMate.xcodeproj
```

Select the **NotchMate** scheme and **My Mac**, then press **⌘R**. There are no packages to download: the only
dependency, `NotchMateKit`, is in this repository. Debug builds are signed to run locally, so you don't need an
Apple Developer account.

On a Mac without a notch, add `--simulate-notch 185x32` to the scheme's launch arguments to exercise notch
detection. [`LaunchOptions.swift`](NotchMate/App/LaunchOptions.swift) lists the other switches.

### Tests

```bash
scripts/test.sh          # everything CI checks before packaging
scripts/test.sh --no-ui  # without UI tests, which move the real pointer
swift test --package-path Packages/NotchMateKit   # core logic only
```

### Building a DMG

```bash
scripts/build-release.sh 1.2.0                  # universal app → build/NotchMate.app
scripts/make-dmg.sh build/NotchMate.app 1.2.0   # → dist/NotchMate-1.2.0.dmg (needs Python 3.10+)
scripts/verify-dmg.sh dist/NotchMate-1.2.0.dmg 1.2.0
```

### Project layout

```
NotchMate/               macOS app: App (wiring), Platform (screens, panel, pointer), Services, Views
Packages/NotchMateKit/   core logic without AppKit: detection, layout, hit testing, state machine, settings
NotchMateTests/          app unit tests
NotchMateUITests/        UI tests with the real pointer, and screenshot capture
scripts/                 build, package, verify and notarize
.github/workflows/       CI, releases and screenshots
```

Notch detection uses `NSScreen.safeAreaInsets` for the notch's height and the gap between `auxiliaryTopLeftArea` and
`auxiliaryTopRightArea` for its position and width. [PROJECT_AUDIT.md](PROJECT_AUDIT.md) describes the architecture.

## CI/CD

- **Every pull request, and every push to `main` or `release/**`:** lint, Debug build, unit and UI tests, then a
  universal Release build packaged as a DMG, which is mounted, checked and launched.
- **Every `vX.Y.Z` tag:** the same checks on the tagged code, then a GitHub release with `NotchMate-X.Y.Z.dmg`.
  The version comes from the tag. If any check fails, nothing is published.
- **Signing and notarization** switch on when the Apple Developer secrets are added. Until then, releases are
  unsigned and say so.

[CI_CD.md](CI_CD.md) covers the workflows and secrets; [RELEASING.md](RELEASING.md) covers publishing a version.

## Contributing

Bug fixes, widgets and polish are welcome.

1. Fork the repository and create a branch.
2. Put logic that doesn't need AppKit in `NotchMateKit`, with tests.
3. Run `scripts/test.sh`.
4. Open a pull request. Include a screenshot for UI changes.

## License

[Creative Commons Attribution-NonCommercial 4.0 International](LICENSE) (CC BY-NC 4.0): use, share and adapt it for
non-commercial purposes, with attribution.

Inspired by [NotchNook](https://lo.cafe/notchnook). Made by [AshkanWatson](https://github.com/AshkanWatson).
