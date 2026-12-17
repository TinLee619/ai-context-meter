#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_BUNDLE="$ROOT_DIR/dist/AIContextMeter.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

mkdir -p "$MACOS_DIR"

echo "Compiling AIContextMeter..."
swiftc \
  -swift-version 5 \
  -O \
  -module-cache-path /tmp/swift-module-cache \
  -lsqlite3 \
  -framework AppKit \
  -framework SwiftUI \
  "$ROOT_DIR"/Sources/*.swift \
  -o "$MACOS_DIR/AIContextMeter"

cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
chmod +x "$MACOS_DIR/AIContextMeter"

echo "Built: $APP_BUNDLE"
