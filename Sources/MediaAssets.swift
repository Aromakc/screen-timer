import Foundation

/// Locates bundled media, falling back to a hosted video when no clip is bundled.
enum MediaAssets {
    static let fallbackYouTubeVideoID = "tRsQsTMvPNg"

    /// A `break-video` clip in the app's resources, if one has been added.
    static var breakVideoURL: URL? {
        resource(named: "break-video", extensions: ["mp4", "mov", "m4v"])
    }

    /// Optional recording used for the dial's tick sound instead of the synthesized one.
    static var dialTickURL: URL? {
        resource(named: "dial-tick", extensions: ["wav", "aif", "aiff", "caf", "mp3", "m4a"])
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
