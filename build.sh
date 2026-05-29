#!/bin/zsh
set -euo pipefail

APP_NAME="Paint"
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
APP_DIR="$DIST_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
SCRATCH_DIR="$BUILD_DIR/spm"
SWIFTPM_CACHE_DIR="$BUILD_DIR/spm-cache"
MODULE_CACHE_DIR="$BUILD_DIR/ModuleCache"

rm -rf "$BUILD_DIR" "$APP_DIR"
mkdir -p "$BUILD_DIR" "$MACOS_DIR" "$RESOURCES_DIR"

mkdir -p "$ROOT_DIR/Resources"
SWIFT_MODULE_CACHE_PATH="$MODULE_CACHE_DIR" \
CLANG_MODULE_CACHE_PATH="$MODULE_CACHE_DIR" \
swift "$ROOT_DIR/scripts/generate_icon.swift"

SWIFT_MODULE_CACHE_PATH="$MODULE_CACHE_DIR" \
CLANG_MODULE_CACHE_PATH="$MODULE_CACHE_DIR" \
swift build \
  --package-path "$ROOT_DIR" \
  --disable-sandbox \
  --scratch-path "$SCRATCH_DIR" \
  --cache-path "$SWIFTPM_CACHE_DIR" \
  -c release \
  --product PaintApp

cp "$SCRATCH_DIR/release/PaintApp" "$MACOS_DIR/$APP_NAME"

cp "$ROOT_DIR/src/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$ROOT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
touch "$APP_DIR"
codesign --force --deep --sign - "$APP_DIR"

echo "Built $APP_DIR"
