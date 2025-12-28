import SwiftUI

/// Main container/router for both onboarding paths
/// Handles navigation between all onboarding screens
struct OnboardingFlowContainer: View {
    @StateObject private var flowManager = OnboardingFlowManager()
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var backend: BackendEnvironment

    /// Optional starting step (used when returning from auth)
    var startingStep: OnboardingStep?
    var userId: UUID?

    init(startingStep: OnboardingStep? = nil, userId: UUID? = nil) {
        self.startingStep = startingStep
        self.userId = userId
    }

    var body: some View {
        ZStack {
            // Route to appropriate screen based on current step
            Group {
                switch flowManager.currentStep {
                case .splash:
                    SplashView()
                        .environmentObject(flowManager)

                case .welcome:
                    WelcomeView()
                        .environmentObject(flowManager)

                // MARK: - Path A: Creator

                case .heartWarmup:
                    HeartWarmupView()
                        .environmentObject(flowManager)

                case .fullDoodle:
                    FullDoodleOnboardingView()
                        .environmentObject(flowManager)

                case .paywall:
                    PaywallView()
                        .environmentObject(flowManager)

                case .accountCreation:
                    AccountCreationView()
                        .environmentObject(flowManager)
                        .environmentObject(authService)

                case .partnerPersonalize:
                    PartnerPersonalizeView()
                        .environmentObject(flowManager)

                case .sendAnimation:
                    SendAnimationView()
                        .environmentObject(flowManager)

                case .invitePartner:
                    InvitePartnerView()
                        .environmentObject(flowManager)
                        .environmentObject(backend)

                case .noteWaitingAndRitual:
                    NoteWaitingAndRitualView()
                        .environmentObject(flowManager)

                // MARK: - Path B: Invited Partner

                case .enterPartnerCode:
                    // Reuse existing OnboardingEnterCodeView adapted for new flow
                    PartnerEnterCodeView()
                        .environmentObject(flowManager)
                        .environmentObject(backend)

                case .partnerAccountCreation:
                    PartnerAccountCreationView()
                        .environmentObject(flowManager)
                        .environmentObject(authService)

                case .partnerName:
                    PartnerNameView()
                        .environmentObject(flowManager)

                case .bondingAnimation:
                    BondingAnimationView()
                        .environmentObject(flowManager)

                case .complete:
                    // Transition handled by AuthService state change
                    Color.clear
                        .onAppear {
                            completeOnboarding()
                        }
                }
            }
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: flowManager.currentStep)
        .onAppear {
            setupInitialState()
        }
    }

    // MARK: - Setup

    private func setupInitialState() {
        // Set starting step if provided
        if let startingStep = startingStep {
            flowManager.currentStep = startingStep
        }

        // Set user ID if provided (returning from auth)
        if let userId = userId {
            flowManager.userId = userId
        }

        // Try to restore draft doodle
        _ = flowManager.loadDraftDoodle()
    }

    // MARK: - Completion

    private func completeOnboarding() {
        // Clear draft doodle
        flowManager.clearDraftDoodle()

        // Transition to authenticated state
        // The partnership should already be created by this point (invite code redeemed)
        // This triggers the UI to show HomeView
        Task {
            // Refresh partnership status to ensure we have the latest state
            await authService.refreshPartnershipStatus()

            // If still not authenticated (e.g., partnership not yet established),
            // force completion - the user can set up partnership from Home
            if !authService.state.isAuthenticated || authService.state.needsOnboarding {
                authService.completeOnboarding()
            }
        }
    }
}

// MARK: - Preview

#Preview("Splash") {
    OnboardingFlowContainer()
        .environmentObject(AuthService())
        .environmentObject(BackendEnvironment())
}

#Preview("Welcome") {
    let manager = OnboardingFlowManager()
    manager.currentStep = .welcome

    return OnboardingFlowContainer(startingStep: .welcome)
        .environmentObject(AuthService())
        .environmentObject(BackendEnvironment())
}
