# Clipboard manager

A clipboard history app for macOS that lives in the menu bar.

Press a shortcut, find something you copied earlier this week, and paste it again.

## Features

- Keeps text, images and screenshots, links, files and colors
- History for the last 7 days (adjustable), with pinned items that never expire
- Search across everything you copied
- Delete single items with undo, or hold to clear all history
- Never saves passwords copied from password managers
- Light and dark mode

## Build and run

Needs macOS 14 or later and the Swift toolchain (Xcode or the Command Line Tools).

```bash
./scripts/build-app.sh
open "build/Clipboard Manager.app"
```

The clipboard icon appears in the menu bar. Open the history with ⇧⌘V.

To paste straight into the app you were using when you press ⏎, allow Clipboard Manager in System Settings › Privacy & Security › Accessibility. Without it, ⏎ copies the item and you press ⌘V yourself.

## Keyboard

| Key | Action |
| --- | --- |
| ⇧⌘V | Open or close the history |
| ↑ ↓ | Move the selection |
| ⏎ | Paste |
| ⌥⏎ | Paste as plain text |
| ⌘1 to ⌘9 | Paste that item |
| ⌘P | Pin or unpin |
| ⌫ | Delete the selected item (when the search is empty) |
| ⌘Z | Undo the last delete |
| ⌘, | Settings |
| esc | Clear search, then close |

## Development

```bash
swift run ClipCoreChecks                          # logic checks
swift run ClipboardManager --snapshot /tmp/snaps  # render every screen to PNG
```

History is stored in `~/Library/Application Support/Clipboard Manager`. Set `CLIPBOARD_MANAGER_DATA` to use another folder.

## Status

Early version.
