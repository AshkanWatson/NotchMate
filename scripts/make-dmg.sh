#!/usr/bin/env bash
# Packages an app bundle into a compressed, drag-to-install disk image.
#
# Usage: scripts/make-dmg.sh [path/to/NotchMate.app] [version]
# Output: dist/NotchMate-<version>.dmg and dist/NotchMate-<version>.dmg.sha256
# Environment:
#   SIGNING_IDENTITY   Signs the DMG with this identity when set.
set -euo pipefail

cd "$(dirname "$0")/.."
APP="${1:-build/NotchMate.app}"
[[ -d "$APP" ]] || { echo "error: $APP not found (run scripts/build-release.sh first)" >&2; exit 1; }
VERSION="${2:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")}"
NAME="NotchMate-$VERSION"
OUT="dist/$NAME.dmg"
VENV="build/dmg-venv"

python3 -c 'import sys; sys.exit(sys.version_info < (3, 10))' ||
  { echo "error: Python 3.10 or later is required (brew install python)" >&2; exit 1; }
python3 -m venv "$VENV"
"$VENV/bin/pip" install --quiet --disable-pip-version-check --require-hashes -r scripts/dmg-requirements.txt

mkdir -p dist
rm -f "$OUT" "$OUT.sha256"

# hdiutil (used by dmgbuild) occasionally fails with "Resource busy" on CI machines; retry a few times.
for attempt in 1 2 3 4 5; do
  if "$VENV/bin/dmgbuild" -s scripts/dmg-settings.py -D app="$APP" "NotchMate $VERSION" "$OUT"; then
    break
  fi
  [[ $attempt == 5 ]] && { echo "error: creating the DMG failed" >&2; exit 1; }
  echo "dmgbuild failed (attempt $attempt), retrying..." >&2
  rm -f "$OUT"
  sleep $((attempt * 3))
done

if [[ -n "${SIGNING_IDENTITY:-}" ]]; then
  codesign --sign "$SIGNING_IDENTITY" --timestamp "$OUT"
fi

hdiutil verify -quiet "$OUT"
(cd dist && shasum -a 256 "$NAME.dmg" > "$NAME.dmg.sha256")
echo "Created $OUT"
