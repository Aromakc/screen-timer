import AppKit
import Combine
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var isPaused: Bool
    @Published private(set) var isBreakActive = false
    @Published private(set) var secondsUntilBreak: Int
    @Published private(set) var breakSecondsRemaining = 0
    @Published private(set) var currentPrompt = BreakPrompt.random()

    let settingsStore: SettingsStore

    private let overlayController = BreakOverlayController()
    private var timerCancellable: AnyCancellable?
    private var lastTickDate = Date()

    init(settingsStore: SettingsStore = SettingsStore()) {
        self.settingsStore = settingsStore
        let settings = settingsStore.settings
        isPaused = settings.launchPaused
        secondsUntilBreak = Int(settings.workInterval)
        observeSettings()
        startTicker()
    }

    var progressToBreak: Double {
        let total = max(settingsStore.settings.workInterval, 1)
        let remaining = max(Double(secondsUntilBreak), 0)
        return 1 - (remaining / total)
    }

    var statusText: String {
        if isBreakActive {
            return "Break in progress"
        }
        if isPaused {
            return "Paused"
        }
        return "Next break in \(format(seconds: secondsUntilBreak))"
    }

    func pauseTimer() {
        guard !isPaused else { return }
        isPaused = true
    }

    func resumeTimer() {
        guard isPaused else { return }
        isPaused = false
        lastTickDate = Date()
    }

    func startBreakNow() {
        guard !isBreakActive else { return }
        beginBreak()
    }

    func openSettings() {
        SettingsWindowController.shared.show(settingsStore: settingsStore)
    }

    func skipBreak() {
        guard isBreakActive else { return }
        endBreak()
    }

    func resetWorkTimer() {
        secondsUntilBreak = Int(settingsStore.settings.workInterval)
        lastTickDate = Date()
    }

    private func observeSettings() {
        settingsStore.$settings
            .sink { [weak self] settings in
                guard let self else { return }
                if !self.isBreakActive {
                    self.secondsUntilBreak = min(self.secondsUntilBreak, Int(settings.workInterval))
                    if self.secondsUntilBreak <= 0 || self.secondsUntilBreak > Int(settings.workInterval) {
                        self.secondsUntilBreak = Int(settings.workInterval)
                    }
                }
                if self.isPaused != settings.launchPaused && self.secondsUntilBreak == Int(settings.workInterval) {
                    self.isPaused = settings.launchPaused
                }
            }
            .store(in: &cancellableBag)
    }

    private var cancellableBag: Set<AnyCancellable> = []

    private func startTicker() {
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in
                self?.handleTick(now: now)
            }
    }

    private func handleTick(now: Date) {
        let elapsed = Int(now.timeIntervalSince(lastTickDate))
        guard elapsed > 0 else { return }
        lastTickDate = now

        if isPaused {
            return
        }

        if isBreakActive {
            breakSecondsRemaining = max(0, breakSecondsRemaining - elapsed)
            if breakSecondsRemaining == 0 {
                endBreak()
            } else {
                overlayController.update(
                    secondsRemaining: breakSecondsRemaining,
                    prompt: currentPrompt,
                    onDismiss: { [weak self] in self?.skipBreak() }
                )
            }
            return
        }

        secondsUntilBreak = max(0, secondsUntilBreak - elapsed)
        if secondsUntilBreak == 0 {
            beginBreak()
        }
    }

    private func beginBreak() {
        AppActivator.bringAppToFront()
        isBreakActive = true
        currentPrompt = BreakPrompt.random()
        breakSecondsRemaining = Int(settingsStore.settings.breakDuration)
        overlayController.present(
            secondsRemaining: breakSecondsRemaining,
            prompt: currentPrompt,
            onDismiss: { [weak self] in self?.skipBreak() }
        )
    }

    private func endBreak() {
        overlayController.dismiss()
        isBreakActive = false
        breakSecondsRemaining = 0
        secondsUntilBreak = Int(settingsStore.settings.workInterval)
        lastTickDate = Date()
    }

    func format(seconds: Int) -> String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        return "\(minutes)m \(remainder)s"
    }
}
