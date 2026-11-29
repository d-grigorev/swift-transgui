#!/usr/bin/env bash
# Package build/SwiftTransGUI.app into a drag-to-Applications DMG.
#
# Usage:  Scripts/make-dmg.sh [--skip-build]
#   --skip-build   reuse the existing build/SwiftTransGUI.app (must exist)
#
# Output: build/SwiftTransGUI-<version>.dmg
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="SwiftTransGUI"
APP="build/${APP_NAME}.app"

if [ "${1:-}" != "--skip-build" ]; then
  ./Scripts/make-app.sh
fi
if [ ! -d "$APP" ]; then
  echo "error: ${APP} not found (run without --skip-build to create it)" >&2
  exit 1
fi
codesign --verify "$APP" || {
  echo "error: ${APP} signature verification failed" >&2
  exit 1
}

VERSION="$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")"
DMG="build/${APP_NAME}-${VERSION}.dmg"
VOLNAME="${APP_NAME} ${VERSION}"

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

# Drag-to-install layout: the app plus an Applications symlink.
cp -R "$APP" "$STAGING/${APP_NAME}.app"
ln -s /Applications "$STAGING/Applications"
# DMGs must not carry Finder junk or quarantine flags.
find "$STAGING" -name '.DS_Store' -delete
xattr -cr "$STAGING" 2>/dev/null || true

rm -f "$DMG"
hdiutil create \
  -volname "$VOLNAME" \
  -srcfolder "$STAGING" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "$DMG" >/dev/null

hdiutil imageinfo "$DMG" >/dev/null
SIZE="$(du -h "$DMG" | cut -f1)"
echo "Built ${DMG} (${SIZE}, version ${VERSION})"
