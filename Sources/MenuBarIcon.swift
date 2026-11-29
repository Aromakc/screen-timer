import AppKit

/// Monochrome menu bar version of the app mark. The sun's position on the arc
/// reflects progress through the current phase, and it is drawn as a ring while paused.
enum MenuBarIcon {
    private static let size = NSSize(width: 20, height: 18)

    static func image(progress: Double, isPaused: Bool) -> NSImage {
        let progress = min(max(progress, 0), 1)
        let image = NSImage(size: size, flipped: true) { _ in
            draw(progress: progress, isPaused: isPaused)
            return true
        }
        // Template images are tinted by the system to match the menu bar appearance.
        image.isTemplate = true
        return image
    }

    private static func draw(progress: Double, isPaused: Bool) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let horizonY: CGFloat = 15
        let center = CGPoint(x: size.width / 2, y: horizonY)
        let radius: CGFloat = 7.5

        // Angle runs from π at the left end of the horizon to 0 at the right.
        func point(at fraction: Double) -> CGPoint {
            let angle = Double.pi * (1 - fraction)
            return CGPoint(x: center.x + radius * cos(angle), y: center.y - radius * sin(angle))
        }

        NSColor.black.setFill()
        NSColor.black.setStroke()

        // Horizon.
        NSBezierPath(roundedRect: NSRect(x: 0.5, y: horizonY - 0.75, width: size.width - 1, height: 1.5), xRadius: 0.75, yRadius: 0.75).fill()

        // Travelled part of the arc.
        if progress > 0 {
            let trail = NSBezierPath()
            trail.lineWidth = 1.6
            trail.lineCapStyle = .round
            let steps = max(Int(progress * 32), 1)
            trail.move(to: point(at: 0))
            for step in 1...steps {
                trail.line(to: point(at: progress * Double(step) / Double(steps)))
            }
            trail.stroke()
        }

        // Remaining part of the arc as faint dots.
        NSColor.black.withAlphaComponent(0.45).setFill()
        var fraction = 1.0
        while fraction > progress + 0.17 {
            let dot = point(at: fraction)
            NSBezierPath(ovalIn: NSRect(x: dot.x - 0.7, y: dot.y - 0.7, width: 1.4, height: 1.4)).fill()
            fraction -= 0.125
        }

        // Sun, separated from the arc by a transparent ring.
        let sun = point(at: progress)
        context.saveGState()
        context.setBlendMode(.clear)
        NSBezierPath(ovalIn: NSRect(x: sun.x - 3.5, y: sun.y - 3.5, width: 7, height: 7)).fill()
        context.restoreGState()

        NSColor.black.setFill()
        let sunRect = NSRect(x: sun.x - 2.4, y: sun.y - 2.4, width: 4.8, height: 4.8)
        if isPaused {
            let ring = NSBezierPath(ovalIn: sunRect.insetBy(dx: 0.6, dy: 0.6))
            ring.lineWidth = 1.2
            ring.stroke()
        } else {
            NSBezierPath(ovalIn: sunRect).fill()
        }
    }
}
