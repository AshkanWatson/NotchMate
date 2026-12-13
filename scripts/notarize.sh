#!/usr/bin/env bash
# Notarizes an app bundle or DMG with Apple and staples the ticket to it.
#
# Usage: scripts/notarize.sh <NotchMate.app | NotchMate.dmg>
# Environment: APPLE_ID, APPLE_APP_PASSWORD, APPLE_TEAM_ID
set -euo pipefail

TARGET="${1:?usage: notarize.sh <app or dmg>}"
CREDENTIALS=(--apple-id "${APPLE_ID:?}" --password "${APPLE_APP_PASSWORD:?}" --team-id "${APPLE_TEAM_ID:?}")

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

UPLOAD="$TARGET"
if [[ -d "$TARGET" ]]; then # the notary service takes archives, not bundles
  UPLOAD="$WORK/$(basename "$TARGET").zip"
  ditto -c -k --keepParent "$TARGET" "$UPLOAD"
fi

xcrun notarytool submit "$UPLOAD" "${CREDENTIALS[@]}" --wait --timeout 30m --output-format plist > "$WORK/result.plist" ||
  { cat "$WORK/result.plist" >&2; exit 1; }
STATUS="$(/usr/libexec/PlistBuddy -c 'Print :status' "$WORK/result.plist")"
if [[ "$STATUS" != "Accepted" ]]; then
  echo "error: notarization of $TARGET finished with status '$STATUS'" >&2
  xcrun notarytool log "$(/usr/libexec/PlistBuddy -c 'Print :id' "$WORK/result.plist")" "${CREDENTIALS[@]}" >&2 || true
  exit 1
fi

xcrun stapler staple "$TARGET"
xcrun stapler validate "$TARGET"
echo "Notarized and stapled $TARGET"
