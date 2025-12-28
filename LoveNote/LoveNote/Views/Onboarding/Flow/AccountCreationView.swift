import SwiftUI
import AuthenticationServices

/// Screen 5: Account creation after payment/trial
/// Uses Sign in with Apple as the primary method
struct AccountCreationView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager
    @EnvironmentObject var authService: AuthService

    @State private var contentOpacity: Double = 0
    @State private var isLoading = false

    var body: some View {
        OnboardingBackground(showSparkles: true) {
            VStack(spacing: 0) {
                Spacer()

                // Header
                VStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.badge.checkmark")
                        .font(.system(size: 60))
                        .foregroundColor(.loveNotePink)

                    Text("One tap to save your love space")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)

                    Text("Your account keeps your notes safe and synced")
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
                        Text("Creating your space...")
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
                Text("Your data is encrypted and private. We never share your information.")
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
    AccountCreationView()
        .environmentObject(OnboardingFlowManager())
        .environmentObject(AuthService())
}
