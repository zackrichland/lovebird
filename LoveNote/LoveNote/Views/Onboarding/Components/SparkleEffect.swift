import SwiftUI

/// Reusable sparkle effect component
/// Can be used as an overlay on any view for magical shimmer effects
struct SparkleEffect: View {
    /// Number of sparkles to show
    var sparkleCount: Int = 8

    /// Maximum number of sparkles at once
    var maxSparkles: Int = 12

    /// Interval between new sparkles (seconds)
    var spawnInterval: Double = 0.8

    /// Color of sparkles
    var sparkleColor: Color = .white

    @State private var sparkles: [SparkleParticle] = []
    @State private var timer: Timer?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(sparkles) { sparkle in
                    SparkleParticleView(
                        sparkle: sparkle,
                        color: sparkleColor
                    )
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
        sparkles = (0..<sparkleCount).map { _ in
            SparkleParticle.random(in: size)
        }
    }

    private func startSparkleTimer(in size: CGSize) {
        timer = Timer.scheduledTimer(withTimeInterval: spawnInterval, repeats: true) { _ in
            // Remove old sparkles
            sparkles.removeAll { $0.createdAt.timeIntervalSinceNow < -2 }

            // Add new sparkle
            if sparkles.count < maxSparkles {
                let newSparkle = SparkleParticle.random(in: size)
                withAnimation {
                    sparkles.append(newSparkle)
                }
            }
        }
    }
}

// MARK: - Sparkle Particle Model

struct SparkleParticle: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let delay: Double
    let rotation: Double
    let createdAt = Date()

    static func random(in size: CGSize) -> SparkleParticle {
        SparkleParticle(
            x: CGFloat.random(in: 20...(size.width - 20)),
            y: CGFloat.random(in: 60...(size.height - 100)),
            size: CGFloat.random(in: 6...14),
            delay: Double.random(in: 0...0.5),
            rotation: Double.random(in: 0...360)
        )
    }
}

// MARK: - Sparkle Particle View

struct SparkleParticleView: View {
    let sparkle: SparkleParticle
    var color: Color = .white

    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.3
    @State private var rotation: Double = 0

    var body: some View {
        Image(systemName: "sparkle")
            .font(.system(size: sparkle.size))
            .foregroundColor(color.opacity(0.8))
            .scaleEffect(scale)
            .opacity(opacity)
            .rotationEffect(.degrees(rotation))
            .position(x: sparkle.x, y: sparkle.y)
            .onAppear {
                rotation = sparkle.rotation

                // Fade in and scale up
                withAnimation(.easeOut(duration: 0.4).delay(sparkle.delay)) {
                    opacity = 1
                    scale = 1
                }

                // Subtle rotation
                withAnimation(.linear(duration: 2.0).delay(sparkle.delay)) {
                    rotation = sparkle.rotation + 45
                }

                // Fade out and scale down
                withAnimation(.easeIn(duration: 0.6).delay(sparkle.delay + 1.2)) {
                    opacity = 0
                    scale = 0.3
                }
            }
    }
}

// MARK: - Burst Effect

/// Creates a burst of sparkles from a center point
struct SparkleBurst: View {
    var center: CGPoint
    var particleCount: Int = 8
    var burstRadius: CGFloat = 80
    var color: Color = .loveNotePink

    @State private var isAnimating = false

    var body: some View {
        ZStack {
            ForEach(0..<particleCount, id: \.self) { index in
                let angle = Double(index) * (360.0 / Double(particleCount)) * .pi / 180.0
                let offset = CGSize(
                    width: isAnimating ? cos(angle) * burstRadius : 0,
                    height: isAnimating ? sin(angle) * burstRadius : 0
                )

                Image(systemName: "sparkle")
                    .font(.system(size: 12))
                    .foregroundColor(color)
                    .offset(offset)
                    .opacity(isAnimating ? 0 : 1)
                    .scaleEffect(isAnimating ? 0.3 : 1)
            }
        }
        .position(center)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                isAnimating = true
            }
        }
    }
}

// MARK: - Shimmer Effect

/// Creates a subtle shimmer/glow effect
struct ShimmerEffect: View {
    var color: Color = .white

    @State private var phase: CGFloat = 0

    var body: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                color.opacity(0),
                color.opacity(0.3),
                color.opacity(0)
            ]),
            startPoint: .init(x: phase - 0.5, y: 0),
            endPoint: .init(x: phase + 0.5, y: 0)
        )
        .onAppear {
            withAnimation(.linear(duration: 2.0).repeatForever(autoreverses: false)) {
                phase = 1.5
            }
        }
    }
}

// MARK: - Previews

#Preview("Sparkle Effect") {
    ZStack {
        Color.loveNotePink.opacity(0.3)
            .ignoresSafeArea()

        SparkleEffect()
    }
}

#Preview("Sparkle Burst") {
    ZStack {
        Color.white.ignoresSafeArea()

        SparkleBurst(center: CGPoint(x: 200, y: 400))
    }
}

#Preview("Pink Sparkles") {
    ZStack {
        Color.white.ignoresSafeArea()

        SparkleEffect(
            sparkleColor: .loveNotePink
        )
    }
}
