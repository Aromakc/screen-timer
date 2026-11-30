import AppKit
import AVFoundation
import SwiftUI

/// Horizontal value picker drawn as a rotating drum. Drag or scroll to turn it;
/// a flick keeps it spinning briefly before it settles on the nearest step.
/// Each step that passes the center plays a click and a trackpad haptic.
struct DialPicker: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let tint: Color
    /// Values that are multiples of this get a number label.
    var labelInterval: Double = 10

    /// Continuous drum position in value units while interacting; `nil` when at rest.
    @State private var position: Double?
    @State private var dragOrigin: Double = 0
    @State private var width: CGFloat = 1
    @State private var motion: Task<Void, Never>?

    /// Angle between adjacent steps on the drum.
    private static let stepAngle = 14 * Double.pi / 180
    private static let subdivisions = 5

    var body: some View {
        let current = position ?? value

        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.primary.opacity(0.045))
                .overlay(
                    // Darkened edges give the drum its curvature.
                    LinearGradient(
                        stops: [
                            .init(color: .primary.opacity(0.07), location: 0),
                            .init(color: .clear, location: 0.3),
                            .init(color: .clear, location: 0.7),
                            .init(color: .primary.opacity(0.07), location: 1)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(.primary.opacity(0.08), lineWidth: 1)
                )

            Canvas { context, size in
                drawTicks(in: &context, size: size, position: current)
            }
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: 0.18),
                        .init(color: .black, location: 0.82),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )

            Capsule()
                .fill(tint)
                .frame(width: 3, height: 26)
                .shadow(color: tint.opacity(0.6), radius: 4)
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.top, 5)
                .allowsHitTesting(false)

            DialInputView(
                onDragBegan: beginDrag,
                onDragChanged: updateDrag,
                onDragEnded: endDrag,
                onScroll: scroll
            )
        }
        .frame(height: 52)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = max($0, 1) }
        .onDisappear { motion?.cancel() }
    }

    // MARK: Geometry

    private var radius: CGFloat { width / 2 - 4 }

    /// Horizontal distance at the center of the drum that corresponds to one step.
    private var pointsPerStep: CGFloat { radius * Self.stepAngle }

    private func snapped(_ position: Double) -> Double {
        let steps = ((position - range.lowerBound) / step).rounded()
        return min(max(range.lowerBound + steps * step, range.lowerBound), range.upperBound)
    }

    // MARK: Interaction

    private func setPosition(_ newPosition: Double) {
        position = newPosition
        let target = snapped(newPosition)
        if target != value {
            value = target
            DialFeedback.shared.tick(major: isLabeled(target))
        }
    }

    private func beginDrag() {
        motion?.cancel()
        dragOrigin = position ?? value
    }

    private func updateDrag(_ translation: CGFloat) {
        var raw = dragOrigin - Double(translation / pointsPerStep) * step
        // Resist dragging past either end of the range.
        if raw < range.lowerBound {
            raw = range.lowerBound - (range.lowerBound - raw) * 0.3
        } else if raw > range.upperBound {
            raw = range.upperBound + (raw - range.upperBound) * 0.3
        }
        setPosition(raw)
    }

    private func endDrag(_ velocity: CGFloat) {
        let initialSpeed = -Double(velocity / pointsPerStep) * step
        startMotion(initialSpeed: initialSpeed)
    }

    private func scroll(_ delta: CGFloat, isPrecise: Bool) {
        motion?.cancel()
        let points = isPrecise ? delta : delta * pointsPerStep
        let current = position ?? value
        let next = current - Double(points / pointsPerStep) * step
        setPosition(min(max(next, range.lowerBound), range.upperBound))
        // Settle once scrolling pauses.
        startMotion(initialSpeed: 0, delay: .milliseconds(140))
    }

    /// Coasts with friction, then eases onto the nearest step.
    private func startMotion(initialSpeed: Double, delay: Duration = .zero) {
        motion?.cancel()
        motion = Task { @MainActor in
            if delay > .zero {
                try? await Task.sleep(for: delay)
            }
            let frame = 1.0 / 120
            var speed = initialSpeed
            var current = position ?? value

            while abs(speed) > step * 0.8, !Task.isCancelled {
                current += speed * frame
                speed *= exp(-4.5 * frame)
                if current <= range.lowerBound || current >= range.upperBound {
                    current = min(max(current, range.lowerBound), range.upperBound)
                    break
                }
                setPosition(current)
                try? await Task.sleep(for: .seconds(frame))
            }

            let target = snapped(current)
            while abs(target - current) > step * 0.002, !Task.isCancelled {
                current += (target - current) * 0.22
                setPosition(current)
                try? await Task.sleep(for: .seconds(frame))
            }
            guard !Task.isCancelled else { return }
            setPosition(target)
            position = nil
        }
    }

    // MARK: Drawing

    private func isLabeled(_ value: Double) -> Bool {
        abs(value.remainder(dividingBy: labelInterval)) < 0.0001
    }

    private func drawTicks(in context: inout GraphicsContext, size: CGSize, position: Double) {
        let centerX = size.width / 2
        let visibleSteps = Int((Double.pi / 2) / Self.stepAngle) + 1
        let centerIndex = Int(((position - range.lowerBound) / step).rounded())
        let subdivisions = Self.subdivisions

        for index in ((centerIndex - visibleSteps) * subdivisions)...((centerIndex + visibleSteps) * subdivisions) {
            let tickValue = range.lowerBound + Double(index) / Double(subdivisions) * step
            guard tickValue >= range.lowerBound - 0.0001, tickValue <= range.upperBound + 0.0001 else { continue }

            let angle = (tickValue - position) / step * Self.stepAngle
            guard abs(angle) < .pi / 2 else { continue }

            // Project onto the drum: spacing tightens and ticks fade toward the edges.
            let depth = cos(angle)
            let x = centerX + radius * sin(angle)
            let isStep = index % subdivisions == 0
            let isLabel = isStep && isLabeled(tickValue)
            let isCenter = isStep && abs(angle) < Self.stepAngle / 2

            let height: CGFloat = (isLabel ? 20 : isStep ? 14 : 7) * (0.55 + 0.45 * depth)
            let lineWidth: CGFloat = (isLabel ? 2 : isStep ? 1.5 : 1) * (0.5 + 0.5 * depth)
            let tick = Path(roundedRect: CGRect(x: x - lineWidth / 2, y: 8, width: lineWidth, height: height), cornerRadius: lineWidth / 2)
            let opacity = (isStep ? 0.55 : 0.22) * pow(depth, 1.4)
            context.fill(tick, with: .color(isCenter ? tint : .primary.opacity(opacity)))

            if isLabel {
                let label = Text("\(Int(tickValue))")
                    .font(.system(size: 9 + 1.5 * depth, weight: .semibold, design: .rounded))
                    .foregroundStyle(isCenter ? tint : .primary.opacity(0.6 * pow(depth, 2)))
                context.draw(label, at: CGPoint(x: x, y: size.height - 10))
            }
        }
    }
}

