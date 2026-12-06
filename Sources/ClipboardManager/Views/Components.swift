import AppKit
import SwiftUI

/// Frosted glass behind the panel, clipped to the panel's rounded corners.
struct GlassBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        view.maskImage = roundedMask(radius: Theme.panelRadius)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}

    private func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}

struct Divider1: View {
    var body: some View { Rectangle().fill(Theme.strokeSubtle).frame(height: 1) }
}

struct SectionLabel: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(Theme.label(10))
            .tracking(0.6)
            .foregroundStyle(Theme.textTertiary)
    }
}

struct Keycap: View {
    let label: String
    var size: CGFloat = 22
    var body: some View {
        Text(label)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(Theme.textSecondary)
            .frame(minWidth: size, minHeight: size)
            .padding(.horizontal, label.count > 1 ? 4 : 0)
            .background(Theme.selected, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Theme.strokeStrong))
    }
}

struct Chip: View {
    let title: String
    var count: Int?
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(title).font(.system(size: 12, weight: .medium))
                if let count { Text("\(count)").font(Theme.label(11)).opacity(0.75) }
            }
            .foregroundStyle(selected ? Theme.accent : Theme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(selected ? Theme.accentSoft : Theme.selected, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Small squares, one per day, brighter on busier days. Today is last.
struct DayMeter: View {
    let counts: [Int]
    var body: some View {
        let peak = max(counts.max() ?? 0, 1)
        HStack(spacing: 3) {
            ForEach(Array(counts.enumerated()), id: \.offset) { index, count in
                RoundedRectangle(cornerRadius: 2)
                    .fill(index == counts.count - 1 && count > 0
                          ? AnyShapeStyle(Theme.accent)
                          : count == 0 ? AnyShapeStyle(Theme.meterOff) : AnyShapeStyle(Theme.textSecondary.opacity(0.25 + 0.55 * Double(count) / Double(peak))))
                    .frame(width: 8, height: 8)
            }
        }
    }
}

/// The empty-state clipboard, drawn in squares. "A" squares use the accent.
struct PixelClipboard: View {
    private let bitmap = [
        "...XXXXX...", ".XXX...XXX.", ".X.XXXXX.X.", ".X.......X.", ".X.XXXXX.X.", ".X.......X.", ".X.AAAA..X.",
        ".X.......X.", ".X.XXXXX.X.", ".X.......X.", ".X.XXX...X.", ".X.......X.", ".XXXXXXXXX.",
    ]
    var body: some View {
        Canvas { ctx, _ in
            let s: CGFloat = 7, g: CGFloat = 2
            for (y, row) in bitmap.enumerated() {
                for (x, ch) in row.enumerated() where ch != "." {
                    let rect = CGRect(x: CGFloat(x) * (s + g), y: CGFloat(y) * (s + g), width: s, height: s)
                    let style: Color = ch == "A" ? Theme.accent : Theme.textSecondary.opacity(0.3 + Double((x + y) % 3) * 0.08)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(style))
                }
            }
        }
        .frame(width: 11 * 9 - 2, height: 13 * 9 - 2)
    }
}

/// A grid of squares filled left to right, with a dithered edge.
struct PixelProgress: View {
    let progress: Double
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = 5, g: CGFloat = 2
            let cols = Int((size.width + g) / (s + g)), rows = Int((size.height + g) / (s + g))
            let ox = (size.width - (CGFloat(cols) * (s + g) - g)) / 2
            let oy = (size.height - (CGFloat(rows) * (s + g) - g)) / 2
            for x in 0..<cols {
                let t = Double(x) / Double(cols)
                for y in 0..<rows {
                    let noise = Double((x * 73 + y * 151) % 97) / 97
                    let edge = (progress + 0.06 - t) / 0.12
                    guard t < progress - 0.06 || (t < progress + 0.06 && noise < edge) else { continue }
                    let rect = CGRect(x: ox + CGFloat(x) * (s + g), y: oy + CGFloat(y) * (s + g), width: s, height: s)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(Theme.accent.opacity(t < progress - 0.06 ? 0.9 : 0.55)))
                }
            }
        }
    }
}

/// Progress of a press-and-hold gesture.
@MainActor
final class HoldModel: ObservableObject {
    @Published var progress: Double = 0
    @Published var holding = false
    private var timer: Timer?

    func start(duration: Double, completed: @escaping () -> Void) {
        guard !holding else { return }
        holding = true
        let step = 1.0 / 60
        timer = Timer.scheduledTimer(withTimeInterval: step, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.progress = min(1, self.progress + step / duration)
                if self.progress >= 1 { completed(); self.stop() }
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        holding = false
        withAnimation(.easeOut(duration: 0.25)) { progress = 0 }
    }
}

/// Clears history only after the button is held down for the full duration.
struct HoldToClearButton: View {
    let count: Int
    let action: () -> Void
    @StateObject private var hold = HoldModel()

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.selected)
            PixelProgress(progress: hold.progress).padding(4)
            Text(hold.holding ? "Keep holding to clear \(count) items" : "Hold to clear \(count) items")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(hold.holding ? Color.white : Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(hold.holding ? Color.black.opacity(0.72) : .clear, in: RoundedRectangle(cornerRadius: 8))
        }
        .frame(height: 44)
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(hold.holding ? Theme.accent : Theme.strokeSubtle))
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in hold.start(duration: 1.4, completed: action) }
            .onEnded { _ in hold.stop() })
        .opacity(count == 0 ? 0.4 : 1)
        .allowsHitTesting(count > 0)
    }
}

/// The on/off switch from the design: accent pill with a white knob.
struct PillToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { withAnimation(.easeOut(duration: 0.15)) { configuration.isOn.toggle() } } label: {
            Capsule()
                .fill(configuration.isOn ? Theme.accent : Theme.strokeStrong)
                .frame(width: 34, height: 20)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle().fill(.white).frame(width: 16, height: 16).shadow(color: .black.opacity(0.3), radius: 1, y: 1).padding(2)
                }
        }
        .buttonStyle(.plain)
    }
}
