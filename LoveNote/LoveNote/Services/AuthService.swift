import Foundation
import Combine
import AuthenticationServices
import Supabase

// MARK: - Auth State

enum AuthState: Equatable {
    case loading
    case unauthenticated
    case needsOnboarding(userId: UUID)  // Authenticated but no partner yet
    case authenticated(userId: UUID)     // Has partner, go to Home
    
    var isAuthenticated: Bool {
        switch self {
        case .authenticated, .needsOnboarding:
            return true
        default:
            return false
        }
    }
    
    var userId: UUID? {
        switch self {
        case .authenticated(let id), .needsOnboarding(let id):
            return id
        default:
            return nil
        }
    }
    
    var needsOnboarding: Bool {
        if case .needsOnboarding = self { return true }
        return false
    }
}

// MARK: - Auth Service

@MainActor
class AuthService: ObservableObject {
    @Published private(set) var state: AuthState = .loading
    @Published private(set) var profile: Profile?
    @Published var errorMessage: String?
    
    private let client = SupabaseConfig.client
    
    init() {
        Task {
            await checkSession()
        }
    }
    
    // MARK: - Session Management
    
    func checkSession() async {
        do {
            let session = try await client.auth.session
            let userId = UUID(uuidString: session.user.id.uuidString)!
            await loadProfile(userId: userId)
            await determineAuthState(for: userId)

            // Save current user for widget (don't refresh yet - wait for doodle data to load)
            if let profile = profile {
                _ = AppGroupManager.shared.saveCurrentUser(userId: userId, displayName: profile.displayName)
            }
        } catch {
            state = .unauthenticated
        }
    }
    
    /// Check if user has a partner and set appropriate state
    private func determineAuthState(for userId: UUID) async {
        let hasPartner = await checkHasPartnership(userId: userId)
        
        if hasPartner {
            state = .authenticated(userId: userId)
        } else {
            state = .needsOnboarding(userId: userId)
        }
    }
    
    /// Check if user has an existing partnership
    private func checkHasPartnership(userId: UUID) async -> Bool {
        do {
            // Check user1_id
            var partnerships: [Partnership] = try await client
                .from("partnerships")
                .select()
                .eq("user1_id", value: userId.uuidString)
                .limit(1)
                .execute()
                .value
            
            if !partnerships.isEmpty {
                return true
            }
            
            // Check user2_id
            partnerships = try await client
                .from("partnerships")
                .select()
                .eq("user2_id", value: userId.uuidString)
                .limit(1)
                .execute()
                .value
            
            return !partnerships.isEmpty
        } catch {
            print("Failed to check partnership: \(error)")
            return false
        }
    }
    
    /// Called when user successfully pairs with partner (completes onboarding)
    func completeOnboarding() {
        guard let userId = state.userId else { return }
        state = .authenticated(userId: userId)
    }
    
    /// Called when user skips onboarding (goes to home without pairing)
    func skipOnboarding() {
        guard let userId = state.userId else { return }
        state = .authenticated(userId: userId)
    }
    
    /// Re-check partnership status (useful after redeeming invite code)
    func refreshPartnershipStatus() async {
        guard let userId = state.userId else { return }
        await determineAuthState(for: userId)
    }
    
    // MARK: - Email Sign Up
    
