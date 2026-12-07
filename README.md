<img src="Resources/AppIcon.png" width="128" alt="">

# Clipboard manager

A clipboard history app for macOS that lives in the menu bar.

Press a shortcut, find something you copied earlier this week, and paste it again.

## Features

- Keeps text, images and screenshots, animated GIFs, links, files and colors
- Shows each link's page title and site icon, and plays GIFs from Tenor or Giphy links
- Hover an item to magnify it (adjustable in Settings)
- Rename anything you copied so it's easy to find again
- History for the last 7 days (adjustable), pinned items and favorites that never expire
- Search across everything you copied
- Delete single items with undo, or hold to clear all history
- Never saves passwords copied from password managers
- A soft sound when something is copied (can be turned off)
- Light and dark mode

## Build and run

Needs macOS 14 or later and the Swift toolchain (Xcode or the Command Line Tools).

```bash
./scripts/install.sh
```

This builds the app, copies it to /Applications and starts it. To build without installing, run `./scripts/build-app.sh`; the app is written to `build/`.

The clipboard icon appears in the menu bar. Open the history with ⇧⌘V.

To paste straight into the app you were using when you press ⏎, allow Clipboard Manager in System Settings › Privacy & Security › Accessibility. Without it, ⏎ copies the item and you press ⌘V yourself. The app is signed locally, so after each rebuild macOS may ask for this permission again.

## Keyboard

| Key | Action |
| --- | --- |
| ⇧⌘V | Open or close the history at the mouse pointer |
| ↑ ↓ | Move the selection |
| ⏎ | Paste |
| ⌥⏎ | Paste as plain text |
| ⌘1 to ⌘9 | Paste that item |
| ⌘P | Pin or unpin |
| ⌘D | Add to or remove from Favorites |
| ⌘R | Rename the selected item |
| Space | Open the selected item to see all of it (when the search is empty) |
| ⇥ | Switch between History and Favorites |
| ⌫ | Delete the selected item (when the search is empty) |
| ⌘Z | Undo the last delete |
| ⌘, | Settings |
| esc | Clear search, then close |

## Development

```bash
swift run ClipCoreChecks                          # logic checks
swift run ClipboardManager --snapshot /tmp/snaps  # render every screen to PNG
swift scripts/make-icon.swift                     # redraw the app icon
```

History is stored in `~/Library/Application Support/Clipboard Manager`. Set `CLIPBOARD_MANAGER_DATA` to use another folder.

## Status

Early version.

## License

MIT. See [LICENSE](LICENSE).
