import SwiftUI

/// Reusable background component for all onboarding screens
/// Uses the CloudBG asset with optional sparkle overlay
struct OnboardingBackground<Content: View>: View {
    let showSparkles: Bool
    let content: Content

    init(showSparkles: Bool = false, @ViewBuilder content: () -> Content) {
        self.showSparkles = showSparkles
        self.content = content()
    }

    var body: some View {
        ZStack {
            // CloudBG background
            Image("CloudBG")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .ignoresSafeArea()

            // Optional sparkle overlay
            if showSparkles {
                SparkleOverlay()
            }

            // Content
            content
        }
    }
}

/// Simple sparkle overlay effect
struct SparkleOverlay: View {
    @State private var sparkles: [Sparkle] = []
    @State private var timer: Timer?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(sparkles) { sparkle in
                    SparkleView(sparkle: sparkle)
                }
            }
            .onAppear {
                generateInitialSparkles(in: geometry.size)
                startSparkleTimer(in: geometry.size)
            }
            .onDisappear {
                timer?.invalidate()
            }
        }
        .allowsHitTesting(false)
    }

    private func generateInitialSparkles(in size: CGSize) {
        sparkles = (0..<8).map { _ in
            Sparkle.random(in: size)
        }
    }

    private func startSparkleTimer(in size: CGSize) {
        timer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { _ in
            // Remove old sparkles
            sparkles.removeAll { $0.createdAt.timeIntervalSinceNow < -2 }

            // Add new sparkle
            if sparkles.count < 12 {
                let newSparkle = Sparkle.random(in: size)
                withAnimation {
                    sparkles.append(newSparkle)
                }
            }
        }
    }
}

struct Sparkle: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let delay: Double
    let createdAt = Date()

    static func random(in size: CGSize) -> Sparkle {
        Sparkle(
            x: CGFloat.random(in: 20...(size.width - 20)),
            y: CGFloat.random(in: 60...(size.height - 100)),
            size: CGFloat.random(in: 4...10),
            delay: Double.random(in: 0...0.5)
        )
    }
}

struct SparkleView: View {
    let sparkle: Sparkle
    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.5

    var body: some View {
        Image(systemName: "sparkle")
            .font(.system(size: sparkle.size))
            .foregroundColor(.white.opacity(0.8))
            .scaleEffect(scale)
            .opacity(opacity)
            .position(x: sparkle.x, y: sparkle.y)
            .onAppear {
                withAnimation(.easeOut(duration: 0.4).delay(sparkle.delay)) {
                    opacity = 1
                    scale = 1
                }
                withAnimation(.easeIn(duration: 0.6).delay(sparkle.delay + 1.2)) {
                    opacity = 0
                    scale = 0.3
                }
            }
    }
}

// MARK: - Preview

#Preview {
    OnboardingBackground(showSparkles: true) {
        VStack {
            Text("Welcome to Lovebird")
                .font(.largeTitle)
                .fontWeight(.bold)
        }
    }
}
