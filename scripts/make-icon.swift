// Draws the app icon and writes Resources/AppIcon.icns.
// Run from the repository root: swift scripts/make-icon.swift
import AppKit

let bitmap = [
    "...XXXXX...", ".XXX...XXX.", ".X.XXXXX.X.", ".X.......X.", ".X.XXXXX.X.", ".X.......X.", ".X.AAAA..X.",
    ".X.......X.", ".X.XXXXX.X.", ".X.......X.", ".X.XXX...X.", ".X.......X.", ".XXXXXXXXX.",
]

func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px) / 1024

    // macOS icon grid: 824pt body centred in 1024, continuous corners.
    let body = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let shape = NSBezierPath(roundedRect: body, xRadius: 185 * s, yRadius: 185 * s)
    NSGraphicsContext.current?.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius = 24 * s
    shadow.shadowOffset = NSSize(width: 0, height: -10 * s)
    shadow.set()
    color(0x0B0D12).setFill()
    shape.fill()
    NSGraphicsContext.current?.restoreGraphicsState()

    NSGraphicsContext.current?.saveGraphicsState()
    shape.addClip()
    NSGradient(colors: [color(0x1A2233), color(0x0B0D12)])!.draw(in: body, angle: -90)
    // Soft blue glow behind the clipboard.
    NSGradient(colors: [color(0x3D8BFF, 0.35), color(0x3D8BFF, 0)])!
        .draw(fromCenter: NSPoint(x: 512 * s, y: 470 * s), radius: 0, toCenter: NSPoint(x: 512 * s, y: 470 * s), radius: 420 * s, options: [])
    NSGraphicsContext.current?.restoreGraphicsState()
    color(0xFFFFFF, 0.10).setStroke()
    let rim = NSBezierPath(roundedRect: body.insetBy(dx: 1.5 * s, dy: 1.5 * s), xRadius: 184 * s, yRadius: 184 * s)
    rim.lineWidth = 3 * s
    rim.stroke()

    // The pixel clipboard, 11 × 13 squares.
    let cell: CGFloat = 38 * s, gap: CGFloat = 8 * s
    let w = 11 * cell + 10 * gap, h = 13 * cell + 12 * gap
    let ox = 512 * s - w / 2, oy = 512 * s + h / 2
    for (y, row) in bitmap.enumerated() {
        for (x, ch) in row.enumerated() where ch != "." {
            let r = NSRect(x: ox + CGFloat(x) * (cell + gap), y: oy - CGFloat(y + 1) * (cell + gap) + gap, width: cell, height: cell)
            (ch == "A" ? color(0x3D8BFF) : color(0xFFFFFF, 0.86 - CGFloat((x + y) % 3) * 0.08)).setFill()
            NSBezierPath(roundedRect: r, xRadius: 7 * s, yRadius: 7 * s).fill()
        }
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
let iconset = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("AppIcon.iconset")
try? fm.removeItem(at: iconset)
try! fm.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try! render(base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try! render(base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try! render(1024).write(to: URL(fileURLWithPath: "Resources/AppIcon.png"))
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", "Resources/AppIcon.icns"]
try! p.run()
p.waitUntilExit()
print(p.terminationStatus == 0 ? "Wrote Resources/AppIcon.icns" : "iconutil failed")
