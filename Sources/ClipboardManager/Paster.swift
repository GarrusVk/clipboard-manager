import AppKit
import ApplicationServices
import ClipCore

/// Puts an item back on the pasteboard and, with Accessibility access, presses ⌘V for the user.
@MainActor
enum Paster {
    static func write(_ item: ClipItem, plainText: Bool, store: ClipStore) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.kind {
        case .image where item.isGIF:
            // Apps that accept GIFs read the gif data or the file; others fall back to a still frame.
            guard let url = store.imageURL(for: item), let gif = try? Data(contentsOf: url) else { return }
            let entry = NSPasteboardItem()
            entry.setData(gif, forType: PasteboardWatcher.gifType)
            entry.setString(url.absoluteString, forType: .fileURL)
            if let tiff = NSImage(data: gif)?.tiffRepresentation { entry.setData(tiff, forType: .tiff) }
            pb.writeObjects([entry])
        case .image:
            if let url = store.imageURL(for: item), let image = NSImage(contentsOf: url) {
                pb.writeObjects([image])
            }
        case .file:
            let urls = item.fileURLs ?? []
            if plainText {
                pb.setString(urls.map(\.path).joined(separator: "\n"), forType: .string)
            } else {
                pb.writeObjects(urls as [NSURL])
            }
        case .text, .code, .link, .color:
            let text = item.text ?? ""
            if !plainText, let url = store.richTextURL(for: item), let rtf = try? Data(contentsOf: url) {
                pb.declareTypes([.rtf, .string], owner: nil)
                pb.setData(rtf, forType: .rtf)
            }
            pb.setString(text, forType: .string)
        }
    }

    static var canPaste: Bool { AXIsProcessTrusted() }

    /// Shows the system prompt that leads to Privacy & Security › Accessibility.
    static func requestAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Sends ⌘V to the frontmost app.
    static func pressPaste() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let vKey: CGKeyCode = 9
        let down = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
