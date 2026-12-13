#!/usr/bin/env bash
# Mounts a DMG and checks its layout, the app's version, architectures, entitlements and signature,
# and optionally that the app starts.
#
# Usage: scripts/verify-dmg.sh [--launch] <NotchMate.dmg> [expected-version]
# Environment:
#   EXPECT_SIGNING   adhoc | developer-id | notarized. Fails when the DMG's actual status is different.
set -euo pipefail

fail() { echo "error: $*" >&2; exit 1; }

LAUNCH=0
[[ "${1:-}" == "--launch" ]] && { LAUNCH=1; shift; }
DMG="${1:?usage: verify-dmg.sh [--launch] <dmg> [expected-version]}"
EXPECTED="${2:-}"
EXPECT_SIGNING="${EXPECT_SIGNING:-}"

WORK="$(mktemp -d)"
MOUNT="$WORK/mount"
mkdir "$MOUNT"
APP_PID=""
cleanup() {
  [[ -n "$APP_PID" ]] && kill "$APP_PID" 2>/dev/null
  hdiutil detach "$MOUNT" -quiet || hdiutil detach "$MOUNT" -force -quiet
  rm -rf "$WORK/install"
  return 0
}
hdiutil attach "$DMG" -nobrowse -readonly -mountpoint "$MOUNT" >/dev/null
trap cleanup EXIT

# Layout
APP="$MOUNT/NotchMate.app"
[[ -d "$APP" ]] || fail "NotchMate.app missing from DMG"
[[ "$(readlink "$MOUNT/Applications")" == "/Applications" ]] || fail "Applications shortcut missing or wrong"

# Metadata
PLIST="$APP/Contents/Info.plist"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")"
[[ -z "$EXPECTED" || "$VERSION" == "$EXPECTED" ]] || fail "app version $VERSION does not match $EXPECTED"
[[ -z "$EXPECTED" || "$(basename "$DMG")" == "NotchMate-$EXPECTED.dmg" ]] || fail "unexpected file name $(basename "$DMG")"
[[ -f "$APP/Contents/Resources/AppIcon.icns" || -f "$APP/Contents/Resources/Assets.car" ]] || fail "app icon missing"
BINARY="$APP/Contents/MacOS/NotchMate"
lipo "$BINARY" -verify_arch arm64 x86_64 || fail "not a universal binary: $(lipo -archs "$BINARY")"

# Signature. Output is captured first: piping into grep -q can fail under pipefail.
codesign --verify --deep --strict "$APP"
SIGNATURE="$(codesign --display --verbose=2 "$APP" 2>&1)"
ENTITLEMENTS="$(codesign --display --entitlements - --xml "$APP" 2>/dev/null)"
[[ "$ENTITLEMENTS" == *com.apple.security.app-sandbox* ]] || fail "sandbox entitlement missing"
[[ "$ENTITLEMENTS" != *get-task-allow* ]] || fail "debugging entitlement get-task-allow is present"

SIGNING="adhoc"
if [[ "$SIGNATURE" == *"Authority=Developer ID Application"* ]]; then
  SIGNING="developer-id"
  [[ "$SIGNATURE" =~ flags=[^\ ]*runtime ]] || fail "Hardened Runtime is off"
  codesign --verify --strict "$DMG"
  if xcrun stapler validate -q "$APP" && xcrun stapler validate -q "$DMG"; then
    spctl --assess --type execute "$APP" || fail "Gatekeeper rejects the app"
    spctl --assess --type open --context context:primary-signature "$DMG" || fail "Gatekeeper rejects the DMG"
    SIGNING="notarized"
  fi
fi
[[ -z "$EXPECT_SIGNING" || "$SIGNING" == "$EXPECT_SIGNING" ]] || fail "signing status is '$SIGNING', expected '$EXPECT_SIGNING'"

# Install the way a user would (copy out of the DMG) and check that the app keeps running.
if [[ $LAUNCH == 1 ]]; then
  mkdir "$WORK/install"
  ditto "$APP" "$WORK/install/NotchMate.app"
  "$WORK/install/NotchMate.app/Contents/MacOS/NotchMate" --ui-testing --start-expanded &
  APP_PID=$!
  sleep 8
  kill -0 "$APP_PID" 2>/dev/null || fail "the app quit within 8 seconds of launching"
  echo "Launched NotchMate $VERSION from the DMG"
fi

echo "OK: $DMG contains NotchMate $VERSION ($(lipo -archs "$BINARY"), signing: $SIGNING)"
