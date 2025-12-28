import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel: HomeViewModel
    @EnvironmentObject var authService: AuthService
    @State private var showingNewDoodle = false
    @State private var showingSettings = false
    @State private var animateContent = false
    @State private var showConnectPrompt = true
    
    let userId: UUID
    
    // Dashboard State
    enum DashboardTab {
        case inbox
        case sent
    }
    @State private var selectedTab: DashboardTab = .inbox
    
    init(repository: LoveNoteRepositoryProtocol, userId: UUID) {
        _viewModel = StateObject(wrappedValue: HomeViewModel(repository: repository))
        self.userId = userId
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Image("CloudBG")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .ignoresSafeArea()
                
                // Always show main content
                mainContent
                
                // FAB
                fabButton
            }
            .sheet(isPresented: $showingNewDoodle, onDismiss: {
                viewModel.refresh(for: userId)
            }) {
                if let conversationId = viewModel.conversation?.id {
                    DoodleView(
                        repository: viewModel.repository,
                        conversationId: conversationId,
                        senderId: userId
                    )
                } else {
                    // No conversation yet - show connect prompt
                    NoPartnerSheet(showingSettings: $showingSettings)
                }
            }
            .sheet(isPresented: $showingSettings) {
                ProfileSettingsView(
                    repository: viewModel.repository,
                    authService: authService
                )
            }
            .onAppear {
                withAnimation(.easeOut(duration: 0.8)) {
                    animateContent = true
                }
            }
            .task {
                viewModel.loadData(for: userId)
            }
        }
    }
    
    private var mainContent: some View {
        VStack(spacing: 0) {
            // Header
            header
            
            // Connect Partner Banner (dismissible)
            if !viewModel.hasPartner && showConnectPrompt {
                connectBanner
            }
            
            // Custom Segmented Control / Toggle
            segmentedControl
            
            // Main Content
            ScrollView {
                VStack(spacing: 24) {
                    if viewModel.hasPartner {
                        let filteredDoodles = selectedTab == .inbox
                            ? viewModel.doodles.filter { $0.senderId != userId }
                            : viewModel.doodles.filter { $0.senderId == userId }

                        if filteredDoodles.isEmpty {
                            // Show empty state card when no doodles
                            NavigationLink(destination: ConversationView(viewModel: viewModel, userId: userId)) {
                                RelationshipCard(latestDoodle: nil, isSentBox: selectedTab == .sent, partnerName: viewModel.partnerName)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .scaleEffect(animateContent ? 1.0 : 0.95)
                            .opacity(animateContent ? 1.0 : 0.0)
                            .id(selectedTab)
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                        } else {
                            // Stack all filtered doodles
                            ForEach(filteredDoodles) { doodle in
                                NavigationLink(destination: ConversationView(viewModel: viewModel, userId: userId)) {
                                    RelationshipCard(
                                        latestDoodle: doodle,
                                        isSentBox: selectedTab == .sent,
                                        partnerName: viewModel.partnerName
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                                .id(doodle.id)
                            }
                            .scaleEffect(animateContent ? 1.0 : 0.95)
                            .opacity(animateContent ? 1.0 : 0.0)
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                        }
                    } else {
                        // Empty state when no partner
                        emptyStateCard
                    }

                    Spacer()
                }
                .padding(.horizontal, 32)
                .frame(maxWidth: 600)
            }
            .scrollIndicators(.hidden)
        }
    }
    
    private var connectBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "heart.circle.fill")
                .font(.system(size: 28))
                .foregroundColor(.loveNotePink)
            
            Text("Pair with your partner")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Spacer()
            
            Button {
                showingSettings = true
            } label: {
                Text("Connect")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.loveNotePink)
                    .cornerRadius(20)
            }
            
            Button {
                withAnimation {
                    showConnectPrompt = false
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.secondary.opacity(0.6))
                    .padding(6)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .cornerRadius(14)
        .padding(.horizontal, 32)
        .padding(.bottom, 12)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
    
    private var emptyStateCard: some View {
        VStack(spacing: 16) {
            Image(systemName: "heart.text.square")
                .font(.system(size: 48))
                .foregroundColor(Color.loveNotePink.opacity(0.4))
            
            Text("No doodles yet")
                .font(.headline)
                .foregroundColor(.primary.opacity(0.8))
            
            Text("Connect with your partner to start sending love notes")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button {
                showingSettings = true
            } label: {
                HStack {
                    Image(systemName: "person.badge.plus")
                    Text("Connect Partner")
                }
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.loveNotePink)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.loveNotePink.opacity(0.1))
                .cornerRadius(20)
            }
            .padding(.top, 8)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.2))
        .cornerRadius(28)
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(Color.white.opacity(0.4), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 16, x: 0, y: 8)
        .scaleEffect(animateContent ? 1.0 : 0.95)
        .opacity(animateContent ? 1.0 : 0.0)
    }
    
    private var header: some View {
        ZStack(alignment: .top) {
            // Centered Title
            VStack(spacing: 0) {
                Image("LovebirdFont")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 92)
            }
            .frame(maxWidth: .infinity)
            
            // Right-aligned Settings
            HStack {
                Spacer()
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .light)
                    generator.impactOccurred()
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 22, weight: .light))
                        .foregroundColor(.white.opacity(0.9))
                }
            }
        }
        .padding(.horizontal, 32)
        .padding(.top, 20)
        .padding(.bottom, 24)
        .opacity(animateContent ? 1.0 : 0.0)
        .offset(y: animateContent ? 0 : -10)
    }
    
    private var segmentedControl: some View {
        HStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedTab = .inbox
                }
            } label: {
                Text("Inbox")
                    .font(.headline)
                    .foregroundColor(selectedTab == .inbox ? .primary : .secondary)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(
                        selectedTab == .inbox ? Color.white.opacity(0.5) : Color.clear
                    )
                    .clipShape(Capsule())
            }
            
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedTab = .sent
                }
            } label: {
                Text("Sent")
                    .font(.headline)
                    .foregroundColor(selectedTab == .sent ? .primary : .secondary)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(
                        selectedTab == .sent ? Color.white.opacity(0.5) : Color.clear
                    )
                    .clipShape(Capsule())
            }
        }
        .padding(4)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .padding(.horizontal, 32)
        .padding(.bottom, 32)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
    
    private var fabButton: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        showingNewDoodle = true
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundColor(Color.loveNotePink)
                        .frame(width: 64, height: 64)
                        .background(
                            Circle()
                                .fill(Color.white)
                                .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 6)
                        )
                }
                .padding(.trailing, 32)
                .padding(.bottom, 24)
            }
        }
    }
}

