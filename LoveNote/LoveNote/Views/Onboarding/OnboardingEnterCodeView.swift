import SwiftUI

struct OnboardingEnterCodeView: View {
    @ObservedObject var viewModel: OnboardingViewModel
    @FocusState private var focusedField: Int?
    
    // Animation states
    @State private var contentAppeared = false
    @State private var hideContent = false
    @State private var checkmarkScale: CGFloat = 0
    @State private var checkmarkOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.5
    @State private var showHearts = false
    @State private var textAppeared = false
    
    var body: some View {
        ZStack {
            // Background
            Image("CloudBG")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .ignoresSafeArea()
            
            // Main form content
            VStack(spacing: 0) {
                Spacer()
                    .frame(minHeight: 100, maxHeight: 140)
                
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.loveNotePink.opacity(0.1))
                        .frame(width: 100, height: 100)
                    
                    Image(systemName: "envelope.open.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.loveNotePink)
                }
                .opacity(contentAppeared && !hideContent ? 1 : 0)
                .scaleEffect(contentAppeared && !hideContent ? 1 : 0.8)
                
                Spacer()
                    .frame(height: 28)
                
                // Title
                VStack(spacing: 8) {
                    Text("Enter your partner's code")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text("Ask them to share the code from their app")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .opacity(contentAppeared && !hideContent ? 1 : 0)
                .padding(.horizontal, 40)
                
                Spacer()
                    .frame(height: 40)
                
                // Code input boxes
                codeInputBoxes
                    .opacity(contentAppeared && !hideContent ? 1 : 0)
                    .offset(y: contentAppeared ? 0 : 20)
                    .modifier(ShakeEffect(shakes: viewModel.shakeCode ? 3 : 0))
                
                // Error message
                if let error = viewModel.validationError {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(.top, 12)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                
                Spacer()
                    .frame(height: 40)
                
                // Connect button
                connectButton
                    .opacity(contentAppeared && !hideContent ? 1 : 0)
                
                Spacer()
                    .frame(minHeight: 40, maxHeight: 100)
            }
            
            // Back button overlay - properly positioned at top
            if !viewModel.showSuccessAnimation {
                VStack {
                    HStack {
                        Button {
                            viewModel.goBack()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Back")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.primary.opacity(0.8))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(.ultraThinMaterial)
                            )
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    
                    Spacer()
                }
                .transition(.opacity)
            }
            
            // Success overlay - MUST be last in ZStack to appear on top
            if viewModel.showSuccessAnimation {
                successOverlay
                    .transition(.opacity)
            }
        }
        .onAppear {
            animateEntrance()
            focusedField = 0
        }
        .onChange(of: viewModel.focusedIndex) { _, newIndex in
            focusedField = newIndex
        }
        .onChange(of: viewModel.showSuccessAnimation) { _, isSuccess in
            if isSuccess {
                playSuccessAnimation()
            }
        }
    }
    
    // MARK: - Code Input Boxes
    
    private var codeInputBoxes: some View {
        HStack(spacing: 10) {
            ForEach(0..<6, id: \.self) { index in
                CodeBox(
                    text: $viewModel.codeDigits[index],
                    isFocused: focusedField == index,
                    hasError: viewModel.validationError != nil
                )
                .focused($focusedField, equals: index)
                .onChange(of: viewModel.codeDigits[index]) { oldValue, newValue in
                    if newValue.count > oldValue.count {
                        viewModel.updateDigit(at: index, with: newValue)
                    } else if newValue.isEmpty && oldValue.isEmpty {
                        viewModel.handleBackspace(at: index)
                    }
                }
                .onTapGesture {
                    focusedField = index
                    viewModel.focusedIndex = index
                }
            }
        }
        .padding(.horizontal, 32)
    }
    
    // MARK: - Connect Button
    
    private var connectButton: some View {
        Button {
            Task {
                await viewModel.validateAndConnect()
            }
        } label: {
            HStack(spacing: 10) {
                if viewModel.isValidating {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 16))
                    Text("Connect")
                        .fontWeight(.semibold)
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                viewModel.isCodeComplete && !viewModel.isValidating
                    ? Color.loveNotePink
                    : Color.secondary.opacity(0.35)
            )
            .cornerRadius(16)
        }
        .disabled(!viewModel.isCodeComplete || viewModel.isValidating)
        .padding(.horizontal, 40)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isCodeComplete)
    }
    
