import AppKit
import SwiftUI

struct MenuBarView: View {
    @ObservedObject var model: AppModel
    /// The popover window hosting this view, used to close it before opening Settings.
    @State private var hostWindow: NSWindow?

    var body: some View {
        VStack(spacing: DesignTokens.spaceL) {
            CountdownRing(
                progress: model.phaseProgress,
                tint: model.isBreakActive ? DesignTokens.horizonAccent : .blue,
                time: timeText,
                caption: caption,
                dimmed: model.isPaused
            )
            .frame(width: 168, height: 168)

            HStack(spacing: DesignTokens.spaceM) {
                IconButton(
                    symbol: model.isPaused ? "play.fill" : "pause.fill",
                    help: model.isPaused ? "Resume timer" : "Pause timer",
                    diameter: 44,
                    prominent: true
                ) {
                    model.isPaused ? model.resumeTimer() : model.pauseTimer()
                }

                IconButton(
                    symbol: model.isBreakActive ? "forward.end.fill" : "eye",
                    help: model.isBreakActive ? "End break early" : "Start break now",
                    diameter: 44
                ) {
                    model.isBreakActive ? model.skipBreak() : model.startBreakNow()
                }

                IconButton(symbol: "gearshape.fill", help: "Settings", diameter: 44) {
                    hostWindow?.close()
                    model.openSettings()
                }

                IconButton(symbol: "power", help: "Quit Screen Timer", diameter: 44) {
                    NSApp.terminate(nil)
                }
            }
        }
        .padding(.vertical, DesignTokens.spaceL)
        .padding(.horizontal, DesignTokens.spaceM)
        .frame(width: 260)
        .background(HostWindowReader(window: $hostWindow))
        .animation(.spring(duration: 0.35, bounce: 0.2), value: model.isPaused)
        .animation(.spring(duration: 0.35, bounce: 0.2), value: model.isBreakActive)
    }

    private var timeText: String {
        let seconds = model.isBreakActive ? model.breakSecondsRemaining : model.secondsUntilBreak
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    private var caption: String {
        if model.isPaused { return "paused" }
        return model.isBreakActive ? "look away" : "until break"
    }
}

/// Circular countdown with the remaining time in the center.
private struct CountdownRing: View {
    let progress: Double
    let tint: Color
    let time: String
    let caption: String
    let dimmed: Bool

    private let lineWidth: CGFloat = 12

    var body: some View {
        ZStack {
            Circle()
                .stroke(.primary.opacity(0.08), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: max(progress, 0.001))
                .stroke(
                    AngularGradient(
                        colors: [tint.opacity(0.35), tint],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * max(progress, 0.001))
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: tint.opacity(0.5), radius: 8)
                .animation(.linear(duration: 1), value: progress)

            VStack(spacing: 2) {
                Text(time)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: time)
                Text(caption)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .contentTransition(.opacity)
            }
        }
        .opacity(dimmed ? 0.5 : 1)
        .accessibilityElement(children: .combine)
    }
}

/// Reports the `NSWindow` that contains this view. `MenuBarExtra` has no API for
/// dismissing its window-style popover, so the window is closed directly.
private struct HostWindowReader: NSViewRepresentable {
    @Binding var window: NSWindow?

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { window = view.window }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if window !== nsView.window {
            DispatchQueue.main.async { window = nsView.window }
        }
    }
}
