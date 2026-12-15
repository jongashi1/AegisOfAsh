#!/bin/bash
# Builds "Aegis of Ash.app" from the portable C++ game code — the same sources
# that produce AegisOfAsh.exe on Windows (see build_windows.sh).
#
# On macOS:   ./build_macos.sh
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Aegis of Ash"
BIN_NAME="AegisOfAsh"
BUILD_DIR="build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
SRC_DIR="src"

CXX="${CXX:-clang++}"
mkdir -p "$BUILD_DIR"

echo "Compiling Aegis of Ash (portable C++ + Cocoa front-end)..."
# The portable game core is compiled as plain C++ (no Cocoa) via the C bridge,
# keeping its global names clear of MacTypes.h. The front-end is ObjC++.
"$CXX" -std=c++20 -O2 -DNDEBUG -DAEGIS_AUDIO_COREAUDIO \
    -I"$SRC_DIR" -c "$SRC_DIR/macos_bridge.cpp" -o "$BUILD_DIR/macos_bridge.o"
"$CXX" -std=c++20 -O2 -DNDEBUG \
    -fobjc-arc \
    -I"$SRC_DIR" \
    "$SRC_DIR/main_macos.mm" "$BUILD_DIR/macos_bridge.o" \
    -framework Cocoa -framework CoreGraphics -framework QuartzCore \
    -framework AudioToolbox -framework AudioUnit -framework CoreAudio \
    -o "$BUILD_DIR/$BIN_NAME"

ICNS_PATH=""
if command -v iconutil >/dev/null 2>&1 && command -v sips >/dev/null 2>&1 && [ -f "assets/icon_1024.png" ]; then
    echo "Generating app icon..."
    TMP_ICON="$(mktemp -d "${TMPDIR:-/tmp}/aegis-icon.XXXXXX")"
    trap 'rm -rf "$TMP_ICON"' EXIT
    ICONSET="$TMP_ICON/AppIcon.iconset"
    mkdir -p "$ICONSET"
    for spec in \
        "16 16x16" "32 16x16@2x" \
        "32 32x32" "64 32x32@2x" \
        "128 128x128" "256 128x128@2x" \
        "256 256x256" "512 256x256@2x" \
        "512 512x512" "1024 512x512@2x"; do
        set -- $spec
        sips -z "$1" "$1" "assets/icon_1024.png" --out "$ICONSET/icon_$2.png" >/dev/null
    done
    iconutil -c icns "$ICONSET" -o "$TMP_ICON/AppIcon.icns"
    ICNS_PATH="$TMP_ICON/AppIcon.icns"
else
    echo "Skipping app icon (iconutil/sips or assets/icon_1024.png missing)."
fi

echo "Assembling app bundle..."
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BUILD_DIR/$BIN_NAME" "$APP_DIR/Contents/MacOS/$BIN_NAME"
chmod +x "$APP_DIR/Contents/MacOS/$BIN_NAME"
if [ -n "$ICNS_PATH" ]; then
    cp "$ICNS_PATH" "$APP_DIR/Contents/Resources/AppIcon.icns"
fi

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
    <string>Aegis of Ash — a tiny metroidvania built with portable C++ and a Cocoa front-end.</string>
</dict>
</plist>
PLIST

# Ad-hoc signature so macOS is happy launching a freshly built local bundle.
if command -v codesign >/dev/null 2>&1; then
    codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1 || true
fi

echo "Built: $APP_DIR"
