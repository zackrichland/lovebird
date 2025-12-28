import SwiftUI

/// Screen 8: Invite partner to join
/// Shows blurred doodle behind with share options
struct InvitePartnerView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager
    @EnvironmentObject var backend: BackendEnvironment

    @State private var contentOpacity: Double = 0
    @State private var inviteCode: String = ""
    @State private var isLoadingCode = true
    @State private var codeCopied = false

    private var shareMessage: String {
        let partnerName = flowManager.partnerNickname.isEmpty ? "you" : flowManager.partnerNickname
        return "I'm sending \(partnerName) love notes on Lovebird! Join me with code: \(inviteCode)\n\nDownload: https://apps.apple.com/app/lovebird"
    }

    var body: some View {
        ZStack {
            // Blurred doodle background
            BlurredDoodleBackground(imageData: flowManager.doodleImageData)

            // Content
            VStack(spacing: 0) {
                Spacer()

                // Header
                VStack(spacing: 12) {
                    Text("Invite \(flowManager.partnerNickname.isEmpty ? "your person" : flowManager.partnerNickname)")
                        .font(.title2)
                        .fontWeight(.semibold)

                    Text("so your love notes can fly")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.bottom, 32)

                // Code display
                FrostedGlassCard {
                    VStack(spacing: 16) {
                        Text("Share this code")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        if isLoadingCode {
                            ProgressView()
                                .frame(height: 44)
                        } else {
                            Text(inviteCode)
                                .font(.system(size: 36, weight: .bold, design: .monospaced))
                                .tracking(4)
                                .foregroundColor(.primary)
                        }

                        // Action buttons
                        HStack(spacing: 16) {
                            // Copy button
                            Button {
                                copyCode()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: codeCopied ? "checkmark" : "doc.on.doc")
                                    Text(codeCopied ? "Copied!" : "Copy")
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(.primary)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(Color.secondary.opacity(0.1))
                                .cornerRadius(12)
                            }

                            // Share button
                            ShareLink(item: shareMessage) {
                                HStack(spacing: 6) {
                                    Image(systemName: "square.and.arrow.up")
                                    Text("Share")
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(Color.loveNotePink)
                                .cornerRadius(12)
                            }
                        }
                    }
                }
                .padding(.horizontal, 40)

                // Doodle preview (small)
                if let imageData = flowManager.doodleImageData,
                   let uiImage = UIImage(data: imageData) {
                    VStack(spacing: 8) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 100, height: 100)
                            .cornerRadius(12)
                            .blur(radius: 6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(Color.white.opacity(0.3), lineWidth: 1)
                            )

                        Text("Your note is ready to send")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 24)
                }

                Spacer()

                // Continue button
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    flowManager.advance()
                } label: {
                    Text("Continue")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color.loveNotePink)
                        .cornerRadius(16)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
            loadOrCreateInviteCode()
        }
    }

    // MARK: - Actions

    private func copyCode() {
        UIPasteboard.general.string = inviteCode
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        withAnimation {
            codeCopied = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                codeCopied = false
            }
        }
    }

    private func loadOrCreateInviteCode() {
        guard let userId = flowManager.userId else {
            // Generate a placeholder code for demo
            inviteCode = generateRandomCode()
            isLoadingCode = false
            return
        }

        Task {
            do {
                // Try to fetch existing code first
                if let existingCode = try await backend.repository.fetchInviteCode(for: userId) {
                    await MainActor.run {
                        inviteCode = existingCode.code
                        isLoadingCode = false
                    }
                } else {
                    // Create new code if none exists
                    let newCode = try await backend.repository.createInviteCode(for: userId)
                    await MainActor.run {
                        inviteCode = newCode.code
                        isLoadingCode = false
                    }
                }
            } catch {
                // Fallback to random code
                await MainActor.run {
                    inviteCode = generateRandomCode()
                    isLoadingCode = false
                }
            }
        }
    }

    private func generateRandomCode() -> String {
        let characters = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in characters.randomElement()! })
    }
}

// MARK: - Preview

#Preview {
    let manager = OnboardingFlowManager()
    manager.partnerNickname = "Babe"

    return InvitePartnerView()
        .environmentObject(manager)
        .environmentObject(BackendEnvironment())
}
