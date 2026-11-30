import SwiftUI

/// Full-screen break shown on every display.
struct BreakOverlayView: View {
    let clock: BreakClock
    let showVideo: Bool
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            DesignTokens.overlayBase.opacity(0.96).ignoresSafeArea()

            VStack(spacing: DesignTokens.spaceXL) {
                if showVideo {
                    BreakVideoView(source: MediaAssets.breakVideoSource)
                        .frame(width: 520, height: 292)
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusL, style: .continuous))
                }

                SunArcProgressView(clock: clock)
                    .frame(width: 440, height: 150)

                IconButton(symbol: "forward.end.fill", help: "End break early", diameter: 52, action: onDismiss)
                    .keyboardShortcut(.cancelAction)
            }
            .frame(width: 600)
            .padding(.horizontal, DesignTokens.spaceXXL)
            .padding(.vertical, DesignTokens.spaceXL)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.colorScheme, .dark)
    }
}

/// Break countdown drawn as a sun travelling along an arc from the left end of the
/// horizon to the right, setting exactly when the break ends. The sun's glow pulses
/// on a slow cycle independent of progress.
struct SunArcProgressView: View {
    let clock: BreakClock
    /// Scales strokes, glow sizes and insets for smaller layouts.
    var scale: CGFloat = 1

    var body: some View {
        // Progress is read from the clock on every frame rather than from the
        // model's one-second tick, which keeps the motion continuous.
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(in: &context, size: size, now: timeline.date)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Break progress")
        .accessibilityValue("\(Int(clock.remaining(at: Date()).rounded(.up))) seconds remaining")
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, now: Date) {
        let p = clock.progress(at: now)
        let time = now.timeIntervalSinceReferenceDate
        let warm = DesignTokens.horizonAccent

        let horizonY = size.height - 18 * scale
        let center = CGPoint(x: size.width / 2, y: horizonY)
        let radius = min(size.width / 2 - 28 * scale, horizonY - 22 * scale)

        // Angle runs from π (left horizon) to 0 (right horizon).
        let angle = Double.pi * (1 - p)
        let sun = CGPoint(
            x: center.x + radius * cos(angle),
            y: center.y - radius * sin(angle)
        )

        // Twinkling stars. Positions are derived from the index so they stay stable across frames.
        for i in 0..<18 {
            let seed = Double(i) * 12.9898
            let fx = (sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1).magnitude
            let fy = (sin(seed * 1.7) * 24634.6345).truncatingRemainder(dividingBy: 1).magnitude
            let drift = sin(time * 0.15 + seed) * 6 * scale
            let point = CGPoint(x: fx * size.width + drift, y: fy * (horizonY - 10 * scale))
            let twinkle = 0.5 + 0.5 * sin(time * (0.6 + fx) + seed)
            let dot = Path(ellipseIn: CGRect(x: point.x - 1, y: point.y - 1, width: 2, height: 2))
            context.fill(dot, with: .color(.white.opacity(0.05 + 0.18 * twinkle)))
        }

        // Dotted guide for the full path.
        var fullArc = Path()
        fullArc.addArc(center: center, radius: radius, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        context.stroke(fullArc, with: .color(.white.opacity(0.1)), style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 7]))

        // Elapsed portion of the path.
        if p > 0 {
            var trail = Path()
            trail.addArc(center: center, radius: radius, startAngle: .degrees(180), endAngle: .radians(-angle), clockwise: false)
            context.stroke(
                trail,
                with: .linearGradient(
                    Gradient(colors: [warm.opacity(0.0), warm.opacity(0.55)]),
                    startPoint: CGPoint(x: center.x - radius, y: horizonY),
                    endPoint: sun
                ),
                style: StrokeStyle(lineWidth: 2 * scale, lineCap: .round)
            )
        }

        // Horizon line, fading out at both ends.
        let horizon = Path(CGRect(x: 0, y: horizonY, width: size.width, height: 1))
        context.fill(horizon, with: .linearGradient(
            Gradient(stops: [
                .init(color: .white.opacity(0), location: 0),
                .init(color: .white.opacity(0.22), location: 0.5),
                .init(color: .white.opacity(0), location: 1)
            ]),
            startPoint: CGPoint(x: 0, y: horizonY),
            endPoint: CGPoint(x: size.width, y: horizonY)
        ))

