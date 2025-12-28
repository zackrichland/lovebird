import SwiftUI

/// Screen 6: Partner personalization
/// "Who are you sending love notes to?"
struct PartnerPersonalizeView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var nickname = ""
    @State private var selectedEmoji = ""
    @State private var contentOpacity: Double = 0
    @FocusState private var isNameFocused: Bool

    private let emojiOptions = ["", "", "", "", "", "", "", ""]

    var body: some View {
        OnboardingBackground(showSparkles: true) {
            VStack(spacing: 0) {
                Spacer()

                // Header
                VStack(spacing: 8) {
                    Text("Who are you sending love notes to?")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)

                    Text("Give them a special name")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 32)

                // Name input
                TextField("Their nickname", text: $nickname)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .cornerRadius(16)
                    .padding(.horizontal, 40)
                    .focused($isNameFocused)

                // Emoji picker
                VStack(spacing: 12) {
                    Text("Pick an avatar (optional)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.top, 24)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                        ForEach(emojiOptions, id: \.self) { emoji in
                            EmojiButton(
                                emoji: emoji,
                                isSelected: selectedEmoji == emoji
                            ) {
                                let generator = UISelectionFeedbackGenerator()
                                generator.selectionChanged()
                                selectedEmoji = selectedEmoji == emoji ? "" : emoji
                            }
                        }
                    }
                    .padding(.horizontal, 60)
                }

                Spacer()

                // Continue button
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    saveAndContinue()
                } label: {
                    Text("Continue")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            nickname.isEmpty
                                ? Color.secondary.opacity(0.35)
                                : Color.loveNotePink
                        )
                        .cornerRadius(16)
                }
                .disabled(nickname.isEmpty)
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
            // Focus name field after a short delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isNameFocused = true
            }
        }
        .onTapGesture {
            isNameFocused = false
        }
    }

    private func saveAndContinue() {
        flowManager.partnerNickname = nickname
        flowManager.partnerAvatarEmoji = selectedEmoji
        flowManager.advance()
    }
}

// MARK: - Emoji Button

struct EmojiButton: View {
    let emoji: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(emoji)
                .font(.system(size: 32))
                .frame(width: 56, height: 56)
                .background(
                    Circle()
                        .fill(isSelected ? Color.loveNotePink.opacity(0.2) : Color.white)
                )
                .overlay(
                    Circle()
                        .strokeBorder(
                            isSelected ? Color.loveNotePink : Color.secondary.opacity(0.2),
                            lineWidth: isSelected ? 2 : 1
                        )
                )
                .scaleEffect(isSelected ? 1.1 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
        }
    }
}

// MARK: - Preview

#Preview {
    PartnerPersonalizeView()
        .environmentObject(OnboardingFlowManager())
}
