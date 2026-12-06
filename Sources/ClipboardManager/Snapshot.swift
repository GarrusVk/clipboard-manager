import AppKit
import ClipCore
import SwiftUI

/// Renders the panel's screens to PNG files with sample data: `ClipboardManager --snapshot <dir>`.
/// Used to check the UI against the design without clicking through the app.
@MainActor
enum Snapshot {
    static func render(to directory: URL) {
        _ = NSApplication.shared
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("clip-snapshot-\(UUID().uuidString)")
        let settings = AppSettings()

        let full = sampleStore(at: tmp.appendingPathComponent("full"))
        let empty = ClipStore(directory: tmp.appendingPathComponent("empty"))

        func shot(_ name: String, store: ClipStore, dark: Bool = true, configure: (Controller) -> Void = { _ in }) {
            let controller = Controller(store: store, settings: settings)
            controller.isSnapshot = true
            controller.prepareForOpen()
            configure(controller)
            let view = PanelView()
                .environmentObject(controller)
                .environmentObject(store)
                .environmentObject(settings)
                .environment(\.colorScheme, dark ? .dark : .light)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            var image: NSImage?
            NSAppearance(named: dark ? .darkAqua : .aqua)!.performAsCurrentDrawingAppearance { image = renderer.nsImage }
            guard let tiff = image?.tiffRepresentation, let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else { return }
            try? png.write(to: directory.appendingPathComponent("\(name).png"))
            print(directory.appendingPathComponent("\(name).png").path)
        }

        shot("list-dark", store: full)
        shot("list-light", store: full, dark: false)
        shot("search-dark", store: full) { $0.query = "invoice" }
        shot("hover-dark", store: full) { c in c.hoveredID = c.visibleItems[2].id }
        shot("empty-dark", store: empty)
        shot("settings-dark", store: full) { $0.screen = .settings }
        shot("detail-text-dark", store: full) { c in c.openDetail(c.visibleItems.first { $0.kind == .code } ?? c.visibleItems[1]) }
        shot("detail-color-light", store: full, dark: false) { c in if let i = c.visibleItems.first(where: { $0.kind == .color }) { c.openDetail(i) } }
        shot("toast-dark", store: full) { c in c.delete(c.visibleItems[3]) }
    }

    private static func sampleStore(at url: URL) -> ClipStore {
        let store = ClipStore(directory: url)
        let now = Date()
        let h: (Double) -> Date = { now.addingTimeInterval(-$0 * 3600) }
        let imageID = UUID()
        let imageName = try? store.storeFile(gradientPNG(), id: imageID, ext: "png")
        let items: [ClipItem] = [
            ClipItem(kind: .text, text: "221 Elm Street, Apt 4, Brooklyn NY", sourceName: "Notes", createdAt: h(80), pinned: true, signature: "1"),
            ClipItem(kind: .file, fileURLs: [URL(fileURLWithPath: "/Users/me/Movies/trailer-final.mov")], byteCount: 248_000_000, sourceName: "Finder", createdAt: h(28), signature: "2"),
            ClipItem(kind: .code, text: "git push -u origin main", sourceName: "Terminal", createdAt: h(25), signature: "3"),
            ClipItem(kind: .text, text: "Invoice #0412 due on the 15th, net 30", sourceName: "Notes", createdAt: h(50), signature: "4"),
            ClipItem(kind: .color, text: "#3D8BFF", sourceName: "Figma", createdAt: h(4), signature: "5"),
            ClipItem(kind: .link, text: "https://www.inspora.design/posts/dither-waves", sourceName: "Arc", createdAt: h(1), signature: "6"),
            ClipItem(id: imageID, kind: .image, imageName: imageName, pixelWidth: 1840, pixelHeight: 1196, sourceBundleID: "com.apple.screencaptureui", sourceName: "Screenshot", createdAt: h(0.3), signature: "7"),
            ClipItem(kind: .text, text: "Thanks! I'll send the invoice tonight", sourceName: "Mail", createdAt: h(0.04), signature: "8"),
        ]
        for item in items.sorted(by: { $0.createdAt < $1.createdAt }) { store.add(item) }
        return store
    }

    private static func gradientPNG() -> Data {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 96, pixelsHigh: 64, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGradient(colors: [NSColor(hex: 0x5B3DF5), NSColor(hex: 0xC44DD6), NSColor(hex: 0x5AA2FF)])?.draw(in: NSRect(x: 0, y: 0, width: 96, height: 64), angle: 35)
        NSColor.black.withAlphaComponent(0.5).setFill()
        NSBezierPath(roundedRect: NSRect(x: 16, y: 12, width: 64, height: 40), xRadius: 4, yRadius: 4).fill()
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])!
    }
}
