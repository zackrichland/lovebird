import SwiftUI
import AuthenticationServices

/// Path B, Screen 3: Account creation for invited partner
/// Sign in with Apple - streamlined messaging since they're joining someone
struct PartnerAccountCreationView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager
    @EnvironmentObject var authService: AuthService

    @State private var contentOpacity: Double = 0
    @State private var isLoading = false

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
                    // Heart with link icon
                    ZStack {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.loveNotePink.opacity(0.3))

                        Image(systemName: "link")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.loveNotePink)
                    }

                    Text("Join your partner")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)

                    Text("Create your account to connect and start receiving love notes")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .padding(.bottom, 40)

                // Sign in with Apple
                SignInWithAppleButton(.signUp) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    handleAppleSignIn(result: result)
                }
                .signInWithAppleButtonStyle(.black)
                .frame(height: 56)
                .cornerRadius(16)
                .padding(.horizontal, 40)
                .disabled(isLoading)

                // Loading indicator
                if isLoading {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Connecting you...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)
                }

                // Error message
                if let error = authService.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .padding(.top, 16)
                }

                Spacer()
                Spacer()

                // Privacy note
                Text("Your love notes are encrypted and private.")
                    .font(.caption)
                    .foregroundColor(.secondary.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.bottom, 40)
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
        }
    }

    // MARK: - Apple Sign In

    private func handleAppleSignIn(result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                isLoading = true
                Task {
                    await authService.signInWithApple(credential: credential)
                    isLoading = false

                    // If successful, save user ID and advance
                    if let userId = authService.state.userId {
                        flowManager.userId = userId
                        flowManager.advance()
                    }
                }
            }
        case .failure(let error):
            authService.errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Preview

#Preview {
    PartnerAccountCreationView()
        .environmentObject(OnboardingFlowManager())
        .environmentObject(AuthService())
}
