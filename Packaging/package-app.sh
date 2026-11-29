#!/bin/zsh
# Builds a release ScreenTimer.app in dist/, ad-hoc signed with the
# App Sandbox and Hardened Runtime enabled. No Apple Developer account needed.
set -euo pipefail

ROOT="${0:A:h:h}"
PACKAGING="$ROOT/Packaging"
DIST="$ROOT/dist"
APP="$DIST/ScreenTimer.app"
ICONSET_SRC="$ROOT/Sources/Resources/Assets.xcassets/AppIcon.appiconset"

cd "$ROOT"

echo "==> Building release binary"
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"

echo "==> Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/ScreenTimer" "$APP/Contents/MacOS/ScreenTimer"
cp "$PACKAGING/Info.plist" "$APP/Contents/Info.plist"
# Bundle.module looks in Bundle.main.resourceURL first.
cp -R "$BIN_DIR/ScreenTimer_ScreenTimer.bundle" "$APP/Contents/Resources/"

echo "==> Building AppIcon.icns"
ICONSET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET"
for png in "$ICONSET_SRC"/appicon_*.png; do
    cp "$png" "$ICONSET/${${png:t}/appicon_/icon_}"
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

echo "==> Signing (ad-hoc, sandboxed, hardened runtime)"
codesign --force --sign - "$APP/Contents/Resources/ScreenTimer_ScreenTimer.bundle"
codesign --force --sign - \
    --options runtime \
    --entitlements "$PACKAGING/ScreenTimer.entitlements" \
    "$APP"

codesign --verify --strict --verbose=2 "$APP"
echo "==> Done: $APP"
