#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

APP_NAME="Color Picker.app"
BINARY_NAME="ColorPicker"
BUILD_DIR="$DIR/.build"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"

mkdir -p "$BUILD_DIR"

echo "Compiling $BINARY_NAME..."
swiftc -O -target arm64-apple-macosx14.0 -parse-as-library \
  Sources/ColorModel.swift \
  Sources/ColorPickerStore.swift \
  Sources/ColorSelectorView.swift \
  Sources/ColorMenuView.swift \
  Sources/FloatingColorPanel.swift \
  Sources/AppDelegate.swift \
  Sources/main.swift \
  -o "$BUILD_DIR/$BINARY_NAME"

echo "Generating app icon..."
rm -rf "$ICONSET_DIR"
swift Scripts/generate-icon.swift "$ICONSET_DIR"
iconutil -c icns "$ICONSET_DIR" -o "$BUILD_DIR/AppIcon.icns"

echo "Creating $APP_NAME bundle..."
rm -rf "$APP_NAME"
mkdir -p "$APP_NAME/Contents/MacOS"
mkdir -p "$APP_NAME/Contents/Resources"

cp Resources/Info.plist "$APP_NAME/Contents/Info.plist"
cp "$BUILD_DIR/$BINARY_NAME" "$APP_NAME/Contents/MacOS/$BINARY_NAME"
cp "$BUILD_DIR/AppIcon.icns" "$APP_NAME/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$APP_NAME"

mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/$APP_NAME"
cp -R "$APP_NAME" "$HOME/Applications/"

if [ -w "/Applications" ]; then
  rm -rf "/Applications/$APP_NAME"
  cp -R "$APP_NAME" "/Applications/"
  echo "Installed to /Applications/$APP_NAME and $HOME/Applications/$APP_NAME"
else
  echo "Installed to $HOME/Applications/$APP_NAME"
fi
