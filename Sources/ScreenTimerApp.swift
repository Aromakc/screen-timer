import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

@main
struct ScreenTimerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        MenuBarExtra("Screen Timer", systemImage: model.isBreakActive ? "eye.circle.fill" : "eye.circle") {
            MenuBarView(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}
