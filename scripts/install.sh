#!/bin/bash
# Builds the app, moves it into /Applications and starts it.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh
pkill -x ClipboardManager && sleep 1 || true
# Replace the app in place, and leave no second copy in build/ for Spotlight to list.
ditto "build/Clipboard Manager.app" "/Applications/Clipboard Manager.app"
rm -rf "build/Clipboard Manager.app"
mdimport "/Applications/Clipboard Manager.app" 2>/dev/null || true
open "/Applications/Clipboard Manager.app"
echo "Installed to /Applications/Clipboard Manager.app"