/// AppKit view that captures drags and scroll-wheel input for `DialPicker`.
private struct DialInputView: NSViewRepresentable {
    let onDragBegan: () -> Void
    let onDragChanged: (CGFloat) -> Void
    let onDragEnded: (CGFloat) -> Void
    let onScroll: (CGFloat, Bool) -> Void

    func makeNSView(context: Context) -> InputView {
        let view = InputView()
        update(view)
        return view
    }

    func updateNSView(_ nsView: InputView, context: Context) {
        update(nsView)
    }

    private func update(_ view: InputView) {
        view.onDragBegan = onDragBegan
        view.onDragChanged = onDragChanged
        view.onDragEnded = onDragEnded
        view.onScroll = onScroll
    }

    final class InputView: NSView {
        var onDragBegan: () -> Void = {}
        var onDragChanged: (CGFloat) -> Void = { _ in }
        var onDragEnded: (CGFloat) -> Void = { _ in }
        var onScroll: (CGFloat, Bool) -> Void = { _, _ in }

        private var startX: CGFloat = 0
        /// Recent pointer samples used to estimate release velocity.
        private var samples: [(time: TimeInterval, x: CGFloat)] = []

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func resetCursorRects() {
            addCursorRect(bounds, cursor: .openHand)
        }

        override func mouseDown(with event: NSEvent) {
            startX = event.locationInWindow.x
            samples = [(event.timestamp, startX)]
            NSCursor.closedHand.set()
            onDragBegan()
        }

        override func mouseDragged(with event: NSEvent) {
            let x = event.locationInWindow.x
            samples.append((event.timestamp, x))
            samples.removeAll { event.timestamp - $0.time > 0.1 }
            onDragChanged(x - startX)
        }

        override func mouseUp(with event: NSEvent) {
            NSCursor.openHand.set()
            samples.removeAll { event.timestamp - $0.time > 0.1 }
            var velocity: CGFloat = 0
            if let first = samples.first, let last = samples.last, last.time > first.time {
                velocity = (last.x - first.x) / CGFloat(last.time - first.time)
            }
            onDragEnded(velocity)
        }

        override func scrollWheel(with event: NSEvent) {
            let horizontal = abs(event.scrollingDeltaX) >= abs(event.scrollingDeltaY)
            let delta = horizontal ? event.scrollingDeltaX : -event.scrollingDeltaY
            guard delta != 0 else { return }
            onScroll(delta, event.hasPreciseScrollingDeltas)
        }
    }
}

/// Click sound and haptic played as the dial passes each step. Uses a bundled
/// `dial-tick` recording when present, otherwise a synthesized gear tick.
@MainActor
private final class DialFeedback {
    static let shared = DialFeedback()

