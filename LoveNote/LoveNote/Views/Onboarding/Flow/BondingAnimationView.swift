import SwiftUI
import Foundation
import Combine

/// Path B, Screen 5: Bonding animation
/// Two hearts connecting with "Connected!" reveal
struct BondingAnimationView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var leftHeartOffset: CGFloat = -100
    @State private var rightHeartOffset: CGFloat = 100
    @State private var heartsScale: CGFloat = 1.0
    @State private var mergedHeartOpacity: Double = 0
    @State private var sparkleOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.5
    @State private var ringOpacity: Double = 0

    var body: some View {
        OnboardingBackground(showSparkles: false) {
            VStack(spacing: 0) {
                Spacer()

                // Animation container
                ZStack {
                    // Expanding ring pulse
                    Circle()
                        .stroke(Color.loveNotePink.opacity(0.3), lineWidth: 3)
                        .frame(width: 200, height: 200)
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)

                    // Two hearts moving together
                    HStack(spacing: -20) {
                        // Left heart
                        HeartIcon()
                            .offset(x: leftHeartOffset)
                            .opacity(mergedHeartOpacity == 0 ? 1 : 0)

                        // Right heart
                        HeartIcon()
                            .offset(x: rightHeartOffset)
                            .opacity(mergedHeartOpacity == 0 ? 1 : 0)
                    }
                    .scaleEffect(heartsScale)

                    // Merged heart (appears after collision)
                    ZStack {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.loveNotePink)

                        // Sparkle burst
                        ForEach(0..<8, id: \.self) { index in
                            Image(systemName: "sparkle")
                                .font(.system(size: 16))
                                .foregroundColor(.loveNotePink)
                                .offset(sparkleOffset(for: index))
                                .opacity(sparkleOpacity)
                        }
                    }
                    .opacity(mergedHeartOpacity)
                    .scaleEffect(mergedHeartOpacity > 0 ? 1.2 : 0.5)
                }
                .frame(height: 200)

                Spacer()
                    .frame(height: 40)

                // "Connected!" text
                VStack(spacing: 8) {
                    Text("Connected!")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text("You and \(flowManager.partnerNickname.isEmpty ? "your partner" : flowManager.partnerNickname) are now linked")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .opacity(textOpacity)

                Spacer()
                Spacer()
            }
        }
        .onAppear {
            startAnimation()
        }
    }

    // MARK: - Animation

    private func startAnimation() {
        // Phase 1: Hearts move together (0 - 0.8s)
        withAnimation(.easeInOut(duration: 0.8)) {
            leftHeartOffset = 0
            rightHeartOffset = 0
        }

        // Phase 2: Hearts scale up slightly before merge (0.6 - 0.8s)
        withAnimation(.easeIn(duration: 0.2).delay(0.6)) {
            heartsScale = 1.1
        }

        // Phase 3: Hearts merge into one (0.8s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            // Haptic feedback at merge
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()

            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                mergedHeartOpacity = 1
            }
        }

        // Phase 4: Sparkle burst (0.9s)
        withAnimation(.easeOut(duration: 0.4).delay(0.9)) {
            sparkleOpacity = 1
        }

        // Phase 5: Ring pulse (1.0s)
        withAnimation(.easeOut(duration: 0.8).delay(1.0)) {
            ringScale = 2.5
            ringOpacity = 0.6
        }
        withAnimation(.easeOut(duration: 0.5).delay(1.3)) {
            ringOpacity = 0
        }

        // Phase 6: Sparkles fade (1.3s)
        withAnimation(.easeOut(duration: 0.3).delay(1.3)) {
            sparkleOpacity = 0
        }

        // Phase 7: Text appears (1.2s)
        withAnimation(.easeOut(duration: 0.5).delay(1.2)) {
            textOpacity = 1
        }

        // Success haptic
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }

        // Advance to next screen after animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            flowManager.advance()
        }
    }

    private func sparkleOffset(for index: Int) -> CGSize {
        let angle = Double(index) * (360.0 / 8.0) * .pi / 180.0
        let distance: Double = 60
        return CGSize(
            width: Foundation.cos(angle) * distance,
            height: Foundation.sin(angle) * distance
        )
    }
}

// MARK: - Heart Icon

private struct HeartIcon: View {
    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: 50))
            .foregroundColor(.loveNotePink)
    }
}

// MARK: - Preview

#Preview {
    let manager = OnboardingFlowManager()
    manager.partnerNickname = "Alex"

    return BondingAnimationView()
        .environmentObject(manager)
}
