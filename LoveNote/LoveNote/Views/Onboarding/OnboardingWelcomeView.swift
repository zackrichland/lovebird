import SwiftUI

struct OnboardingWelcomeView: View {
    @ObservedObject var viewModel: OnboardingViewModel
    
    // Animation states
    @State private var logoAppeared = false
    @State private var heartsAppeared = false
    @State private var cardsAppeared = false
    @State private var skipAppeared = false
    @State private var heartFloat = false
    
    var body: some View {
        ZStack {
            // Background
            Image("CloudBG")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                    .frame(minHeight: 40, maxHeight: 80)
                
                // Logo with float animation
                Image("LovebirdFont")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 72)
                    .opacity(logoAppeared ? 1 : 0)
                    .offset(y: logoAppeared ? 0 : -20)
                
                Spacer()
                    .frame(height: 24)
                
                // Floating hearts illustration
                heartsIllustration
                    .opacity(heartsAppeared ? 1 : 0)
                    .scaleEffect(heartsAppeared ? 1 : 0.8)
                
                Spacer()
                    .frame(height: 16)
                
                // Tagline
                Text("One more step to connect")
                    .font(.title3)
                    .fontWeight(.medium)
                    .foregroundColor(.primary.opacity(0.8))
                    .opacity(heartsAppeared ? 1 : 0)
                
                Spacer()
                    .frame(minHeight: 32, maxHeight: 56)
                
                // Choice cards
                VStack(spacing: 14) {
                    // Card 1: I have a code
                    ChoiceCard(
                        icon: "envelope.open.fill",
                        title: "I have an invite code",
                        subtitle: "Join your partner",
                        tint: .loveNotePink
                    ) {
                        viewModel.selectHasCode()
                    }
                    .opacity(cardsAppeared ? 1 : 0)
                    .offset(x: cardsAppeared ? 0 : -30)
                    
                    // Card 2: Invite my partner
                    ChoiceCard(
                        icon: "paperplane.fill",
                        title: "I'm inviting my partner",
                        subtitle: "Get your code to share",
                        tint: Color(hex: "9B7FE6") // Soft purple
                    ) {
                        viewModel.selectInvitePartner()
                    }
                    .opacity(cardsAppeared ? 1 : 0)
                    .offset(x: cardsAppeared ? 0 : -30)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1), value: cardsAppeared)
                }
                .padding(.horizontal, 32)
                
                Spacer()
                    .frame(minHeight: 40, maxHeight: 80)
                
                // Skip option
                Button {
                    viewModel.skipOnboarding()
                } label: {
                    Text("I'll do this later")
                        .font(.subheadline)
                        .foregroundColor(.secondary.opacity(0.7))
                }
                .opacity(skipAppeared ? 1 : 0)
                
                Spacer()
                    .frame(height: 40)
            }
        }
        .onAppear {
            animateEntrance()
        }
    }
    
    // MARK: - Hearts Illustration
    
    private var heartsIllustration: some View {
        ZStack {
            // Left heart
            Image(systemName: "heart.fill")
                .font(.system(size: 44))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.loveNotePink, Color.loveNotePink.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .offset(x: -24, y: heartFloat ? -4 : 4)
                .shadow(color: .loveNotePink.opacity(0.3), radius: 8, x: 0, y: 4)
            
            // Right heart
            Image(systemName: "heart.fill")
                .font(.system(size: 44))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: "9B7FE6"), Color(hex: "9B7FE6").opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .offset(x: 24, y: heartFloat ? 4 : -4)
                .shadow(color: Color(hex: "9B7FE6").opacity(0.3), radius: 8, x: 0, y: 4)
            
            // Connection sparkle
            Image(systemName: "sparkle")
                .font(.system(size: 20))
                .foregroundColor(.yellow.opacity(0.8))
                .offset(y: -20)
                .opacity(heartFloat ? 1 : 0.5)
                .scaleEffect(heartFloat ? 1.1 : 0.9)
        }
        .frame(height: 80)
        .animation(
            .easeInOut(duration: 2.0).repeatForever(autoreverses: true),
            value: heartFloat
        )
    }
    
    // MARK: - Animations
    
    private func animateEntrance() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            logoAppeared = true
        }
        
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.15)) {
            heartsAppeared = true
        }
        
        // Start floating animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            heartFloat = true
        }
        
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.3)) {
            cardsAppeared = true
        }
        
        withAnimation(.easeOut(duration: 0.4).delay(0.6)) {
            skipAppeared = true
        }
    }
}

// MARK: - Choice Card Component

struct ChoiceCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Icon circle
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.15))
                        .frame(width: 52, height: 52)
                    
                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(tint)
                }
                
                // Text
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Arrow
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.secondary.opacity(0.5))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.white.opacity(0.5))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(tint.opacity(isPressed ? 0.5 : 0.2), lineWidth: 1.5)
            )
            .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
            .scaleEffect(isPressed ? 0.98 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .onLongPressGesture(minimumDuration: .infinity, pressing: { pressing in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                isPressed = pressing
            }
        }, perform: {})
    }
}

#Preview {
    OnboardingWelcomeView(
        viewModel: OnboardingViewModel(
            repository: MockLoveNoteRepository(),
            authService: AuthService(),
            userId: UUID()
        )
    )
}


