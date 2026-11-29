import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu bar only: no Dock icon or app menu.
        NSApp.setActivationPolicy(.accessory)
    }
}

@main
struct ScreenTimerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(model: model)
        } label: {
            Image(nsImage: MenuBarIcon.image(progress: model.phaseProgress, isPaused: model.isPaused))
                .accessibilityLabel("Screen Timer")
        }
        .menuBarExtraStyle(.window)
    }
}
