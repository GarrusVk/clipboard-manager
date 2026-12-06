import AppKit
import ClipCore
import ImageIO
import QuickLookThumbnailing
import SwiftUI

/// Loads and caches small previews for image and file items.
@MainActor
final class Thumbnails: ObservableObject {
    static let shared = Thumbnails()
    @Published private var cache: [UUID: NSImage] = [:]

    func cached(_ item: ClipItem) -> NSImage? { cache[item.id] }

    func load(_ item: ClipItem, store: ClipStore, side: CGFloat = 96) async -> NSImage? {
        if let hit = cache[item.id] { return hit }
        var image: NSImage?
        switch item.kind {
        case .image:
            if let url = store.imageURL(for: item) { image = downsample(url, side: side) }
        case .file:
            if let url = item.fileURLs?.first {
                image = await quickLook(url, side: side) ?? NSWorkspace.shared.icon(forFile: url.path)
            }
        default:
            return nil
        }
        cache[item.id] = image
        return image
    }

    private func downsample(_ url: URL, side: CGFloat) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: side * 2,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
    }

    private func quickLook(_ url: URL, side: CGFloat) async -> NSImage? {
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: side, height: side), scale: 2, representationTypes: .thumbnail)
        return try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
    }
}

/// The square preview at the start of each row.
struct ItemThumb: View {
    let item: ClipItem
    @EnvironmentObject private var store: ClipStore
    @EnvironmentObject private var c: Controller
    @ObservedObject private var thumbnails = Thumbnails.shared
    private var isSnapshot: Bool { c.isSnapshot }

    var body: some View {
        ZStack {
            switch item.kind {
            case .color:
                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(colorFromHex(item.text ?? "") ?? .gray)
            case .image where item.isGIF && !isSnapshot:
                if let url = store.imageURL(for: item) {
                    AnimatedImage(url: url)
                        .frame(width: 36, height: 36)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            case .link:
                if let url = store.faviconURL(for: item), let icon = NSImage(contentsOf: url) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Theme.raised)
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.strokeSubtle))
                        .overlay(Image(nsImage: icon).resizable().interpolation(.high).frame(width: 18, height: 18)
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous)))
                } else {
                    symbolTile("link")
                }
            case .image, .file:
                if let image = thumbnails.cached(item) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: item.kind == .image ? .fill : .fit)
                        .frame(width: 36, height: 36)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    symbolTile(item.kind == .image ? "photo" : "doc")
                }
            case .text: symbolTile("text.alignleft")
            case .code: symbolTile("chevron.left.forwardslash.chevron.right")
            }
        }
        .frame(width: 36, height: 36)
        .overlay(alignment: .bottomTrailing) {
            if item.isGIF {
                Text("GIF").font(.system(size: 7, weight: .bold)).foregroundStyle(.white)
                    .padding(.horizontal, 3).padding(.vertical, 1)
                    .background(Color.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 3))
                    .offset(x: 3, y: 3)
            }
        }
        .task(id: item.id) {
            if item.kind == .image || item.kind == .file { _ = await thumbnails.load(item, store: store) }
        }
    }

    private func symbolTile(_ name: String) -> some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Theme.raised)
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.strokeSubtle))
            .overlay(Image(systemName: name).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.textSecondary))
    }
}

/// Plays an animated GIF. SwiftUI's Image shows only the first frame.
struct AnimatedImage: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> NSImageView {
        let view = NSImageView()
        view.animates = true
        view.imageScaling = .scaleProportionallyUpOrDown
        view.imageAlignment = .alignCenter
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        view.wantsLayer = true
        view.layer?.contentsGravity = .resizeAspectFill
        view.image = NSImage(contentsOf: url)
        return view
    }

    func updateNSView(_ view: NSImageView, context: Context) {}
}
