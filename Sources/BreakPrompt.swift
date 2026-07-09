import Foundation

struct BreakPrompt: Identifiable {
    let id = UUID()
    let title: String
    let detail: String

    static let prompts: [BreakPrompt] = [
        BreakPrompt(
            title: "Look outside",
            detail: "Pick the farthest object you can find and hold your gaze there."
        ),
        BreakPrompt(
            title: "Reset your focus",
            detail: "Blink slowly ten times and let your jaw and shoulders relax."
        ),
        BreakPrompt(
            title: "Lengthen your sight",
            detail: "Shift focus from a near object to a distant one for the full break."
        )
    ]

    static func random() -> BreakPrompt {
        prompts.randomElement() ?? prompts[0]
    }
}
