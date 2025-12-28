import SwiftUI

struct EnvelopeBackground<Content: View>: View {
    let content: Content
    let backgroundColor: Color
    
    init(backgroundColor: Color = Color(hex: "F7F3EC"), @ViewBuilder content: () -> Content) {
        self.backgroundColor = backgroundColor
        self.content = content()
    }
    
    var body: some View {
        ZStack {
            // 1. The Envelope Paper Shape with user-selected background
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(backgroundColor)
                .overlay(
                    // 2. Paper Texture (Subtle Noise/Grain)
                    // Using a high-frequency noise-like gradient stack to simulate texture
                    ZStack {
                        Color.white.opacity(0.2).blendMode(.softLight)
                        
                        // Subtle grain simulation
                        GeometryReader { proxy in
                            Canvas { context, size in
                                // We can't easily draw pixel noise in Canvas without heavy perf cost,
                                // so we'll use the gradient overlay method which is performant and cleaner.
                                // The blend modes below add the "texture" feel.
                            }
                            
                            // Overlay 1: Random noise simulation via pattern (approximated)
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            .white.opacity(0.1),
                                            .clear,
                                            .black.opacity(0.05),
                                            .clear
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .blendMode(.overlay)
                            
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            .clear,
                                            .black.opacity(0.03),
                                            .clear,
                                            .white.opacity(0.05)
                                        ],
                                        startPoint: .bottomLeading,
                                        endPoint: .topTrailing
                                    )
                                )
                                .blendMode(.multiply)
                        }
                    }
                )
                .overlay(
                    // 3. Inner Stroke
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 3) // Soft drop shadow
            
            // 4. Content (Clipped to shape)
            content
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
    }
}

struct EnvelopeBackground_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.gray.opacity(0.1).ignoresSafeArea()
            EnvelopeBackground {
                Color.clear
            }
            .padding(40)
        }
    }
}
