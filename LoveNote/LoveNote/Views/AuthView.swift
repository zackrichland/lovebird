import SwiftUI
import AuthenticationServices

struct AuthView: View {
    @ObservedObject var authService: AuthService
    
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = true
    @State private var showPassword = false
    @State private var isLoading = false
    
    var body: some View {
        ZStack {
            // Background
            Color.loveNoteBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                    .frame(minHeight: 40, maxHeight: 100)
                
                // Logo + Tagline group - tightly spaced
                VStack(spacing: 6) {
                    Image("LovebirdFont")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 56)
                    
                    Text("Send doodles to the person you love")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.bottom, 32)
                
                // Form Section
                VStack(spacing: 14) {
                    // Name Field (Sign Up only)
                    if isSignUp {
                        TextField("Your Name", text: $name)
                            .textContentType(.name)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(Color.white)
                            .cornerRadius(12)
                    }
                    
                    // Email Field
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(Color.white)
                        .cornerRadius(12)
                    
                    // Password Field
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
                    
                    // Create Account / Sign In Button
                    Button {
                        Task {
                            await handleEmailAuth()
                        }
                    } label: {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text(isSignUp ? "Create Account" : "Sign In")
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
                .padding(.horizontal, 40)
                
                // Divider
                HStack(spacing: 16) {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.25))
                        .frame(height: 0.5)
                    Text("or")
                        .font(.subheadline)
                        .foregroundColor(.secondary.opacity(0.7))
                    Rectangle()
                        .fill(Color.secondary.opacity(0.25))
                        .frame(height: 0.5)
                }
                .padding(.horizontal, 40)
                .padding(.vertical, 24)
                
                // Sign In with Apple
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    handleAppleSignIn(result: result)
                }
                .signInWithAppleButtonStyle(.black)
                .frame(height: 52)
                .cornerRadius(14)
                .padding(.horizontal, 40)
                
                // Toggle Sign Up / Sign In
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isSignUp.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(isSignUp ? "Already have an account?" : "Don't have an account?")
                            .foregroundColor(.secondary)
                        Text(isSignUp ? "Sign In" : "Sign Up")
                            .fontWeight(.semibold)
                            .foregroundColor(.loveNotePink)
                    }
                    .font(.subheadline)
                }
                .padding(.top, 20)
                
                // Error message
                if let error = authService.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .padding(.top, 12)
                }
                
                Spacer()
                    .frame(minHeight: 40, maxHeight: 80)
                
                // Debug Skip (only in DEBUG builds)
                #if DEBUG
                Button {
                    authService.debugSkipAuth()
                } label: {
                    Text("Skip (Debug)")
                        .font(.caption)
                        .foregroundColor(.secondary.opacity(0.5))
                }
                .padding(.bottom, 20)
                #endif
            }
        }
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }
    
    private var isFormValid: Bool {
        if isSignUp {
            return !name.isEmpty && !email.isEmpty && !password.isEmpty
        } else {
            return !email.isEmpty && !password.isEmpty
        }
    }
    
    private func handleEmailAuth() async {
        isLoading = true
        
        if isSignUp {
            await authService.signUpWithEmail(email: email, password: password, fullName: name)
        } else {
            await authService.signInWithEmail(email: email, password: password)
        }
        
        isLoading = false
    }
    
    private func handleAppleSignIn(result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                Task {
                    await authService.signInWithApple(credential: credential)
                }
            }
        case .failure(let error):
            authService.errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    AuthView(authService: AuthService())
}
