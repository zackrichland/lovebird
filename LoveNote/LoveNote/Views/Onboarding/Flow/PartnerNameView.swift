import SwiftUI

/// Path B, Screen 4: Partner enters their display name
/// "What should your partner call you?"
struct PartnerNameView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var displayName: String = ""
    @State private var contentOpacity: Double = 0
    @FocusState private var isNameFocused: Bool

    // Suggested names/nicknames
    private let suggestions = ["Babe", "Love", "Honey", "Sweetie", "Darling", "My Love"]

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

                // Header
                VStack(spacing: 12) {
                    Text("What should your partner call you?")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)

                    Text("This is how you'll appear in their app")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.bottom, 32)

                // Name input
                VStack(spacing: 16) {
                    TextField("Your nickname", text: $displayName)
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 16)
                        .padding(.horizontal, 24)
                        .background(Color.white)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(
                                    isNameFocused ? Color.loveNotePink : Color.secondary.opacity(0.2),
                                    lineWidth: isNameFocused ? 2 : 1
                                )
                        )
                        .focused($isNameFocused)
                        .submitLabel(.done)
                        .onSubmit {
                            if !displayName.isEmpty {
                                continueToNextScreen()
                            }
                        }
                        .padding(.horizontal, 40)

                    // Suggestions
                    VStack(spacing: 8) {
                        Text("Or pick a suggestion")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 10) {
                            ForEach(suggestions, id: \.self) { suggestion in
                                Button {
                                    displayName = suggestion
                                    isNameFocused = false
                                } label: {
                                    Text(suggestion)
                                        .font(.subheadline)
                                        .foregroundColor(displayName == suggestion ? .white : .primary)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(
                                            displayName == suggestion
                                                ? Color.loveNotePink
                                                : Color.white
                                        )
                                        .cornerRadius(20)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20)
                                                .strokeBorder(
                                                    displayName == suggestion
                                                        ? Color.clear
                                                        : Color.secondary.opacity(0.2),
                                                    lineWidth: 1
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 40)
                    }
                }

                Spacer()

                // Continue button
                Button {
                    continueToNextScreen()
                } label: {
                    Text("Continue")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            displayName.isEmpty
                                ? Color.secondary.opacity(0.35)
                                : Color.loveNotePink
                        )
                        .cornerRadius(16)
                }
                .disabled(displayName.isEmpty)
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
            // Focus the text field after a short delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isNameFocused = true
            }
        }
        .onTapGesture {
            isNameFocused = false
        }
    }

    private func continueToNextScreen() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        flowManager.myDisplayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        flowManager.advance()
    }
}

// MARK: - Preview

#Preview {
    PartnerNameView()
        .environmentObject(OnboardingFlowManager())
}
