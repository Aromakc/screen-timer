import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController()

    private var window: NSWindow?

    private init() {}

    func show(settingsStore: SettingsStore) {
        AppActivator.bringAppToFront()

        if let window {
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
            return
        }

        let rootView = SettingsView(settingsStore: settingsStore)
            .preferredColorScheme(.dark)

        let hostingController = NSHostingController(rootView: rootView)
        let window = NSWindow(
            contentViewController: hostingController
        )
        window.title = "Screen Timer Settings"
        // The window sizes to its content; the title is hidden but still used by the system.
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        window.isExcludedFromWindowsMenu = true
        window.delegate = self.windowDelegate

        self.window = window
    }

    private lazy var windowDelegate = SettingsWindowDelegate { [weak self] in
        self?.window = nil
    }
}

enum AppActivator {
    @MainActor
    static func bringAppToFront() {
        NSApp.activate(ignoringOtherApps: true)
        _ = NSRunningApplication.current.activate()
    }
}

private final class SettingsWindowDelegate: NSObject, NSWindowDelegate {
    private let onClose: () -> Void

    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    func windowWillClose(_ notification: Notification) {
        onClose()
    }
}
