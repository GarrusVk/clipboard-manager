import ClipCore
import SwiftUI

struct RowView: View {
    let item: ClipItem
    @EnvironmentObject private var c: Controller

    private var selected: Bool { c.selectedID == item.id }
    private var hovered: Bool { c.hoveredID == item.id }
    private var monospaced: Bool { item.kind == .code || item.kind == .color }

    var body: some View {
        HStack(spacing: 12) {
            ItemThumb(item: item)
            VStack(alignment: .leading, spacing: 2) {
                Text(highlighted(c.displayTitle(item)))
                    .font(.system(size: 13, weight: .medium, design: monospaced ? .monospaced : .default))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(c.meta(item))
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(selected || hovered ? Theme.selected : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .contentShape(Rectangle())
        .onHover { inside in
            if inside { c.hoveredID = item.id } else if c.hoveredID == item.id { c.hoveredID = nil }
        }
        .onTapGesture { c.paste(item) }
        .contextMenu {
            Button("Paste") { c.paste(item) }
            Button("Paste as plain text") { c.paste(item, plainText: true) }
            Button("Copy") {
                c.willWritePasteboard()
                Paster.write(item, plainText: false, store: c.store)
                c.willWritePasteboard()
            }
            Button(item.pinned ? "Unpin" : "Pin") { c.togglePin(item) }
            if item.kind == .link, let url = URL(string: item.text ?? "") {
                Button("Open link") { NSWorkspace.shared.open(url) }
            }
            if item.kind == .file, let url = item.fileURLs?.first {
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            }
            Divider()
            Button("Delete", role: .destructive) { c.delete(item) }
        }
    }

    @ViewBuilder private var trailing: some View {
        if hovered {
            HStack(spacing: 4) {
                iconButton(item.pinned ? "pin.slash" : "pin", tint: Theme.textSecondary, fill: Theme.selected, help: item.pinned ? "Unpin  ⌘P" : "Pin  ⌘P") { c.togglePin(item) }
                iconButton("trash", tint: Theme.danger, fill: Theme.dangerSoft, help: "Delete  ⌫") { c.delete(item) }
            }
        } else if selected {
            Text("⏎").font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
        } else if let i = c.shortcutIndex(of: item) {
            Text("⌘\(i + 1)").font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
        }
    }

    private func iconButton(_ symbol: String, tint: Color, fill: Color, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(fill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(help)
    }

    /// The title with every match of the search query in the accent color.
    private func highlighted(_ title: String) -> AttributedString {
        var text = AttributedString(title)
        let q = c.query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return text }
        var searchStart = text.startIndex
        while searchStart < text.endIndex,
              let range = text[searchStart...].range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) {
            text[range].foregroundColor = Theme.accent
            searchStart = range.upperBound
        }
        return text
    }
}
