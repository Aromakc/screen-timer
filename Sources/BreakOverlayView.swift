import SwiftUI

struct BreakOverlayView: View {
    let secondsRemaining: Int
    let prompt: BreakPrompt
    let showVideo: Bool
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            DesignTokens.overlayBase.opacity(0.96).ignoresSafeArea()

            VStack(spacing: DesignTokens.spaceXL) {
                if showVideo {
                    BreakVideoView(source: MediaAssets.breakVideoSource)
                        .frame(width: 520, height: 292)
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusL, style: .continuous))
                }

                breakCopy

                Button("End break early", action: onDismiss)
                    .buttonStyle(SecondaryCapsuleButtonStyle())
            }
            .frame(width: 600)
            .padding(.horizontal, DesignTokens.spaceXXL)
            .padding(.vertical, DesignTokens.spaceXL)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .stroke(.white.opacity(0.12), lineWidth: 1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var breakCopy: some View {
        VStack(spacing: DesignTokens.spaceS) {
            Text(prompt.title)
                .font(.system(size: 30, weight: .bold, design: .serif))
                .multilineTextAlignment(.center)

            Text(prompt.detail)
                .font(.system(size: 16))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
                .lineLimit(3)
                .lineSpacing(3)

            Text("\(secondsRemaining)s")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .padding(.top, 2)
        }
    }
}

struct CompactBreakView: View {
    let secondsRemaining: Int
    let prompt: BreakPrompt
    let showVideo: Bool
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: DesignTokens.spaceM) {
            if showVideo, let videoURL = MediaAssets.breakVideoURL {
                BreakVideoView(source: .local(videoURL))
                    .frame(width: 128, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous))
            } else {
                Image(systemName: "eye")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(DesignTokens.horizonAccent)
                    .frame(width: 44, height: 44)
            }

            VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
                HStack {
                    Text(prompt.title)
                        .font(.system(size: 15, weight: .semibold, design: .serif))
                        .lineLimit(1)
                    Spacer(minLength: DesignTokens.spaceS)
                    Text("\(secondsRemaining)s")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                }
                Text(prompt.detail)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Button("End break", action: onDismiss)
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignTokens.horizonAccent)
                    .frame(minHeight: 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(DesignTokens.spaceM)
        .background(.regularMaterial, in: UnevenRoundedRectangle(
            topLeadingRadius: 4,
            bottomLeadingRadius: DesignTokens.radiusL,
            bottomTrailingRadius: DesignTokens.radiusL,
            topTrailingRadius: 4,
            style: .continuous
        ))
        .overlay {
            UnevenRoundedRectangle(
                topLeadingRadius: 4,
                bottomLeadingRadius: DesignTokens.radiusL,
                bottomTrailingRadius: DesignTokens.radiusL,
                topTrailingRadius: 4,
                style: .continuous
            )
            .stroke(.white.opacity(0.14), lineWidth: 1)
        }
    }
}

private struct SecondaryCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(DesignTokens.moonText)
            .padding(.horizontal, DesignTokens.spaceM)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(.white.opacity(configuration.isPressed ? 0.16 : 0.1))
                    .overlay { Capsule().stroke(.white.opacity(0.16), lineWidth: 1) }
            )
    }
}
