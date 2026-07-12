import AVKit
import SwiftUI
import WebKit

enum BreakVideoSource {
    case local(URL)
    case youTube(videoID: String)
}

struct BreakVideoView: View {
    let source: BreakVideoSource

    @ViewBuilder
    var body: some View {
        switch source {
        case .local(let url):
            LocalBreakVideoView(url: url)
        case .youTube(let videoID):
            YouTubeBreakVideoView(videoID: videoID)
        }
    }
}

private struct LocalBreakVideoView: NSViewRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url)
    }

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .none
        view.videoGravity = .resizeAspectFill
        view.player = context.coordinator.player
        context.coordinator.player.play()
        return view
    }

    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        if nsView.player !== context.coordinator.player {
            nsView.player = context.coordinator.player
        }
        context.coordinator.player.play()
    }

    static func dismantleNSView(_ nsView: AVPlayerView, coordinator: Coordinator) {
        coordinator.player.pause()
        nsView.player = nil
    }

    final class Coordinator {
        let player: AVQueuePlayer
        private var looper: AVPlayerLooper?

        init(url: URL) {
            let item = AVPlayerItem(url: url)
            let player = AVQueuePlayer()
            player.isMuted = true
            self.player = player
            looper = AVPlayerLooper(player: player, templateItem: item)
        }
    }
}

private struct YouTubeBreakVideoView: NSViewRepresentable {
    let videoID: String

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsAirPlayForMediaPlayback = false
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let view = WKWebView(frame: .zero, configuration: configuration)
        view.setValue(false, forKey: "drawsBackground")
        view.loadHTMLString(embedHTML, baseURL: embedOrigin)
        return view
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    private var embedOrigin: URL {
        URL(string: "https://github.com/Aromakc/screen-timer/")!
    }

    private var embedHTML: String {
        """
        <!doctype html>
        <html>
        <head>
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <style>
            html, body, #player, iframe {
              width: 100%;
              height: 100%;
              margin: 0;
              border: 0;
              overflow: hidden;
              background: #05070B;
            }
          </style>
        </head>
        <body>
          <div id="player"></div>
          <script src="https://www.youtube.com/iframe_api"></script>
          <script>
            let player;

            function onYouTubeIframeAPIReady() {
              player = new YT.Player('player', {
                videoId: '\(videoID)',
                playerVars: {
                  autoplay: 1,
                  controls: 0,
                  disablekb: 1,
                  fs: 0,
                  playsinline: 1,
                  rel: 0,
                  origin: 'https://github.com'
                },
                events: {
                  onReady: startPlayback,
                  onAutoplayBlocked: retryMuted
                }
              });
            }

            function startPlayback(event) {
              event.target.mute();
              event.target.playVideo();

              window.setTimeout(function () {
                event.target.unMute();
              }, 1500);
            }

            function retryMuted() {
              if (!player) return;
              player.mute();
              player.playVideo();
            }
          </script>
        </body>
        </html>
        """
    }
}
