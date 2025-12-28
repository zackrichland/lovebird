import SwiftUI

/// Path B, Screen 2: Enter partner's invite code
/// Adapted from OnboardingEnterCodeView for the new flow
struct PartnerEnterCodeView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager
    @EnvironmentObject var backend: BackendEnvironment

    @State private var codeDigits: [String] = Array(repeating: "", count: 6)
    @State private var currentIndex = 0
    @State private var isValidating = false
    @State private var errorMessage: String?
    @State private var showSuccess = false
    @State private var contentOpacity: Double = 0
    @State private var shakeOffset: CGFloat = 0

    @FocusState private var focusedIndex: Int?

    var body: some View {
        OnboardingBackground(showSparkles: true) {
            ZStack {
                // Main content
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
                    VStack(spacing: 8) {
                        Text("Enter your partner's code")
                            .font(.title2)
                            .fontWeight(.semibold)

                        Text("They should have shared a 6-digit code with you")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    .padding(.bottom, 40)

                    // Code input boxes
                    HStack(spacing: 8) {
                        ForEach(0..<6, id: \.self) { index in
                            PartnerCodeBox(
                                digit: $codeDigits[index],
                                isFocused: focusedIndex == index,
                                hasError: errorMessage != nil
                            )
                            .focused($focusedIndex, equals: index)
                            .onChange(of: codeDigits[index]) { newValue in
                                handleDigitChange(at: index, newValue: newValue)
                            }
                        }
                    }
                    .offset(x: shakeOffset)
                    .padding(.horizontal, 20)

                    // Error message
                    if let error = errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.top, 16)
                    }

                    Spacer()

                    // Connect button
                    Button {
                        validateAndConnect()
                    } label: {
                        HStack {
                            if isValidating {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Connect")
                                    .fontWeight(.semibold)
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            isCodeComplete
                                ? Color.loveNotePink
                                : Color.secondary.opacity(0.35)
                        )
                        .cornerRadius(16)
                    }
                    .disabled(!isCodeComplete || isValidating)
                    .padding(.horizontal, 40)
                    .padding(.bottom, 40)
                }
                .opacity(contentOpacity)
                .opacity(showSuccess ? 0 : 1)

                // Success overlay
                if showSuccess {
                    SuccessOverlay()
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
            // Focus first box
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                focusedIndex = 0
            }
        }
    }

    // MARK: - Computed Properties

    private var isCodeComplete: Bool {
        codeDigits.allSatisfy { !$0.isEmpty }
    }

    private var fullCode: String {
        codeDigits.joined()
    }

    // MARK: - Handlers

    private func handleDigitChange(at index: Int, newValue: String) {
        // Clear error on new input
        if errorMessage != nil {
            errorMessage = nil
        }

        // Handle paste of full code
        if newValue.count >= 6 {
            let code = String(newValue.prefix(6)).uppercased()
            for (i, char) in code.enumerated() {
                codeDigits[i] = String(char)
            }
            focusedIndex = nil
            return
        }

        // Limit to 1 character
        if newValue.count > 1 {
            codeDigits[index] = String(newValue.prefix(1)).uppercased()
        } else {
            codeDigits[index] = newValue.uppercased()
        }

        // Auto-advance to next field
        if !newValue.isEmpty && index < 5 {
            focusedIndex = index + 1
        }
    }

    private func validateAndConnect() {
        isValidating = true
        errorMessage = nil

        let code = fullCode

        Task {
            // Try to validate the code
            // For now, just simulate validation
            try? await Task.sleep(nanoseconds: 1_000_000_000)

            await MainActor.run {
                // TODO: Actually validate with backend
                // For demo, accept any 6-digit code
                if code.count == 6 {
                    flowManager.inviteCode = code
                    showSuccessAnimation()
                } else {
                    showError("Invalid code. Please check and try again.")
                }
            }
        }
    }

    private func showSuccessAnimation() {
        isValidating = false

        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            showSuccess = true
        }

        // Advance after animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            flowManager.advance()
        }
    }

    private func showError(_ message: String) {
        isValidating = false
        errorMessage = message

        // Shake animation
        withAnimation(.default) {
            shakeOffset = 10
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.default) {
                shakeOffset = -10
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.default) {
                shakeOffset = 0
            }
        }

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
}

// MARK: - Partner Code Box

private struct PartnerCodeBox: View {
    @Binding var digit: String
    let isFocused: Bool
    let hasError: Bool

    var body: some View {
        TextField("", text: $digit)
            .font(.system(size: 24, weight: .bold, design: .monospaced))
            .multilineTextAlignment(.center)
            .keyboardType(.asciiCapable)
            .textInputAutocapitalization(.characters)
            .autocorrectionDisabled()
            .frame(width: 48, height: 56)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        hasError ? Color.red :
                            (isFocused ? Color.loveNotePink : Color.secondary.opacity(0.2)),
                        lineWidth: isFocused ? 2 : 1
                    )
            )
            .scaleEffect(isFocused ? 1.05 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isFocused)
    }
}

// MARK: - Success Overlay

struct SuccessOverlay: View {
    @State private var checkmarkScale: CGFloat = 0
    @State private var ringScale: CGFloat = 0
    @State private var ringOpacity: Double = 1

    var body: some View {
        ZStack {
            // Ring pulse
            Circle()
                .stroke(Color.loveNotePink.opacity(0.3), lineWidth: 3)
                .frame(width: 120, height: 120)
                .scaleEffect(ringScale)
                .opacity(ringOpacity)

            // Checkmark circle
            ZStack {
                Circle()
                    .fill(Color.loveNotePink)
                    .frame(width: 80, height: 80)

                Image(systemName: "checkmark")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.white)
            }
            .scaleEffect(checkmarkScale)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.1)) {
                checkmarkScale = 1
            }
            withAnimation(.easeOut(duration: 1.0).delay(0.3)) {
                ringScale = 2
                ringOpacity = 0
            }

            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }
    }
}

// MARK: - Preview

#Preview {
    PartnerEnterCodeView()
        .environmentObject(OnboardingFlowManager())
        .environmentObject(BackendEnvironment())
}
