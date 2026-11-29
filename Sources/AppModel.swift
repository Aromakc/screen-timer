import AppKit
import Combine
import Foundation

/// Drives the focus/break cycle: counts down the work interval, then presents a
/// break overlay for the configured duration.
@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var isPaused = false
    @Published private(set) var isBreakActive = false
    @Published private(set) var secondsUntilBreak: Int
    @Published private(set) var breakSecondsRemaining = 0

    let settingsStore: SettingsStore

    private let overlayController = BreakOverlayController()
    private var timerCancellable: AnyCancellable?
    private var settingsCancellable: AnyCancellable?
    private var lastTickDate = Date()
    /// Timing for the active break; `nil` while focusing.
    private var breakClock: BreakClock?

    init(settingsStore: SettingsStore = SettingsStore()) {
        self.settingsStore = settingsStore
        secondsUntilBreak = Int(settingsStore.settings.workInterval)
        observeSettings()
        startTicker()
    }

    /// Progress through the current phase: the focus interval, or the break while one is active.
    var phaseProgress: Double {
        if isBreakActive {
            let total = max(settingsStore.settings.breakDuration, 1)
            return 1 - Double(breakSecondsRemaining) / total
        }
        let total = max(settingsStore.settings.workInterval, 1)
        return 1 - max(Double(secondsUntilBreak), 0) / total
    }

    func pauseTimer() {
        guard !isPaused else { return }
        isPaused = true
        if let breakClock {
            self.breakClock = breakClock.paused(at: Date())
            refreshOverlay()
        }
    }

    func resumeTimer() {
        guard isPaused else { return }
        isPaused = false
        lastTickDate = Date()
        if let breakClock {
            self.breakClock = breakClock.resumed(at: Date())
            refreshOverlay()
        }
    }

    func startBreakNow() {
        guard !isBreakActive else { return }
        beginBreak()
    }

    func skipBreak() {
        guard isBreakActive else { return }
        endBreak(playCompletionSound: false)
    }

    func openSettings() {
        SettingsWindowController.shared.show(settingsStore: settingsStore)
    }

    private func observeSettings() {
        settingsCancellable = settingsStore.$settings
            .sink { [weak self] settings in
                guard let self else { return }
                let workInterval = Int(settings.workInterval)
                if !self.isBreakActive, self.secondsUntilBreak <= 0 || self.secondsUntilBreak > workInterval {
                    self.secondsUntilBreak = workInterval
                }
                // Apply style or video changes to a break that is already on screen.
                self.refreshOverlay(settings: settings)
            }
    }

    private func startTicker() {
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in
                self?.handleTick(now: now)
            }
    }

    private func handleTick(now: Date) {
        guard !isPaused else { return }

        if let breakClock {
            let remaining = breakClock.remaining(at: now)
            breakSecondsRemaining = Int(remaining.rounded(.up))
            if remaining <= 0 {
                endBreak(playCompletionSound: true)
            }
            return
        }

        // Advance by whole seconds and carry the fractional remainder forward, so
        // timer jitter never drops a second.
        let elapsed = Int(now.timeIntervalSince(lastTickDate))
        guard elapsed > 0 else { return }
        lastTickDate = lastTickDate.addingTimeInterval(TimeInterval(elapsed))

        secondsUntilBreak = max(0, secondsUntilBreak - elapsed)
        if secondsUntilBreak == 0 {
            beginBreak()
        }
    }

    private func beginBreak() {
        let duration = settingsStore.settings.breakDuration
        let clock = BreakClock(duration: duration, paused: isPaused)
        breakClock = clock
        isBreakActive = true
        breakSecondsRemaining = Int(duration)
        overlayController.present(
            clock: clock,
            presentation: breakPresentation(for: settingsStore.settings),
            showVideo: settingsStore.settings.showBreakVideo,
            onDismiss: { [weak self] in self?.skipBreak() }
        )
    }

    private func refreshOverlay(settings: AppSettings? = nil) {
        guard let breakClock else { return }
        let settings = settings ?? settingsStore.settings
        overlayController.update(
            clock: breakClock,
            presentation: breakPresentation(for: settings),
            showVideo: settings.showBreakVideo,
            onDismiss: { [weak self] in self?.skipBreak() }
        )
    }

    private func breakPresentation(for settings: AppSettings) -> BreakPresentation {
        settings.compactBreakMode ? .compact : .fullScreen
    }

    private func endBreak(playCompletionSound: Bool) {
        overlayController.dismiss()
        breakClock = nil
        isBreakActive = false
        breakSecondsRemaining = 0
        secondsUntilBreak = Int(settingsStore.settings.workInterval)
        lastTickDate = Date()
        if playCompletionSound {
            NSSound(named: "Glass")?.play()
        }
    }
}