// MARK: - No Partner Sheet (shown when trying to create doodle without partner)

struct NoPartnerSheet: View {
    @Binding var showingSettings: Bool
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "heart.circle")
                .font(.system(size: 64))
                .foregroundColor(.loveNotePink.opacity(0.6))
            
            VStack(spacing: 8) {
                Text("Connect with your partner first")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("You need to pair with your partner before you can send doodles")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Button {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showingSettings = true
                }
            } label: {
                HStack {
                    Image(systemName: "person.badge.plus")
                    Text("Connect Partner")
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 16)
                .background(Color.loveNotePink)
                .cornerRadius(16)
            }
            
            Button {
                dismiss()
            } label: {
                Text("Maybe Later")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
    }
}

// MARK: - Relationship Card

struct RelationshipCard: View {
    let latestDoodle: Doodle?
    var isSentBox: Bool = false
    let partnerName: String?

    var body: some View {
        HStack(spacing: 20) {
            // Left: Thumbnail
            ZStack {
                if let doodle = latestDoodle {
                    AsyncImage(url: doodle.fullImageUrl) { phase in
                        switch phase {
                        case .empty:
                            Color.white
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        case .failure:
                            Color.gray.opacity(0.1)
                        @unknown default:
                            Color.gray.opacity(0.1)
                        }
                    }
                } else {
                    // Empty State
                    VStack(spacing: 6) {
                        Image(systemName: isSentBox ? "paperplane.fill" : "heart.fill")
                            .font(.system(size: 24))
                            .foregroundColor(Color.loveNotePink.opacity(0.3))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white)
                }
            }
            .frame(width: 90, height: 110)
            .background(Color.white)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white, lineWidth: 3)
            )
            .shadow(color: .black.opacity(0.08), radius: 3, x: 0, y: 1)
            
            // Right: Info
            VStack(alignment: .leading, spacing: 8) {
                Text(isSentBox ? "You" : (partnerName ?? "Partner"))
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                
                if let doodle = latestDoodle {
                    Text(isSentBox ? "Sent · \(timeAgo(doodle.createdAt))" : "Received · \(timeAgo(doodle.createdAt))")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.primary.opacity(0.6))
                    
                    Text(isSentBox ? "You sent a doodle" : "Sent you a doodle")
                        .font(.body)
                        .foregroundColor(.primary.opacity(0.9))
                        .lineLimit(1)
                        .truncationMode(.tail)
                } else {
                    Text(isSentBox ? "No sent notes" : "No notes yet")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(isSentBox ? "Send your first one" : "Wait for a doodle")
                        .font(.body)
                        .foregroundColor(.primary.opacity(0.8))
                }
            }
            
            Spacer()
        }
        .padding(20)
        .frame(height: 170)
        // Liquid Glass Background
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.2))
        .cornerRadius(28)
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(Color.white.opacity(0.4), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 16, x: 0, y: 8)
    }
    
    func timeAgo(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
