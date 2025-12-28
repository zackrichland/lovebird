import SwiftUI
import AVKit

/// Screen 7: Send animation (MP4 pigeon video)
/// Auto-advances when video completes
struct SendAnimationView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var contentOpacity: Double = 0
    @State private var showFallbackAnimation = false
    @State private var player: AVPlayer?

    var body: some View {
        ZStack {
            // Background
            Color.loveNoteBackground
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                // Video player or fallback animation
                if let player = player {
                    VideoPlayer(player: player)
                        .frame(width: 300, height: 300)
                        .cornerRadius(20)
                        .onAppear {
                            player.play()
                        }
                } else {
                    // Fallback animation if video not available
                    FallbackSendAnimation()
                }

                // Text
                VStack(spacing: 8) {
                    Text("Sending your love note...")
                        .font(.title3)
                        .fontWeight(.semibold)

                    if !flowManager.partnerNickname.isEmpty {
                        Text("to \(flowManager.partnerNickname)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
            setupVideo()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private func setupVideo() {
        // Try to load the pigeon video
        if let videoURL = Bundle.main.url(forResource: "pigeon", withExtension: "mp4") {
            player = AVPlayer(url: videoURL)
            player?.actionAtItemEnd = .none

            // Observe video end to auto-advance
            NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: player?.currentItem,
                queue: .main
            ) { _ in
                advanceAfterDelay()
            }
        } else {
            // No video file, use fallback and auto-advance after delay
            showFallbackAnimation = true
            advanceAfterDelay()
        }
    }

    private func advanceAfterDelay() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            flowManager.advance()
        }
    }
}

// MARK: - Fallback Animation

/// SwiftUI animation fallback when MP4 is not available
struct FallbackSendAnimation: View {
    @State private var envelopeOffset: CGFloat = 0
    @State private var envelopeScale: CGFloat = 1
    @State private var envelopeRotation: Double = 0
    @State private var showSparkles = false

    var body: some View {
        ZStack {
            // Sparkles
            if showSparkles {
                ForEach(0..<8) { index in
                    Image(systemName: "sparkle")
                        .font(.system(size: 20))
                        .foregroundColor(.loveNotePink.opacity(0.8))
                        .offset(
                            x: CGFloat.random(in: -100...100),
                            y: CGFloat.random(in: -100...100)
                        )
                        .opacity(showSparkles ? 1 : 0)
                        .animation(
                            .easeOut(duration: 0.8)
                                .delay(Double(index) * 0.1),
                            value: showSparkles
                        )
                }
            }

            // Flying envelope
            ZStack {
                // Envelope
                Image(systemName: "envelope.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.loveNotePink)

                // Heart on envelope
                Image(systemName: "heart.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.white)
                    .offset(y: -5)
            }
            .scaleEffect(envelopeScale)
            .offset(y: envelopeOffset)
            .rotationEffect(.degrees(envelopeRotation))
        }
        .frame(width: 300, height: 300)
        .onAppear {
            startAnimation()
        }
    }

    private func startAnimation() {
        // Float up animation
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
            envelopeOffset = -30
        }

        // Gentle rotation
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
            envelopeRotation = 5
        }

        // Show sparkles
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            showSparkles = true
        }
    }
}

// MARK: - Preview

#Preview {
    SendAnimationView()
        .environmentObject(OnboardingFlowManager())
}
