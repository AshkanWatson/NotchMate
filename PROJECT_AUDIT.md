# Project audit

Audit of NotchMate before the CI/CD, release and documentation work, made on 12 December 2026 against
`main` (`93c6b08`) and the then-unmerged branch `claude/youthful-thompson-6zdj0z` (`bf6fe9e`).
"Findings" describes what was there; "Resolution" says what was done about each problem.

## Application

| | |
|---|---|
| Project | `NotchMate.xcodeproj` (Xcode 16 format, folder-synchronised groups); no workspace |
| Scheme | `NotchMate` (shared), with Debug and Release configurations |
| Targets | `NotchMate` (app), `NotchMateTests` (unit, hosted in the app), `NotchMateUITests` |
| Entry point | `NotchMate/App/NotchMateApp.swift`: a SwiftUI `MenuBarExtra`; `AppDelegate` does the wiring |
| UI | SwiftUI views hosted in an AppKit `NSPanel` above the menu bar |
| Bundle identifier | `io.github.ashkanwatson.NotchMate` |
| Version | `MARKETING_VERSION = 1.0.0`, `CURRENT_PROJECT_VERSION = 1`; overridden from the tag in releases |
| Info.plist | Generated from build settings; `LSUIElement` is on, so there is no Dock icon |
| Platform | macOS only (`SDKROOT = macosx`), deployment target **macOS 13.0** |
| Dependencies | One local Swift package, `Packages/NotchMateKit`. No third-party dependencies |
| Lint | SwiftLint (`.swiftlint.yml`); no separate formatter is configured |
| Licence | CC BY-NC 4.0 |

### How it works

`ScreenReader` converts each `NSScreen` to a plain value. `NotchDetector` (in `NotchMateKit`) derives the notch from
`safeAreaInsets` and the two `auxiliaryTop…Area`s, and `NotchLayout` computes the compact and expanded rectangles.
`PointerMonitor` feeds mouse positions to `NotchController`, which drives a pure `NotchStateMachine`
(collapsed ⇄ expanded) and animates a `NotchShape` inside a panel that never resizes.

### Architectures and hardware

- Release builds use the standard architectures, so they are universal (`arm64` and `x86_64`).
- Every Mac with a notch has Apple silicon. Intel support only matters for the *virtual notch*, which the app
  draws on displays without a real one (optional, on by default).
- The brief describes the app as exclusive to notched MacBooks. The code deliberately supports other Macs too,
  and tests cover it. That behaviour was kept and is documented as it is.

### Permissions, entitlements and sandbox

| Item | State |
|---|---|
| App Sandbox | On |
| Apple Events | `automation.apple-events`, plus a temporary exception for Music and Spotify |
| Automation prompt | Shown by macOS the first time Now Playing talks to a running player |
| Accessibility, Screen Recording | Not used: mouse-move monitors do not need them |
| Hardened Runtime | On in build settings. Xcode disables it for ad-hoc signatures, so it takes effect with a Developer ID |
| Login item | `SMAppService`, only when the user turns it on |

### Tests

| Suite | Runs with | Notes |
|---|---|---|
| `NotchMateKitTests` | `swift test` | 64 tests; Foundation only |
| `NotchMateTests` | `xcodebuild` | Hosted in the app |
| `NotchMateUITests` | `xcodebuild` | Drives the real pointer; also takes the screenshots |

## Findings and resolution

The repository already had a CI workflow, a release workflow, DMG scripts and a detailed README. CI had run; the
release workflow never had (there were no tags or releases).

| # | Finding | Resolution |
|---|---|---|
| 1 | CI failed on `main`: a UI test read an element after it had disappeared. The fix was on an unmerged branch | This work is based on that branch, so it includes the fix |
| 2 | The README on `main` linked to five screenshots that did not exist there | Screenshots are in `Documentation/Screenshots/` |
| 3 | The existing screenshots had a black wallpaper, and a macOS tip covered part of the app | A separate workflow captures them on a prepared desktop |
| 4 | Only the DMG was stapled, not the app, so a copied-out app needed an online check on first launch | The app is notarized and stapled before the DMG is built, then the DMG is too |
| 5 | The release used `xcodebuild build`, which injects the `get-task-allow` debugging entitlement. Apple's notary service rejects it | Injection is off in release builds, and verification fails if the entitlement is present |
| 6 | Re-releasing an existing tag by hand tested the selected branch but built the tag | Tests now check out the same tag that is built |
| 7 | With a certificate but no identity name, the release silently fell back to an ad-hoc signature | Incomplete signing secrets now fail the release |
| 8 | Nothing told users whether a release was signed | Every release's notes state its signing status |
| 9 | The README advised right-click → Open, which no longer bypasses Gatekeeper from macOS 15 | Instructions updated |
| 10 | Every CI run had write access to the repository, only to commit screenshots | CI is read-only; only the screenshot workflow can write |
| 11 | CI ran twice for each pull request update (push and pull request) | Pushes trigger CI only on `main` and `release/**` |
| 12 | DMG verification did not check architectures, the Applications link's target or that the app starts | All three are checked |

## Not changed

- Application source code, deployment target, entitlements and sandbox settings.
- The project's `MARKETING_VERSION`. It is only the default for local builds; releases take theirs from the tag.

## Known limitations

- GitHub's Macs have no notch. The hardware-notch code path is tested with simulated geometry
  (`--simulate-notch`) and unit tests, not on a physical notch.
- CI runs on one macOS version. macOS 13 is the deployment target but is not tested.
- The Intel half of the universal binary is built and checked for, but not run.
- The README calls the project open source. CC BY-NC forbids commercial use, so it does not meet the
  [OSI definition](https://opensource.org/osd); the wording and the licence are the owner's decision.
