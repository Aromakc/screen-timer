import Foundation

struct AppSettings: Equatable {
    var workInterval: TimeInterval
    var breakDuration: TimeInterval
    var launchPaused: Bool

    static let `default` = AppSettings(
        workInterval: 20 * 60,
        breakDuration: 20,
        launchPaused: false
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
    }

    init() {
        let defaultValue = AppSettings.default
        let workInterval = defaults.object(forKey: Key.workInterval) as? Double ?? defaultValue.workInterval
        let breakDuration = defaults.object(forKey: Key.breakDuration) as? Double ?? defaultValue.breakDuration
        let launchPaused = defaults.object(forKey: Key.launchPaused) as? Bool ?? defaultValue.launchPaused
        settings = AppSettings(
            workInterval: workInterval,
            breakDuration: breakDuration,
            launchPaused: launchPaused
        )
    }

    private func save() {
        defaults.set(settings.workInterval, forKey: Key.workInterval)
        defaults.set(settings.breakDuration, forKey: Key.breakDuration)
        defaults.set(settings.launchPaused, forKey: Key.launchPaused)
    }
}
