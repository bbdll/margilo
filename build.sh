#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/Margilo.app"
MACOS="$APP/Contents/MacOS"
RES="$APP/Contents/Resources"
ICONSET="$ROOT/.scratch/AppIcon.iconset"

rm -rf "$APP"
mkdir -p "$MACOS" "$RES" "$ROOT/.scratch"

swiftc -O \
  -swift-version 6 \
  -default-isolation MainActor \
  -framework AppKit \
  -framework Foundation \
  -framework CoreGraphics \
  -framework ImageIO \
  -framework UniformTypeIdentifiers \
  -o "$MACOS/Margilo" \
  "$ROOT"/Sources/*.swift

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

swiftc -O \
  -framework CoreGraphics \
  -framework ImageIO \
  -framework UniformTypeIdentifiers \
  -o "$ROOT/.scratch/MakeIcon" \
  "$ROOT/Tools/MakeIcon.swift"

rm -rf "$ICONSET"
"$ROOT/.scratch/MakeIcon" "$ICONSET"
iconutil -c icns "$ICONSET" -o "$RES/AppIcon.icns"

codesign -s - --force "$APP" >/dev/null

echo "Built $APP"
