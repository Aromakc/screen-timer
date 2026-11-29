import SwiftUI

/// Settings window. Controls write directly to the store, so changes apply immediately.
struct SettingsView: View {
    @ObservedObject var settingsStore: SettingsStore

    private var settings: AppSettings { settingsStore.settings }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceL) {
            header

            HStack(spacing: DesignTokens.spaceM) {
                DurationCard(
                    symbol: "timer",
                    title: "Focus",
                    unit: "min",
                    tint: .blue,
                    value: minutesBinding,
                    range: (AppSettings.workIntervalRange.lowerBound / 60)...(AppSettings.workIntervalRange.upperBound / 60),
                    step: 5
                )
                DurationCard(
                    symbol: "eye",
                    title: "Break",
                    unit: "sec",
                    tint: DesignTokens.horizonAccent,
                    value: $settingsStore.settings.breakDuration,
                    range: AppSettings.breakDurationRange,
                    step: 5
                )
            }

            VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
                sectionLabel("Break style")
                HStack(spacing: DesignTokens.spaceM) {
                    BreakStyleTile(style: .fullScreen, isSelected: !settings.compactBreakMode) {
                        settingsStore.settings.compactBreakMode = false
                    }
                    BreakStyleTile(style: .notch, isSelected: settings.compactBreakMode) {
                        settingsStore.settings.compactBreakMode = true
                    }
                }
            }

            // The notch banner only supports a bundled clip, so the option is hidden without one.
            if !settings.compactBreakMode || MediaAssets.breakVideoURL != nil {
                VideoChip(isOn: $settingsStore.settings.showBreakVideo)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, DesignTokens.spaceL)
        .padding(.top, 40)
        .padding(.bottom, DesignTokens.spaceL)
        .frame(width: 400, alignment: .top)
        .animation(.spring(duration: 0.35, bounce: 0.2), value: settings)
    }

    private var header: some View {
        HStack(spacing: 10) {
            LogoMarkView()
                .frame(width: 32, height: 32)
                .shadow(color: DesignTokens.horizonAccent.opacity(0.25), radius: 6)
            Text("Screen Timer")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .tracking(-0.2)
            Spacer()
            IconButton(symbol: "arrow.counterclockwise", help: "Restore defaults") {
                settingsStore.settings = .default
            }
            .disabled(settings == .default)
            .opacity(settings == .default ? 0.35 : 1)
        }
    }

    private var minutesBinding: Binding<Double> {
        Binding(
            get: { settingsStore.settings.workInterval / 60 },
            set: { settingsStore.settings.workInterval = $0 * 60 }
        )
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
    }
}

/// Duration value with a slider.
private struct DurationCard: View {
    let symbol: String
    let title: String
    let unit: String
    let tint: Color
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
            Label(title, systemImage: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
                .textCase(.uppercase)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(Int(value))")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: value))
                Text(unit)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Slider(value: $value, in: range, step: step)
                .tint(tint)
                .controlSize(.small)
                .labelsHidden()
                .pointingHandCursor()
                .accessibilityLabel(title)
                .accessibilityValue("\(Int(value)) \(unit)")
        }
        .padding(DesignTokens.spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous)
                .fill(tint.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous)
                        .stroke(tint.opacity(0.22), lineWidth: 1)
                )
        )
    }
}

private enum BreakStyle {
    case fullScreen
    case notch

    var title: String {
        switch self {
        case .fullScreen: "Full screen"
        case .notch: "Notch"
        }
    }
}

/// Selectable tile with a miniature preview of the break style.
private struct BreakStyleTile: View {
    let style: BreakStyle
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: DesignTokens.spaceS) {
                preview
                    .frame(height: 76)
                Text(style.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .padding(DesignTokens.spaceS + 2)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous)
                    .fill(.white.opacity(isSelected ? 0.1 : (isHovering ? 0.07 : 0.04)))
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous)
                            .stroke(isSelected ? DesignTokens.horizonAccent : .white.opacity(0.1), lineWidth: isSelected ? 2 : 1)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous))
        }
        .buttonStyle(PressScaleButtonStyle())
        .onHover { isHovering = $0 }
        .pointingHandCursor()
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var preview: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.28), Color(white: 0.18)], startPoint: .top, endPoint: .bottom))

            switch style {
            case .fullScreen:
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.black.opacity(0.92))
                    .overlay(alignment: .center) { sunDot.offset(y: 6) }
            case .notch:
                NotchShape(flareRadius: 4, bottomRadius: 8)
                    .fill(.black)
                    .frame(width: 66, height: 22)
                    .overlay(alignment: .bottom) { sunDot.scaleEffect(0.7).offset(y: -4) }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
        .aspectRatio(16 / 10, contentMode: .fit)
    }

    private var sunDot: some View {
        Circle()
            .fill(DesignTokens.horizonAccent)
            .frame(width: 8, height: 8)
            .shadow(color: DesignTokens.horizonAccent.opacity(0.8), radius: 5)
    }
}

/// Toggle for playing the lofi video during breaks.
private struct VideoChip: View {
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: DesignTokens.spaceS) {
                Image(systemName: isOn ? "play.rectangle.fill" : "play.slash")
                    .font(.system(size: 14, weight: .semibold))
                    .contentTransition(.symbolEffect(.replace))
                Text("Lofi video during breaks")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                Circle()
                    .fill(isOn ? DesignTokens.horizonAccent : .white.opacity(0.2))
                    .frame(width: 8, height: 8)
            }
            .foregroundStyle(isOn ? .primary : .secondary)
            .padding(.horizontal, DesignTokens.spaceM)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(isOn ? DesignTokens.horizonAccent.opacity(0.16) : .white.opacity(0.05))
                    .overlay(Capsule().stroke(isOn ? DesignTokens.horizonAccent.opacity(0.4) : .white.opacity(0.1), lineWidth: 1))
            )
            .contentShape(Capsule())
        }
        .buttonStyle(PressScaleButtonStyle())
        .pointingHandCursor()
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
