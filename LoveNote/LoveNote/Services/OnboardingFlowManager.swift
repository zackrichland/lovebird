import SwiftUI
import Combine

// MARK: - Onboarding Path

/// Which flow the user is in
enum OnboardingPath: Equatable {
    case creator        // New user, must pay
    case invitedPartner // Has code, skips paywall
}

// MARK: - Onboarding Step

/// All steps for BOTH paths
enum OnboardingStep: Int, CaseIterable, Equatable {
    case splash = 0
    case welcome

    // Creator path
    case heartWarmup        // Simple trace interaction (NOT PencilKit)
    case fullDoodle         // The ONLY real doodle
    case paywall
    case accountCreation
    case partnerPersonalize
    case sendAnimation
    case invitePartner
    case noteWaitingAndRitual  // Combined screen

    // Partner path (invited via code)
    case enterPartnerCode
    case partnerAccountCreation
    case partnerName        // "What should they call you?"
    case bondingAnimation

    case complete
}

// MARK: - Onboarding Flow Manager

@MainActor
class OnboardingFlowManager: ObservableObject {

    // MARK: - Flow State

    @Published var path: OnboardingPath = .creator
    @Published var currentStep: OnboardingStep = .splash
    @Published var hasActiveSubscription: Bool = false

    // MARK: - Creator Path Data

    @Published var doodleImageData: Data?
    @Published var doodleBackgroundColor: Color = .envelopePaper
    @Published var partnerNickname: String = ""
    @Published var partnerAvatarEmoji: String = ""
    @Published var dailyNudgeEnabled: Bool = true

    // MARK: - Partner Path Data

    @Published var inviteCode: String = ""
    @Published var myDisplayName: String = ""

    // MARK: - User Data (after auth)

    @Published var userId: UUID?
    @Published var partnershipId: UUID?
    @Published var conversationId: UUID?

    // MARK: - Navigation

    /// Advance to the next step in the current path
    func advance() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            switch path {
            case .creator:
                advanceCreatorPath()
            case .invitedPartner:
                advancePartnerPath()
            }
        }
    }

    /// Go back to the previous step
    func goBack() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            switch path {
            case .creator:
                goBackCreatorPath()
            case .invitedPartner:
                goBackPartnerPath()
            }
        }
    }

    /// Skip to a specific step
    func skipToStep(_ step: OnboardingStep) {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            currentStep = step
        }
    }

    // MARK: - Path Switching

    /// Start the creator path (new user flow)
    func startCreatorPath() {
        path = .creator
        skipToStep(.heartWarmup)
    }

    /// Start the partner path (invited user flow)
    func startPartnerPath() {
        path = .invitedPartner
        skipToStep(.enterPartnerCode)
    }

    /// Go to sign in (returning user)
    func goToSignIn() {
        // This will be handled by presenting the auth view modally
        // or navigating to a sign-in specific flow
    }

    // MARK: - Doodle Persistence

    private let draftDoodleKey = "draft_onboarding_doodle"
    private let draftBackgroundColorKey = "draft_onboarding_background"

    /// Save draft doodle for crash recovery
    func saveDraftDoodle(_ data: Data) {
        doodleImageData = data
        UserDefaults.standard.set(data, forKey: draftDoodleKey)

        // Also save background color
        if let colorData = try? JSONEncoder().encode(CodableColor(color: doodleBackgroundColor)) {
            UserDefaults.standard.set(colorData, forKey: draftBackgroundColorKey)
        }
    }

    /// Load draft doodle if exists
    func loadDraftDoodle() -> Data? {
        if let data = UserDefaults.standard.data(forKey: draftDoodleKey) {
            doodleImageData = data

            // Also restore background color
            if let colorData = UserDefaults.standard.data(forKey: draftBackgroundColorKey),
               let codableColor = try? JSONDecoder().decode(CodableColor.self, from: colorData) {
                doodleBackgroundColor = codableColor.color
            }

            return data
        }
        return nil
    }

    /// Clear draft doodle
    func clearDraftDoodle() {
        doodleImageData = nil
        UserDefaults.standard.removeObject(forKey: draftDoodleKey)
        UserDefaults.standard.removeObject(forKey: draftBackgroundColorKey)
    }

    // MARK: - Private Helpers

    private func advanceCreatorPath() {
        switch currentStep {
        case .splash:
            currentStep = .welcome
        case .welcome:
            // Handled by button actions (startCreatorPath or startPartnerPath)
            break
        case .heartWarmup:
            currentStep = .fullDoodle
        case .fullDoodle:
            currentStep = .paywall
        case .paywall:
            currentStep = .accountCreation
        case .accountCreation:
            currentStep = .partnerPersonalize
        case .partnerPersonalize:
            currentStep = .sendAnimation
        case .sendAnimation:
            currentStep = .invitePartner
        case .invitePartner:
            currentStep = .noteWaitingAndRitual
        case .noteWaitingAndRitual:
            currentStep = .complete
        default:
            break
        }
    }

    private func advancePartnerPath() {
        switch currentStep {
        case .splash:
            currentStep = .welcome
        case .welcome:
            // Handled by button actions
            break
        case .enterPartnerCode:
            currentStep = .partnerAccountCreation
        case .partnerAccountCreation:
            currentStep = .partnerName
        case .partnerName:
            currentStep = .bondingAnimation
        case .bondingAnimation:
            currentStep = .complete
        default:
            break
        }
    }

    private func goBackCreatorPath() {
        switch currentStep {
        case .heartWarmup:
            currentStep = .welcome
        case .fullDoodle:
            currentStep = .heartWarmup
        case .paywall:
            currentStep = .fullDoodle
        case .accountCreation:
            // Can't go back from account creation (already paid)
            break
        case .partnerPersonalize:
            // Can't go back (already authenticated)
            break
        case .sendAnimation:
            currentStep = .partnerPersonalize
        case .invitePartner:
            // Can't skip send animation on back
            break
        case .noteWaitingAndRitual:
            currentStep = .invitePartner
        default:
            break
        }
    }

    private func goBackPartnerPath() {
        switch currentStep {
        case .enterPartnerCode:
            currentStep = .welcome
        case .partnerAccountCreation:
            currentStep = .enterPartnerCode
        case .partnerName:
            // Can't go back (already authenticated)
            break
        case .bondingAnimation:
            // Can't skip bonding animation
            break
        default:
            break
        }
    }
}

// MARK: - Codable Color Helper

private struct CodableColor: Codable {
    let red: Double
    let green: Double
    let blue: Double
    let opacity: Double

    init(color: Color) {
        let uiColor = UIColor(color)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)

        self.red = Double(r)
        self.green = Double(g)
        self.blue = Double(b)
        self.opacity = Double(a)
    }

    var color: Color {
        Color(red: red, green: green, blue: blue, opacity: opacity)
    }
}