    func signUpWithEmail(email: String, password: String, fullName: String? = nil) async {
        errorMessage = nil
        
        do {
            // Build user metadata with the provided name
            var userData: [String: AnyJSON] = [:]
            if let name = fullName, !name.isEmpty {
                userData["full_name"] = .string(name)
            }
            
            let response = try await client.auth.signUp(
                email: email,
                password: password,
                data: userData
            )
            
            if let session = response.session {
                let userId = UUID(uuidString: session.user.id.uuidString)!
                await loadProfile(userId: userId)
                // New users won't have a partner, so they need onboarding
                state = .needsOnboarding(userId: userId)

                // Save current user for widget (don't refresh yet - wait for doodle data to load)
                if let profile = profile {
                    _ = AppGroupManager.shared.saveCurrentUser(userId: userId, displayName: profile.displayName)
                }
            } else {
                // Email confirmation might be required
                errorMessage = "Please check your email to confirm your account"
            }
        } catch {
            errorMessage = "Sign up failed: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Email Sign In
    
    func signInWithEmail(email: String, password: String) async {
        errorMessage = nil
        
        do {
            let session = try await client.auth.signIn(
                email: email,
                password: password
            )
            
            let userId = UUID(uuidString: session.user.id.uuidString)!
            await loadProfile(userId: userId)
            await determineAuthState(for: userId)

            // Save current user for widget (don't refresh yet - wait for doodle data to load)
            if let profile = profile {
                _ = AppGroupManager.shared.saveCurrentUser(userId: userId, displayName: profile.displayName)
            }
        } catch {
            errorMessage = "Sign in failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Apple Sign In
    
    func signInWithApple(credential: ASAuthorizationAppleIDCredential) async {
        guard let identityToken = credential.identityToken,
              let tokenString = String(data: identityToken, encoding: .utf8) else {
            errorMessage = "Failed to get identity token"
            return
        }
        
        do {
            let session = try await client.auth.signInWithIdToken(
                credentials: .init(
                    provider: .apple,
                    idToken: tokenString
                )
            )
            
            let userId = UUID(uuidString: session.user.id.uuidString)!
            await loadProfile(userId: userId)
            await determineAuthState(for: userId)

            // Save current user for widget (don't refresh yet - wait for doodle data to load)
            if let profile = profile {
                _ = AppGroupManager.shared.saveCurrentUser(userId: userId, displayName: profile.displayName)
            }
        } catch {
            errorMessage = "Sign in failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Debug Skip (for testing)
    
    #if DEBUG
    func debugSkipAuth() {
        // Use a consistent debug UUID for testing
        let debugUserId = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        state = .needsOnboarding(userId: debugUserId)
    }
    
    func debugSkipToHome() {
        // Skip directly to home (for testing with partner)
        let debugUserId = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        state = .authenticated(userId: debugUserId)
    }
    #endif
    
    // MARK: - Sign Out
    
    func signOut() async {
        do {
            // Clear widget data before signing out
            AppGroupManager.shared.clearLatestDoodle()
            AppGroupManager.shared.clearCurrentUser()
            AppGroupManager.shared.refreshWidgets()

            try await client.auth.signOut()
            state = .unauthenticated
            profile = nil
        } catch {
            errorMessage = "Sign out failed: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Profile
    
    private func loadProfile(userId: UUID? = nil) async {
        guard let id = userId ?? state.userId else { return }
        
        do {
            let profiles: [Profile] = try await client
                .from("profiles")
                .select()
                .eq("id", value: id.uuidString)
                .limit(1)
                .execute()
                .value
            
            profile = profiles.first
        } catch {
            print("Failed to load profile: \(error)")
        }
    }
    
    func updateDisplayName(_ name: String) async {
        guard let userId = state.userId else { return }
        
        do {
            let update = ProfileUpdate(displayName: name, avatarUrl: nil)
            let updatedProfile: Profile = try await client
                .from("profiles")
                .update(update)
                .eq("id", value: userId.uuidString)
                .select()
                .single()
                .execute()
                .value
            
            profile = updatedProfile
        } catch {
            errorMessage = "Failed to update name: \(error.localizedDescription)"
        }
    }
}

// MARK: - Apple Sign In Button Handler

struct AppleSignInHandler {
    let authService: AuthService
    
    func handleAuthorization(result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                Task {
                    await authService.signInWithApple(credential: credential)
                }
            }
        case .failure(let error):
            Task { @MainActor in
                authService.errorMessage = error.localizedDescription
            }
        }
    }
}
