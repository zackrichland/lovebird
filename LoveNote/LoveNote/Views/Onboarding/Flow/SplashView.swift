import SwiftUI

/// Screen 0: Soft fade-in splash with CloudBG and sparkles
struct SplashView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var logoOpacity: Double = 0
    @State private var logoScale: CGFloat = 0.8
    @State private var showSparkles = false

    var body: some View {
        OnboardingBackground(showSparkles: showSparkles) {
            VStack(spacing: 16) {
                Spacer()

                // Logo
                Image("LovebirdFont")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 64)
                    .opacity(logoOpacity)
                    .scaleEffect(logoScale)

                Spacer()
            }
        }
        .onAppear {
            startAnimations()
        }
    }

    private func startAnimations() {
        // Fade in logo
        withAnimation(.easeOut(duration: 1.0)) {
            logoOpacity = 1
            logoScale = 1
        }

        // Show sparkles after a brief delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            showSparkles = true
        }

        // Auto-advance to welcome after 2.5 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            flowManager.advance()
        }
    }
}

// MARK: - Preview

#Preview {
    SplashView()
        .environmentObject(OnboardingFlowManager())
}
