import SwiftUI
import AVKit

struct SentAnimationView: View {
    let onAnimationComplete: () -> Void

    @State private var player: AVPlayer?
    @State private var videoOpacity: Double = 0.0
    @State private var showVideo = false

    var body: some View {
        ZStack {
            // Cloudy pink sky background (same as app)
            Image("CloudBG")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .ignoresSafeArea()

            // Gradient overlay for consistency
            LinearGradient(
                colors: [
                    Color.loveNotePink.opacity(0.3),
                    Color.loveNotePink.opacity(0.1),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Video player
            if showVideo, let player = player {
                VideoPlayerView(player: player)
                    .ignoresSafeArea()
                    .opacity(videoOpacity)
            }
        }
        .onAppear {
            setupAndPlayVideo()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private func setupAndPlayVideo() {
        guard let url = Bundle.main.url(forResource: "LoveBirdSentAnimation", withExtension: "mp4") else {
            print("SentAnimationView: Could not find LoveBirdSentAnimation.mp4 in bundle")
            // If video not found, just complete after a short delay with fade
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                onAnimationComplete()
            }
            return
        }

        let playerItem = AVPlayerItem(url: url)
        let avPlayer = AVPlayer(playerItem: playerItem)
        
        // Mute the video
        avPlayer.volume = 0
        
        self.player = avPlayer
        self.showVideo = true

        // Smooth fade in
        withAnimation(.easeInOut(duration: 0.6)) {
            videoOpacity = 1.0
        }

        // Wait for player to be ready, then play
        playerItem.asset.loadValuesAsynchronously(forKeys: ["playable"]) {
            DispatchQueue.main.async {
                let status = playerItem.asset.statusOfValue(forKey: "playable", error: nil)
                if status == .loaded {
                    print("SentAnimationView: Video ready, playing...")
                    avPlayer.play()
                } else {
                    print("SentAnimationView: Video not playable, status: \(status.rawValue)")
                    // Fallback: try playing anyway after a delay
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        avPlayer.play()
                    }
                }
            }
        }

        // Listen for when video ends
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { _ in
            // Transition immediately to paywall - no fade out to avoid showing CloudBG
            // The screen transition itself provides the visual change
            onAnimationComplete()
        }
    }
}

// MARK: - Video Player UIViewRepresentable (no controls)
struct VideoPlayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> UIView {
        let view = PlayerUIView(player: player)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}

class PlayerUIView: UIView {
    private var playerLayer: AVPlayerLayer

    init(player: AVPlayer) {
        playerLayer = AVPlayerLayer(player: player)
        super.init(frame: .zero)

        playerLayer.videoGravity = .resizeAspectFill
        layer.addSublayer(playerLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.frame = bounds
    }
}
