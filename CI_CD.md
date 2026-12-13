# CI/CD

Three GitHub Actions workflows. They build on `macos-15` with the latest stable Xcode on that image:

| Workflow | Runs on | Does |
|---|---|---|
| [`ci.yml`](.github/workflows/ci.yml) | Pull requests; pushes to `main` and `release/**`; by hand; from `release.yml` | Checks and packages the app |
| [`release.yml`](.github/workflows/release.yml) | Tags like `v1.2.0`; by hand for an existing tag | Publishes a GitHub release |
| [`screenshots.yml`](.github/workflows/screenshots.yml) | By hand; pushes to `release/**` with `[screenshots]` in the latest commit message | Refreshes the README screenshots |

## CI

Three jobs run in parallel:

- **Lint**: SwiftLint in strict mode.
- **Debug build & tests**: resolves packages, runs the `NotchMateKit` tests, builds with warnings as errors, then runs
  the app's unit and UI tests. Results appear in the run summary, failures become annotations, and the `.xcresult`
  bundles are uploaded as `test-results`.
- **Release build & DMG**: runs the release scripts with the version `0.0.<run number>`, then launches the app from
  the DMG. The DMG is uploaded as `NotchMate-dmg`; it is a test build, not a release.

The workflow's token is read-only, and CI uses no secrets, so it also works for pull requests from forks.

## Release

```
tag vX.Y.Z → read version → all CI checks on the tag → universal Release build
  → [notarize and staple app] → DMG → [notarize and staple DMG] → verify → GitHub release
```

Steps in brackets need the secrets below. Any failure stops the workflow before anything is published.

| Script | Purpose |
|---|---|
| `scripts/build-release.sh` | Universal Release build, signed with the Developer ID or ad hoc |
| `scripts/make-dmg.sh` | DMG with the app and an Applications shortcut, using [dmgbuild](https://github.com/dmgbuild/dmgbuild) with pinned hashes, plus a SHA-256 file |
| `scripts/notarize.sh` | Submits an app or DMG to Apple, requires the status *Accepted*, staples the ticket |
| `scripts/verify-dmg.sh` | Mounts the DMG and checks it (below) |

`verify-dmg.sh` checks the app and the Applications shortcut, file name, version, icon, both architectures, code
signature and entitlements. With a Developer ID it also checks the Hardened Runtime, stapled tickets and Gatekeeper's
verdict. The release fails if the result doesn't match the signing that was configured.

The app is built with `xcodebuild build` rather than archived: exporting an archive adds nothing for a Developer ID
app with no embedded frameworks or provisioning profile.

### Versions

The tag is the source of truth. `v1.2.0` sets the app's version, DMG name and release title to `1.2.0`, and the build
number is the workflow's run number. `MARKETING_VERSION` in the Xcode project only applies to local builds.

## Signing and notarization

**Status: prepared, but not yet tested with real credentials** (as of December 2026). Without a certificate the app is *ad-hoc signed*: it
runs, but macOS blocks the first launch and the release notes call it an unsigned build.

To turn it on you need a paid [Apple Developer Program](https://developer.apple.com/programs/) membership and a
*Developer ID Application* certificate. Add these under **Settings → Secrets and variables → Actions**:

| Secret | Needed for | Value |
|---|---|---|
| `MACOS_CERTIFICATE_P12` | Signing | The certificate and private key exported as `.p12`, in Base64: `base64 -i certificate.p12 \| pbcopy` |
| `MACOS_CERTIFICATE_PASSWORD` | Signing | The password chosen when exporting |
| `DEVELOPER_ID_APPLICATION` | Signing | The identity's full name, such as `Developer ID Application: Jane Doe (ABCDE12345)` |
| `APPLE_TEAM_ID` | Signing and notarization | The 10-character team ID |
| `APPLE_ID` | Notarization | The Apple Account's email address |
| `APPLE_APP_PASSWORD` | Notarization | An [app-specific password](https://support.apple.com/102654), not the account password |

| Secrets present | Result |
|---|---|
| None | Unsigned build, with a warning on the run |
| The four signing secrets | Signed but not notarized, with a warning |
| All six | Signed, notarized and stapled |
| A certificate without its identity or team ID | The release fails |

The certificate goes into a temporary keychain that is deleted before publishing. Test a new setup with a pre-release
tag such as `v1.2.0-rc.1`.

## Screenshots

`screenshots.yml` gives the runner the standard macOS wallpaper and a Retina display mode if it has one, runs
[`ScreenshotUITests`](NotchMateUITests/ScreenshotUITests.swift) against the real app, and commits the cropped images to
`Documentation/Screenshots`. GitHub's runners currently offer no Retina mode, so the images are at 1x resolution.

GitHub's Macs have no notch, so these show the virtual notch. A picture of a physical notch can't be made with a
screenshot at all, because macOS captures the pixels behind it; it would take a photo.

The commit is made with the workflow's own token, so it doesn't start another CI run. On `main`, which only accepts
pull requests, the images are uploaded as the `screenshots` artifact instead; refresh them on a branch before merging.

## Repository rulesets

[`.github/rulesets/`](.github/rulesets) holds the recommended rulesets. GitHub doesn't apply these files by itself:
import each one under **Settings → Rules → Rulesets → New ruleset → Import a ruleset**.

| Ruleset | Applies to | Rules | Bypass |
|---|---|---|---|
| [`main`](.github/rulesets/main.json) | Default branch | Changes only through pull requests (no approval needed, open review threads must be resolved); CI jobs `Lint`, `Debug build & tests` and `Release build & DMG` must pass; no force pushes or deletion | Nobody |
| [`release branches`](.github/rulesets/release-branches.json) | `release/**` | No force pushes or deletion. Direct pushes are allowed, and run CI | Nobody |
| [`version tags`](.github/rulesets/version-tags.json) | `v*` tags | Only admins can create, move or delete release tags | Repository admins |

- The required checks are tied to GitHub Actions (app ID 15368), so another app can't satisfy them by reporting a
  status with the same name. If you rename a CI job, update `main.json` and the ruleset with it.
- No approval is required because a solo maintainer can't approve their own pull request. Raise
  `required_approving_review_count` when there are other maintainers.
- Branches don't need to be up to date with `main` before merging (`strict_required_status_checks_policy`). Turn it on
  if merges start to conflict.
