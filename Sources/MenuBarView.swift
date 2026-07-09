import SwiftUI

struct MenuBarView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceM) {
            HStack(alignment: .center, spacing: DesignTokens.spaceS) {
                LogoMarkView()
                    .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
                    Text("Screen Timer")
                        .font(.system(size: 15, weight: .semibold, design: .serif))
                        .foregroundStyle(.primary)

                    Text(model.statusText)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }

            progressPanel

            VStack(spacing: DesignTokens.spaceS) {
                if model.isPaused {
                    Button("Resume timer") {
                        model.resumeTimer()
                    }
                    .buttonStyle(MenuButtonStyle(accented: true))
                } else {
                    Button("Pause timer") {
                        model.pauseTimer()
                    }
                    .buttonStyle(MenuButtonStyle(accented: true))
                }

                Button("Start break now") {
                    model.startBreakNow()
                }
                .buttonStyle(MenuButtonStyle(accented: false))

                Button("Open settings") {
                    model.openSettings()
                }
                .buttonStyle(MenuButtonStyle(accented: false))
            }
        }
        .padding(DesignTokens.spaceM)
        .frame(width: 285)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var progressPanel: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
            HStack {
                Label("Focus cycle", systemImage: "sparkles")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Text(model.isBreakActive ? "\(model.breakSecondsRemaining)s left" : model.format(seconds: model.secondsUntilBreak))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: model.progressToBreak)
                .progressViewStyle(.linear)
                .tint(DesignTokens.focusAccent)
        }
        .padding(DesignTokens.spaceM)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous)
                .fill(.ultraThinMaterial)
        )
    }
}

private struct MenuButtonStyle: ButtonStyle {
    let accented: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(accented ? .black : .primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous)
                    .fill(backgroundColor(pressed: configuration.isPressed))
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous))
    }

    private func backgroundColor(pressed: Bool) -> Color {
        if accented {
            return Color.white.opacity(pressed ? 0.78 : 0.9)
        }
        return Color.white.opacity(pressed ? 0.14 : 0.08)
    }
}
