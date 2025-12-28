import SwiftUI

struct OnboardingShareCodeView: View {
    @ObservedObject var viewModel: OnboardingViewModel
    
    // Animation states
    @State private var contentAppeared = false
    @State private var codeAppeared = false
    @State private var shimmerOffset: CGFloat = -200
    @State private var waitingPulse = false
    
    var body: some View {
        ZStack {
            // Background
            Image("CloudBG")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                    .frame(minHeight: 100, maxHeight: 140)
                
                // Icon
                ZStack {
                    Circle()
                        .fill(Color(hex: "9B7FE6").opacity(0.1))
                        .frame(width: 100, height: 100)
                    
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 40))
                        .foregroundColor(Color(hex: "9B7FE6"))
                }
                .opacity(contentAppeared ? 1 : 0)
                .scaleEffect(contentAppeared ? 1 : 0.8)
                
                Spacer()
                    .frame(height: 28)
                
                // Title
                VStack(spacing: 8) {
                    Text("Share this code")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text("Send it to your partner so they can join you")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .opacity(contentAppeared ? 1 : 0)
                .padding(.horizontal, 40)
                
                Spacer()
                    .frame(height: 36)
                
                // Code display card
                codeCard
                    .opacity(codeAppeared ? 1 : 0)
                    .offset(y: codeAppeared ? 0 : 20)
                
                Spacer()
                    .frame(height: 24)
                
                // Action buttons
                actionButtons
                    .opacity(codeAppeared ? 1 : 0)
                
                Spacer()
                    .frame(height: 20)
                
                // Waiting indicator
                waitingIndicator
                    .opacity(codeAppeared ? 1 : 0)
                
                Spacer()
                    .frame(minHeight: 40, maxHeight: 80)
                
                // Continue button
                continueButton
                    .opacity(codeAppeared ? 1 : 0)
                
                Spacer()
                    .frame(height: 40)
            }
            
            // Back button overlay - properly positioned at top
            VStack {
                HStack {
                    Button {
                        viewModel.goBack()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Back")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        .foregroundColor(.primary.opacity(0.8))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(.ultraThinMaterial)
                        )
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                
                Spacer()
            }
        }
        .onAppear {
            animateEntrance()
        }
    }
    
    // MARK: - Code Card
    
    private var codeCard: some View {
        VStack(spacing: 8) {
            Text("YOUR INVITE CODE")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
                .tracking(1.2)
            
            if viewModel.isLoadingCode {
                ProgressView()
                    .frame(height: 44)
            } else {
                // Code with shimmer effect
                ZStack {
                    Text(viewModel.inviteCode ?? "------")
                        .font(.system(size: 36, weight: .bold, design: .monospaced))
                        .foregroundColor(.primary)
                        .tracking(4)
                    
                    // Shimmer overlay
                    if viewModel.inviteCode != nil {
                        LinearGradient(
                            colors: [
                                .clear,
                                .white.opacity(0.4),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: 80)
                        .offset(x: shimmerOffset)
                        .mask(
                            Text(viewModel.inviteCode ?? "------")
                                .font(.system(size: 36, weight: .bold, design: .monospaced))
                                .tracking(4)
                        )
                    }
                }
            }
        }
        .padding(.vertical, 28)
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color.white.opacity(0.6))
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(
                    LinearGradient(
                        colors: [Color(hex: "9B7FE6").opacity(0.4), Color.loveNotePink.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        )
        .shadow(color: .black.opacity(0.05), radius: 16, x: 0, y: 8)
        .padding(.horizontal, 40)
    }
    
    // MARK: - Action Buttons
    
    private var actionButtons: some View {
        HStack(spacing: 12) {
            // Copy button
            Button {
                viewModel.copyCode()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: viewModel.codeCopied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 14))
                        .contentTransition(.symbolEffect(.replace))
                    Text(viewModel.codeCopied ? "Copied!" : "Copy")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(viewModel.codeCopied ? .white : .primary)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(viewModel.codeCopied ? Color.green : Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(viewModel.codeCopied ? Color.clear : Color.secondary.opacity(0.2), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
            }
            .disabled(viewModel.inviteCode == nil)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: viewModel.codeCopied)
            
            // Share button
            if viewModel.inviteCode != nil {
                ShareLink(item: viewModel.shareMessage) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 14))
                        Text("Share")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(hex: "9B7FE6"))
                    )
                    .shadow(color: Color(hex: "9B7FE6").opacity(0.3), radius: 8, x: 0, y: 4)
                }
            }
        }
        .padding(.horizontal, 40)
    }
    
    // MARK: - Waiting Indicator
    
    private var waitingIndicator: some View {
        HStack(spacing: 10) {
            // Animated dots
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Color.loveNotePink.opacity(0.6))
                        .frame(width: 6, height: 6)
                        .scaleEffect(waitingPulse ? 1.2 : 0.8)
                        .animation(
                            .easeInOut(duration: 0.6)
                                .repeatForever(autoreverses: true)
                                .delay(Double(index) * 0.15),
                            value: waitingPulse
                        )
                }
            }
            
            Text("Waiting for your partner to join...")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 20)
        .background(
            Capsule()
                .fill(Color.loveNotePink.opacity(0.08))
        )
    }
    
    // MARK: - Continue Button
    
    private var continueButton: some View {
        Button {
            viewModel.continueToHome()
        } label: {
            HStack(spacing: 8) {
                Text("Go to LoveNote")
                    .fontWeight(.semibold)
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.loveNotePink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.loveNotePink.opacity(0.1))
            )
        }
        .padding(.horizontal, 40)
    }
    
    // MARK: - Animations
    
    private func animateEntrance() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
            contentAppeared = true
        }
        
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.25)) {
            codeAppeared = true
        }
        
        // Start waiting pulse
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            waitingPulse = true
        }
        
        // Start shimmer animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            startShimmerAnimation()
        }
    }
    
    private func startShimmerAnimation() {
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: false)) {
            shimmerOffset = 200
        }
    }
}

#Preview {
    OnboardingShareCodeView(
        viewModel: OnboardingViewModel(
            repository: MockLoveNoteRepository(),
            authService: AuthService(),
            userId: UUID()
        )
    )
}

