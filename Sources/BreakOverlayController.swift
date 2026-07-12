import AppKit
import SwiftUI

enum BreakPresentation {
    case fullScreen
    case compact
}

@MainActor
final class BreakOverlayController {
    private var windows: [NSWindow] = []
    private var currentPresentation: BreakPresentation?

    func present(
        secondsRemaining: Int,
        prompt: BreakPrompt,
        presentation: BreakPresentation,
        showVideo: Bool,
        onDismiss: @escaping () -> Void
    ) {
        guard windows.isEmpty else {
            update(secondsRemaining: secondsRemaining, prompt: prompt, presentation: presentation, showVideo: showVideo, onDismiss: onDismiss)
            return
        }

        currentPresentation = presentation
        if presentation == .fullScreen {
            AppActivator.bringAppToFront()
        }

        for screen in NSScreen.screens {
            let window = makeWindow(
                for: screen,
                secondsRemaining: secondsRemaining,
                prompt: prompt,
                presentation: presentation,
                showVideo: showVideo,
                onDismiss: onDismiss
            )
            window.orderFrontRegardless()
            windows.append(window)
        }
    }

    func update(
        secondsRemaining: Int,
        prompt: BreakPrompt,
        presentation: BreakPresentation,
        showVideo: Bool,
        onDismiss: @escaping () -> Void
    ) {
        if currentPresentation != presentation {
            dismiss()
            present(secondsRemaining: secondsRemaining, prompt: prompt, presentation: presentation, showVideo: showVideo, onDismiss: onDismiss)
            return
        }

        for window in windows {
            switch presentation {
            case .fullScreen:
                guard let host = window.contentViewController as? NSHostingController<BreakOverlayView> else { continue }
                host.rootView = BreakOverlayView(secondsRemaining: secondsRemaining, prompt: prompt, showVideo: showVideo, onDismiss: onDismiss)
            case .compact:
                guard let host = window.contentViewController as? NSHostingController<CompactBreakView> else { continue }
                host.rootView = CompactBreakView(secondsRemaining: secondsRemaining, prompt: prompt, showVideo: showVideo, onDismiss: onDismiss)
            }
        }
    }

    func dismiss() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        currentPresentation = nil
    }

    private func makeWindow(
        for screen: NSScreen,
        secondsRemaining: Int,
        prompt: BreakPrompt,
        presentation: BreakPresentation,
        showVideo: Bool,
        onDismiss: @escaping () -> Void
    ) -> NSWindow {
        switch presentation {
        case .fullScreen:
            let view = BreakOverlayView(secondsRemaining: secondsRemaining, prompt: prompt, showVideo: showVideo, onDismiss: onDismiss)
            let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
            window.contentViewController = NSHostingController(rootView: view)
            window.setFrame(screen.frame, display: true)
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            configureTransparentWindow(window)
            return window

        case .compact:
            let hasVideo = showVideo && MediaAssets.breakVideoURL != nil
            let size = NSSize(width: hasVideo ? 520 : 440, height: hasVideo ? 128 : 116)
            let frame = NSRect(
                x: screen.frame.midX - size.width / 2,
                y: screen.visibleFrame.maxY - size.height,
                width: size.width,
                height: size.height
            )
            let view = CompactBreakView(secondsRemaining: secondsRemaining, prompt: prompt, showVideo: showVideo, onDismiss: onDismiss)
            let window = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            window.contentViewController = NSHostingController(rootView: view)
            window.setFrame(frame, display: true)
            window.level = .statusBar
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.hasShadow = true
            configureTransparentWindow(window)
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
