import SwiftUI
import Combine

/// Screen 9: Combined - Note waiting + Daily ritual toggle
/// Shows the doodle clearly and offers daily nudge opt-in
struct NoteWaitingAndRitualView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var contentOpacity: Double = 0
    @State private var dailyNudgeEnabled = true
    @State private var waitingDots = ""

    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        OnboardingBackground(showSparkles: true) {
            VStack(spacing: 0) {
                Spacer()

                // Doodle preview (clear, not blurred)
                if let imageData = flowManager.doodleImageData,
                   let uiImage = UIImage(data: imageData) {
                    VStack(spacing: 16) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: 200, maxHeight: 200)
                            .cornerRadius(20)
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)

                        // Waiting message
                        VStack(spacing: 4) {
                            Text("Your note is waiting for \(flowManager.partnerNickname.isEmpty ? "them" : flowManager.partnerNickname)")
                                .font(.headline)

                            HStack(spacing: 0) {
                                Text("We'll deliver it when they join")
                                Text(waitingDots)
                                    .frame(width: 20, alignment: .leading)
                            }
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        }
                    }
                }

                Spacer()
                    .frame(height: 40)

                // Daily nudge toggle
                FrostedGlassCard {
                    VStack(spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Daily love nudge")
                                    .font(.headline)

                                Text("Get a reminder to send something sweet")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Toggle("", isOn: $dailyNudgeEnabled)
                                .labelsHidden()
                                .tint(.loveNotePink)
                        }

                        // Preview notification
                        if dailyNudgeEnabled {
                            HStack(spacing: 12) {
                                Image(systemName: "bell.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.loveNotePink)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Lovebird")
                                        .font(.caption.weight(.semibold))
                                    Text("Time to send a little love!")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                Text("9:00 AM")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .padding(12)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                            .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        }
                    }
                }
                .padding(.horizontal, 24)
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: dailyNudgeEnabled)

                Spacer()

                // Finish button
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    finishOnboarding()
                } label: {
                    Text("Go to Lovebird")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color.loveNotePink)
                        .cornerRadius(16)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
        }
        .onReceive(timer) { _ in
            // Animate waiting dots
            if waitingDots.count >= 3 {
                waitingDots = ""
            } else {
                waitingDots += "."
            }
        }
    }

    private func finishOnboarding() {
        flowManager.dailyNudgeEnabled = dailyNudgeEnabled
        flowManager.advance()
    }
}

// MARK: - Preview

#Preview {
    let manager = OnboardingFlowManager()
    manager.partnerNickname = "Babe"

    // Create mock doodle
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200))
    let image = renderer.image { ctx in
        UIColor.systemPink.withAlphaComponent(0.3).setFill()
        ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
        // Draw a heart
        let heartPath = UIBezierPath()
        heartPath.move(to: CGPoint(x: 100, y: 180))
        heartPath.addCurve(to: CGPoint(x: 100, y: 50), controlPoint1: CGPoint(x: 20, y: 140), controlPoint2: CGPoint(x: 20, y: 50))
        heartPath.addCurve(to: CGPoint(x: 100, y: 100), controlPoint1: CGPoint(x: 100, y: 30), controlPoint2: CGPoint(x: 100, y: 80))
        heartPath.addCurve(to: CGPoint(x: 100, y: 50), controlPoint1: CGPoint(x: 100, y: 80), controlPoint2: CGPoint(x: 100, y: 30))
        heartPath.addCurve(to: CGPoint(x: 100, y: 180), controlPoint1: CGPoint(x: 180, y: 50), controlPoint2: CGPoint(x: 180, y: 140))
        UIColor.systemPink.setFill()
        heartPath.fill()
    }
    manager.doodleImageData = image.pngData()

    return NoteWaitingAndRitualView()
        .environmentObject(manager)
}
