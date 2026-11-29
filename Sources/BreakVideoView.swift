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

    /// YouTube requires embeds to come from an identifiable https origin, so the
    /// inline page is attributed to this project's own repository.
    static let embedOrigin = URL(string: "https://github.com/Aromakc/screen-timer/")!

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsAirPlayForMediaPlayback = false
        configuration.mediaTypesRequiringUserActionForPlayback = []
        // Don't persist YouTube cookies or tracking data between breaks.
        configuration.websiteDataStore = .nonPersistent()

        let view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.uiDelegate = context.coordinator
        view.underPageBackgroundColor = NSColor(red: 0x05 / 255, green: 0x07 / 255, blue: 0x0B / 255, alpha: 1)
        // The ID is interpolated into JavaScript, so only load well-formed YouTube IDs.
        if isValidVideoID {
            view.loadHTMLString(embedHTML, baseURL: Self.embedOrigin)
        }
        return view
    }

    private var isValidVideoID: Bool {
        videoID.wholeMatch(of: /[A-Za-z0-9_-]{11}/) != nil
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    /// Keeps the overlay web view pinned to the embedded player: the top-level page
    /// can't navigate away, only YouTube may load in sub-frames, and popups are dropped.
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private static let allowedFrameHosts: Set<String> = [
            "www.youtube-nocookie.com",
            "youtube-nocookie.com",
            "www.youtube.com",
            "youtube.com"
        ]

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
        ) {
            let url = navigationAction.request.url
            let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true

            if isMainFrame {
                // Only the initial loadHTMLString navigation is allowed in the main frame.
                decisionHandler(url == YouTubeBreakVideoView.embedOrigin ? .allow : .cancel)
                return
            }

            if url?.scheme == "about" {
                decisionHandler(.allow)
            } else if url?.scheme == "https", let host = url?.host, Self.allowedFrameHosts.contains(host) {
                decisionHandler(.allow)
            } else {
                decisionHandler(.cancel)
            }
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            nil
        }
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

            /* The player shows its title and "More videos" overlays on hover, while
               paused, and briefly after playback starts. Mouse input is disabled and
               the video is revealed once that initial overlay has faded. */
            iframe {
              pointer-events: none;
              opacity: 0;
              transition: opacity 0.8s ease;
            }

            iframe.revealed {
              opacity: 1;
            }
          </style>
        </head>
        <body>
          <div id="player"></div>
          <script src="https://www.youtube.com/iframe_api"></script>
          <script>
            let player;
            let revealTimer;

            function onYouTubeIframeAPIReady() {
              player = new YT.Player('player', {
                host: 'https://www.youtube-nocookie.com',
                videoId: '\(videoID)',
                playerVars: {
                  autoplay: 1,
                  controls: 0,
                  disablekb: 1,
                  fs: 0,
                  playsinline: 1,
                  rel: 0,
                  iv_load_policy: 3,
                  // Looping a single video requires it to be listed as its own playlist.
                  loop: 1,
                  playlist: '\(videoID)',
                  origin: 'https://github.com'
                },
                events: {
                  onReady: startPlayback,
                  onStateChange: handleStateChange,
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

            function handleStateChange(event) {
              if (event.data === YT.PlayerState.PLAYING) {
                scheduleReveal(4000);
              } else if (event.data === YT.PlayerState.PAUSED || event.data === YT.PlayerState.ENDED) {
                // Keep playback continuous so the paused and end screens never appear.
                player.playVideo();
              }
            }

            function scheduleReveal(delay) {
              if (revealTimer) return;
              revealTimer = window.setTimeout(function () {
                player.getIframe().classList.add('revealed');
              }, delay);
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
