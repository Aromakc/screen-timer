import AppKit
import SwiftUI

enum DesignTokens {
    static let horizonAccent = Color.orange
    static let overlayBase = Color.black

    static let spaceS: CGFloat = 8
    static let spaceM: CGFloat = 16
    static let spaceL: CGFloat = 24
    static let spaceXL: CGFloat = 32
    static let spaceXXL: CGFloat = 48

    static let radiusS: CGFloat = 10
    static let radiusM: CGFloat = 18
    static let radiusL: CGFloat = 28
}

extension View {
    /// Shows the pointing-hand cursor while hovering. Uses `NSCursor` directly so it
    /// also works in non-activating panels.
    func pointingHandCursor() -> some View {
        modifier(PointingHandCursor())
    }
}

private struct PointingHandCursor: ViewModifier {
    @State private var isPushed = false

    func body(content: Content) -> some View {
        content
            .onHover { hovering in
                if hovering, !isPushed {
                    NSCursor.pointingHand.push()
                    isPushed = true
                } else if !hovering, isPushed {
                    NSCursor.pop()
                    isPushed = false
                }
            }
            // Balance the push if the view disappears while hovered.
            .onDisappear {
                if isPushed {
                    NSCursor.pop()
                    isPushed = false
                }
            }
    }
}

/// Round SF Symbol button with hover feedback, a pointing-hand cursor, and a tooltip
/// that doubles as the accessibility label.
struct IconButton: View {
    let symbol: String
    let help: String
    var diameter: CGFloat = 30
    /// Solid fill with an inverted glyph, for the main action in a group.
    var prominent = false
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: diameter * 0.38, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(prominent ? AnyShapeStyle(.background) : AnyShapeStyle(.primary.opacity(isHovering ? 1 : 0.8)))
                .frame(width: diameter, height: diameter)
                .background(Circle().fill(fill))
                .overlay(Circle().stroke(.primary.opacity(prominent ? 0 : 0.12), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .scaleEffect(isHovering ? 1.06 : 1)
        .animation(.spring(duration: 0.25, bounce: 0.4), value: isHovering)
        .onHover { isHovering = $0 }
        .pointingHandCursor()
        .help(help)
        .accessibilityLabel(help)
    }

    private var fill: Color {
        if prominent {
            return .primary.opacity(isHovering ? 1 : 0.88)
        }
        return .primary.opacity(isHovering ? 0.14 : 0.07)
    }
}

/// Scales the label down slightly while pressed.
struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(duration: 0.2, bounce: 0.5), value: configuration.isPressed)
    }
}
