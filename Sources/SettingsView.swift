import SwiftUI

/// Settings window. Controls write directly to the store, so changes apply immediately.
struct SettingsView: View {
    @ObservedObject var settingsStore: SettingsStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var launchAtLogin = LaunchAtLogin()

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

            optionsCard
        }
        .padding(.horizontal, DesignTokens.spaceL)
        .padding(.top, 30)
        .padding(.bottom, DesignTokens.spaceL)
        .frame(width: 400, alignment: .top)
        .background(colorScheme == .dark ? Color.clear : Color(red: 0.955, green: 0.957, blue: 0.965))
        .animation(.spring(duration: 0.35, bounce: 0.2), value: settings)
        .onAppear { launchAtLogin.refresh() }
        // Pick up changes made in System Settings while the window was in the background.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            launchAtLogin.refresh()
        }
    }

    private var optionsCard: some View {
        VStack(spacing: 0) {
            ToggleRow(
                symbol: "sunrise.fill",
                tint: .indigo,
                title: "Open at login",
                detail: loginDetail,
                isOn: Binding(
                    get: { launchAtLogin.isEnabled },
                    set: { launchAtLogin.setEnabled($0) }
                )
            )

            Divider()
                .padding(.leading, 52)

            // Always shown so the window height stays fixed when the break style changes.
            // The notch banner only supports a bundled clip, so the option is disabled without one.
            ToggleRow(
                symbol: "play.tv.fill",
                tint: .pink,
                title: "Lofi video during breaks",
                detail: isVideoAvailable ? nil : .text("Available with the full-screen style"),
                isOn: $settingsStore.settings.showBreakVideo
            )
            .disabled(!isVideoAvailable)
            .opacity(isVideoAvailable ? 1 : 0.5)
        }
        .cardSurface()
    }

    private var isVideoAvailable: Bool {
        !settings.compactBreakMode || MediaAssets.breakVideoURL != nil
    }

    private var loginDetail: ToggleRow.Detail? {
        if let message = launchAtLogin.errorMessage {
            return .text(message)
        }
        if launchAtLogin.needsApproval {
            return .action("Allow in System Settings") { launchAtLogin.openSystemSettings() }
        }
        return nil
    }

    private var header: some View {
        HStack(spacing: 10) {
            LogoMarkView()
                .frame(width: 32, height: 32)
                .shadow(color: colorScheme == .dark ? DesignTokens.horizonAccent.opacity(0.25) : .black.opacity(0.15), radius: colorScheme == .dark ? 6 : 3, y: colorScheme == .dark ? 0 : 1)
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

/// Duration value with a dial.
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
                    .animation(.snappy(duration: 0.2), value: value)
                Text(unit)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            DialPicker(value: $value, range: range, step: step, tint: tint)
                .accessibilityElement()
                .accessibilityLabel(title)
                .accessibilityValue("\(Int(value)) \(unit)")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: value = min(value + step, range.upperBound)
                    case .decrement: value = max(value - step, range.lowerBound)
                    @unknown default: break
                    }
                }
        }
        .padding(DesignTokens.spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(tint: tint)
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

    @Environment(\.colorScheme) private var colorScheme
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
            .cardSurface(
                tint: isSelected ? DesignTokens.horizonAccent : nil,
                isSelected: isSelected,
                isHovering: isHovering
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
                .fill(LinearGradient(colors: desktopColors, startPoint: .top, endPoint: .bottom))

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
                .stroke(.primary.opacity(0.12), lineWidth: 1)
        )
        .aspectRatio(16 / 10, contentMode: .fit)
    }

    /// Background of the miniature screen, matching the system appearance.
    private var desktopColors: [Color] {
        colorScheme == .dark
            ? [Color(white: 0.28), Color(white: 0.18)]
            : [Color(white: 0.96), Color(white: 0.86)]
    }

    private var sunDot: some View {
        Circle()
            .fill(DesignTokens.horizonAccent)
            .frame(width: 8, height: 8)
            .shadow(color: DesignTokens.horizonAccent.opacity(0.8), radius: 5)
    }
}

/// Settings row with a colored symbol tile, a title, and a switch.
private struct ToggleRow: View {
    enum Detail {
        case text(String)
        case action(String, () -> Void)
    }

    let symbol: String
    let tint: Color
    let title: String
    let detail: Detail?
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(tint.gradient))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                switch detail {
                case .text(let message):
                    Text(message)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                case .action(let label, let action):
                    Button(label, action: action)
                        .buttonStyle(.link)
                        .font(.system(size: 11, weight: .medium))
                        .pointingHandCursor()
                case nil:
                    EmptyView()
                }
            }

            Spacer(minLength: DesignTokens.spaceS)

            Toggle(title, isOn: $isOn)
                .toggleStyle(.switch)
                .tint(DesignTokens.horizonAccent)
                .labelsHidden()
                .pointingHandCursor()
        }
        // Tall enough for a detail line, so showing or hiding one never shifts the layout.
        .frame(minHeight: 34)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}

extension View {
    /// Rounded card background shared by the Settings sections.
    fileprivate func cardSurface(tint: Color? = nil, isSelected: Bool = false, isHovering: Bool = false) -> some View {
        modifier(CardSurface(tint: tint, isSelected: isSelected, isHovering: isHovering))
    }
}

/// In dark mode cards are translucent washes over the window. In light mode they are
/// solid white with a soft shadow, because translucent tints over the gray window
/// background turn muddy.
private struct CardSurface: ViewModifier {
    let tint: Color?
    let isSelected: Bool
    let isHovering: Bool

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: DesignTokens.radiusM, style: .continuous)
        let isDark = colorScheme == .dark

        content.background {
            ZStack {
                if isDark {
                    shape.fill(tint.map { $0.opacity(0.1) } ?? .primary.opacity(isHovering ? 0.06 : 0.035))
                } else {
                    shape.fill(.white)
                    if let tint {
                        shape.fill(tint.opacity(0.07))
                    }
                }
            }
            .overlay(shape.stroke(strokeColor(isDark: isDark), lineWidth: isSelected ? 2 : 1))
            .shadow(color: .black.opacity(isDark ? 0 : (isHovering ? 0.1 : 0.06)), radius: isHovering ? 10 : 6, y: 2)
        }
    }

    private func strokeColor(isDark: Bool) -> Color {
        if isSelected {
            return DesignTokens.horizonAccent
        }
        if let tint {
            return tint.opacity(isDark ? 0.22 : 0.28)
        }
        return isDark ? .primary.opacity(0.1) : .black.opacity(0.06)
    }
}