    private let engine = AVAudioEngine()
    /// Several players so each click's tail rings out instead of being cut off by the next.
    private let players = (0..<4).map { _ in AVAudioPlayerNode() }
    private var nextPlayer = 0
    /// Slight variations of the tick, cycled so repeated clicks don't sound identical.
    private var minorClicks: [AVAudioPCMBuffer] = []
    private var majorClicks: [AVAudioPCMBuffer] = []
    private var nextVariant = 0
    private var lastClick = Date.distantPast
    private var idleStop: Task<Void, Never>?

    private init() {
        if let url = MediaAssets.dialTickURL, let sample = Self.loadSample(at: url) {
            connectPlayers(format: sample.format)
            minorClicks = [sample]
            majorClicks = [sample]
            return
        }

        guard let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1) else { return }
        connectPlayers(format: format)
        minorClicks = (0..<4).compactMap { _ in Self.makeGearTick(pitch: 1, weight: 1, amplitude: 0.14, format: format) }
        majorClicks = (0..<4).compactMap { _ in Self.makeGearTick(pitch: 0.85, weight: 1.5, amplitude: 0.19, format: format) }
    }

    private func connectPlayers(format: AVAudioFormat) {
        for player in players {
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
        }
    }

    func tick(major: Bool) {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)

        // Thin out clicks during very fast spins so they don't blur into a buzz.
        let now = Date()
        guard now.timeIntervalSince(lastClick) > 0.022 else { return }
        lastClick = now

        let variants = major ? majorClicks : minorClicks
        guard !variants.isEmpty else { return }
        let buffer = variants[nextVariant % variants.count]
        nextVariant += 1

        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        // Recorded samples have no separate major variant, so emphasize it with volume.
        player.volume = (major ? 1 : 0.75) * Float.random(in: 0.9...1)
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !player.isPlaying {
            player.play()
        }

        // Release the audio hardware shortly after the dial comes to rest.
        idleStop?.cancel()
        idleStop = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            players.forEach { $0.stop() }
            engine.stop()
        }
    }

    private static func loadSample(at url: URL) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil else { return nil }
        return buffer
    }

    /// Synthesizes a mechanical gear tick entirely from filtered noise, so it has no
    /// musical pitch: two or three small impacts as teeth mesh, ringing briefly
    /// through band-pass "housing" resonances. Each call randomizes the timing
    /// slightly. `pitch` scales the resonances; `weight` adds low-end body.
    private static func makeGearTick(pitch: Double, weight: Double, amplitude: Float, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let frameCount = AVAudioFrameCount(sampleRate * 0.06)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        // Tooth impacts: a main hit followed by smaller chatter.
        let impacts: [(time: Double, level: Double)] = [
            (0, 1),
            (Double.random(in: 0.0015...0.0025), Double.random(in: 0.4...0.6)),
            (Double.random(in: 0.004...0.006), Double.random(in: 0.15...0.3))
        ]
        var resonators = [
            BandPass(frequency: 380 * pitch, q: 1.8, sampleRate: sampleRate),
            BandPass(frequency: 1_150 * pitch, q: 4, sampleRate: sampleRate),
            BandPass(frequency: 2_450 * pitch, q: 5, sampleRate: sampleRate),
            BandPass(frequency: 4_100 * pitch, q: 4, sampleRate: sampleRate)
        ]
        let mix = [0.9 * weight, 0.8, 0.5, 0.25]
        var peak: Float = 0

        for frame in 0..<Int(frameCount) {
            let time = Double(frame) / sampleRate
            var excitation = 0.0
            for impact in impacts where time >= impact.time {
                excitation += Double.random(in: -1...1) * impact.level * exp(-(time - impact.time) * 3_500)
            }

            var sample = excitation * 0.25
            for index in resonators.indices {
                sample += resonators[index].process(excitation) * mix[index]
            }
            let fadeOut = min(1, (0.06 - time) / 0.01)
            samples[frame] = Float(sample * fadeOut)
            peak = max(peak, abs(samples[frame]))
        }

        // Normalize so variants differ only by the requested amplitude.
        if peak > 0 {
            let gain = amplitude / peak
            for frame in 0..<Int(frameCount) {
                samples[frame] *= gain
            }
        }
        return buffer
    }
}

/// Biquad band-pass filter (constant 0 dB peak gain).
private struct BandPass {
    private let b0, b2, a1, a2: Double
    private var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0

    init(frequency: Double, q: Double, sampleRate: Double) {
        let omega = 2 * Double.pi * frequency / sampleRate
        let alpha = sin(omega) / (2 * q)
        let a0 = 1 + alpha
        b0 = alpha / a0
        b2 = -alpha / a0
        a1 = -2 * cos(omega) / a0
        a2 = (1 - alpha) / a0
    }

    mutating func process(_ input: Double) -> Double {
        let output = b0 * input + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1
        x1 = input
        y2 = y1
        y1 = output
        return output
    }
}
