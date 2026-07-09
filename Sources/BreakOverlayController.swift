import AppKit
import SwiftUI

@MainActor
final class BreakOverlayController {
    private var windows: [NSWindow] = []

    func present(secondsRemaining: Int, prompt: BreakPrompt, onDismiss: @escaping () -> Void) {
        guard windows.isEmpty else {
            update(secondsRemaining: secondsRemaining, prompt: prompt, onDismiss: onDismiss)
            return
        }

        AppActivator.bringAppToFront()

        for screen in NSScreen.screens {
            let view = BreakOverlayView(
                secondsRemaining: secondsRemaining,
                prompt: prompt,
                onDismiss: onDismiss
            )

            let hostingController = NSHostingController(rootView: view)
            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            window.contentViewController = hostingController
            window.backgroundColor = .clear
            window.isOpaque = false
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.ignoresMouseEvents = false
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            windows.append(window)
        }
    }

    func update(secondsRemaining: Int, prompt: BreakPrompt, onDismiss: @escaping () -> Void) {
        for window in windows {
            if let host = window.contentViewController as? NSHostingController<BreakOverlayView> {
                host.rootView = BreakOverlayView(
                    secondsRemaining: secondsRemaining,
                    prompt: prompt,
                    onDismiss: onDismiss
                )
            }
        }
    }

    func dismiss() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
    }
}
