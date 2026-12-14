#!/bin/bash
# Builds "Aegis of Ash.app" as a self-contained native macOS application bundle.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

APP_NAME="Aegis of Ash"
BIN_NAME="AegisOfAsh"
APP_DIR="$ROOT/build/$APP_NAME.app"
SOURCES=(Sources/*.swift)

if ! command -v swiftc >/dev/null 2>&1; then
    echo "error: swiftc was not found. Install Apple's Command Line Tools with: xcode-select --install" >&2
    exit 1
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/aegis-build.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

echo "Compiling Aegis of Ash (native Swift)..."
# Swift's autolinking picks up AppKit, CoreGraphics, ImageIO, UniformTypeIdentifiers and AVFoundation.
# Try a universal Apple Silicon + Intel binary first; fall back to the host architecture if the
# second slice's SDK isn't installed.
SWIFTC_FLAGS=(-swift-version 5 -O -whole-module-optimization -suppress-warnings)
BUILT_UNIVERSAL=0
if swiftc "${SWIFTC_FLAGS[@]}" -target arm64-apple-macos13.0 -o "$TMP/$BIN_NAME-arm64" "${SOURCES[@]}" 2>/dev/null \
   && swiftc "${SWIFTC_FLAGS[@]}" -target x86_64-apple-macos13.0 -o "$TMP/$BIN_NAME-x86_64" "${SOURCES[@]}" 2>/dev/null \
   && lipo -create "$TMP/$BIN_NAME-arm64" "$TMP/$BIN_NAME-x86_64" -output "$TMP/$BIN_NAME" 2>/dev/null; then
    BUILT_UNIVERSAL=1
    echo "  -> universal binary (arm64 + x86_64)"
else
    swiftc "${SWIFTC_FLAGS[@]}" -o "$TMP/$BIN_NAME" "${SOURCES[@]}"
    rm -f "$TMP/$BIN_NAME-arm64" "$TMP/$BIN_NAME-x86_64"
    echo "  -> host architecture binary ($(uname -m))"
fi

echo "Rendering app icon..."
"$TMP/$BIN_NAME" --icon "$TMP/icon_1024.png" >/dev/null

ICONSET="$TMP/AppIcon.iconset"
mkdir -p "$ICONSET"
for spec in \
    "16 16x16" "32 16x16@2x" \
    "32 32x32" "64 32x32@2x" \
    "128 128x128" "256 128x128@2x" \
    "256 256x256" "512 256x256@2x" \
    "512 512x512" "1024 512x512@2x"; do
    set -- $spec
    sips -z "$1" "$1" "$TMP/icon_1024.png" --out "$ICONSET/icon_$2.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$TMP/AppIcon.icns"

echo "Assembling app bundle..."
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$TMP/$BIN_NAME" "$APP_DIR/Contents/MacOS/$BIN_NAME"
chmod +x "$APP_DIR/Contents/MacOS/$BIN_NAME"
cp "$TMP/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"

cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>Aegis of Ash</string>
    <key>CFBundleExecutable</key>
    <string>AegisOfAsh</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.aegisofash.game</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Aegis of Ash</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.action-games</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSHumanReadableCopyright</key>
    <string>Aegis of Ash — a tiny metroidvania built with native Swift, AppKit and CoreGraphics.</string>
</dict>
</plist>
PLIST

# Ad-hoc signature so macOS is happy launching a freshly built local bundle.
if command -v codesign >/dev/null 2>&1; then
    codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1 || true
fi

echo "Built: $APP_DIR"
echo "Run it with: ./run.sh   (or double-click \"Play Aegis of Ash.command\")"
