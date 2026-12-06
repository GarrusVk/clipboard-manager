#!/bin/bash
# Builds the app, copies it to /Applications and starts it.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh
pkill -x ClipboardManager && sleep 1 || true
rm -rf "/Applications/Clipboard Manager.app"
cp -R "build/Clipboard Manager.app" /Applications/
open "/Applications/Clipboard Manager.app"
echo "Installed to /Applications/Clipboard Manager.app"
