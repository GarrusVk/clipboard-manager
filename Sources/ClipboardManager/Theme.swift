import AppKit
import SwiftUI

extension NSColor {
    convenience init(hex: UInt32, alpha: Double = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

/// A color that follows the system light/dark appearance.
private func adaptive(_ dark: UInt32, _ darkAlpha: Double = 1, light: UInt32, _ lightAlpha: Double = 1) -> Color {
    Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(hex: dark, alpha: darkAlpha)
            : NSColor(hex: light, alpha: lightAlpha)
    })
}

/// Design tokens, matching the "Clip tokens" variables in the Figma file.
enum Theme {
    static let glassTint = adaptive(0x141416, 0.55, light: 0xFFFFFF, 0.45)
    static let solidBackground = adaptive(0x141416, light: 0xF4F4F6)
    static let raised = adaptive(0x1E1E21, light: 0xFFFFFF)
    static let selected = adaptive(0xFFFFFF, 0.08, light: 0x000000, 0.06)
    static let strokeSubtle = adaptive(0xFFFFFF, 0.08, light: 0x000000, 0.08)
    static let strokeStrong = adaptive(0xFFFFFF, 0.16, light: 0x000000, 0.14)
    static let textPrimary = adaptive(0xF5F5F7, light: 0x111113)
    static let textSecondary = adaptive(0xA1A1A6, light: 0x5B5B61)
    static let textTertiary = adaptive(0x6E6E73, light: 0x8E8E93)
    static let accent = adaptive(0x3D8BFF, light: 0x1F6FEB)
    static let accentSoft = adaptive(0x3D8BFF, 0.18, light: 0x1F6FEB, 0.12)
    static let danger = adaptive(0xFF5A5F, light: 0xE5484D)
    static let dangerSoft = adaptive(0xFF5A5F, 0.16, light: 0xE5484D, 0.12)
    static let meterOff = adaptive(0xFFFFFF, 0.1, light: 0x000000, 0.08)

    static let panelWidth: CGFloat = 392
    static let panelHeight: CGFloat = 580
    static let panelRadius: CGFloat = 18

    static func label(_ size: CGFloat = 10) -> Font { .system(size: size, weight: .medium, design: .monospaced) }
}

/// Parses "#RGB", "#RRGGBB" or "#RRGGBBAA".
func colorFromHex(_ s: String) -> Color? {
    var hex = s.trimmingCharacters(in: .whitespacesAndNewlines)
    guard hex.hasPrefix("#") else { return nil }
    hex.removeFirst()
    if hex.count == 3 { hex = hex.map { "\($0)\($0)" }.joined() }
    guard hex.count == 6 || hex.count == 8, let value = UInt64(hex, radix: 16) else { return nil }
    let rgb = hex.count == 8 ? UInt32(value >> 8) : UInt32(value)
    let alpha = hex.count == 8 ? Double(value & 0xFF) / 255 : 1
    return Color(nsColor: NSColor(hex: rgb, alpha: alpha))
}