        // Warm reflection on the horizon, strongest when the sun is low.
        let lowness = 1 - sin(angle)
        let reflectionWidth = (40 + 50 * lowness) * scale
        let reflection = Path(ellipseIn: CGRect(x: sun.x - reflectionWidth / 2, y: horizonY - 2, width: reflectionWidth, height: 5))
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 4 * scale))
            layer.fill(reflection, with: .color(warm.opacity(0.15 + 0.3 * lowness)))
        }

        // Sun: blurred halo plus a bright core, pulsing on a 5-second cycle.
        let breath = 0.5 + 0.5 * sin(time * 2 * .pi / 5)
        let haloRadius = (22 + 8 * breath) * scale
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 12 * scale))
            layer.fill(
                Path(ellipseIn: CGRect(x: sun.x - haloRadius, y: sun.y - haloRadius, width: haloRadius * 2, height: haloRadius * 2)),
                with: .color(warm.opacity(0.35 + 0.15 * breath))
            )
        }
        let coreRadius = (6 + 1.2 * breath) * scale
        context.fill(
            Path(ellipseIn: CGRect(x: sun.x - coreRadius, y: sun.y - coreRadius, width: coreRadius * 2, height: coreRadius * 2)),
            with: .radialGradient(
                Gradient(colors: [.white, warm]),
                center: sun,
                startRadius: 0,
                endRadius: coreRadius
            )
        )
    }
}

/// Expand/collapse state for the notch banner. Owned by `BreakOverlayController` so
/// it can collapse the banner before removing its window.
@MainActor
@Observable
final class NotchPresentation {
    var isExpanded = false
}

/// Compact break banner that expands out of the display's notch.
struct CompactBreakView: View {
    let clock: BreakClock
    let showVideo: Bool
    /// Size of the display's notch, or a stand-in on displays without one.
    let notchSize: CGSize
    let presentation: NotchPresentation
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Radius of the outward curve where the banner meets the top screen edge.
    static let flareRadius: CGFloat = 10
    static let contentHeight: CGFloat = 84
    /// Padding inside the window that leaves room for the drop shadow.
    static let shadowMargin: CGFloat = 40

    static func expandedBodyWidth(hasVideo: Bool) -> CGFloat {
        hasVideo ? 460 : 360
    }

    static func windowSize(notchSize: CGSize, hasVideo: Bool) -> CGSize {
        CGSize(
            width: expandedBodyWidth(hasVideo: hasVideo) + flareRadius * 2 + shadowMargin * 2,
            height: notchSize.height + contentHeight + shadowMargin
        )
    }

    private var videoURL: URL? {
        showVideo ? MediaAssets.breakVideoURL : nil
    }

    var body: some View {
        let expanded = presentation.isExpanded
        let bodyWidth = expanded ? Self.expandedBodyWidth(hasVideo: videoURL != nil) : notchSize.width
        let height = expanded ? notchSize.height + Self.contentHeight : notchSize.height

        VStack(spacing: 0) {
            content
                .frame(height: Self.contentHeight)
                .padding(.horizontal, Self.flareRadius + 20)
                .opacity(expanded ? 1 : 0)
                .blur(radius: expanded ? 0 : 10)
                .scaleEffect(expanded ? 1 : 0.85, anchor: .top)
                // Content fades in after the shape opens and fades out before it closes.
                .animation(.easeOut(duration: 0.25).delay(expanded ? 0.18 : 0), value: expanded)
        }
        .padding(.top, notchSize.height)
        .frame(width: bodyWidth + Self.flareRadius * 2, height: height, alignment: .top)
        .background(Color.black)
        .clipShape(NotchShape(flareRadius: Self.flareRadius, bottomRadius: expanded ? 26 : 12))
        .shadow(color: .black.opacity(expanded ? 0.45 : 0), radius: 20, y: 10)
        .animation(shapeAnimation, value: expanded)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
        .task {
            // Render the collapsed state first so the expansion animates.
            try? await Task.sleep(for: .milliseconds(40))
            presentation.isExpanded = true
        }
    }

    private var shapeAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.55, bounce: 0.28)
    }

    private var content: some View {
        HStack(spacing: DesignTokens.spaceM) {
            if let videoURL {
                BreakVideoView(source: .local(videoURL))
                    .frame(width: 104, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous))
            }

            SunArcProgressView(clock: clock, scale: 0.6)
                .frame(maxWidth: .infinity)
                .frame(height: 58)

            IconButton(symbol: "forward.end.fill", help: "End break early", diameter: 32, action: onDismiss)
        }
    }
}

/// Notch silhouette with outward-flared top corners and rounded bottom corners.
struct NotchShape: Shape {
    var flareRadius: CGFloat
    var bottomRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(flareRadius, bottomRadius) }
        set {
            flareRadius = newValue.first
            bottomRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let flare = min(flareRadius, rect.width / 4, rect.height / 2)
        let bottom = min(bottomRadius, (rect.width - flare * 2) / 2, rect.height - flare)
        let left = rect.minX + flare
        let right = rect.maxX - flare

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: left, y: rect.minY + flare), control: CGPoint(x: left, y: rect.minY))
        path.addLine(to: CGPoint(x: left, y: rect.maxY - bottom))
        path.addQuadCurve(to: CGPoint(x: left + bottom, y: rect.maxY), control: CGPoint(x: left, y: rect.maxY))
        path.addLine(to: CGPoint(x: right - bottom, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: right, y: rect.maxY - bottom), control: CGPoint(x: right, y: rect.maxY))
        path.addLine(to: CGPoint(x: right, y: rect.minY + flare))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: right, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
