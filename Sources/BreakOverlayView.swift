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

            VStack {
                Spacer(minLength: 0)

                VStack(spacing: DesignTokens.spaceXL) {
                    HorizonPulseVisual(isAnimating: pulse)
                        .frame(width: 420, height: 280)

                    VStack(spacing: DesignTokens.spaceS) {
                        Text(prompt.title)
                            .font(.system(size: 30, weight: .bold, design: .serif))
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)

                        Text(prompt.detail)
                            .font(.system(size: 16, weight: .regular, design: .default))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 360)
                            .lineLimit(3)
                            .lineSpacing(3)

                        Text("\(secondsRemaining)s")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .foregroundStyle(.primary)
                            .padding(.top, 2)
                    }

                    Button("End break early", action: onDismiss)
                        .buttonStyle(SecondaryCapsuleButtonStyle())
                        .padding(.top, 2)
                }
                .frame(width: 520)
                .padding(.horizontal, 56)
                .padding(.vertical, 44)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                .frame(width: 320, height: 320)
                .scaleEffect(isAnimating ? 1.12 : 0.96)
                .blur(radius: 14)

            Circle()
                .stroke(.white.opacity(0.35), lineWidth: 1.5)
                .frame(width: 240, height: 240)
                .scaleEffect(isAnimating ? 1.08 : 0.97)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.94), .white.opacity(0.08)],
                        center: .center,
                        startRadius: 10,
                        endRadius: 100
                    )
                )
                .frame(width: 130, height: 130)
                .offset(y: 18)
                .scaleEffect(isAnimating ? 1.04 : 0.98)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0), .white.opacity(0.35), .white.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 320, height: 1)
                .offset(y: 82)
        }
        .frame(width: 420, height: 280)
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
