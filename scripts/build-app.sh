#!/bin/bash
# Builds "Clipboard Manager.app" into ./build.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
APP="build/Clipboard Manager.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/ClipboardManager "$APP/Contents/MacOS/ClipboardManager"
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Built $APP"
