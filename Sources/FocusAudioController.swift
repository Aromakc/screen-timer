import AppKit
import AVFoundation

@MainActor
final class FocusAudioController {
    private var player: AVAudioPlayer?

    func setFocusSoundtrackPlaying(_ shouldPlay: Bool) {
        guard shouldPlay else {
            player?.stop()
            player = nil
            return
        }
        guard player == nil, let url = MediaAssets.focusSoundtrackURL else { return }

        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = 0.35
            player.prepareToPlay()
            player.play()
            self.player = player
        } catch {
            self.player = nil
        }
    }

    func playBreakCompletionSound() {
        NSSound(named: "Glass")?.play()
    }
}

enum MediaAssets {
    static let fallbackYouTubeVideoID = "tRsQsTMvPNg"

    static var focusSoundtrackURL: URL? {
        resource(named: "focus-soundtrack", extensions: ["m4a", "mp3", "wav", "aiff"])
    }

    static var breakVideoURL: URL? {
        resource(named: "break-video", extensions: ["mp4", "mov", "m4v"])
    }

    static var breakVideoSource: BreakVideoSource {
        if let breakVideoURL {
            return .local(breakVideoURL)
        }
        return .youTube(videoID: fallbackYouTubeVideoID)
    }

    private static func resource(named name: String, extensions: [String]) -> URL? {
        for fileExtension in extensions {
            if let url = Bundle.module.url(forResource: name, withExtension: fileExtension) {
                return url
            }
        }
        return nil
    }
}
