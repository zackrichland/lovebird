import SwiftUI
import Combine

@MainActor
class OnboardingViewModel: ObservableObject {
    // MARK: - Navigation State
    
    enum OnboardingStep {
        case welcome
        case enterCode
        case shareCode
    }
    
    @Published var currentStep: OnboardingStep = .welcome
    
    // MARK: - Code Entry State
    
    @Published var codeDigits: [String] = Array(repeating: "", count: 6)
    @Published var isValidating = false
    @Published var validationError: String?
    @Published var showSuccessAnimation = false
    @Published var focusedIndex: Int = 0
    @Published var shakeCode = false
    
    // MARK: - Share Code State
    
    @Published var inviteCode: String?
    @Published var isLoadingCode = false
    @Published var codeCopied = false
    
    // MARK: - Dependencies
    
    private let repository: LoveNoteRepositoryProtocol
    private let authService: AuthService
    private let userId: UUID
    
    var enteredCode: String {
        codeDigits.joined()
    }
    
    var isCodeComplete: Bool {
        enteredCode.count == 6 && codeDigits.allSatisfy { !$0.isEmpty }
    }
    
    // MARK: - Initialization
    
    init(repository: LoveNoteRepositoryProtocol, authService: AuthService, userId: UUID) {
        self.repository = repository
        self.authService = authService
        self.userId = userId
    }
    
    // MARK: - Navigation
    
    func selectHasCode() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            currentStep = .enterCode
        }
    }
    
    func selectInvitePartner() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            currentStep = .shareCode
        }
        
        // Load or create invite code
        Task {
            await loadOrCreateInviteCode()
        }
    }
    
    func goBack() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            currentStep = .welcome
            resetCodeEntry()
        }
    }
    
    func skipOnboarding() {
        authService.skipOnboarding()
    }
    
    // MARK: - Code Entry
    
    func updateDigit(at index: Int, with value: String) {
        guard index >= 0 && index < 6 else { return }
        
        // Clear error when user starts typing
        validationError = nil
        
        // Only take alphanumeric characters, uppercase them
        let sanitized = value.uppercased().filter { $0.isLetter || $0.isNumber }
        
        if sanitized.isEmpty {
            codeDigits[index] = ""
        } else if sanitized.count == 1 {
            codeDigits[index] = String(sanitized.first!)
            // Auto-advance to next field
            if index < 5 {
                focusedIndex = index + 1
            }
        } else {
            // Handle paste - distribute characters across fields
            let chars = Array(sanitized.prefix(6 - index))
            for (offset, char) in chars.enumerated() {
                if index + offset < 6 {
                    codeDigits[index + offset] = String(char)
                }
            }
            focusedIndex = min(index + chars.count, 5)
        }
    }
    
    func handleBackspace(at index: Int) {
        if codeDigits[index].isEmpty && index > 0 {
            focusedIndex = index - 1
            codeDigits[index - 1] = ""
        } else {
            codeDigits[index] = ""
        }
        validationError = nil
    }
    
    func resetCodeEntry() {
        codeDigits = Array(repeating: "", count: 6)
        focusedIndex = 0
        validationError = nil
        isValidating = false
        shakeCode = false
    }
    
    // MARK: - Code Validation
    
    func validateAndConnect() async {
        guard isCodeComplete else { return }
        
        isValidating = true
        validationError = nil
        
        do {
            let response = try await repository.redeemInviteCode(enteredCode, redeemerId: userId)
            
            if response.success {
                // Success! Show animation then complete onboarding
                withAnimation(.easeInOut(duration: 0.3)) {
                    showSuccessAnimation = true
                }
                
                // Wait for animation to complete, then transition to home
                try? await Task.sleep(nanoseconds: 2_200_000_000) // 2.2 seconds
                authService.completeOnboarding()
            } else {
                // Show error
                handleValidationError(response.error ?? "Failed to connect")
            }
        } catch {
            handleValidationError(error.localizedDescription)
        }
        
        isValidating = false
    }
    
    private func handleValidationError(_ message: String) {
        // Determine user-friendly error message
        let errorMessage: String
        if message.lowercased().contains("not found") || message.lowercased().contains("invalid") {
            errorMessage = "Code not found. Check and try again."
        } else if message.lowercased().contains("own") || message.lowercased().contains("yourself") {
            errorMessage = "You can't use your own code!"
        } else if message.lowercased().contains("redeem") || message.lowercased().contains("used") {
            errorMessage = "This code has already been used."
        } else {
            errorMessage = "Something went wrong. Please try again."
        }
        
        validationError = errorMessage
        
        // Trigger shake animation
        withAnimation(.default) {
            shakeCode = true
        }
        
        // Reset shake after animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.shakeCode = false
        }
    }
    
    // MARK: - Invite Code Generation
    
    func loadOrCreateInviteCode() async {
        isLoadingCode = true
        
        do {
            // First try to fetch existing code
            if let existingCode = try await repository.fetchInviteCode(for: userId) {
                inviteCode = existingCode.code
            } else {
                // Create new code
                let newCode = try await repository.createInviteCode(for: userId)
                inviteCode = newCode.code
            }
        } catch {
            print("Failed to load/create invite code: \(error)")
        }
        
        isLoadingCode = false
    }
    
    func copyCode() {
        guard let code = inviteCode else { return }
        
        UIPasteboard.general.string = code
        
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            codeCopied = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation(.easeOut(duration: 0.2)) {
                self.codeCopied = false
            }
        }
    }
    
    func continueToHome() {
        authService.skipOnboarding()
    }
    
    var shareMessage: String {
        guard let code = inviteCode else { return "" }
        return "Join me on LoveNote! My invite code is \(code). Download the app here: https://lovenote.app"
    }
}

