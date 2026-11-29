import Foundation

/// User preferences persisted in `UserDefaults`.
struct AppSettings: Equatable {
    var workInterval: TimeInterval
    var breakDuration: TimeInterval
    /// Shows breaks as a notch banner instead of a full-screen overlay.
    var compactBreakMode: Bool
    var showBreakVideo: Bool

    static let `default` = AppSettings(
        workInterval: 20 * 60,
        breakDuration: 20,
        compactBreakMode: false,
        showBreakVideo: false
    )

    /// Matches the Settings sliders: 10–90 minutes of work, 10–60 second breaks.
    static let workIntervalRange: ClosedRange<TimeInterval> = (10 * 60)...(90 * 60)
    static let breakDurationRange: ClosedRange<TimeInterval> = 10...60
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
        static let compactBreakMode = "compactBreakMode"
        static let showBreakVideo = "showBreakVideo"
    }

    init() {
        let defaultValue = AppSettings.default
        let workInterval = Self.sanitized(
            defaults.object(forKey: Key.workInterval) as? Double,
            in: AppSettings.workIntervalRange,
            fallback: defaultValue.workInterval
        )
        let breakDuration = Self.sanitized(
            defaults.object(forKey: Key.breakDuration) as? Double,
            in: AppSettings.breakDurationRange,
            fallback: defaultValue.breakDuration
        )
        let compactBreakMode = defaults.object(forKey: Key.compactBreakMode) as? Bool ?? defaultValue.compactBreakMode
        let showBreakVideo = defaults.object(forKey: Key.showBreakVideo) as? Bool ?? defaultValue.showBreakVideo
        settings = AppSettings(
            workInterval: workInterval,
            breakDuration: breakDuration,
            compactBreakMode: compactBreakMode,
            showBreakVideo: showBreakVideo
        )
    }

    /// UserDefaults can be edited outside the app, so reject non-finite values
    /// and clamp to the same ranges the Settings sliders allow.
    private static func sanitized(_ value: Double?, in range: ClosedRange<TimeInterval>, fallback: TimeInterval) -> TimeInterval {
        guard let value, value.isFinite else { return fallback }
        return min(max(value, range.lowerBound), range.upperBound)
    }

    private func save() {
        defaults.set(settings.workInterval, forKey: Key.workInterval)
        defaults.set(settings.breakDuration, forKey: Key.breakDuration)
        defaults.set(settings.compactBreakMode, forKey: Key.compactBreakMode)
        defaults.set(settings.showBreakVideo, forKey: Key.showBreakVideo)
    }
}
