import SwiftUI

/// Screen 1: Welcome screen with 3 options
/// - Get Started (creator path)
/// - I have a code (partner path)
/// - Already have an account? Sign In (text link)
struct WelcomeView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var contentOpacity: Double = 0
    @State private var contentOffset: CGFloat = 30
    @State private var showSignInSheet = false

    var body: some View {
        OnboardingBackground(showSparkles: true) {
            VStack(spacing: 0) {
                Spacer()

                // Logo + Tagline
                VStack(spacing: 12) {
                    Image("LovebirdFont")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 56)

                    Text("Tiny love notes between hearts")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.bottom, 60)

                // Buttons
                VStack(spacing: 16) {
                    // Get Started - Primary CTA
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        flowManager.startCreatorPath()
                    } label: {
                        Text("Get Started")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(Color.loveNotePink)
                            .cornerRadius(16)
                    }

                    // I have a code - Secondary
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        flowManager.startPartnerPath()
                    } label: {
                        Text("I have a code")
                            .font(.headline)
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 1)
                            )
                    }
                }
                .padding(.horizontal, 40)

                // Sign In text link
                Button {
                    showSignInSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Text("Already have an account?")
                            .foregroundColor(.secondary)
                        Text("Sign In")
                            .fontWeight(.semibold)
                            .foregroundColor(.loveNotePink)
                    }
                    .font(.subheadline)
                }
                .padding(.top, 24)

                Spacer()
                Spacer()
            }
            .opacity(contentOpacity)
            .offset(y: contentOffset)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                contentOpacity = 1
                contentOffset = 0
            }
        }
        .sheet(isPresented: $showSignInSheet) {
            SignInSheetView()
        }
    }
}

// MARK: - Sign In Sheet

/// Modal sheet for returning users to sign in
struct SignInSheetView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: AuthService

    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.loveNoteBackground
                    .ignoresSafeArea()

                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image("LovebirdFont")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 40)

                        Text("Welcome back")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)

                    // Form
                    VStack(spacing: 14) {
                        // Email
                        TextField("Email", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(Color.white)
                            .cornerRadius(12)

                        // Password
                        HStack {
                            if showPassword {
                                TextField("Password", text: $password)
                            } else {
                                SecureField("Password", text: $password)
                            }

                            Button {
                                showPassword.toggle()
                            } label: {
                                Image(systemName: showPassword ? "eye.fill" : "eye.slash.fill")
                                    .foregroundColor(.secondary.opacity(0.6))
                                    .frame(width: 24, height: 24)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(Color.white)
                        .cornerRadius(12)

                        // Sign In Button
                        Button {
                            Task {
                                await signIn()
                            }
                        } label: {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Sign In")
                                        .fontWeight(.semibold)
                                }
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                isFormValid
                                    ? Color.loveNotePink
                                    : Color.secondary.opacity(0.35)
                            )
                            .cornerRadius(14)
                        }
                        .disabled(!isFormValid || isLoading)
                        .padding(.top, 6)
                    }
                    .padding(.horizontal, 24)

                    // Error message
                    if let error = authService.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }

                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var isFormValid: Bool {
        !email.isEmpty && !password.isEmpty
    }

    private func signIn() async {
        isLoading = true
        await authService.signInWithEmail(email: email, password: password)
        isLoading = false

        // If successful, the auth state will change and dismiss this view
        if authService.state.isAuthenticated {
            dismiss()
        }
    }
}

// MARK: - Preview

#Preview {
    WelcomeView()
        .environmentObject(OnboardingFlowManager())
        .environmentObject(AuthService())
}
