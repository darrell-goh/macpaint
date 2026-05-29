#!/bin/zsh
set -euo pipefail

APP_NAME="Paint"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
APP_DIR="$DIST_DIR/$APP_NAME.app"
DMG_STAGING_DIR="$BUILD_DIR/dmg"
VERSION="${VERSION:-$(git -C "$ROOT_DIR" describe --tags --always --dirty 2>/dev/null || date +%Y%m%d%H%M%S)}"
SAFE_VERSION="$(printf '%s' "$VERSION" | tr -cs 'A-Za-z0-9._-' '-')"
DMG_PATH="$DIST_DIR/$APP_NAME-$SAFE_VERSION.dmg"
CHECKSUM_PATH="$DMG_PATH.sha256"
VOLUME_NAME="${VOLUME_NAME:-$APP_NAME}"
CODESIGN_IDENTITY="${CODESIGN_IDENTITY:--}"

if ! command -v hdiutil >/dev/null 2>&1; then
  echo "hdiutil is required to create a DMG. Run this on macOS." >&2
  exit 1
fi

if [[ ! -d "$APP_DIR" ]]; then
  "$ROOT_DIR/build.sh"
fi

rm -rf "$DMG_STAGING_DIR" "$DMG_PATH" "$CHECKSUM_PATH"
mkdir -p "$DMG_STAGING_DIR" "$DIST_DIR"

ditto "$APP_DIR" "$DMG_STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$DMG_STAGING_DIR/Applications"

if command -v codesign >/dev/null 2>&1; then
  codesign --force --deep --sign "$CODESIGN_IDENTITY" "$DMG_STAGING_DIR/$APP_NAME.app"
fi

hdiutil create \
  -volname "$VOLUME_NAME" \
  -srcfolder "$DMG_STAGING_DIR" \
  -format UDZO \
  -ov \
  "$DMG_PATH"

(cd "$DIST_DIR" && shasum -a 256 "$(basename "$DMG_PATH")") > "$CHECKSUM_PATH"

echo "Built $DMG_PATH"
echo "Wrote $CHECKSUM_PATH"
