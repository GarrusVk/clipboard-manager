import AppKit
import ClipCore
import QuickLookThumbnailing
import SwiftUI

/// Everything in one copied item: full text, the full-size image, a link's page, a color's values.
struct DetailScreen: View {
    let item: ClipItem
    @EnvironmentObject private var c: Controller
    @EnvironmentObject private var store: ClipStore

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider1()
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider1()
            footer
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button { c.closeDetail() } label: {
                Image(systemName: "chevron.left").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.textSecondary).frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .help("Back  esc")
            VStack(alignment: .leading, spacing: 1) {
                Text(c.displayTitle(item)).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.textPrimary).lineLimit(1)
                Text(c.meta(item)).font(.system(size: 11)).foregroundStyle(Theme.textTertiary).lineLimit(1)
            }
            Spacer()
            if item.favorite { Image(systemName: "star.fill").font(.system(size: 11)).foregroundStyle(Theme.accent) }
            if item.pinned { Image(systemName: "pin.fill").font(.system(size: 11)).foregroundStyle(Theme.accent) }
        }
        .padding(.leading, 10)
        .padding(.trailing, 16)
        .padding(.vertical, 10)
    }

    @ViewBuilder private var content: some View {
        switch item.kind {
        case .text, .code:
            scrolling {
                Text(item.text ?? "")
                    .font(item.kind == .code ? .system(size: 12, design: .monospaced) : .system(size: 13))
                    .foregroundStyle(Theme.textPrimary)
                    .lineSpacing(3)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            }
        case .color:
            colorDetail
        case .image:
            imageDetail
        case .link:
            linkDetail
        case .file:
            fileDetail
        }
    }

    @ViewBuilder private func scrolling(@ViewBuilder _ inner: () -> some View) -> some View {
        if c.isSnapshot {
            inner().frame(maxHeight: .infinity, alignment: .top).clipped()
        } else {
            ScrollView { inner() }.scrollIndicators(.automatic)
        }
    }

    // MARK: Kinds

    private var colorDetail: some View {
        let raw = (item.text ?? "").uppercased()
        let hex = raw.hasPrefix("#") ? raw : "#" + raw
        let ns = colorFromHex(hex).map { NSColor($0).usingColorSpace(.sRGB) } ?? nil
        return VStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(colorFromHex(hex) ?? .gray)
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.strokeStrong))
                .frame(height: 220)
            VStack(spacing: 0) {
                valueRow("HEX", hex)
                if let ns {
                    Rectangle().fill(Theme.strokeSubtle).frame(height: 1)
                    valueRow("RGB", "\(Int(round(ns.redComponent * 255))), \(Int(round(ns.greenComponent * 255))), \(Int(round(ns.blueComponent * 255)))")
                }
            }
            .background(Theme.selected, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Spacer()
        }
        .padding(16)
    }

    private func valueRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(Theme.label(11)).foregroundStyle(Theme.textTertiary)
            Spacer()
            Text(value).font(.system(size: 13, design: .monospaced)).foregroundStyle(Theme.textPrimary).textSelection(.enabled)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    @ViewBuilder private var imageDetail: some View {
        if let url = store.imageURL(for: item) {
            Group {
                if item.isGIF && !c.isSnapshot {
                    AnimatedImage(url: url, fill: false)
                } else if let image = NSImage(contentsOf: url) {
                    Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .padding(16)
        }
    }

    private var linkDetail: some View {
        let url = URL(string: item.text ?? "")
        return VStack(alignment: .leading, spacing: 14) {
            if let preview = store.previewURL(for: item), !c.isSnapshot {
                AnimatedImage(url: preview, fill: false)
                    .frame(maxWidth: .infinity, maxHeight: 240)
            }
            HStack(spacing: 10) {
                ItemThumb(item: item.previewName == nil ? item : withoutPreview(item))
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.linkTitle?.isEmpty == false ? item.linkTitle! : (url?.host() ?? "Link"))
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.textPrimary).lineLimit(3)
                    Text(url?.host()?.replacingOccurrences(of: "www.", with: "") ?? "").font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
                }
            }
            Text(item.text ?? "")
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Theme.textSecondary)
                .textSelection(.enabled)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.selected, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            if let url {
                actionButton("Open in browser", symbol: "safari") { NSWorkspace.shared.open(url) }
            }
            Spacer()
        }
        .padding(16)
    }

    /// Shows a link's site icon in the small tile even when it has a GIF preview.
    private func withoutPreview(_ item: ClipItem) -> ClipItem {
        var copy = item
        copy.previewName = nil
        return copy
    }

    private var fileDetail: some View {
        let urls = item.fileURLs ?? []
        return VStack(alignment: .leading, spacing: 14) {
            if let first = urls.first {
                FilePreview(url: first).frame(maxWidth: .infinity).frame(height: 240)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(urls.enumerated()), id: \.offset) { i, url in
                    if i > 0 { Rectangle().fill(Theme.strokeSubtle).frame(height: 1) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(url.lastPathComponent).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.textPrimary).lineLimit(1)
                        Text(url.deletingLastPathComponent().path).font(.system(size: 11)).foregroundStyle(Theme.textTertiary).lineLimit(1).truncationMode(.middle)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.selected, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            if let first = urls.first {
                actionButton("Show in Finder", symbol: "folder") { NSWorkspace.shared.activateFileViewerSelecting(urls.isEmpty ? [first] : urls) }
            }
            Spacer()
        }
        .padding(16)
    }

    private func actionButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.system(size: 12))
                Text(title).font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: 14) {
            hint("esc", "back")
            Spacer()
            if item.kind != .image && item.kind != .file { hint("⌥⏎", "plain text") }
            Button { c.paste(item) } label: {
                HStack(spacing: 6) {
                    Text("Paste").font(.system(size: 12, weight: .semibold))
                    Text("⏎").font(.system(size: 11))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Theme.accent, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 5) {
            Text(key).font(Theme.label(10)).foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 5).padding(.vertical, 1)
                .background(Theme.selected, in: RoundedRectangle(cornerRadius: 4))
            Text(label).font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
        }
    }
}

/// A large Quick Look preview of a file.
private struct FilePreview: View {
    let url: URL
    @StateObject private var model = FilePreviewModel()

    var body: some View {
        Group {
            if let image = model.image {
                Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().aspectRatio(contentMode: .fit).frame(width: 96, height: 96)
            }
        }
        .task(id: url) { await model.load(url) }
    }
}

@MainActor
private final class FilePreviewModel: ObservableObject {
    @Published var image: NSImage?

    func load(_ url: URL) async {
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 360, height: 240), scale: 2, representationTypes: .thumbnail)
        image = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
    }
}
