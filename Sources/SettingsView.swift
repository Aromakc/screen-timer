import SwiftUI

struct SettingsView: View {
    @ObservedObject var settingsStore: SettingsStore

    @State private var intervalMinutes: Double
    @State private var breakSeconds: Double
    @State private var launchPaused: Bool

    init(settingsStore: SettingsStore) {
        self.settingsStore = settingsStore
        let settings = settingsStore.settings
        _intervalMinutes = State(initialValue: settings.workInterval / 60)
        _breakSeconds = State(initialValue: settings.breakDuration)
        _launchPaused = State(initialValue: settings.launchPaused)
    }

    var body: some View {
        ZStack {
            Color.clear.ignoresSafeArea()

            VStack(alignment: .leading, spacing: DesignTokens.spaceXL) {
                HStack(alignment: .center, spacing: DesignTokens.spaceL) {
                    LogoMarkView()
                        .frame(width: 54, height: 54)

                    VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
                        Text("Screen Timer")
                            .font(.system(size: 24, weight: .semibold, design: .serif))
                            .foregroundStyle(.primary)

                        Text("A simple distant-focus reminder that lives in your menu bar.")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(spacing: DesignTokens.spaceL) {
                    settingCard(
                        title: "Work interval",
                        valueLabel: "\(Int(intervalMinutes)) minutes"
                    ) {
                        Slider(value: $intervalMinutes, in: 10...90, step: 5)
                            .tint(DesignTokens.focusAccent)
                    }

                    settingCard(
                        title: "Break length",
                        valueLabel: "\(Int(breakSeconds)) seconds"
                    ) {
                        Slider(value: $breakSeconds, in: 10...60, step: 5)
                            .tint(DesignTokens.horizonAccent)
                    }

                    Toggle(isOn: $launchPaused) {
                        VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
                            Text("Start paused")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.primary)
                            Text("Useful if you do not want a break timer the moment the app opens.")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                    .padding(DesignTokens.spaceL)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous)
                            .fill(DesignTokens.nightSurface)
                    )
                }

                HStack(spacing: DesignTokens.spaceM) {
                    Spacer(minLength: 0)
                    Button("Restore defaults") {
                        intervalMinutes = AppSettings.default.workInterval / 60
                        breakSeconds = AppSettings.default.breakDuration
                        launchPaused = AppSettings.default.launchPaused
                        save()
                    }
                    .buttonStyle(SecondaryPanelButtonStyle())
                    .frame(width: 164)

                    Button("Save settings", action: save)
                        .buttonStyle(PrimaryPanelButtonStyle())
                        .frame(width: 164)
                    Spacer(minLength: 0)
                }
            }
            .padding(DesignTokens.spaceXL)
            .frame(width: 560)
        }
    }

    private func settingCard<Content: View>(
        title: String,
        valueLabel: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceM) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Text(valueLabel)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            content()
        }
        .padding(.vertical, DesignTokens.spaceS)
    }

    private func save() {
        settingsStore.settings = AppSettings(
            workInterval: intervalMinutes * 60,
            breakDuration: breakSeconds,
            launchPaused: launchPaused
        )
    }
}

private struct PrimaryPanelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, DesignTokens.spaceL)
            .padding(.vertical, 11)
            .background(
                Capsule()
                    .fill(Color.white.opacity(configuration.isPressed ? 0.84 : 0.92))
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.16), lineWidth: 1)
                    )
            )
    }
}

private struct SecondaryPanelButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, DesignTokens.spaceL)
            .padding(.vertical, 11)
            .background(
                Capsule()
                    .fill(.white.opacity(configuration.isPressed ? 0.16 : 0.1))
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.14), lineWidth: 1)
                    )
            )
    }
}
