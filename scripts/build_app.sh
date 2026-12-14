#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="EyeRest"
APP_DIR="$ROOT_DIR/outputs/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
VERSION="$(tr -d '[:space:]' < "$ROOT_DIR/VERSION")"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
CODESIGN_IDENTITY="${CODESIGN_IDENTITY:--}"
SKIP_CODESIGN="${SKIP_CODESIGN:-0}"
ARCH="${ARCH:-$(uname -m)}"
TARGET="${ARCH}-apple-macosx13.0"
LOCK_PATH="$ROOT_DIR/.build/build_app.lock"

cd "$ROOT_DIR"
rm -rf "$ROOT_DIR/.build/swift-core" "$ROOT_DIR/.build/swift-app"
mkdir -p "$ROOT_DIR/.build/swift-core" "$ROOT_DIR/.build/swift-app"

if [[ "${ER_BUILD_LOCK_HELD:-0}" != "1" ]]; then
  if command -v lockf >/dev/null 2>&1; then
    exec lockf "$LOCK_PATH" env ER_BUILD_LOCK_HELD=1 "$ROOT_DIR/scripts/build_app.sh" "$@"
  elif command -v flock >/dev/null 2>&1; then
    exec env ER_BUILD_LOCK_HELD=1 flock "$LOCK_PATH" "$ROOT_DIR/scripts/build_app.sh" "$@"
  fi
fi

# Workaround for macOS CommandLineTools upgrades that leave both module.modulemap
# and bridging.modulemap in /Library/Developer/CommandLineTools/usr/include/swift.
# Bash 3.2 with nounset treats an empty array as unset. Expand it only when populated.
VFS_FLAGS=()
CLT_SWIFT_INC="/Library/Developer/CommandLineTools/usr/include/swift"
if [[ -f "$CLT_SWIFT_INC/module.modulemap" && -f "$CLT_SWIFT_INC/bridging.modulemap" ]]; then
  mkdir -p "$ROOT_DIR/.build/vfs"
  : > "$ROOT_DIR/.build/vfs/empty.modulemap"
  cat > "$ROOT_DIR/.build/vfs/overlay.yaml" <<YAML
version: 0
roots:
  - name: "$CLT_SWIFT_INC"
    type: directory
    contents:
      - name: "module.modulemap"
        type: file
        external-contents: "$ROOT_DIR/.build/vfs/empty.modulemap"
YAML
  VFS_FLAGS=(
    -vfsoverlay "$ROOT_DIR/.build/vfs/overlay.yaml"
    -Xcc -ivfsoverlay -Xcc "$ROOT_DIR/.build/vfs/overlay.yaml"
  )
fi

swiftc \
  -parse-as-library \
  -emit-module \
  -emit-object \
  -whole-module-optimization \
  -module-name EyeRestCore \
  -swift-version 6 \
  -target "$TARGET" \
  -O \
  ${VFS_FLAGS[@]+"${VFS_FLAGS[@]}"} \
  Sources/EyeRestCore/*.swift \
  -o "$ROOT_DIR/.build/swift-core/EyeRestCore.o" \
  -emit-module-path "$ROOT_DIR/.build/swift-core/EyeRestCore.swiftmodule"

ar rcs "$ROOT_DIR/.build/swift-core/libEyeRestCore.a" "$ROOT_DIR/.build/swift-core/EyeRestCore.o"

swiftc \
  -parse-as-library \
  -swift-version 6 \
  -target "$TARGET" \
  -O \
  ${VFS_FLAGS[@]+"${VFS_FLAGS[@]}"} \
  -I "$ROOT_DIR/.build/swift-core" \
  "$ROOT_DIR/.build/swift-core/libEyeRestCore.a" \
  -framework AppKit \
  -framework SwiftUI \
  -framework EventKit \
  -framework UserNotifications \
  -framework ServiceManagement \
  -framework CoreGraphics \
  Sources/EyeRest/*.swift \
  Sources/EyeRest/Views/*.swift \
  -o "$ROOT_DIR/.build/swift-app/$APP_NAME"

if otool -L "$ROOT_DIR/.build/swift-app/$APP_NAME" | tail -n +2 | grep -vE '^\s*(/System/Library/|/usr/lib/)'; then
  echo "error: EyeRest links against non-system dynamic libraries" >&2
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$ROOT_DIR/.build/swift-app/$APP_NAME" "$MACOS_DIR/$APP_NAME"
"$ROOT_DIR/scripts/generate_icon.sh" "$RESOURCES_DIR/AppIcon.icns" >/dev/null

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>EyeRest</string>
  <key>CFBundleIdentifier</key>
  <string>local.codex.eyerest</string>
  <key>CFBundleName</key>
  <string>松一下</string>
  <key>CFBundleDisplayName</key>
  <string>松一下</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>__VERSION__</string>
  <key>CFBundleVersion</key>
  <string>__BUILD_NUMBER__</string>
  <key>LSMinimumSystemVersion</key>
  <string>13.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLName</key>
      <string>local.codex.eyerest.automation</string>
      <key>CFBundleURLSchemes</key>
      <array>
        <string>songyixia</string>
      </array>
    </dict>
  </array>
  <key>NSUserNotificationAlertStyle</key>
  <string>alert</string>
  <key>NSCalendarsUsageDescription</key>
  <string>松一下会读取当前日历事件，用于会议期间自动降低休息提醒打扰。</string>
  <key>NSCalendarsFullAccessUsageDescription</key>
  <string>松一下会读取当前日历事件，用于会议期间自动降低休息提醒打扰。</string>
</dict>
</plist>
PLIST

/usr/bin/sed -i '' \
  -e "s/__VERSION__/$VERSION/g" \
  -e "s/__BUILD_NUMBER__/$BUILD_NUMBER/g" \
  "$CONTENTS_DIR/Info.plist"

if [[ "$SKIP_CODESIGN" != "1" ]]; then
  if command -v codesign >/dev/null 2>&1; then
    codesign --force --deep --sign "$CODESIGN_IDENTITY" "$APP_DIR" >/dev/null
    codesign --verify --deep --strict "$APP_DIR" >/dev/null
  else
    echo "warning: codesign not found; app bundle was left unsigned" >&2
  fi
fi

echo "$APP_DIR"
