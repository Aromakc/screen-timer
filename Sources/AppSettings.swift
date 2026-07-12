import Foundation

struct AppSettings: Equatable {
    var workInterval: TimeInterval
    var breakDuration: TimeInterval
    var launchPaused: Bool
    var compactBreakMode: Bool
    var showBreakVideo: Bool
    var focusSoundtrackEnabled: Bool

    static let `default` = AppSettings(
        workInterval: 20 * 60,
        breakDuration: 20,
        launchPaused: false,
        compactBreakMode: false,
        showBreakVideo: false,
        focusSoundtrackEnabled: false
    )
}

@MainActor
final class SettingsStore: ObservableObject {
    @Published var settings: AppSettings {
        didSet { save() }
    }

    private let defaults = UserDefaults.standard
    private enum Key {
        static let workInterval = "workInterval"
        static let breakDuration = "breakDuration"
        static let launchPaused = "launchPaused"
        static let compactBreakMode = "compactBreakMode"
        static let showBreakVideo = "showBreakVideo"
        static let focusSoundtrackEnabled = "focusSoundtrackEnabled"
    }

    init() {
        let defaultValue = AppSettings.default
        let workInterval = defaults.object(forKey: Key.workInterval) as? Double ?? defaultValue.workInterval
        let breakDuration = defaults.object(forKey: Key.breakDuration) as? Double ?? defaultValue.breakDuration
        let launchPaused = defaults.object(forKey: Key.launchPaused) as? Bool ?? defaultValue.launchPaused
        let compactBreakMode = defaults.object(forKey: Key.compactBreakMode) as? Bool ?? defaultValue.compactBreakMode
        let showBreakVideo = defaults.object(forKey: Key.showBreakVideo) as? Bool ?? defaultValue.showBreakVideo
        let focusSoundtrackEnabled = defaults.object(forKey: Key.focusSoundtrackEnabled) as? Bool ?? defaultValue.focusSoundtrackEnabled
        settings = AppSettings(
            workInterval: workInterval,
            breakDuration: breakDuration,
            launchPaused: launchPaused,
            compactBreakMode: compactBreakMode,
            showBreakVideo: showBreakVideo,
            focusSoundtrackEnabled: focusSoundtrackEnabled
        )
    }

    private func save() {
        defaults.set(settings.workInterval, forKey: Key.workInterval)
        defaults.set(settings.breakDuration, forKey: Key.breakDuration)
        defaults.set(settings.launchPaused, forKey: Key.launchPaused)
        defaults.set(settings.compactBreakMode, forKey: Key.compactBreakMode)
        defaults.set(settings.showBreakVideo, forKey: Key.showBreakVideo)
        defaults.set(settings.focusSoundtrackEnabled, forKey: Key.focusSoundtrackEnabled)
    }
}
