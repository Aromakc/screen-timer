import SwiftUI

struct BreakOverlayView: View {
    let secondsRemaining: Int
    let prompt: BreakPrompt
    let onDismiss: () -> Void

    @State private var pulse = false

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.black)
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    DesignTokens.overlayBase.opacity(0.7),
                    DesignTokens.overlayBase.opacity(0.95)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: DesignTokens.spaceXL) {
                HorizonPulseVisual(isAnimating: pulse)
                    .frame(width: 320, height: 220)

                VStack(spacing: DesignTokens.spaceS) {
                    Text(prompt.title)
                        .font(.system(size: 26, weight: .bold, design: .serif))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)

                    Text(prompt.detail)
                        .font(.system(size: 14, weight: .regular, design: .default))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 240)
                        .lineLimit(3)
                        .lineSpacing(2)

                    Text("\(secondsRemaining)s")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .padding(.top, 2)
                }

                Button("End break early", action: onDismiss)
                    .buttonStyle(SecondaryCapsuleButtonStyle())
                    .padding(.top, 2)
            }
            .padding(DesignTokens.spaceXL)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

private struct HorizonPulseVisual: View {
    let isAnimating: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.14))
                .frame(width: isAnimating ? 260 : 220, height: isAnimating ? 260 : 220)
                .blur(radius: 10)

            Circle()
                .stroke(.white.opacity(0.35), lineWidth: 1.5)
                .frame(width: isAnimating ? 198 : 176, height: isAnimating ? 198 : 176)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.94), .white.opacity(0.08)],
                        center: .center,
                        startRadius: 10,
                        endRadius: 80
                    )
                )
                .frame(width: 110, height: 110)
                .offset(y: 26)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0), .white.opacity(0.35), .white.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 250, height: 1)
                .offset(y: 74)
        }
        .drawingGroup()
    }
}

private struct SecondaryCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(DesignTokens.moonText)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(DesignTokens.nightElevated.opacity(configuration.isPressed ? 0.8 : 1))
                    .overlay(
                        Capsule()
                            .stroke(DesignTokens.mistText.opacity(0.28), lineWidth: 1)
                    )
            )
            .contentShape(Capsule())
    }
}
