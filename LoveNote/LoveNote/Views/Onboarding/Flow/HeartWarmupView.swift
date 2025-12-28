import SwiftUI

/// Screen 2: Heart warmup interaction (THE HOOK)
/// Simple free-draw canvas where users can draw a tiny heart
/// No image saved, no state persisted - purely emotional priming
struct HeartWarmupView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var lines: [[CGPoint]] = []
    @State private var currentLine: [CGPoint] = []
    @State private var contentOpacity: Double = 0
    @State private var showContinue = false

    var body: some View {
        OnboardingBackground(showSparkles: true) {
            VStack(spacing: 0) {
                // Back button
                HStack {
                    Button {
                        flowManager.goBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)

                Spacer()

                // Prompt
                VStack(spacing: 8) {
                    Text("Let's make sure your finger has ink")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)

                    Text("Draw a small heart")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)

                // Drawing canvas with glow effect
                ZStack {
                    // Canvas background
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color.white.opacity(0.4))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24)
                                .strokeBorder(Color.white.opacity(0.6), lineWidth: 2)
                        )

                    // Glow layer (drawn first, behind the main strokes)
                    Canvas { context, size in
                        for line in lines {
                            drawGlowLine(context: context, points: line)
                        }
                        drawGlowLine(context: context, points: currentLine)
                    }
                    .blur(radius: 8)
                    .clipShape(RoundedRectangle(cornerRadius: 24))

                    // Main drawing surface
                    Canvas { context, size in
                        for line in lines {
                            drawLine(context: context, points: line)
                        }
                        drawLine(context: context, points: currentLine)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                }
                .frame(width: 280, height: 280)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            currentLine.append(value.location)

                            // Light haptic on first touch
                            if currentLine.count == 1 {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                            }
                        }
                        .onEnded { _ in
                            if !currentLine.isEmpty {
                                lines.append(currentLine)
                                currentLine = []

                                // Show continue button after first stroke
                                if !showContinue {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                        showContinue = true
                                    }
                                    // Success haptic
                                    let generator = UINotificationFeedbackGenerator()
                                    generator.notificationOccurred(.success)
                                }
                            }
                        }
                )
                .shadow(color: Color.loveNotePink.opacity(0.3), radius: 20, x: 0, y: 0)

                Spacer()

                // Continue button (appears after first stroke)
                if showContinue {
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        flowManager.advance()
                    } label: {
                        Text("Continue")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(Color.loveNotePink)
                            .cornerRadius(16)
                    }
                    .padding(.horizontal, 40)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                Spacer()
                    .frame(height: 60)
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
        }
    }

    // MARK: - Drawing

    private func drawLine(context: GraphicsContext, points: [CGPoint]) {
        guard points.count > 1 else { return }

        var path = Path()
        path.move(to: points[0])

        // Use smooth curve through points for nicer lines
        if points.count > 2 {
            for i in 1..<points.count {
                let mid = CGPoint(
                    x: (points[i - 1].x + points[i].x) / 2,
                    y: (points[i - 1].y + points[i].y) / 2
                )
                path.addQuadCurve(to: mid, control: points[i - 1])
            }
            path.addLine(to: points.last!)
        } else {
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
        }

        context.stroke(
            path,
            with: .color(.loveNotePink),
            style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawGlowLine(context: GraphicsContext, points: [CGPoint]) {
        guard points.count > 1 else { return }

        var path = Path()
        path.move(to: points[0])

        if points.count > 2 {
            for i in 1..<points.count {
                let mid = CGPoint(
                    x: (points[i - 1].x + points[i].x) / 2,
                    y: (points[i - 1].y + points[i].y) / 2
                )
                path.addQuadCurve(to: mid, control: points[i - 1])
            }
            path.addLine(to: points.last!)
        } else {
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
        }

        // Thicker, more transparent stroke for glow effect
        context.stroke(
            path,
            with: .color(Color.loveNotePink.opacity(0.6)),
            style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round)
        )
    }
}

// MARK: - Preview

#Preview {
    HeartWarmupView()
        .environmentObject(OnboardingFlowManager())
}
