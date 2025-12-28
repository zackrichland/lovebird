import SwiftUI

struct OnboardingContainerView: View {
    @StateObject private var viewModel: OnboardingViewModel
    
    init(repository: LoveNoteRepositoryProtocol, authService: AuthService, userId: UUID) {
        _viewModel = StateObject(wrappedValue: OnboardingViewModel(
            repository: repository,
            authService: authService,
            userId: userId
        ))
    }
    
    var body: some View {
        ZStack {
            // Show appropriate screen based on step
            switch viewModel.currentStep {
            case .welcome:
                OnboardingWelcomeView(viewModel: viewModel)
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                
            case .enterCode:
                OnboardingEnterCodeView(viewModel: viewModel)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))
                
            case .shareCode:
                OnboardingShareCodeView(viewModel: viewModel)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: viewModel.currentStep)
    }
}

#Preview("Welcome") {
    OnboardingContainerView(
        repository: MockLoveNoteRepository(),
        authService: AuthService(),
        userId: UUID()
    )
}

#Preview("Enter Code") {
    let vm = OnboardingViewModel(
        repository: MockLoveNoteRepository(),
        authService: AuthService(),
        userId: UUID()
    )
    vm.currentStep = .enterCode
    
    return OnboardingEnterCodeView(viewModel: vm)
}

#Preview("Share Code") {
    let vm = OnboardingViewModel(
        repository: MockLoveNoteRepository(),
        authService: AuthService(),
        userId: UUID()
    )
    vm.currentStep = .shareCode
    vm.inviteCode = "ABC123"
    
    return OnboardingShareCodeView(viewModel: vm)
}


