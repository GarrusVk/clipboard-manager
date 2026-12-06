import Foundation

public enum ClipKind: String, Codable, CaseIterable, Sendable {
    case text, code, link, color, image, file
}

public struct ClipItem: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var kind: ClipKind
    /// Text content for text, code, link and color items.
    public var text: String?
    /// Copied files, for file items.
    public var fileURLs: [URL]?
    /// File name of the stored PNG, for image items.
    public var imageName: String?
    /// File name of stored RTF data, for text copied with formatting.
    public var richTextName: String?
    public var pixelWidth: Int?
    public var pixelHeight: Int?
    public var byteCount: Int?
    public var sourceBundleID: String?
    public var sourceName: String?
    public var createdAt: Date
    public var pinned: Bool
    /// Identifies identical content so copying the same thing twice moves it to the top.
    public var signature: String

    public init(
        id: UUID = UUID(),
        kind: ClipKind,
        text: String? = nil,
        fileURLs: [URL]? = nil,
        imageName: String? = nil,
        richTextName: String? = nil,
        pixelWidth: Int? = nil,
        pixelHeight: Int? = nil,
        byteCount: Int? = nil,
        sourceBundleID: String? = nil,
        sourceName: String? = nil,
        createdAt: Date = Date(),
        pinned: Bool = false,
        signature: String
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.fileURLs = fileURLs
        self.imageName = imageName
        self.richTextName = richTextName
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.byteCount = byteCount
        self.sourceBundleID = sourceBundleID
        self.sourceName = sourceName
        self.createdAt = createdAt
        self.pinned = pinned
        self.signature = signature
    }

    /// The main line shown for the item.
    public var title: String {
        switch kind {
        case .text, .code, .link, .color:
            let firstLine = (text ?? "").split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
            return firstLine.trimmingCharacters(in: .whitespaces)
        case .image:
            return "Image"
        case .file:
            guard let urls = fileURLs, let first = urls.first else { return "File" }
            return urls.count == 1 ? first.lastPathComponent : "\(first.lastPathComponent) and \(urls.count - 1) more"
        }
    }

    /// Text that search matches against.
    public var searchableText: String {
        [text, fileURLs?.map(\.lastPathComponent).joined(separator: " "), sourceName]
            .compactMap { $0 }
            .joined(separator: " ")
    }
}

public enum ClipFilter: String, CaseIterable, Identifiable, Sendable {
    case all, text, images, links, files

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all: "All"
        case .text: "Text"
        case .images: "Images"
        case .links: "Links"
        case .files: "Files"
        }
    }

    public func matches(_ kind: ClipKind) -> Bool {
        switch self {
        case .all: true
        case .text: kind == .text || kind == .code || kind == .color
        case .images: kind == .image
        case .links: kind == .link
        case .files: kind == .file
        }
    }
}
