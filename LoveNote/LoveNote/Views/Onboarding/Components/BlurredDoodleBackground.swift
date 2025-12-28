import SwiftUI

/// Blurred doodle background for paywall and invite screens
/// Creates a frosted glass effect with the user's doodle visible but blurred
struct BlurredDoodleBackground: View {
    let imageData: Data?

    var body: some View {
        ZStack {
            // Base gradient background
            LinearGradient(
                colors: [
                    Color.loveNoteBackground,
                    Color.loveNoteBackground.opacity(0.95)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Blurred doodle if available
            if let imageData = imageData,
               let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: 300, maxHeight: 300)
                    .blur(radius: 15)
                    .opacity(0.6)
                    .offset(y: -50)
            }

            // Frosted overlay
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.5)
        }
        .ignoresSafeArea()
    }
}

/// Frosted glass card container for content overlays
struct FrostedGlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(24)
            .background(.ultraThinMaterial)
            .background(Color.white.opacity(0.7))
            .cornerRadius(28)
            .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
    }
}

// MARK: - Preview

#Preview("Blurred Background") {
    BlurredDoodleBackground(imageData: nil)
}

#Preview("Frosted Card") {
    ZStack {
        Color.loveNoteBackground.ignoresSafeArea()

        FrostedGlassCard {
            VStack(spacing: 16) {
                Text("Send your love note")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Start your free trial to deliver unlimited notes")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: 300)
        }
    }
}
