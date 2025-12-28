import SwiftUI

struct ProfileSettingsView: View {
    @StateObject private var viewModel: ProfileViewModel
    @Environment(\.dismiss) var dismiss
    
    // State for the partner invite sheet or alert
    @State private var showingConnectSheet = false
    @State private var showingDisconnectAlert = false
    @State private var inviteCodeInput = ""
    @State private var codeCopied = false
    
    init(repository: LoveNoteRepositoryProtocol, authService: AuthService) {
        _viewModel = StateObject(wrappedValue: ProfileViewModel(
            repository: repository,
            authService: authService
        ))
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color.loveNoteBackground
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        // 1. Partner/Invite Card
                        partnerSection
                            .padding(.top, 8)
                        
                        // 2. Settings Form
                        settingsSection
                        
                        // 3. Sign Out Button
                        signOutSection
                        
                        // 4. App Info / Footer
                        footerSection
                        
                        Spacer(minLength: 20)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        // Save any pending changes before dismissing
                        Task {
                            await viewModel.saveAllPendingChanges()
                            dismiss()
                        }
                    }
                    .font(.headline)
                    .foregroundColor(.loveNotePink)
                }
            }
            .task {
                await viewModel.loadData()
            }
        }
    }
    
    // MARK: - Components
    
    private var partnerSection: some View {
        VStack(spacing: 16) {
            // Avatars
            HStack(spacing: 10) {
                // User Avatar
                VStack(spacing: 6) {
                    Circle()
                        .fill(Color.loveNotePink.opacity(0.2))
                        .frame(width: 64, height: 64)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 26))
                                .foregroundColor(.loveNotePink)
                        )
                        .overlay(
                            Circle().stroke(Color.white, lineWidth: 2.5)
                        )
                        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                    
                    Text("You")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                }
                
                // Heart Connector
                Image(systemName: "heart.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.loveNotePink)
                    .shadow(color: .loveNotePink.opacity(0.3), radius: 3, x: 0, y: 2)
                    .padding(.horizontal, 2)
                
                // Partner Avatar
                VStack(spacing: 6) {
                    Circle()
                        .fill(viewModel.hasPartner ? Color.loveNotePink.opacity(0.2) : Color.gray.opacity(0.1))
                        .frame(width: 64, height: 64)
                        .overlay(
                            Image(systemName: viewModel.hasPartner ? "person.fill" : "person.badge.plus")
                                .font(.system(size: 26))
                                .foregroundColor(viewModel.hasPartner ? .loveNotePink : .gray.opacity(0.4))
                        )
                        .overlay(
                            Circle().stroke(Color.white, lineWidth: 2.5)
                        )
                        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                    
                    Text(viewModel.partnerName ?? "Waiting...")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                }
            }
            
            if viewModel.hasPartner {
                // Connected State
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Connected with \(viewModel.partnerName ?? "Partner")")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary.opacity(0.9))
                            
                            Text("Share your love notes together.")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        
                        Image(systemName: "heart.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.loveNotePink)
                    }
                    
                    // Disconnect Button
                    Button {
                        showingDisconnectAlert = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "person.2.slash")
                                .font(.system(size: 14))
                            Text("Disconnect")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(10)
                    }
                }
                .alert("Disconnect from Partner", isPresented: $showingDisconnectAlert) {
                    Button("Cancel", role: .cancel) { }
                    Button("Disconnect", role: .destructive) {
                        Task {
                            await viewModel.disconnectPartner()
                        }
                    }
                } message: {
                    Text("Are you sure you want to disconnect from \(viewModel.partnerName ?? "your partner")? This will delete your shared conversation history.")
                }
            } else {
                // Invite State
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Waiting for Partner")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary.opacity(0.9))
                            
                            Text("Share your invite code to connect")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        
                        Image(systemName: "heart.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.loveNotePink)
                    }
                    
                    // Code Box
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("INVITE CODE")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                            
                            if viewModel.isLoadingCode {
                                ProgressView()
                                    .frame(height: 20)
                            } else {
                                Text(viewModel.inviteCode ?? "------")
                                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                                    .foregroundColor(.primary.opacity(0.8))
                            }
                        }
                        
                        Spacer()
                        
                        Button {
                            if let code = viewModel.inviteCode {
                                UIPasteboard.general.string = code
                                let generator = UINotificationFeedbackGenerator()
                                generator.notificationOccurred(.success)
                                
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                    codeCopied = true
                                }
                                
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                    withAnimation(.easeOut(duration: 0.2)) {
                                        codeCopied = false
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: codeCopied ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 12))
                                    .contentTransition(.symbolEffect(.replace))
                                Text(codeCopied ? "Copied!" : "Copy")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(codeCopied ? Color.green : Color.primary.opacity(0.85))
                            .cornerRadius(10)
                        }
                        .disabled(viewModel.inviteCode == nil)
                        .animation(.easeInOut(duration: 0.2), value: codeCopied)
                    }
                    .padding(12)
                    .background(Color.loveNoteBackground)
                    .cornerRadius(10)
                    
                    // Share Button
                    if let code = viewModel.inviteCode {
                        ShareLink(item: "Join me on LoveNote! My invite code is \(code). Download the app here: https://lovenote.app") {
                            HStack(spacing: 6) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 14))
                                Text("Share Invite")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.loveNotePink)
                            .cornerRadius(12)
                        }
                    }
                    
                    // Manual Connect Button
                    Button {
                        showingConnectSheet = true
                    } label: {
                        Text("Enter Partner's Code")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.loveNotePink)
                    }
                    
                    // Error message
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.caption2)
                            .foregroundColor(.red)
                    }
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 3)
        .alert("Enter Code", isPresented: $showingConnectSheet) {
            TextField("Code", text: $inviteCodeInput)
            Button("Cancel", role: .cancel) { }
            Button("Connect") {
                Task {
                    await viewModel.connectPartner(code: inviteCodeInput)
                    inviteCodeInput = ""
                }
            }
            .disabled(viewModel.isConnecting)
        } message: {
            Text("Enter the code from your partner's screen.")
        }
    }
    
    private var settingsSection: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Settings")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary.opacity(0.8))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)
            
            Divider().opacity(0.5)
            
            // Form Items
            VStack(spacing: 0) {
                // Name Input
                HStack {
                    Text("Name")
                        .font(.subheadline)
                        .foregroundColor(.primary.opacity(0.8))
                    Spacer()
                    TextField("Your Name", text: $viewModel.displayName)
                        .font(.subheadline)
                        .multilineTextAlignment(.trailing)
                        .foregroundColor(.secondary)
                        .onSubmit {
                            Task {
                                await viewModel.updateDisplayName(viewModel.displayName)
                            }
                        }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                Divider().padding(.leading, 16).opacity(0.5)
                
                // Anniversary
                DatePicker(
                    selection: $viewModel.anniversaryDate,
                    displayedComponents: .date
                ) {
                    Text("Anniversary")
                        .font(.subheadline)
                        .foregroundColor(.primary.opacity(0.8))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .onChange(of: viewModel.anniversaryDate) { _, newValue in
                    viewModel.saveAnniversaryDate(newValue)
                }
                
                Divider().padding(.leading, 16).opacity(0.5)
                
                // Notifications
                Toggle(isOn: $viewModel.notificationsEnabled) {
                    Text("Notifications")
                        .font(.subheadline)
                        .foregroundColor(.primary.opacity(0.8))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .tint(Color.loveNotePink)
                .onChange(of: viewModel.notificationsEnabled) { _, newValue in
                    viewModel.saveNotificationsSetting(newValue)
                }
            }
        }
        .background(Color.white.opacity(0.7))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
    }
    
    private var signOutSection: some View {
        Button {
            Task {
                await viewModel.signOut()
                dismiss()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 14))
                Text("Sign Out")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            .foregroundColor(.red)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.red.opacity(0.08))
            .cornerRadius(12)
        }
    }
    
    private var footerSection: some View {
        VStack(spacing: 4) {
            Text("LoveNote v1.0")
                .font(.caption2)
                .foregroundColor(.secondary.opacity(0.5))
            
            Link("Privacy Policy", destination: URL(string: "https://example.com/privacy")!)
                .font(.caption2)
                .foregroundColor(.loveNotePink.opacity(0.7))
        }
        .padding(.top, 4)
    }
}
