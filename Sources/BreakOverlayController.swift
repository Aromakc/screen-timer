import AppKit
import SwiftUI

enum BreakPresentation {
    case fullScreen
    case compact
}

/// Wall-clock timing for a break, so views can compute progress for any instant.
struct BreakClock: Equatable {
    let total: TimeInterval
    private(set) var endDate: Date
    /// Remaining time captured when the break was paused; `nil` while running.
    private(set) var pausedRemaining: TimeInterval?

    init(duration: TimeInterval, start: Date = Date(), paused: Bool = false) {
        total = max(duration, 1)
        endDate = start.addingTimeInterval(duration)
        pausedRemaining = paused ? duration : nil
    }

    func remaining(at date: Date) -> TimeInterval {
        max(pausedRemaining ?? endDate.timeIntervalSince(date), 0)
    }

    func progress(at date: Date) -> Double {
        min(max(1 - remaining(at: date) / total, 0), 1)
    }

    func paused(at date: Date) -> BreakClock {
        guard pausedRemaining == nil else { return self }
        var clock = self
        clock.pausedRemaining = remaining(at: date)
        return clock
    }

    func resumed(at date: Date) -> BreakClock {
        guard let pausedRemaining else { return self }
        var clock = self
        clock.endDate = date.addingTimeInterval(pausedRemaining)
        clock.pausedRemaining = nil
        return clock
    }
}

/// Creates, updates and tears down the break windows across all displays.
@MainActor
final class BreakOverlayController {
    private var windows: [NSWindow] = []
    private var currentPresentation: BreakPresentation?
    /// Expand/collapse state shared by all compact windows.
    private var notchPresentation = NotchPresentation()
    /// Notch size for each compact window, keyed by window identity.
    private var notchSizes: [ObjectIdentifier: CGSize] = [:]

    func present(
        clock: BreakClock,
        presentation: BreakPresentation,
        showVideo: Bool,
        onDismiss: @escaping () -> Void
    ) {
        guard windows.isEmpty else {
            update(clock: clock, presentation: presentation, showVideo: showVideo, onDismiss: onDismiss)
            return
        }

        currentPresentation = presentation
        if presentation == .fullScreen {
            AppActivator.bringAppToFront()
        }

        for screen in NSScreen.screens {
            let window = makeWindow(
                for: screen,
                clock: clock,
                presentation: presentation,
                showVideo: showVideo,
                onDismiss: onDismiss
            )
            window.orderFrontRegardless()
            windows.append(window)
        }

        // A key window is needed for the Escape shortcut to reach the overlay.
        if presentation == .fullScreen {
            windows.first?.makeKey()
        }
    }

    func update(
        clock: BreakClock,
        presentation: BreakPresentation,
        showVideo: Bool,
        onDismiss: @escaping () -> Void
    ) {
        if currentPresentation != presentation {
            closeWindows()
            present(clock: clock, presentation: presentation, showVideo: showVideo, onDismiss: onDismiss)
            return
        }

        for window in windows {
            switch presentation {
            case .fullScreen:
                guard let host = window.contentViewController as? NSHostingController<BreakOverlayView> else { continue }
                host.rootView = BreakOverlayView(clock: clock, showVideo: showVideo, onDismiss: onDismiss)
            case .compact:
                guard let host = window.contentViewController as? NSHostingController<CompactBreakView> else { continue }
                host.rootView = CompactBreakView(
                    clock: clock,
                    showVideo: showVideo,
                    notchSize: notchSizes[ObjectIdentifier(window)] ?? Self.fallbackNotchSize,
                    presentation: notchPresentation,
                    onDismiss: onDismiss
                )
            }
        }
    }

    func dismiss() {
        if currentPresentation == .compact {
            collapseNotchWindows()
        } else {
            closeWindows()
        }
    }

    private func closeWindows() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        notchSizes.removeAll()
        currentPresentation = nil
        notchPresentation = NotchPresentation()
    }

    /// Animates the banner back into the notch before removing the windows. A fresh
    /// presentation state is installed immediately so a new break is unaffected.
    private func collapseNotchWindows() {
        let closing = windows
        notchPresentation.isExpanded = false
        windows.removeAll()
        notchSizes.removeAll()
        currentPresentation = nil
        notchPresentation = NotchPresentation()

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            closing.forEach { $0.orderOut(nil) }
        }
    }

    private static let fallbackNotchSize = CGSize(width: 180, height: 24)

    /// The notch is the gap between the auxiliary top areas. Displays without one
    /// use a menu-bar-height stand-in.
    private static func notchSize(for screen: NSScreen) -> CGSize {
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            let width = screen.frame.width - left.width - right.width
            if width > 0, screen.safeAreaInsets.top > 0 {
                return CGSize(width: width, height: screen.safeAreaInsets.top)
            }
        }
        return CGSize(width: fallbackNotchSize.width, height: NSStatusBar.system.thickness)
    }

    private func makeWindow(
        for screen: NSScreen,
        clock: BreakClock,
        presentation: BreakPresentation,
        showVideo: Bool,
        onDismiss: @escaping () -> Void
    ) -> NSWindow {
        switch presentation {
        case .fullScreen:
            let view = BreakOverlayView(clock: clock, showVideo: showVideo, onDismiss: onDismiss)
            let window = KeyableOverlayWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
            window.contentViewController = NSHostingController(rootView: view)
            window.setFrame(screen.frame, display: true)
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            configureTransparentWindow(window)
            return window

        case .compact:
            let hasVideo = showVideo && MediaAssets.breakVideoURL != nil
            let notchSize = Self.notchSize(for: screen)
            let size = CompactBreakView.windowSize(notchSize: notchSize, hasVideo: hasVideo)
            // Anchored to the top edge of the screen, above the menu bar.
            let frame = NSRect(
                x: screen.frame.midX - size.width / 2,
                y: screen.frame.maxY - size.height,
                width: size.width,
                height: size.height
            )
            let view = CompactBreakView(
                clock: clock,
                showVideo: showVideo,
                notchSize: notchSize,
                presentation: notchPresentation,
                onDismiss: onDismiss
            )
            let window = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            let host = NSHostingController(rootView: view)
            // The window keeps a fixed frame; the banner animates within it.
            host.sizingOptions = []
            window.contentViewController = host
            window.setFrame(frame, display: true)
            window.level = .statusBar
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            // A window shadow would not follow the animated shape, so SwiftUI draws it.
            window.hasShadow = false
            configureTransparentWindow(window)
            notchSizes[ObjectIdentifier(window)] = notchSize
            return window
        }
    }

    private func configureTransparentWindow(_ window: NSWindow) {
        window.backgroundColor = .clear
        window.isOpaque = false
        window.ignoresMouseEvents = false
        window.isReleasedWhenClosed = false
    }
}

/// Borderless windows can't become key by default, which disables keyboard shortcuts.
private final class KeyableOverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}