    // MARK: - Success Overlay
    
    private var successOverlay: some View {
        ZStack {
            // Dimmed background
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Animated checkmark with hearts
                ZStack {
                    // Outer ring pulse
                    Circle()
                        .stroke(Color.loveNotePink.opacity(0.3), lineWidth: 3)
                        .frame(width: 140, height: 140)
                        .scaleEffect(ringScale)
                        .opacity(2 - ringScale)
                    
                    // Radiating hearts
                    ForEach(0..<8, id: \.self) { index in
                        Image(systemName: "heart.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.loveNotePink)
                            .offset(y: showHearts ? -80 : -50)
                            .rotationEffect(.degrees(Double(index) * 45))
                            .scaleEffect(showHearts ? 0 : 1)
                            .opacity(showHearts ? 0 : 0.8)
                    }
                    
                    // Main circle with gradient
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.loveNotePink, Color(hex: "FF8FA3")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 110, height: 110)
                        .shadow(color: .loveNotePink.opacity(0.5), radius: 24, x: 0, y: 12)
                        .scaleEffect(checkmarkScale)
                    
                    // Checkmark with draw animation
                    Image(systemName: "checkmark")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.white)
                        .scaleEffect(checkmarkScale)
                        .opacity(checkmarkOpacity)
                }
                
                // Text
                VStack(spacing: 10) {
                    Text("Connected!")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("You're all set to share love notes")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.85))
                }
                .opacity(textAppeared ? 1 : 0)
                .offset(y: textAppeared ? 0 : 20)
            }
        }
    }
    
    // MARK: - Animations
    
    private func animateEntrance() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
            contentAppeared = true
        }
    }
    
    private func playSuccessAnimation() {
        // Dismiss keyboard
        focusedField = nil
        
        // Step 1: Fade out form content
        withAnimation(.easeOut(duration: 0.25)) {
            hideContent = true
        }
        
        // Step 2: Pop in the checkmark circle
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                checkmarkScale = 1.0
                checkmarkOpacity = 1.0
            }
        }
        
        // Step 3: Burst hearts outward
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.easeOut(duration: 0.8)) {
                showHearts = true
            }
        }
        
        // Step 4: Ring pulse
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeOut(duration: 1.0)) {
                ringScale = 1.8
            }
        }
        
        // Step 5: Show text
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                textAppeared = true
            }
        }
    }
}

// MARK: - Code Box Component

struct CodeBox: View {
    @Binding var text: String
    let isFocused: Bool
    let hasError: Bool
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(borderColor, lineWidth: isFocused ? 2 : 1)
                )
                .shadow(color: isFocused ? Color.loveNotePink.opacity(0.2) : .clear, radius: 8, x: 0, y: 4)
            
            TextField("", text: $text)
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .keyboardType(.asciiCapable)
        }
        .frame(width: 48, height: 56)
        .scaleEffect(isFocused ? 1.05 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isFocused)
    }
    
    private var borderColor: Color {
        if hasError {
            return .red.opacity(0.6)
        } else if isFocused {
            return .loveNotePink
        } else if !text.isEmpty {
            return .loveNotePink.opacity(0.4)
        } else {
            return .secondary.opacity(0.2)
        }
    }
}

// MARK: - Shake Effect

struct ShakeEffect: GeometryEffect {
    var shakes: Int
    var animatableData: CGFloat {
        get { CGFloat(shakes) }
        set { shakes = Int(newValue) }
    }
    
    func effectValue(size: CGSize) -> ProjectionTransform {
        let offset = sin(animatableData * .pi * 2) * 8
        return ProjectionTransform(CGAffineTransform(translationX: offset, y: 0))
    }
}

#Preview {
    OnboardingEnterCodeView(
        viewModel: OnboardingViewModel(
            repository: MockLoveNoteRepository(),
            authService: AuthService(),
            userId: UUID()
        )
    )
}

