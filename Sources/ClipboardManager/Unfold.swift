import AppKit
import QuartzCore

/// Opens the panel like a sheet of paper folded in three: the folds swing open from the top
/// and settle with a small bounce. A picture of the panel is animated; the real, interactive
/// panel is shown as soon as it lands.
@MainActor
enum Unfold {
    static let duration: CFTimeInterval = 0.55
    private static let strips = 3
    private static let layerName = "unfold"

    /// Hides the real content before the panel appears, so it doesn't flash unfolded.
    static func prepare(_ content: NSView, in panel: NSPanel) {
        guard !reduceMotion else { return }
        content.layer?.opacity = 0
        panel.hasShadow = false
    }

    static func play(_ content: NSView, in panel: NSPanel) {
        guard !reduceMotion, let host = panel.contentView, let hostLayer = host.layer,
              let image = picture(of: content, radius: Theme.panelRadius) else {
            finish(content, in: panel)
            return
        }
        hostLayer.sublayers?.filter { $0.name == layerName }.forEach { $0.removeFromSuperlayer() }

        let bounds = host.bounds
        let w = bounds.width, h = bounds.height / CGFloat(strips)
        let scale = image.width > 0 ? CGFloat(image.width) / w : 2

        let root = CALayer()
        root.name = layerName
        root.frame = bounds
        var perspective = CATransform3DIdentity
        perspective.m34 = -1 / 900
        root.sublayerTransform = perspective
        hostLayer.addSublayer(root)

        // Sample the fold angle over time and turn each sample into a pose for every strip.
        let samples = 40
        let angles = (0...samples).map { foldAngle(at: Double($0) / Double(samples)) }
        var stripLayers: [(CALayer, CALayer)] = []
        for i in 0..<strips {
            let strip = CALayer()
            strip.contentsScale = scale
            // CGImage cropping counts from the top of the picture.
            strip.contents = image.cropping(to: CGRect(x: 0, y: CGFloat(i) * h * scale, width: w * scale, height: h * scale))
            strip.bounds = CGRect(x: 0, y: 0, width: w, height: h)
            strip.anchorPoint = CGPoint(x: 0.5, y: 1) // hinge on the top edge (layers count y from the bottom)
            strip.isDoubleSided = true
            let shade = CALayer()
            shade.frame = strip.bounds
            shade.backgroundColor = NSColor.black.cgColor
            shade.opacity = 0
            strip.addSublayer(shade)
            root.addSublayer(strip)
            stripLayers.append((strip, shade))
        }

        var positions = Array(repeating: [NSValue](), count: strips)
        var transforms = Array(repeating: [NSValue](), count: strips)
        var shades = Array(repeating: [Float](), count: strips)
        for angle in angles {
            // Each strip hangs from the bottom edge of the one above, folding the other way.
            var top = CGPoint(x: w / 2, y: bounds.height)
            var z: CGFloat = 0
            for i in 0..<strips {
                let a = i.isMultiple(of: 2) ? angle : -angle
                let rotation = CATransform3DMakeRotation(a, 1, 0, 0)
                positions[i].append(NSValue(point: top))
                transforms[i].append(NSValue(caTransform3D: CATransform3DConcat(rotation, CATransform3DMakeTranslation(0, 0, z))))
                // Folds tilted away from the light get darker.
                shades[i].append(Float(abs(sin(angle))) * (i.isMultiple(of: 2) ? 0.12 : 0.38))
                // The point h below the hinge, after rotation (row-vector convention).
                top.y += -h * rotation.m22
                z += -h * rotation.m23
            }
        }

        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak content, weak panel, weak root] in
            root?.removeFromSuperlayer()
            if let content, let panel { finish(content, in: panel) }
        }
        for (i, (strip, shade)) in stripLayers.enumerated() {
            strip.position = positions[i].last!.pointValue
            strip.transform = transforms[i].last!.caTransform3DValue
            strip.add(keyframes("position", positions[i]), forKey: "position")
            strip.add(keyframes("transform", transforms[i]), forKey: "transform")
            shade.add(keyframes("opacity", shades[i]), forKey: "opacity")
        }
        CATransaction.commit()
    }

    /// Stops an unfold that is still running, for when the panel closes mid-way.
    static func cancel(_ content: NSView, in panel: NSPanel) {
        panel.contentView?.layer?.sublayers?.filter { $0.name == layerName }.forEach { $0.removeFromSuperlayer() }
        finish(content, in: panel)
    }

    private static func finish(_ content: NSView, in panel: NSPanel) {
        content.layer?.opacity = 1
        panel.hasShadow = true
        panel.invalidateShadow()
    }

    /// Folded flat at the start, open at the end, with a damped spring for the bounce.
    private static func foldAngle(at t: Double) -> CGFloat {
        let start = 88.0 * .pi / 180
        let spring = 1 - exp(-6.5 * t) * cos(9.5 * t)
        let settle = t >= 1 ? 0 : 1 - spring
        return CGFloat(start * settle)
    }

    private static func keyframes(_ keyPath: String, _ values: [Any]) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: keyPath)
        animation.values = values
        animation.duration = duration
        animation.calculationMode = .linear
        return animation
    }

    /// The panel drawn into an image, on a solid background because the frosted glass
    /// can't be captured.
    private static func picture(of view: NSView, radius: CGFloat) -> CGImage? {
        view.layoutSubtreeIfNeeded()
        guard let layer = view.layer else { return nil }
        let scale = view.window?.backingScaleFactor ?? 2
        let w = Int(view.bounds.width * scale), h = Int(view.bounds.height * scale)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let rect = CGRect(x: 0, y: 0, width: w, height: h)
        ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius * scale, cornerHeight: radius * scale, transform: nil))
        ctx.clip()
        let dark = view.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        ctx.setFillColor(NSColor(hex: dark ? 0x141416 : 0xF4F4F6).cgColor) // Theme.solidBackground
        ctx.fill(rect)
        ctx.scaleBy(x: scale, y: scale)
        // The hosting view draws top-down.
        ctx.translateBy(x: 0, y: view.bounds.height)
        ctx.scaleBy(x: 1, y: -1)
        let opacity = layer.opacity
        layer.opacity = 1
        view.effectiveAppearance.performAsCurrentDrawingAppearance { layer.render(in: ctx) }
        layer.opacity = opacity
        let image = ctx.makeImage()
        if let dir = ProcessInfo.processInfo.environment["CLIPBOARD_MANAGER_DEBUG_UNFOLD"], let image {
            let out = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
            try? out?.write(to: URL(fileURLWithPath: dir).appendingPathComponent("unfold-picture.png"))
        }
        return image
    }

    private static var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
}
